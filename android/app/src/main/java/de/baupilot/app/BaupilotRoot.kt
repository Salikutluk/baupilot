package de.baupilot.app

import de.baupilot.R
import de.baupilot.sync.SyncEngine
import de.baupilot.data.local.NewProject
import de.baupilot.screens.projects.ProjectCreateScreen
import de.baupilot.screens.projects.EmptyStateScreen
import de.baupilot.screens.projects.RegisterScreen
import androidx.compose.ui.platform.LocalConfiguration
import androidx.compose.runtime.CompositionLocalProvider
import android.content.res.Configuration
import android.app.AlarmManager
import android.app.AlertDialog
import android.app.PendingIntent
import android.text.InputType
import android.widget.EditText
import androidx.activity.ComponentActivity
import de.baupilot.push.SmokeReminderReceiver
import android.content.ActivityNotFoundException
import android.content.Intent
import android.content.Context
import android.net.Uri
import android.Manifest
import android.content.pm.PackageManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.OpenableColumns
import android.util.Log
import android.view.HapticFeedbackConstants
import android.view.View
import android.widget.Toast
import androidx.activity.compose.BackHandler
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.ActivityResultLauncher
import androidx.activity.result.contract.ActivityResultContracts
import androidx.core.content.ContextCompat
import androidx.core.content.FileProvider
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalView
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.compose.LocalLifecycleOwner
import androidx.lifecycle.repeatOnLifecycle
import de.baupilot.sync.ForegroundPoll
import de.baupilot.AppServices
import de.baupilot.backend.Invitation
import de.baupilot.BaupilotApplication
import de.baupilot.capture.DocumentTextExtractor
import de.baupilot.capture.ImportSource
import de.baupilot.data.BackendRepository
import de.baupilot.data.RepositoryException
import de.baupilot.data.local.LocalRepository
import de.baupilot.designsystem.Tokens
import de.baupilot.screens.login.LoginScreen
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.collectLatest
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.io.File
import java.io.FileNotFoundException
import java.io.InputStream

private const val TAG = "BaupilotRoot"

/**
 * App root (D5, D11, D17, F3): seeds and loads [AppData] from the local repository, and reloads it whenever the
 * stored data version changes while the activity is started (and on `ON_START` when it changed meanwhile). The previous data stays on screen during a
 * reload and after a failed one. Navigation state survives configuration changes; a cached session starts logged
 * in (I14). Back is consumed only while a pushed route is open (R14). A [pendingTarget] (deep link) is applied once
 * logged in and then cleared. After the first successful login the notification permission is requested, when
 * push is configured and the platform asks for it.
 */
