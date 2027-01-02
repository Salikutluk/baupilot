#if DEBUG
import Foundation

/// DEBUG probe (`-BaupilotMembers owner|member`, docs/ux-review-rollen.md RO-24d): the team of the active project as
/// the server would list it, with the probe user (`-BaupilotRole`) as its creator or as an invited member. Every
/// other call is refused like `NoProjectService`.
struct ProbeMembers: ProjectServicing {
    static let userId = "probe-user"
    let ownsProject: Bool

    static func fromDefaults(_ defaults: UserDefaults = .standard) -> ProbeMembers? {
        switch defaults.string(forKey: "BaupilotMembers") {
        case "owner": ProbeMembers(ownsProject: true)
        case "member": ProbeMembers(ownsProject: false)
        default: nil
        }
    }

    func members(projectId: String) async throws -> [ProjectMember] {
        [
            ProjectMember(name: "Max Mustermann", email: "max@example.com", role: .bauherr, pending: false,
                          owner: !ownsProject, userId: "creator"),
            ProjectMember(name: "Sie", email: "probe@example.com", role: .handwerker, pending: false,
                          owner: ownsProject, userId: Self.userId),
        ]
    }

    func create(projectId: String, name: String) async throws { throw RemoteError.permanent("probe") }
    func invite(projectId: String, email: String, role: ProjectRole, url: String) async throws { throw RemoteError.permanent("probe") }
    func cancelInvitation(projectId: String, membershipId: String) async throws { throw RemoteError.permanent("probe") }
    func accept(_ invitation: Invitation) async throws { throw RemoteError.permanent("probe") }
    func deleteAccount() async throws { throw RemoteError.permanent("probe") }
    func uploadAvatar(_ bytes: Data, mime: String) async throws { throw RemoteError.permanent("probe") }
}
#endif
