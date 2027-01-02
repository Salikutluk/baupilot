package de.baupilot.backend

import android.net.Uri
import de.baupilot.sync.RemoteErrors
import de.baupilot.sync.RemoteException
import io.appwrite.Client
import io.appwrite.enums.ExecutionMethod
import io.appwrite.exceptions.AppwriteException
import io.appwrite.Permission
import io.appwrite.Role
import io.appwrite.models.InputFile
import io.appwrite.services.Account
import io.appwrite.services.Functions
import io.appwrite.services.Storage
import io.appwrite.services.Teams
import java.io.IOException
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive

/** S1 (R23): the team of a project, `p-<projectId>`; the backend's `teamOf` (functions/projects). */
fun teamOf(projectId: String) = "p-$projectId"

/** The app's three roles (team membership roles); [label] is the text of the role chips (Beteiligte einladen). */
enum class ProjectRole(val id: String, val label: String) {
    Bauherr("bauherr", "Bauherr"),
    Architekt("architekt", "Bauleitung"),
    Handwerker("handwerker", "Handwerker"),
    ;

    companion object {
        fun of(id: String?): ProjectRole? = entries.firstOrNull { it.id == id }
    }
}

/** A person of a project team; [pending] until they accept the invitation. */
data class ProjectMember(
    val name: String,
    val email: String,
    val role: ProjectRole?,
    val pending: Boolean,
    /** docs/ux-review-rollen.md RO-24d: the team `owner` (who created the project) and the member's user id. */
    val owner: Boolean = false,
    val userId: String = "",
    /** The team membership; an open invitation is changed or withdrawn by it. */
    val membershipId: String = "",
)

/**
 * The parameters of an invitation link (`baupilot://invite?teamId=…&membershipId=…&userId=…&secret=…`, from the
 * invitation page `backend/appwrite/sites/invite`). The link is untrusted: only a complete link to a project team parses.
 */
data class Invitation(val teamId: String, val membershipId: String, val userId: String, val secret: String) {
    val projectId: String get() = teamId.removePrefix(TEAM_PREFIX)

    companion object {
        private const val TEAM_PREFIX = "p-"

        fun parse(link: String?): Invitation? = try {
            val uri = Uri.parse(link ?: return null)
            if (uri.scheme != "baupilot" || uri.host != "invite") return null
            fun value(key: String) = uri.getQueryParameter(key)?.takeIf { it.isNotBlank() }
            val teamId = value("teamId")?.takeIf { it.startsWith(TEAM_PREFIX) && it.length > TEAM_PREFIX.length } ?: return null
            Invitation(teamId, value("membershipId") ?: return null, value("userId") ?: return null, value("secret") ?: return null)
        } catch (e: UnsupportedOperationException) {
            null
        }
    }
}

/** S1: what the project screens need from the backend beyond the sync. Every call throws a [RemoteException] on failure. */
interface ProjectService {
    /** Creates the team and the project row on the server (Function `projects`, only bauherr). */
    suspend fun create(projectId: String, name: String)

    /** Appwrite mails the invitation; the link opens [url] (the invitation page). Only the team owner may invite. */
    suspend fun invite(projectId: String, email: String, role: ProjectRole, url: String)

    /** Withdraws an open invitation (deletes the membership; its link no longer works). Only the team owner may. */
    suspend fun cancelInvitation(projectId: String, membershipId: String)

    /** Accepts [invitation] (this also signs in as the invited user) and joins the role team of the project role. */
    suspend fun accept(invitation: Invitation)

    suspend fun members(projectId: String): List<ProjectMember>

    /** M10 „Konto löschen“ (Function `account`, S1-D11): deletes the caller's account on the server. */
    suspend fun deleteAccount()

    /** M10 „Foto ändern“ (S1-D10): replaces the caller's file in the bucket `avatars` (id = user id). */
    suspend fun uploadAvatar(file: java.io.File, mime: String)
}

