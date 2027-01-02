import Foundation

/// The app's three roles (team membership roles); `label` is the text of the role segments (Beteiligte einladen).
/// Android: `backend/ProjectService.kt`.
enum ProjectRole: String, CaseIterable, Sendable {
    case bauherr, architekt, handwerker

    var label: String {
        switch self {
        case .bauherr: "Bauherr"
        case .architekt: "Bauleitung"
        case .handwerker: "Handwerker"
        }
    }
}

/// A person of a project team; `pending` until they accept the invitation.
struct ProjectMember: Equatable, Sendable {
    let name: String
    let email: String
    let role: ProjectRole?
    let pending: Bool
    /// docs/ux-review-rollen.md RO-24d: the team `owner` (who created the project) and the member's user id.
    var owner = false
    var userId = ""
    /// The team membership; an open invitation is changed or withdrawn by it.
    var membershipId = ""
}

/// The parameters of an invitation link (`baupilot://invite?teamId=…&membershipId=…&userId=…&secret=…`, from
/// `backend/appwrite/sites/invite`). The link is untrusted: only a complete link to a project team parses.
struct Invitation: Equatable, Sendable {
    let teamId: String
    let membershipId: String
    let userId: String
    let secret: String

    var projectId: String { String(teamId.dropFirst(ProjectService.teamPrefix.count)) }

    static func parse(_ url: URL?) -> Invitation? {
        guard let url, url.scheme == "baupilot", url.host == "invite",
              let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems else { return nil }
        func value(_ key: String) -> String? {
            items.first { $0.name == key }?.value.flatMap { $0.isEmpty ? nil : $0 }
        }
        guard let teamId = value("teamId"), teamId.hasPrefix(ProjectService.teamPrefix),
              teamId.count > ProjectService.teamPrefix.count,
              let membershipId = value("membershipId"), let userId = value("userId"), let secret = value("secret")
        else { return nil }
        return Invitation(teamId: teamId, membershipId: membershipId, userId: userId, secret: secret)
    }
}

/// M10 S1: what the project screens need from the backend beyond the sync. Every call throws a `RemoteError`.
protocol ProjectServicing: Sendable {
    /// Creates the team and the project row on the server (Function `projects`, only bauherr).
    func create(projectId: String, name: String) async throws
    /// Appwrite mails the invitation; the link opens `url` (the invitation page). Only the team owner may invite.
    func invite(projectId: String, email: String, role: ProjectRole, url: String) async throws
    /// Withdraws an open invitation (deletes the membership; its link no longer works). Only the team owner may.
    func cancelInvitation(projectId: String, membershipId: String) async throws
    /// Accepts the invitation (this also signs in as the invited user) and joins the role team of the project role.
    func accept(_ invitation: Invitation) async throws
    func members(projectId: String) async throws -> [ProjectMember]
    /// M10 „Konto löschen“ (Function `account`, S1-D11): deletes the caller's account on the server.
    func deleteAccount() async throws
    /// M10 „Foto ändern“ (S1-D10): replaces the caller's file in the bucket `avatars` (id = user id).
    func uploadAvatar(_ bytes: Data, mime: String) async throws
}

/// Without a backend every call is refused.
struct NoProjectService: ProjectServicing {
    func create(projectId: String, name: String) async throws { throw RemoteError.permanent("no backend") }
    func invite(projectId: String, email: String, role: ProjectRole, url: String) async throws { throw RemoteError.permanent("no backend") }
    func cancelInvitation(projectId: String, membershipId: String) async throws { throw RemoteError.permanent("no backend") }
    func accept(_ invitation: Invitation) async throws { throw RemoteError.permanent("no backend") }
    func members(projectId: String) async throws -> [ProjectMember] { throw RemoteError.permanent("no backend") }
    func deleteAccount() async throws { throw RemoteError.permanent("no backend") }
    func uploadAvatar(_ bytes: Data, mime: String) async throws { throw RemoteError.permanent("no backend") }
}

final class ProjectService: ProjectServicing {
    static let teamPrefix = "p-"
    static let function = "projects"

    /// The team of a project, the backend's `teamOf` (functions/projects).
    static func teamId(_ projectId: String) -> String { teamPrefix + projectId }

    private let http: AppwriteHTTP

    init(http: AppwriteHTTP) {
        self.http = http
    }

    func create(projectId: String, name: String) async throws {
        try await execute(["action": .string("create"), "projectId": .string(projectId), "name": .string(name)])
    }