@Composable
fun BaupilotRoot(
    services: AppServices = (LocalContext.current.applicationContext as BaupilotApplication).services,
    pendingTarget: MutableStateFlow<NavigationTarget?> = remember { MutableStateFlow(null) },
    pendingInvitation: MutableStateFlow<Invitation?> = remember { MutableStateFlow(null) },
) {
    var data by remember(services) { mutableStateOf<AppData?>(null) }
    var loadedVersion by remember(services) { mutableStateOf<Long?>(null) }
    /** M10 A-P10: no project on the device; the logged-in shell is replaced by the empty state. */
    var noProject by remember(services) { mutableStateOf(false) }
    var state by rememberSaveable(stateSaver = AppNavigationState.Saver) {
        mutableStateOf(AppNavigationState(isLoggedIn = services.auth.cachedUserId != null))
    }
    val session = rememberSaveable(saver = CaptureSession.Saver) { CaptureSession() }
    val context = LocalContext.current
    val view = LocalView.current
    val environment = remember(context, view) { AndroidRootEnvironment(context, view) }
    val uiScope = rememberCoroutineScope()
    val actions = remember(services, session, environment, uiScope) {
        RootActions(services, { data }, session, uiScope, environment)
    }
    val camera = rememberLauncherForActivityResult(ActivityResultContracts.TakePicture()) { actions.onPhotoResult(it) }
    val picker = rememberLauncherForActivityResult(ActivityResultContracts.OpenDocument()) { actions.onDocumentResult(it) }
    val gallery = rememberLauncherForActivityResult(ActivityResultContracts.PickVisualMedia()) { actions.onGalleryResult(it) }
    // docs/ux-review-2-scannen.md SC-2: the ML Kit scanner's PDF; a cancelled scan gives null.
    val scanner = rememberLauncherForActivityResult(ActivityResultContracts.StartIntentSenderForResult()) { result ->
        val pdf = if (result.resultCode == android.app.Activity.RESULT_OK) {
            com.google.mlkit.vision.documentscanner.GmsDocumentScanningResult.fromActivityResultIntent(result.data)?.pdf?.uri
        } else {
            null
        }
        actions.onScanResult(pdf)
    }
    environment.camera = camera
    environment.picker = picker
    environment.gallery = gallery
    environment.scanner = scanner
    val notificationPermission =
        rememberLauncherForActivityResult(ActivityResultContracts.RequestPermission()) { }
    val change: (AppNavigationState) -> Unit = { next ->
        actions.onNavigation(state, next)
        if (shouldRequestNotifications(services.config.fcm != null, Build.VERSION.SDK_INT, state.isLoggedIn, next.isLoggedIn) &&
            ContextCompat.checkSelfPermission(context, Manifest.permission.POST_NOTIFICATIONS) !=
            PackageManager.PERMISSION_GRANTED
        ) {
            notificationPermission.launch(Manifest.permission.POST_NOTIFICATIONS)
        }
        state = next
    }

    val pending by pendingTarget.collectAsState()
    LaunchedEffect(state.isLoggedIn, pending) {
        val target = pending
        if (target != null && state.isLoggedIn) {
            change(state.go(target))
            pendingTarget.value = null
        }
    }

    // M10 S1: an invitation link is accepted logged in or not (accepting signs in as the invited user), then Home opens.
    val invitation by pendingInvitation.collectAsState()
    LaunchedEffect(invitation) {
        val link = invitation ?: return@LaunchedEffect
        pendingInvitation.value = null
        actions.acceptInvitation(link) { change(AppNavigationState(isLoggedIn = true)) }
    }

    val lifecycleOwner = LocalLifecycleOwner.current
    LaunchedEffect(services, lifecycleOwner) {
        var seeded = false
        lifecycleOwner.repeatOnLifecycle(Lifecycle.State.STARTED) {
            // `repeatOnLifecycle` runs this block in the effect's own context, not on Main: under an unconfined
            // dispatcher (the Compose test rule) it would resume after `loadOrNull` on a worker thread and write `data`
            // there, which recomposes off the main thread. The state writes stay on Main.
            withContext(Dispatchers.Main.immediate) {
                val repository = services.repository
                if (!seeded) seeded = seedOrFalse(repository)
                if (!seeded) return@withContext
                // F3: every new version while started (an own capture, a pull) reloads, not only the next foreground.
                repository.dataVersion.collectLatest { version ->
                    if (data == null || version != loadedVersion) {
                        val empty = !hasProjectOrTrue(repository)
                        val fresh = if (empty) loadOrNull { repository.fixtureRepository() } else loadOrNull { repository }
                        if (fresh != null) {
                            data = fresh
                            noProject = empty
                            loadedVersion = version
                        }
                    }
                }
            }
        }
    }

    // Sync: a pull now and every minute while started, signed in and backed by a server (not demo, not tests).
    LaunchedEffect(services, lifecycleOwner, state.isLoggedIn) {
        if (!services.config.isConfigured || !state.isLoggedIn) return@LaunchedEffect
        lifecycleOwner.repeatOnLifecycle(Lifecycle.State.STARTED) { ForegroundPoll.run(services.sync) }
    }

    // docs/willkommen-und-bestaetigung.md WB-3: whether the address is confirmed, read at the start, after a login and
    // on every return to the app; unknown (null) offline, on an error and without a backend.
    var emailVerified by remember(services) { mutableStateOf<Boolean?>(null) }
    LaunchedEffect(services, lifecycleOwner, state.isLoggedIn) {
        emailVerified = null
        if (!services.config.isConfigured || !state.isLoggedIn) return@LaunchedEffect
        lifecycleOwner.repeatOnLifecycle(Lifecycle.State.STARTED) {
            val verified = services.auth.emailVerified()
            withContext(Dispatchers.Main.immediate) { emailVerified = verified }
        }
    }

    // docs/ux-review-2-erster-start.md ES-6: the bundled demo project without account, backend or local writes.
    var example by services.example
    var exampleData by remember(services) { mutableStateOf<AppData?>(null) }
    var exampleState by remember(services) { mutableStateOf(AppNavigationState(isLoggedIn = true)) }
    // docs/ux-review-3.md UX3-12: also from the empty state while signed in (no project yet).
    val exampleOn = example && (!state.isLoggedIn || noProject)
    // UX3-12: „Eigenes Bauvorhaben anlegen“ in the example mode with an account opens „Bauvorhaben anlegen“ over the empty state.
    var createAfterExample by remember(services) { mutableStateOf(false) }
    // Read once by the empty state's fresh composition, then cleared.
    LaunchedEffect(createAfterExample, exampleOn) { if (createAfterExample && !exampleOn) createAfterExample = false }
    LaunchedEffect(exampleOn) {
        if (exampleOn && exampleData == null) exampleData = loadOrNull { services.repository.fixtureRepository() }
    }

    BackHandler(enabled = !exampleOn && state.canPop) { change(state.pop()) }
    BackHandler(enabled = exampleOn && exampleState.canPop) { exampleState = exampleState.pop() }

    val loaded = data
    val shown = exampleData
    if (exampleOn && shown != null) {
        val mode = remember(services) {
            ExampleMode(
                onCreate = {
                    example = false
                    exampleState = AppNavigationState(isLoggedIn = true)
                    // UX3-12: with an account there is no „Konto erstellen“; the project form opens at once.
                    if (state.isLoggedIn) createAfterExample = true else change(state.register())
                },
                onExit = {
                    example = false
                    exampleState = AppNavigationState(isLoggedIn = true)
                },
            )
        }
        // ES-6: writes stay silent (AppActions.None); „Abmelden“ in Profil ends the mode. UX3-12: with an account it
        // also signs out, as its text says (back to Login).
        val signedIn = state.isLoggedIn
        val exampleActions = remember(mode, signedIn) {
            ExampleActions(mode, if (signedIn) ({ actions.signOut { change(state.logOut()) } }) else null)
        }
        CompositionLocalProvider(LocalExampleMode provides mode) {
            BaupilotAppContent(state = exampleState, onStateChange = { exampleState = it }, data = shown, actions = exampleActions)
        }
    } else if (loaded == null) {
        Box(Modifier.fillMaxSize().background(Tokens.bg.color()))
    } else {
        // M10 A-P3: Profil → Design overrides the system's light/dark setting (the tokens read the configuration).
        val configuration = LocalConfiguration.current
        val night = when (loaded.appearance) {
            de.baupilot.data.APPEARANCE_LIGHT -> Configuration.UI_MODE_NIGHT_NO
            de.baupilot.data.APPEARANCE_DARK -> Configuration.UI_MODE_NIGHT_YES
            else -> null
        }
        val themed = if (night == null) {
            configuration
        } else {
            Configuration(configuration).apply { uiMode = (uiMode and Configuration.UI_MODE_NIGHT_MASK.inv()) or night }
        }
        // docs/ux-review-feedback.md FB-17: the sync state only in a real project with a backend (never the demo).
        val sync = rememberSyncStatus(services, state.isLoggedIn && !noProject && loaded.realProject)
        val reminder = remember(actions) { EmailReminder(onResend = actions::resendVerification) }
            .takeIf { services.remote != null && state.isLoggedIn && !noProject && EmailReminder.shown(loaded.realProject, emailVerified) }
        CompositionLocalProvider(LocalConfiguration provides themed, LocalSyncStatus provides sync, LocalEmailReminder provides reminder) {
            BaupilotAppContent(
                state = state, onStateChange = change, data = loaded, actions = actions, noProject = noProject,
                onExample = {
                    createAfterExample = false
                    example = true
                },
                initialCreating = createAfterExample,
            )
        }
    }
}

