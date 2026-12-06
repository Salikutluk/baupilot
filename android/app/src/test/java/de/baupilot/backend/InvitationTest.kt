package de.baupilot.backend

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner

/** M10 S1: the invitation link from `backend/appwrite/sites/invite` (`appLink`). */
@RunWith(RobolectricTestRunner::class)
class InvitationTest {
    @Test
    fun aCompleteLinkParses() {
        val invitation = Invitation.parse("baupilot://invite?teamId=p-musterweg-12&membershipId=m1&userId=u1&secret=s%2B3")
        assertEquals(Invitation("p-musterweg-12", "m1", "u1", "s+3"), invitation)
        assertEquals("musterweg-12", invitation?.projectId)
        assertEquals("p-musterweg-12", teamOf("musterweg-12"))
    }

    @Test
    fun anythingElseIsIgnored() {
        assertNull(Invitation.parse(null))
        assertNull(Invitation.parse("baupilot://invite?teamId=p-x&membershipId=m1&userId=u1"))
        assertNull(Invitation.parse("baupilot://invite?teamId=bauherr&membershipId=m1&userId=u1&secret=s"))
        assertNull(Invitation.parse("baupilot://invite?teamId=p-&membershipId=m1&userId=u1&secret=s"))
        assertNull(Invitation.parse("https://invite?teamId=p-x&membershipId=m1&userId=u1&secret=s"))
        assertNull(Invitation.parse("baupilot://other?teamId=p-x&membershipId=m1&userId=u1&secret=s"))
    }

    @Test
    fun rolesMapToTheChips() {
        assertEquals(listOf("Bauherr", "Bauleitung", "Handwerker"), ProjectRole.entries.map { it.label })
        assertEquals(ProjectRole.Architekt, ProjectRole.of("architekt"))
        assertNull(ProjectRole.of("owner"))
    }
}