    func invite(projectId: String, email: String, role: ProjectRole, url: String) async throws {
        _ = try await http.send(
            "POST", "/teams/\(AppwriteHTTP.segment(Self.teamId(projectId)))/memberships",
            json: .object(["roles": .array([.string(role.rawValue)]), "email": .string(email), "url": .string(url)]))
    }

    func cancelInvitation(projectId: String, membershipId: String) async throws {
        _ = try await http.send(
            "DELETE", "/teams/\(AppwriteHTTP.segment(Self.teamId(projectId)))/memberships/\(AppwriteHTTP.segment(membershipId))")
    }

    func accept(_ invitation: Invitation) async throws {
        do {
            _ = try await http.send(
                "PATCH",
                "/teams/\(AppwriteHTTP.segment(invitation.teamId))/memberships/\(AppwriteHTTP.segment(invitation.membershipId))/status",
                json: .object(["userId": .string(invitation.userId), "secret": .string(invitation.secret)]))
        } catch RemoteError.conflict {
            // A second tap on the same link: the membership is already confirmed, joining is still due.
        }
        try await execute(["action": .string("joined"), "projectId": .string(invitation.projectId)])
    }

    func members(projectId: String) async throws -> [ProjectMember] {
        let body = try await http.sendObject("GET", "/teams/\(AppwriteHTTP.segment(Self.teamId(projectId)))/memberships")
        guard case let .array(items)? = body["memberships"] else { return [] }
        return items.compactMap { item in
            guard case let .object(m) = item else { return nil }
            func text(_ key: String) -> String { if case let .string(v)? = m[key] { v } else { "" } }
            var roles: [String] = []
            if case let .array(values)? = m["roles"] { roles = values.compactMap { if case let .string(r) = $0 { r } else { nil } } }
            let confirmed: Bool = if case .bool(true)? = m["confirm"] { true } else { false }
            return ProjectMember(
                name: text("userName").isEmpty ? text("userEmail") : text("userName"), email: text("userEmail"),
                role: roles.lazy.compactMap(ProjectRole.init(rawValue:)).first, pending: !confirmed,
                owner: roles.contains("owner"), userId: text("userId"), membershipId: text("$id"))
        }
    }

    func deleteAccount() async throws {
        try await execute(["action": .string("delete")], function: "account")
    }

    func uploadAvatar(_ bytes: Data, mime: String) async throws {
        guard case let .string(userId)? = try await http.currentUser()["$id"] else { throw RemoteError.permanent("Account has no id") }
        let path = "/storage/buckets/avatars/files"
        do {
            _ = try await http.send("DELETE", "\(path)/\(AppwriteHTTP.segment(userId))")
        } catch RemoteError.notFound {
            // No earlier photo.
        }
        let boundary = "baupilot-\(UUID().uuidString)"
        var body = Data()
        func field(_ name: String, _ value: String) {
            body.append(Data("--\(boundary)\r\nContent-Disposition: form-data; name=\"\(name)\"\r\n\r\n\(value)\r\n".utf8))
        }
        field("fileId", userId)
        for permission in ["read(\"users\")", "update(\"user:\(userId)\")", "delete(\"user:\(userId)\")"] {
            field("permissions[]", permission)
        }
        let name = mime == "image/png" ? "avatar.png" : "avatar.jpg"
        body.append(Data("--\(boundary)\r\nContent-Disposition: form-data; name=\"file\"; filename=\"\(name)\"\r\nContent-Type: \(mime)\r\n\r\n".utf8))
        body.append(bytes)
        body.append(Data("\r\n--\(boundary)--\r\n".utf8))
        _ = try await http.send("POST", path, rawBody: body, headers: ["Content-Type": "multipart/form-data; boundary=\(boundary)"])
    }

    private func execute(_ body: [String: WireJSON], function: String = ProjectService.function) async throws {
        guard let text = String(data: WireJSON.object(body).data(), encoding: .utf8) else { throw RemoteError.permanent("body") }
        let execution = try await http.sendObject(
            "POST", "/functions/\(AppwriteHTTP.segment(function))/executions",
            json: .object(["body": .string(text), "async": .bool(false), "path": .string("/"), "method": .string("POST")]))
        guard case let .int(status)? = execution["responseStatusCode"] else { throw RemoteError.permanent("no status") }
        if status != 200 { throw RemoteError.classify(status: Int(status), type: nil, message: "projects: \(status)") }
    }
}