@Composable
private fun rememberSyncStatus(services: AppServices, shown: Boolean): SyncStatus? {
    if (!shown || services.remote == null) return null
    val online by services.online.collectAsState(initial = true)
    val pending by remember(services) { services.database.outbox().observePending() }.collectAsState(initial = 0)
    val last by remember(services) { services.database.state().observe(SyncEngine.LAST_SYNC_KEY) }.collectAsState(initial = null)
    val failed by remember(services) { services.database.outbox().observeFailed() }.collectAsState(initial = 0)
    val scope = rememberCoroutineScope()
    return SyncStatus(
        offline = !online, pending = pending, lastSyncAt = last?.toLongOrNull(), clock = services.clock, failed = failed,
        // ES-9: failed entries wait again and the sync starts; the banner turns to „… werden gesendet …“.
        onRetry = { scope.launch { services.database.outbox().requeueFailed(); services.sync.requestSync() } },
    )
}

/** The permission is asked once the user has just logged in, only with push configured and on API 33+. */
internal fun shouldRequestNotifications(pushConfigured: Boolean, sdk: Int, wasLoggedIn: Boolean, isLoggedIn: Boolean): Boolean =
    pushConfigured && sdk >= Build.VERSION_CODES.TIRAMISU && !wasLoggedIn && isLoggedIn