/** Without a backend every call is refused. */
object NoProjectService : ProjectService {
    private fun refused(): Nothing = throw RemoteException(de.baupilot.sync.RemoteErrorKind.Permanent, null, "no backend")
    override suspend fun create(projectId: String, name: String) = refused()
    override suspend fun invite(projectId: String, email: String, role: ProjectRole, url: String) = refused()
    override suspend fun cancelInvitation(projectId: String, membershipId: String) = refused()
    override suspend fun accept(invitation: Invitation) = refused()
    override suspend fun members(projectId: String): List<ProjectMember> = refused()
    override suspend fun deleteAccount() = refused()
    override suspend fun uploadAvatar(file: java.io.File, mime: String) = refused()
}

class AppwriteProjects(client: Client) : ProjectService {
    private val functions = Functions(client)
    private val teams = Teams(client)
    private val account = Account(client)
    private val storage = Storage(client)

    override suspend fun create(projectId: String, name: String) =
        execute(mapOf("action" to "create", "projectId" to projectId, "name" to name))

    override suspend fun invite(projectId: String, email: String, role: ProjectRole, url: String) {
        call { teams.createMembership(teamOf(projectId), listOf(role.id), email, null, null, url, null) }
    }

    override suspend fun cancelInvitation(projectId: String, membershipId: String) {
        call { teams.deleteMembership(teamOf(projectId), membershipId) }
    }

    override suspend fun accept(invitation: Invitation) {
        try {
            call { teams.updateMembershipStatus(invitation.teamId, invitation.membershipId, invitation.userId, invitation.secret) }
        } catch (e: RemoteException) {
            // A second tap on the same link: the membership is already confirmed, joining is still due.
            if (e.code != HTTP_CONFLICT) throw e
        }
        execute(mapOf("action" to "joined", "projectId" to invitation.projectId))
    }

    override suspend fun members(projectId: String): List<ProjectMember> =
        call { teams.listMemberships(teamOf(projectId)) }.memberships.map { m ->
            ProjectMember(
                name = m.userName.ifBlank { m.userEmail },
                email = m.userEmail,
                role = m.roles.firstNotNullOfOrNull { ProjectRole.of(it) },
                pending = !m.confirm,
                owner = "owner" in m.roles,
                userId = m.userId,
                membershipId = m.id,
            )
        }

    override suspend fun deleteAccount() = execute(mapOf("action" to "delete"), ACCOUNT_FUNCTION)

    override suspend fun uploadAvatar(file: java.io.File, mime: String) {
        val userId = call { account.get() }.id
        try {
            call { storage.deleteFile(AVATARS, userId) }
        } catch (e: RemoteException) {
            if (e.code != HTTP_NOT_FOUND) throw e
        }
        val input = InputFile.fromFile(file).apply {
            filename = if (mime == "image/png") "avatar.png" else "avatar.jpg"
            mimeType = mime
        }
        val user = Role.user(userId)
        val permissions = listOf(Permission.read(Role.users()), Permission.update(user), Permission.delete(user))
        call { storage.createFile(AVATARS, userId, input, permissions) }
    }

    private suspend fun execute(body: Map<String, String>, function: String = FUNCTION) {
        val json = JsonObject(body.mapValues { JsonPrimitive(it.value) }).toString()
        val execution = call { functions.createExecution(function, json, false, "/", ExecutionMethod.POST) }
        val status = execution.responseStatusCode.toInt()
        if (status != HTTP_OK) {
            throw RemoteException(RemoteErrors.classify(status, null), status, "projects ${body["action"]}: $status")
        }
    }

    private suspend fun <T> call(block: suspend () -> T): T = try {
        block()
    } catch (e: AppwriteException) {
        throw RemoteException(RemoteErrors.classify(e.code, e, e.type), e.code, e.message ?: "appwrite", e)
    } catch (e: IOException) {
        throw RemoteException(RemoteErrors.classify(null, e), null, e.message ?: "io", e)
    }

    private companion object {
        const val FUNCTION = "projects"
        const val ACCOUNT_FUNCTION = "account"
        const val HTTP_OK = 200
        const val HTTP_CONFLICT = 409
        const val HTTP_NOT_FOUND = 404
        const val AVATARS = "avatars"
    }
}
