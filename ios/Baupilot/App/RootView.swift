import PhotosUI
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
    /// docs/ux-review-2-erster-start.md ES-6: the example mode's data (bundled fixture) and navigation; not stored, so a
    /// restart starts at the login again.
    @State private var exampleData: AppData?
    @State private var exampleNavigation = AppNavigation()
    /// docs/ux-review-3.md UX3-12: the example was opened from the empty state, signed in (its exits differ).
    @State private var exampleWithAccount = false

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

    /// Errors and must-read messages: an alert with „OK“.
    private var alertShown: Binding<Bool> {
        Binding(
            get: { services?.rootActions?.alert.map { !$0.isToast } ?? false },
            set: { if !$0 { services?.rootActions?.alert = nil } })
    }

    /// UX-4: success messages; the toast clears them after about 3 s.
    private var toastText: Binding<String?> {
        Binding(
            get: {
                guard let alert = services?.rootActions?.alert, alert.isToast else { return nil }
                return alert.text
            },
            set: { text in
                if text == nil, services?.rootActions?.alert?.isToast == true { services?.rootActions?.alert = nil }
            })
    }

    var body: some View {
        ZStack {
            Tokens.bg.color.ignoresSafeArea()
            if let exampleData {
                // ES-6: the demo composition (no account, no backend, no writes) with the example's strip and actions.
                AppContent(navigation: $exampleNavigation, data: exampleData)
                    .environment(\.appActions, NoAppActions())
                    .environment(\.exampleMode, ExampleMode(onCreate: endExample(register: true), onEnd: endExample(register: false)))
            } else if let data {
                AppContent(navigation: $navigation, data: data)
                    .environment(\.openExample, openExample)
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
        // docs/eigene-pruefpunkte.md screen 60: the photo source over every screen.
        .overlay {
            if let camera = services?.cameraPresenter { PhotoSourceLayer(presenter: camera) }
            if let documents = services?.documentPresenter { DocumentSourceLayer(presenter: documents) }
        }
        .alert(
            services?.rootActions?.alert?.text ?? "",
            isPresented: alertShown
        ) {
            Button("OK") {}
        }
        // UX-4: success messages as a toast.
        .toast(toastText)
        #if DEBUG
        .overlay(alignment: .topLeading) {
            // `-BaupilotProbeQuiet`: manual checks and screenshots without the log (docs/rechnungen.md RE-I6).
            if let probe = services?.probeActions, !ProcessInfo.processInfo.arguments.contains("-BaupilotProbeQuiet") {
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

    /// ES-5: „Beispiel ansehen“ opens the overview of the bundled demo project while signed out; UX3-12 also from the
    /// empty state, signed in without a project.
    private func openExample() {
        let withAccount = navigation.isLoggedIn
        guard !withAccount || data?.noProject == true else { return }
        Task {
            guard let repository = try? MockRepository.bundled(), let loaded = try? await AppData.load(from: repository) else { return }
            var start = AppNavigation()
            start.logIn()
            exampleNavigation = start
            exampleWithAccount = withAccount
            exampleData = loaded
        }
    }

    /// ES-6: ends the example mode; „Eigenes Bauvorhaben anlegen“ continues with „Konto erstellen“, which then opens
    /// „Bauvorhaben anlegen“ (`createsProject`); „Abmelden“ shows the login.
    /// UX3-12 with an account: „Eigenes Bauvorhaben anlegen“ opens „Bauvorhaben anlegen“ over the empty state, „Abmelden“
    /// signs out (login).
    private func endExample(register: Bool) -> () -> Void {
        {
            if exampleWithAccount {
                exampleData = nil
                exampleNavigation = AppNavigation()
                exampleWithAccount = false
                if register {
                    navigation.createsProject = true
                } else {
                    let actions = services?.actions ?? NoAppActions()
                    let navigation = $navigation
                    Task { await AppShellRouting.signOut(actions: actions, navigation: navigation) }
                }
                return
            }
            exampleData = nil
            exampleNavigation = AppNavigation()
            navigation = AppNavigation()
            navigation.registering = register
            navigation.createsProject = register
        }
    }

    /// A tapped reminder opens the open defects when logged in; logged out it waits for the next login.
    private func openReminder() {
        services?.pendingReminder.open(in: &navigation)
    }
}

/// docs/eigene-pruefpunkte.md screen 60: the source dialog, the camera as a full-screen cover, the photo library
/// (`PhotosPicker`, no library permission needed) and the hint when the camera access is refused.
private struct CameraCover: View {
    @ObservedObject var presenter: CameraPresenter
    @State private var picked: PhotosPickerItem?
    @State private var loading = false

    var body: some View {
        Color.clear
            .fullScreenCover(isPresented: $presenter.isCameraPresented) {
                CameraPicker(presenter: presenter).ignoresSafeArea()
            }
            .photosPicker(
                isPresented: Binding(
                    get: { presenter.step == .library },
                    set: { if !$0 { presenter.libraryDismissed { loading || picked != nil } } }),
                selection: $picked, matching: .images, preferredItemEncoding: .compatible)
            .onChange(of: picked) { _, item in
                guard let item else { return }
                loading = true
                Task {
                    let data = try? await item.loadTransferable(type: Data.self)
                    // Re-encoded as JPEG: no EXIF or GPS metadata (D19).
                    let jpeg = data.flatMap(UIImage.init(data:)).flatMap { try? ImageSanitizer.jpeg(from: $0) }
                    picked = nil
                    loading = false
                    presenter.finish(jpeg)
                }
            }
            .alert(PhotoSourceCopy.denied, isPresented: $presenter.cameraDenied) {
                Button(PhotoSourceCopy.settings) {
                    if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                }
                Button(PhotoSourceCopy.cancel, role: .cancel) {}
            }
    }
}

private struct PhotoSourceLayer: View {
    @ObservedObject var presenter: CameraPresenter

    var body: some View {
        ZStack {
            if presenter.step == .choose {
                PhotoSourceSheet(
                    onCamera: { Task { await presenter.chooseCamera() } },
                    onLibrary: { presenter.chooseLibrary() },
                    onCancel: { presenter.finish(nil) })
                .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.2), value: presenter.step == .choose)
    }
}

/// Screen 60 „Foto hinzufügen“ (IosFotoQuelle.dc.html) for `CameraPresenter.step == .choose`.
struct PhotoSourceSheet: View {
    let onCamera: () -> Void
    let onLibrary: () -> Void
    let onCancel: () -> Void

    var body: some View {
        ActionSheet(
            title: PhotoSourceCopy.title,
            items: [
                .init(PhotoSourceCopy.camera, identifier: "photoSource.camera", action: onCamera),
                .init(PhotoSourceCopy.library, identifier: "photoSource.library", action: onLibrary),
            ],
            cancel: PhotoSourceCopy.cancel, onCancel: onCancel)
    }
}

/// docs/ux-review-2-scannen.md: the PDF picker as a sheet (dismissing it without a pick ends the pending pick), the
/// VisionKit scanner as a full-screen cover, the photo library, and the hints of SC-6.
private struct DocumentSheet: View {
    @ObservedObject var presenter: DocumentPresenter
    @State private var picked: PhotosPickerItem?
    @State private var loading = false

    var body: some View {
        Color.clear
            .sheet(isPresented: $presenter.isPresented, onDismiss: { presenter.sheetDismissed() }) {
                DocumentPicker(presenter: presenter)
            }
            .fullScreenCover(isPresented: Binding(
                get: { presenter.step == .scan },
                set: { if !$0, presenter.step == .scan { presenter.finish(nil) } })) {
                DocumentScanner(presenter: presenter).ignoresSafeArea()
            }
            .photosPicker(
                isPresented: Binding(
                    get: { presenter.step == .library },
                    set: { if !$0 { presenter.libraryDismissed { loading || picked != nil } } }),
                selection: $picked, matching: .images, preferredItemEncoding: .compatible)
            .onChange(of: picked) { _, item in
                guard let item else { return }
                loading = true
                Task {
                    let data = try? await item.loadTransferable(type: Data.self)
                    picked = nil
                    loading = false
                    presenter.finishPhoto(data)
                }
            }
            .alert(PhotoSourceCopy.denied, isPresented: $presenter.cameraDenied) {
                Button(PhotoSourceCopy.settings) {
                    if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                }
                Button(PhotoSourceCopy.cancel, role: .cancel) {}
            }
            .alert(presenter.notice ?? "", isPresented: Binding(
                get: { presenter.notice != nil }, set: { if !$0 { presenter.notice = nil } })) {
                Button("OK") {}
            }
    }
}

private struct DocumentSourceLayer: View {
    @ObservedObject var presenter: DocumentPresenter

    var body: some View {
        ZStack {
            if presenter.step == .choose {
                DocumentSourceSheet(
                    title: presenter.title, canScan: presenter.canScan(),
                    onScan: { Task { await presenter.chooseScan() } },
                    onLibrary: { presenter.chooseLibrary() }, onFile: { presenter.chooseFile() },
                    onCancel: { presenter.finish(nil) })
                .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.2), value: presenter.step == .choose)
    }
}

/// Screen 74 „Dokument hinzufügen“ (IosDokQuelle.dc.html), titled „Beleg hinzufügen“ over „Ausgabe“.
struct DocumentSourceSheet: View {
    var title = DocumentSourceCopy.title
    var canScan = true
    let onScan: () -> Void
    let onLibrary: () -> Void
    let onFile: () -> Void
    let onCancel: () -> Void

    var body: some View {
        ActionSheet(
            title: title,
            items: (canScan ? [ActionSheet.Item(DocumentSourceCopy.scan, identifier: "documentSource.scan", action: onScan)] : []) + [
                .init(DocumentSourceCopy.library, identifier: "documentSource.photo", action: onLibrary),
                .init(DocumentSourceCopy.file, identifier: "documentSource.file", action: onFile),
            ],
            cancel: DocumentSourceCopy.cancel, onCancel: onCancel, identifier: "documentSource",
            cancelIdentifier: "documentSource.cancel")
    }
}