/** A storage failure counts as „has a project“: the normal load then reports it. */
private suspend fun hasProjectOrTrue(repository: LocalRepository): Boolean = try {
    repository.hasProject()
} catch (e: RepositoryException) {
    true
}

/** Seeds the local store from the bundled fixture; a repository failure is logged and retried on the next start. */
private suspend fun seedOrFalse(repository: LocalRepository): Boolean = try {
    repository.ensureSeeded()
    true
} catch (e: RepositoryException) {
    Log.e(TAG, "Fixture could not be seeded", e)
    false
}

/**
 * D11: builds the repository and loads [AppData] off the main thread. A fixture or decoding error is logged and
 * yields null, so the root keeps its plain background instead of crashing.
 */
internal suspend fun loadOrNull(source: () -> BackendRepository): AppData? = withContext(Dispatchers.Default) {
    try {
        AppData.load(source())
    } catch (e: RepositoryException) {
        Log.e(TAG, "Fixture could not be loaded", e)
        null
    }
}

/** ES-6: the example mode acts like the demo (no writes); „Abmelden“ ends it, with an account ([signOut]) it also signs out. */
internal class ExampleActions(private val mode: ExampleMode, private val signOut: (() -> Unit)? = null) : AppActions by AppActions.None {
    override fun signOut(onDone: () -> Unit) {
        mode.onExit()
        signOut?.invoke()
    }
}

