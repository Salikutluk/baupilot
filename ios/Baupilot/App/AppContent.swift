import SwiftUI

/// The app's own content view and the snapshot entry point: Login when logged out, else the tab shell.
struct AppContent: View {
    @Binding var navigation: AppNavigation
    let data: AppData
    @Environment(\.appActions) private var actions

    var body: some View {
        if navigation.isLoggedIn && data.noProject && actions.live {
            NoProjectView(navigation: $navigation)
        } else if navigation.isLoggedIn {
            AppShell(navigation: $navigation, data: data)
        } else if navigation.registering {
            M10ScreenView(screen: .registrieren, live: actions.live ? M10ProjectsLive() : nil) { action in
                switch action {
                case let .register(first, last, email, password):
                    let actions = actions
                    let navigation = $navigation
                    Task {
                        if await actions.register(firstName: first, lastName: last, email: email, password: password) {
                            navigation.wrappedValue.logIn()
                        }
                    }
                default:
                    navigation.registering = false
                }
            }
        } else {
            LoginScreen(model: data.login, onAction: login)
        }
    }

    private func login(_ action: LoginAction) {
        let actions = actions
        let navigation = $navigation
        Task { await AppShellRouting.logIn(action, actions: actions, navigation: navigation) }
    }
}

/// M10 A-P10: „Noch kein Bauvorhaben“ with „Bauvorhaben anlegen“ (the form) and „Abmelden“. A created project becomes
/// the active one; the reload then replaces this view with the tabs.
private struct NoProjectView: View {
    @Binding var navigation: AppNavigation
    @Environment(\.appActions) private var actions
    @State private var creating = false

    var body: some View {
        content.onAppear {
            // ES-6: registered from the example mode, the form opens over the empty state.
            if navigation.createsProject {
                navigation.createsProject = false
                creating = true
            }
        }
    }

    @ViewBuilder private var content: some View {
        if creating {
            M10ScreenView(screen: .projektAnlegen, live: M10ProjectsLive()) { action in
                switch action {
                case let .createProject(project):
                    // docs/haus-fragen.md: the questions (screen 65) show once the reload brings the tabs.
                    Task {
                        if await actions.createProject(project) {
                            creating = false
                            navigation.open(.m10(.hausFragen))
                        }
                    }
                default:
                    creating = false
                }
            }
        } else {
            M10ScreenView(screen: .leerzustand) { action in
                switch action {
                case .open(.projektAnlegen):
                    creating = true
                case .signOut:
                    let actions = actions
                    let navigation = $navigation
                    Task { await AppShellRouting.signOut(actions: actions, navigation: navigation) }
                default:
                    break
                }
            }
        }
    }
}
