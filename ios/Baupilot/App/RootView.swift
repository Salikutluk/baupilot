import SwiftUI

struct RootView: View {
    @Environment(\.scenePhase) private var scenePhase
    @State private var navigation: AppNavigation
    @State private var data: AppData?
    @State private var services: AppServices?
    /// M10 S1: an opened invitation link, accepted once the services are built.
    @State private var pendingInvitation: Invitation?
    /// A debug launch straight into a screen keeps its navigation; no cached session replaces it.
    private let launchedIntoScreen: Bool

    init() {
        #if DEBUG
        let screen = DebugScreens.launchNavigation()
        launchedIntoScreen = screen != nil
        _navigation = State(initialValue: screen ?? AppNavigation())
        #else
        launchedIntoScreen = false
        _navigation = State(initialValue: AppNavigation())
        #endif
    }

    var body: some View {
        ZStack {
            Tokens.bg.color.ignoresSafeArea()
            if let data {
                AppContent(navigation: $navigation, data: data)
            }
        }
        // M10 A-P3: Profil → Darstellung overrides the system appearance.
        .preferredColorScheme(data.flatMap { $0.appearance == "light" ? .light : $0.appearance == "dark" ? .dark : nil })
        // Demo mode carries `NoAppActions`, the environment default; live and probe mode carry the real actions.
        .environment(\.appActions, services?.actions ?? NoAppActions())
        .background {
            if let camera = services?.cameraPresenter { CameraCover(presenter: camera) }
            if let documents = services?.documentPresenter { DocumentSheet(presenter: documents) }
        }
        .alert(
            services?.rootActions?.alert?.text ?? "",
            isPresented: Binding(
                get: { services?.rootActions?.alert != nil },
                set: { if !$0 { services?.rootActions?.alert = nil } })
        ) {
            Button("OK") {}
        }
        #if DEBUG
        .overlay(alignment: .topLeading) {
            if let probe = services?.probeActions {
                Text(probe.probeLog)
                    .font(.system(size: 8))
                    .allowsHitTesting(false)
                    .accessibilityIdentifier("probe.log")
            }
        }
        #endif
        .task {
            guard services == nil else { return }
            let built = await AppServices.make(AppEnvironment.resolve(
                arguments: ProcessInfo.processInfo.arguments, environment: ProcessInfo.processInfo.environment,
                isDebug: AppServices.isDebugBuild))
            services = built
            if let loaded = await built.loadAppData() { data = loaded }
            if !launchedIntoScreen, await built.resumeSession() { navigation.logIn() }
            openReminder()
        }
        .onChange(of: scenePhase) { _, phase in
            guard let services else { return }
            if phase == .background { Task { await services.scheduler?.scheduleBackgroundRefresh() } }
            guard phase == .active else {
                Task { await services.scheduler?.background() }
                return
            }
            Task {
                await services.scheduler?.foreground()
                if let reloaded = await services.reloadIfChanged() { data = reloaded }
            }
        }
        // M9 F3: while active, a new data version (an own capture, a pull) reloads within the session. The check is one
        // state read per second; the shown data stays until the new load is there.
        .task(id: scenePhase) {
            guard scenePhase == .active else { return }
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                if let services, let reloaded = await services.reloadIfChanged() { data = reloaded }
            }
        }
        .onChange(of: services?.pendingReminder.payload) { _, _ in openReminder() }
        .onChange(of: navigation.isLoggedIn) { _, _ in openReminder() }
        // M10 S1: `baupilot://invite?…` from the invitation page; accepting signs in as the invited user, then Home.
        .onOpenURL { url in if let invitation = Invitation.parse(url) { pendingInvitation = invitation } }
        .task(id: "\(pendingInvitation?.membershipId ?? "")|\(services != nil)") {
            guard let invitation = pendingInvitation, let actions = services?.actions else { return }
            pendingInvitation = nil
            if await actions.acceptInvitation(invitation) { navigation.logIn() }
        }
    }

    /// A tapped reminder opens the open defects when logged in; logged out it waits for the next login.
    private func openReminder() {
        services?.pendingReminder.open(in: &navigation)
    }
}

/// The camera as a full-screen cover, shown while `CameraPresenter.isPresented` is true.
private struct CameraCover: View {
    @ObservedObject var presenter: CameraPresenter

    var body: some View {
        Color.clear
            .fullScreenCover(isPresented: $presenter.isPresented) {
                CameraPicker(presenter: presenter).ignoresSafeArea()
            }
    }
}

/// The PDF picker as a sheet; dismissing it without a pick ends the pending pick.
private struct DocumentSheet: View {
    @ObservedObject var presenter: DocumentPresenter

    var body: some View {
        Color.clear
            .sheet(isPresented: $presenter.isPresented, onDismiss: { presenter.sheetDismissed() }) {
                DocumentPicker(presenter: presenter)
            }
    }
}