/** Snapshot entry point (I10): Login while logged out, else the tab shell. */
@Composable
fun BaupilotAppContent(
    state: AppNavigationState,
    onStateChange: (AppNavigationState) -> Unit,
    data: AppData,
    actions: AppActions = AppActions.None,
    noProject: Boolean = false,
    /** docs/ux-review-2-erster-start.md ES-5: „Beispiel ansehen“ on Login and Konto erstellen (shown always); UX3-12 also on the empty state. */
    onExample: (() -> Unit)? = null,
    /** docs/ux-review-3.md UX3-12: the empty state starts with „Bauvorhaben anlegen“ open (after the example mode). */
    initialCreating: Boolean = false,
) {
    val latestState by rememberUpdatedState(state)
    val latestChange by rememberUpdatedState(onStateChange)
    // ES-6: after „Konto erstellen“ the empty state opens „Bauvorhaben anlegen“ right away.
    var creating by rememberSaveable { mutableStateOf(initialCreating) }
    if (state.isLoggedIn && noProject) {
        // M10 A-P10: no project yet (or none left): create one or sign out; a created or joined project reloads the app.
        if (creating) {
            ProjectCreateScreen(
                onClose = { creating = false },
                onCreate = { name, address, start, construction ->
                    actions.createProject(NewProject(name, address, start, construction)) {
                        latestChange(latestState.logIn().open(AppRoute.HouseQuestions))
                    }
                },
                sample = false,
            )
        } else {
            EmptyStateScreen(
                onCreate = { creating = true },
                onSignOut = { actions.signOut { latestChange(latestState.logOut()) } },
                onExample = onExample,
            )
        }
    } else if (state.isLoggedIn) {
        AppShell(navigation = state, onStateChange = onStateChange, data = data, actions = actions)
    } else if (state.registering) {
        RegisterScreen(
            onClose = { latestChange(latestState.closeRegister()) },
            onRegister = if (actions.live) ({ first, last, email, password ->
                actions.register(first, last, email, password) {
                    creating = true
                    latestChange(latestState.logIn())
                }
            }) else null,
            sample = !actions.live,
            onExample = onExample,
        )
    } else {
        LoginScreen(
            model = data.login,
            onCreate = if (actions.live) ({ latestChange(latestState.register()) }) else null,
            onSubmit = { email, password -> actions.logIn(email, password) { latestChange(latestState.logIn()) } },
            onForgot = if (actions.live) actions::forgotPassword else null,
            onGoogle = if (actions.live) ({ actions.logInWithGoogle { latestChange(latestState.logIn()) } }) else null,
            showGoogle = de.baupilot.BuildConfig.GOOGLE_SIGN_IN,
            onExample = onExample,
        )
    }
}

/** Test tag of the prompt's text field. */
internal const val PROMPT_TAG = "prompt.field"

private const val SMOKE_REQUEST = 3

/** FileProvider authority of the manifest; the camera writes into the app-private photo store through it. */
private const val FILE_AUTHORITY = "de.baupilot.files"

/** docs/eigene-pruefpunkte.md: a picked non-JPEG image is stored with at most this edge (a camera shot is about as large). */
private const val GALLERY_MAX_EDGE = 3000

/** The Android side of [RootActions]; the launchers are set by [BaupilotRoot] on every composition. */
private class AndroidRootEnvironment(private val context: Context, private val view: View) : RootEnvironment {
    var camera: ActivityResultLauncher<Uri>? = null
    var picker: ActivityResultLauncher<Array<String>>? = null
    var gallery: ActivityResultLauncher<androidx.activity.result.PickVisualMediaRequest>? = null
    var scanner: ActivityResultLauncher<androidx.activity.result.IntentSenderRequest>? = null
    private val main = Handler(Looper.getMainLooper())

    override fun toast(text: String) {
        val show = { Toast.makeText(context, text, Toast.LENGTH_SHORT).show() }
        if (Looper.myLooper() == Looper.getMainLooper()) show() else main.post(show)
    }

    override fun uriFor(file: File): Uri = FileProvider.getUriForFile(context, FILE_AUTHORITY, file)

    override fun launchCamera(target: Uri) {
        (camera ?: throw ActivityNotFoundException("No camera launcher")).launch(target)
    }

    override val hasCamera: Boolean
        get() = context.packageManager.hasSystemFeature(PackageManager.FEATURE_CAMERA_ANY)

    override fun launchGallery() {
        (gallery ?: throw ActivityNotFoundException("No gallery launcher")).launch(
            androidx.activity.result.PickVisualMediaRequest(ActivityResultContracts.PickVisualMedia.ImageOnly),
        )
    }

    /** A JPEG is copied as it is (EXIF is scrubbed when it is stored); any other image is re-encoded as JPEG. */
    override fun copyImage(uri: Uri, target: File): Boolean = try {
        target.parentFile?.mkdirs()
        context.contentResolver.openInputStream(uri)?.use { input -> target.outputStream().use { input.copyTo(it) } }
        val jpeg = target.inputStream().use { it.read() == 0xFF && it.read() == 0xD8 }
        jpeg || run {
            val bitmap = de.baupilot.designsystem.components.PhotoDecoder.decode(target, GALLERY_MAX_EDGE) ?: return@run false
            target.outputStream().use { bitmap.compress(android.graphics.Bitmap.CompressFormat.JPEG, 90, it) }
        }
    } catch (e: java.io.IOException) {
        false
    } catch (e: SecurityException) {
        false
    }

    /** SC-1: no row without a camera or without Google Play services (SC-O6). */
    override val canScan: Boolean
        get() = hasCamera && com.google.android.gms.common.GoogleApiAvailability.getInstance()
            .isGooglePlayServicesAvailable(context) == com.google.android.gms.common.ConnectionResult.SUCCESS

    /** SC-2: full mode, PDF only, no gallery import (screen 74 has its own row), the scanner's page limit. */
    override fun launchScanner(onUnavailable: () -> Unit) {
        val launcher = scanner ?: throw ActivityNotFoundException("No scanner launcher")
        val activity = activity() ?: throw ActivityNotFoundException("No activity")
        val options = com.google.mlkit.vision.documentscanner.GmsDocumentScannerOptions.Builder()
            .setScannerMode(com.google.mlkit.vision.documentscanner.GmsDocumentScannerOptions.SCANNER_MODE_FULL)
            .setResultFormats(com.google.mlkit.vision.documentscanner.GmsDocumentScannerOptions.RESULT_FORMAT_PDF)
            .setGalleryImportAllowed(false)
            .build()
        com.google.mlkit.vision.documentscanner.GmsDocumentScanning.getClient(options).getStartScanIntent(activity)
            .addOnSuccessListener { sender -> launcher.launch(androidx.activity.result.IntentSenderRequest.Builder(sender).build()) }
            .addOnFailureListener { e ->
                Log.w("RootEnvironment", "Scanner unavailable", e)
                onUnavailable()
            }
    }

    /** SC-3: rotated by its EXIF orientation and at most [GALLERY_MAX_EDGE] px, so the PDF page shows it upright. */
    override fun copyUprightImage(uri: Uri, target: File): Boolean {
        if (!copyImage(uri, target)) return false
        val degrees = try {
            androidx.exifinterface.media.ExifInterface(target).rotationDegrees
        } catch (e: java.io.IOException) {
            0
        }
        val bounds = android.graphics.BitmapFactory.Options().apply { inJustDecodeBounds = true }
        android.graphics.BitmapFactory.decodeFile(target.path, bounds)
        if (degrees == 0 && maxOf(bounds.outWidth, bounds.outHeight) <= GALLERY_MAX_EDGE) return true
        var bitmap = de.baupilot.designsystem.components.PhotoDecoder.decode(target, GALLERY_MAX_EDGE) ?: return false
        val edge = maxOf(bitmap.width, bitmap.height)
        if (edge > GALLERY_MAX_EDGE) {
            val scale = GALLERY_MAX_EDGE.toFloat() / edge
            bitmap = android.graphics.Bitmap.createScaledBitmap(bitmap, (bitmap.width * scale).toInt(), (bitmap.height * scale).toInt(), true)
        }
        return target.outputStream().use { bitmap.compress(android.graphics.Bitmap.CompressFormat.JPEG, 90, it) }
    }

    override fun launchDocument(types: Array<String>) {
        (picker ?: throw ActivityNotFoundException("No document launcher")).launch(types)
    }

    override suspend fun documentText(source: ImportSource): String = DocumentTextExtractor(context).text(source)

    override fun source(uri: Uri): ImportSource = object : ImportSource {
        override val displayName: String? = try {
            context.contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use { cursor ->
                if (cursor.moveToFirst()) cursor.getString(0) else null
            }
        } catch (e: RuntimeException) {
            null
        }

        override fun open(): InputStream =
            context.contentResolver.openInputStream(uri) ?: throw FileNotFoundException(uri.toString())
    }

    override fun ask(title: String, message: String, confirmLabel: String, onConfirm: () -> Unit) {
        AlertDialog.Builder(context)
            .setTitle(title)
            .setMessage(message.ifEmpty { null })
            .setPositiveButton(confirmLabel) { _, _ -> onConfirm() }
            .setNegativeButton(R.string.dialog_cancel, null)
            .show()
    }

    override fun mail(to: String, subject: String): Boolean = try {
        val intent = Intent(Intent.ACTION_SENDTO, Uri.parse("mailto:"))
            .putExtra(Intent.EXTRA_EMAIL, arrayOf(to))
            .putExtra(Intent.EXTRA_SUBJECT, subject)
        context.startActivity(intent)
        true
    } catch (e: ActivityNotFoundException) {
        false
    }

    override fun share(file: File, title: String, mime: String): Boolean = try {
        val send = Intent(Intent.ACTION_SEND)
            .setType(mime)
            .putExtra(Intent.EXTRA_STREAM, uriFor(file))
            .putExtra(Intent.EXTRA_SUBJECT, title)
            .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        context.startActivity(Intent.createChooser(send, title))
        true
    } catch (e: ActivityNotFoundException) {
        false
    } catch (e: IllegalArgumentException) {
        false
    }

    override fun choose(title: String, items: List<String>, onPick: (Int) -> Unit) {
        AlertDialog.Builder(context)
            .setTitle(title)
            .setItems(items.toTypedArray()) { _, which -> onPick(which) }
            .setNegativeButton(R.string.dialog_cancel, null)
            .show()
    }

    override fun prompt(title: String, hint: String, numeric: Boolean, onValue: (String) -> Unit) {
        val field = EditText(context).apply {
            this.hint = hint
            inputType = if (numeric) {
                InputType.TYPE_CLASS_NUMBER
            } else {
                InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_VARIATION_EMAIL_ADDRESS
            }
            tag = PROMPT_TAG
        }
        AlertDialog.Builder(context)
            .setTitle(title)
            .setView(field)
            .setPositiveButton(R.string.dialog_ok) { _, _ -> onValue(field.text.toString().trim()) }
            .setNegativeButton(R.string.dialog_cancel, null)
            .show()
    }

    override fun promptPassword(title: String, hint: String, onValue: (String) -> Unit) {
        val field = EditText(context).apply {
            this.hint = hint
            inputType = InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_VARIATION_PASSWORD
            tag = PROMPT_TAG
        }
        AlertDialog.Builder(context)
            .setTitle(title)
            .setView(field)
            .setPositiveButton(R.string.dialog_ok) { _, _ -> onValue(field.text.toString()) }
            .setNegativeButton(R.string.dialog_cancel, null)
            .show()
    }

    override fun scheduleSmokeReminder(atMillis: Long?, title: String, text: String) {
        val alarms = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(context, SmokeReminderReceiver::class.java)
            .putExtra(SmokeReminderReceiver.EXTRA_TITLE, title)
            .putExtra(SmokeReminderReceiver.EXTRA_TEXT, text)
        val pending = PendingIntent.getBroadcast(context, SMOKE_REQUEST, intent, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
        if (atMillis == null) alarms.cancel(pending) else alarms.set(AlarmManager.RTC_WAKEUP, atMillis, pending)
    }

    override fun activity(): ComponentActivity? = context as? ComponentActivity

    override fun confirm() {
        val kind = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            HapticFeedbackConstants.CONFIRM
        } else {
            HapticFeedbackConstants.VIRTUAL_KEY
        }
        view.performHapticFeedback(kind)
    }
}
