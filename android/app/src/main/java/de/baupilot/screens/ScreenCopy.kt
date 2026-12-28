package de.baupilot.screens

import de.baupilot.app.BannerTone
import de.baupilot.app.ElectricalTone
import de.baupilot.app.FiTone
import de.baupilot.app.InspectionStatus
import de.baupilot.app.NotificationKind
import de.baupilot.app.OverviewTone
import de.baupilot.app.PaintColor
import de.baupilot.app.RowMark
import de.baupilot.app.SmokeRoomStatus
import de.baupilot.designsystem.BaupilotIcon
import de.baupilot.designsystem.ColorToken
import de.baupilot.designsystem.Tokens
import de.baupilot.designsystem.components.StatusChipColors

/**
 * Template chrome the fixture does not carry (D9), one entry per prototype string.
 * Each comment names the prototype `file:line`. Data-like text comes from the fixture instead.
 */
object ScreenCopy {
    /** AndMitteilungen.dc.html:22; the fixture carries no text for the placeholder (D8). */
    const val NOTIFICATIONS_TITLE = "Mitteilungen"

    object Login {
        /** AndLogin.dc.html:40 */
        const val PASSWORD_PLACEHOLDER = "••••••••"

        /** AndLogin.dc.html:47 */
        const val SOCIAL_MARK = "G"
    }

    /** M10 A-P8: texts a real project builds from its own record. */
    /** docs/ux-review-feedback.md FB-19b–e: the empty lists of a real project (the demo has content everywhere). */
    object Empty {
        const val DOCUMENTS = "Hier erscheinen Angebote, Rechnungen, Pläne und Fotos zu Ihrem Bauvorhaben."
        const val DOCUMENTS_ACTION = "Erstes Dokument hinzufügen"
        const val FILTER = "Keine Dokumente in dieser Kategorie."
        const val FILTER_ACTION = "Alle Dokumente zeigen"
        const val NOTIFICATIONS = "Hier erscheinen Hinweise zu Terminen, Abnahmen und Nachrichten Ihrer Handwerker."
        const val NOTIFICATIONS_ACTION = "Zum Zeitplan"
        const val DEFECTS = "Keine offenen Mängel. Mängel, die Sie bei einer Abnahme erfassen, erscheinen hier."
        const val DEFECTS_ACTION = "Zu den Abnahmen"
        const val COSTS = "Hier sehen Sie Budget, Angebote und Zahlungen. Legen Sie zuerst eine Geldquelle an."
        const val COSTS_ACTION = "Geldquelle hinzufügen"
    }

    object RealProject {
        const val SCHEDULE_ARIA = "Zeitplan aller Gewerke"
        const val PROFILE_GROUP = "Bauvorhaben"
        const val PARTICIPANTS = "Beteiligte"
    }

    object Home {
        /** AndHome.dc.html:20 */
        const val TITLE = "Übersicht"

        /** M10 A-P8: the trade card of a real project that has asked for nothing yet (no prototype text). */
        const val NOTHING_NEEDED = "Noch nichts angefragt"

        /** AndHome.dc.html:32 */
        const val PHASE_KICKER = "Aktuelle Phase"

        /** AndHome.dc.html:44 */
        const val NEXT_NEEDED = "Als Nächstes benötigt"

        /** AndHome.dc.html:45; UX-6: opens the Zeitplan */
        const val ALL = "Alle"

        /** AndHome.dc.html:60 */
        const val DOCUMENTS = "Dokumente"

        /** AndHome.dc.html:75; UX-6: imports a document; docs/ux-review-2-farbe.md FA-7: full label. */
        const val DOCUMENT_FAB = "Dokument hinzufügen"

        /**
         * Status chip by `tradeId`, as the three rows of AndHome.dc.html:101-103 (docs/ux-review-2-farbe.md FA-3:
         * Beauftragt info, Vergleichen and Anfragen warn). A trade not listed here has no prototype tone.
         */
        fun tone(tradeId: String): StatusChipColors? = when (tradeId) {
            "electrical" -> StatusChipColors.Info
            "plumbing" -> StatusChipColors.Warn()
            "screed" -> StatusChipColors.Warn()
            else -> null
        }
    }

    object Zeitplan {
        /** AndZeitplan.dc.html:19 */
        const val TITLE = "Zeitplan"

        /** AndZeitplan.dc.html:25 */
        const val ASK_HEADING = "Jetzt Handwerker anfragen"

        /** docs/ux-review-zeitplan.md ZP-1 (AndZeitplan.dc.html:29, 31). */
        const val VIEW_LIST = "Liste"
        const val VIEW_BARS = "Balken"

        /** ZP-7: the action of a list row. */
        const val OPEN_TRADE = "Öffnet die Gewerk-Seite"

        /** AndZeitplan.dc.html:39 */
        const val LEGEND_DONE = "Erledigt"

        /** AndZeitplan.dc.html:40 */
        const val LEGEND_RUNNING = "Läuft"

        /** AndZeitplan.dc.html:41 */
        const val LEGEND_PLANNED = "Geplant"
        /** docs/haus-fragen.md: only when the plan has an optional trade. */
        const val LEGEND_OPTIONAL = "Optional"

        /** AndZeitplan.dc.html:42 */
        const val LEGEND_ASK = "Anfragen"

        /** AndZeitplan.dc.html:70 */
        const val TODAY = "Heute"
    }

    object Gewerk {
        /** AndGewerk.dc.html:63 */
        const val BEST = "Günstigstes"

        /** AndGewerk.dc.html:75 */
        const val COMPARE = "Angebote vergleichen"

        /** A real project with a single offer: the compare button awards it instead (no prototype copy). */
        const val AWARD = "Angebot beauftragen"

        /** AndGewerk.dc.html:59, UX-11: the attach button, visible and as its label. */
        const val ADD = "Angebot hinzufügen"

        /** AndGewerk.dc.html:44, UX-6: the header over the offers of a real project (the demo's comes from the fixture). */
        fun offers(count: Int) = "Angebote ($count)"

        /** AndGewerk.dc.html:23 (aria-label of the overflow button) */
        const val MORE = "Weitere Optionen"

        /** Fact icons by position: calendar, clock, link (AndGewerk.dc.html:96-98). */
        val FACT_ICONS = listOf(BaupilotIcon.Calendar, BaupilotIcon.Clock, BaupilotIcon.Link)
    }

    object Vergleich {
        /** AndVergleich.dc.html:23 */
        const val TITLE = "Angebote vergleichen"

        /** AndVergleich.dc.html:29 */
        const val TABLE = "Vergleich der Estrich-Angebote"

        /** AndVergleich.dc.html:59 (placeholder link, no action) */
        const val REMIND = "Erinnern"

        /** AndVergleich.dc.html:64 (placeholder link, no action) */
        const val ASK = "Rückfrage"

        /** AndVergleich.dc.html:65 (placeholder link, no action) */
        const val AWARD = "Wagner beauftragen"
    }

    object Dokumente {
        /** AndDokumente.dc.html:20 (UX-Review 2 NV-4: the new Top App Bar). */
        const val TITLE = "Dokumente"

        /** AndDokumente.dc.html:25 */
        const val FILTERS = "Dokumenttyp"

        /** AndDokumente.dc.html:63 (FA-7) */
        const val UPLOAD = "Dokument hinzufügen"
    }

    object DokViewer {
        /** AndDokViewer.dc.html:54 */
        const val TOTAL = "Gesamt brutto"

        /** AndDokViewer.dc.html:73 */
        const val COMPARE = "Im Vergleich ansehen"

        /** AndDokViewer.dc.html:26 (aria-label) */
        const val SHARE = "Teilen"

        /** AndDokViewer.dc.html:68 */
        const val CHANGE = "Gewerk oder Typ ändern"
    }

    object Mitteilungen {
        /** AndMitteilungen.dc.html:23 (placeholder action) */
        const val MARK_ALL = "Alle gelesen"

        /** Icon circle of a notification kind: icon, background and foreground token. */
        class KindStyle(val icon: BaupilotIcon, val background: ColorToken, val foreground: ColorToken)

        /**
         * Icon circle by kind: frist AndMitteilungen.dc.html:55, geld :56, angebot :57, termin :58.
         */
        fun kindStyle(kind: NotificationKind): KindStyle = when (kind) {
            NotificationKind.Frist -> KindStyle(BaupilotIcon.AlertTriangle, Tokens.errBg, Tokens.errFg)
            NotificationKind.Geld -> KindStyle(BaupilotIcon.Receipt, Tokens.secondaryContainer, Tokens.onSecondaryContainer)
            NotificationKind.Angebot -> KindStyle(BaupilotIcon.Document, Tokens.infoBg, Tokens.infoFg)
            NotificationKind.Termin -> KindStyle(BaupilotIcon.Calendar, Tokens.okBg, Tokens.okFg)
        }
    }

    object Profil {
        /** AndProfil.dc.html:19 */
        const val TITLE = "Profil"

        /** AndProfil.dc.html:28 (placeholder link, no action) */
        const val EDIT = "Bearbeiten"

        /**
         * Row icons by position over all three groups: Bauvorhaben (AndProfil.dc.html:81 home, :82 userProfile),
         * Benachrichtigungen (:85 bellSimple, :86 document, :87 calendar), App (:90 moon, :91 logout).
         */
        val ROW_ICONS = listOf(
            BaupilotIcon.Home,
            BaupilotIcon.UserProfile,
            BaupilotIcon.BellSimple,
            BaupilotIcon.Document,
            BaupilotIcon.Calendar,
            BaupilotIcon.Moon,
            BaupilotIcon.Archive,
            BaupilotIcon.Logout,
        )

        /** M10 A-P3: the Design row and its choice (Hell, Dunkel, Systemstandard). */
        const val DESIGN = "Design"
        val APPEARANCES = listOf("Systemstandard" to "system", "Hell" to "light", "Dunkel" to "dark")
        fun appearanceLabel(value: String): String? = APPEARANCES.firstOrNull { it.second == value && value != "system" }?.first

        /** AndProfil.dc.html:91, the row drawn in `error` without an action */
        const val SIGN_OUT = "Abmelden"
    }

    /** M10 N4 „Profil bearbeiten“ (AndProfilBearbeiten.dc.html). */
    object ProfilBearbeiten {
        const val TITLE = "Profil bearbeiten"
        const val SAVE = "Sichern"
        const val PHOTO = "Foto ändern"
        const val FIRST_NAME = "Vorname"
        const val LAST_NAME = "Nachname"
        const val PHONE = "Telefon"
        const val EMAIL = "E-Mail"
        const val PHONE_VALUE = "+49 170 1234567"
        const val NOTE = "Die E-Mail-Adresse ändern Sie unter Konto."
    }

    /** M10 N4 settings pages (AndKonto, AndBenachrichtigungen, AndDatenexport, AndHilfe .dc.html). */
    object Einstellungen {
        const val KONTO = "Konto"
        const val KONTO_LOGIN = "Anmeldung"
        const val KONTO_EMAIL = "E-Mail"
        const val KONTO_PASSWORD = "Passwort ändern"
        const val KONTO_DELETE = "Konto löschen"
        const val KONTO_NOTE = "Beim Löschen gehen Ihr Konto und alle Bauvorhaben, die nur Sie verwalten, verloren."

        const val NOTIFY = "Benachrichtigungen"
        const val NOTIFY_DEADLINES = "Fristen"
        const val NOTIFY_PROJECT = "Bauvorhaben"
        const val NOTIFY_DATES = "Fristen & Termine"
        const val NOTIFY_DATES_SUB = "Abnahmen, Zahlungen, Belegreife"
        const val NOTIFY_LEAD = "Erinnerung vorher"
        const val NOTIFY_LEAD_SUB = "3 Tage"
        const val NOTIFY_DEFECTS = "Mängelfristen"
        const val NOTIFY_DOCS = "Neue Dokumente"
        const val NOTIFY_OFFERS = "Neue Angebote"
        const val NOTIFY_WEEKLY = "Wochenrückblick"
        const val NOTIFY_WEEKLY_SUB = "Montags, 8:00"
        const val NOTIFY_NOTE = "Mitteilungen kommen für das aktive Bauvorhaben. Die Erlaubnis dafür verwalten Sie in den Android-Einstellungen."

        const val EXPORT = "Daten exportieren"
        const val EXPORT_PROJECT = "Einfamilienhaus Musterweg 12"
        const val EXPORT_PARTS = "Im Export"
        val EXPORT_ROWS = listOf(
            Triple("Abnahmeprotokolle", "4 PDF", BaupilotIcon.Document),
            Triple("Mängel", "7 Einträge als CSV", BaupilotIcon.AlertTriangle),
            Triple("Fotos", "128 JPG", BaupilotIcon.Document),
            Triple("Dokumente", "26 PDF", BaupilotIcon.Folder),
            Triple("Größe", "ca. 240 MB", BaupilotIcon.Archive),
        )
        const val EXPORT_NOTE = "Das ZIP enthält alle Daten dieses Bauvorhabens auf diesem Gerät. Nicht übertragene Erfassungen sind dabei."
        const val EXPORT_ACTION = "ZIP erstellen und teilen"

        const val HELP = "Hilfe"
        const val HELP_GUIDES = "Anleitungen zu den Prüfungen"
        const val HELP_FAQ = "Häufige Fragen"
        const val HELP_CONTACT = "Kontakt"
        /** UX-2: the one support address (confirmation by the user open). */
        const val HELP_CONTACT_SUB = "hilfe@mybaupilot.app"
        const val HELP_LEGAL = "Rechtliches"
        const val HELP_PRIVACY = "Datenschutz"
        const val HELP_IMPRINT = "Impressum"
        const val HELP_NOTE = "Baupilot 1.0 (M10) · Prüfinhalte nach DIN und VOB/C"
    }

    /** M10 N3/S4: projects (AndProjektAnlegen, AndProjektWechseln, AndMitgliedEinladen, AndLeerzustand .dc.html). */
    /** „Konto erstellen“ (AndRegistrieren.dc.html, approved by the user on 06.12.2026). */
    object Registrieren {
        const val TITLE = "Konto erstellen"
        const val INTRO = "Mit Ihrem Konto legen Sie Ihr Bauvorhaben an oder treten einem Bauvorhaben bei, zu dem Sie eingeladen wurden."
        const val FIRST_NAME = "Vorname"
        const val LAST_NAME = "Nachname"
        const val EMAIL = "E-Mail"
        const val PASSWORD = "Passwort"
        const val PASSWORD_HINT = "Mindestens 8 Zeichen"
        const val PRIVACY_BEFORE = "Ich habe die "
        const val PRIVACY_LINK = "Datenschutzerklärung"
        const val PRIVACY_AFTER = " gelesen und stimme ihr zu."
        const val SUBMIT = "Konto erstellen"
        const val HAVE_ACCOUNT = "Schon ein Konto? Anmelden"
        /** The prototype's sample values (snapshots). */
        const val FIRST_VALUE = "Max"
        const val LAST_VALUE = "Mustermann"
        const val EMAIL_VALUE = "max@beispiel.de"
        const val PASSWORD_VALUE = "baupilot"
    }

    /** docs/ux-review-2-erster-start.md ES-1/ES-2, ES-5–ES-7 (AndHome, AndLogin, AndRegistrieren, AndProjektWechseln). */
    object FirstRun {
        const val STEPS_TITLE = "Erste Schritte"
        const val HIDE = "Ausblenden"
        const val HIDE_LABEL = "Erste Schritte ausblenden"
        const val DONE = "Erledigt"
        const val OPEN = "Offen"
        val STEPS = listOf("Fragen zum Haus beantworten", "Erste Firma hinzufügen", "Beteiligte einladen", "Erstes Dokument hinzufügen")
        fun progress(done: Int) = "$done von ${STEPS.size} erledigt"

        const val EXAMPLE = "Beispiel ansehen"
        const val EXAMPLE_BANNER = "Beispielprojekt"
        const val CREATE_OWN = "Eigenes Bauvorhaben anlegen"
        const val SHEET_SUB = "Beispiel ohne Konto. Hier wird nichts gespeichert."
        const val SHEET_TITLE = "Einfamilienhaus Musterweg 12"
        const val SHEET_ROW_SUB = "Beispielprojekt · Baubeginn März 2026"
    }

    object Projekte {
        const val CREATE_TITLE = "Bauvorhaben anlegen"
        const val NAME = "Name"
        const val NAME_VALUE = "Einfamilienhaus Musterweg 12"
        const val ADDRESS = "Adresse"
        const val ADDRESS_VALUE = "Musterweg 12, 12345 Musterstadt"
        const val START = "Baubeginn"
        const val START_VALUE = "März 2026"

        /** UX-5: the month names of the Baubeginn dialog (not in the prototype); the field keeps „März 2026“. */
        val MONTHS = listOf("Januar", "Februar", "März", "April", "Mai", "Juni", "Juli", "August", "September", "Oktober", "November", "Dezember")
        const val BUILD = "Bauweise"
        val BUILD_OPTIONS = listOf("Massiv", "Holz", "Fertighaus")
        /** docs/ux-review-onboarding.md OB-41b. */
        const val CREATE_NOTE = "Sie legen das Bauvorhaben als Bauherr an. Danach passen Sie den Zeitplan an Ihr Haus an."

        const val LIST_TITLE = "Bauvorhaben"
        const val MINE = "Meine Bauvorhaben"
        const val INVITES = "Einladungen"
        val PROJECTS = listOf(
            "Einfamilienhaus Musterweg 12" to "Bauherr · Baubeginn März 2026",
            "Garage Lindenstraße 4" to "Bauherr · Baubeginn Mai 2027",
            "Anbau Am Hang 7" to "Bauleitung · eingeladen von J. Kraus",
        )
        const val INVITE_PROJECT = "Sanierung Gartenweg 2"
        const val INVITE_SUB = "Einladung von P. Hoffmann · als Handwerker"
        const val ACCEPT = "Annehmen"
        const val NEW = "Neues Bauvorhaben anlegen"

        /** UX-Review 2 NV-7: the sheet's label and its line „3 Bauvorhaben, eines aktiv“. */
        const val SHEET_LABEL = "Bauvorhaben wechseln"
        fun count(projects: Int): String = "$projects Bauvorhaben, eines aktiv"

        const val INVITE_TITLE = "Beteiligte einladen"
        const val SEND = "Senden"
        const val EMAIL = "E-Mail"
        const val EMAIL_VALUE = "anna.berger@example.com"
        const val ROLE = "Rolle"
        val ROLES = listOf("Bauherr", "Bauleitung", "Handwerker")

        /** docs/ux-review-rollen.md RO-24f: what the chosen role of [ROLES] may do. */
        val ROLE_LINES = listOf(
            "Plant mit Ihnen Gewerke, Kosten und Budget.",
            "Plant Gewerke und Termine, trägt Kosten und Angebote ein.",
            "Sieht Zeitplan, Dokumente und Mängel, aber keine Kosten.",
        )
        const val INVITE_NOTE = "Die Einladung kommt per E-Mail. Mit dem Link tritt die Person dem Bauvorhaben bei und sieht nur dessen Daten."
        const val MEMBERS = "Beteiligte · Musterweg 12"
        val MEMBER_ROWS = listOf(
            Triple("Max Mustermann (Sie)", "Bauherr", BaupilotIcon.User),
            Triple("Julia Kraus", "Bauleitung · Architektin", BaupilotIcon.User),
            Triple("Fensterbau Weber GmbH", "Handwerker · Fenster & Türen", BaupilotIcon.Building),
            Triple("Elektro Schmitt", "Handwerker · eingeladen am 02.12.", BaupilotIcon.Mail),
        )
        const val PENDING = "Offen"

        const val EMPTY_TITLE = "Noch kein Bauvorhaben"
        const val EMPTY_TEXT = "Legen Sie Ihr Bauvorhaben an oder öffnen Sie den Link aus einer Einladung per E-Mail."
        const val SIGN_OUT = "Abmelden"
    }

    /** docs/haus-fragen.md: AndHausFragen.dc.html (screen 65) and AndZeitplanVorschau.dc.html (screen 66). */
    object HouseQuestions {
        /** UX-34: the leading control on question 1 (it leaves the flow, like „Überspringen“). */
        const val LATER = "Später"
        const val SKIP = "Überspringen"
        fun progress(step: Int, total: Int) = "Frage $step von $total"
        const val NEXT = "Weiter"
        const val SHOW_PLAN = "Zeitplan ansehen"

        class Question(val title: String, val sub: String, val options: List<Pair<String, String>>)

        val QUESTIONS = listOf(
            Question(
                "Bekommt Ihr Haus einen Keller?", "Danach richten wir Zeitplan und Abnahmen aus. Sie können alles später ändern.",
                listOf(
                    "Ja, mit Keller" to "Erdarbeiten für die Baugrube und Prüfung der Kellerabdichtung",
                    "Nein, auf Bodenplatte" to "Keine Kellerabdichtung zu prüfen",
                    "Noch offen" to "Kellerabdichtung bleibt vorerst in den Abnahmen",
                ),
            ),
            Question(
                "Vergeben Sie die Erdarbeiten an eine eigene Firma?",
                "Zum Beispiel Mutterboden abtragen oder Aushub für Bodenplatte und Leitungen.",
                listOf(
                    "Ja, eigene Firma" to "Erdarbeiten bleiben im Zeitplan",
                    "Nein, macht die Rohbaufirma mit" to "Erdarbeiten fallen weg, der Rohbau rückt nach vorn",
                    "Weiß ich noch nicht" to "Erdarbeiten bleiben als optional im Zeitplan",
                ),
            ),
            Question(
                "Welche Dachform ist geplant?", "Ein Steildach braucht Zimmerer und Dachdecker, ein Flachdach nur den Dachdecker.",
                listOf(
                    "Steildach" to "Satteldach, Walmdach, Pultdach: Zimmerer und Dachdecker",
                    "Flachdach" to "Zimmerer fällt weg, der Dachdecker dichtet ab",
                    "Noch offen" to "Zimmerer bleibt als optional im Zeitplan",
                ),
            ),
            Question(
                "Planen Sie eine Photovoltaik-Anlage?", "Sie kommt nach dem Dachdecker in den Zeitplan.",
                listOf(
                    "Ja" to "Photovoltaik kommt fest in den Zeitplan",
                    "Nein" to "Kein Gewerk Photovoltaik",
                    "Vielleicht später" to "Photovoltaik kommt als optional in den Zeitplan",
                ),
            ),
            Question(
                "Was gehört noch dazu?",
                "Optionale Gewerke stehen im Zeitplan, zählen aber erst mit, wenn Sie sie fest einplanen.",
                emptyList(),
            ),
            // docs/ux-review-2-felder.md FE-1/FE-2: questions 6 and 7, each a month field.
            Question(
                "Wann soll es losgehen?",
                "Ab diesem Monat zeigen wir Ihren Zeitplan in Monaten. Sie können den Baubeginn später ändern.",
                emptyList(),
            ),
            Question("Wann möchten Sie einziehen?", "Optional. Wir vergleichen den Monat mit dem Ende Ihres Zeitplans.", emptyList()),
        )

        /** FE-1/FE-2: the month fields of questions 6 and 7 and their empty value. */
        const val START = "Baubeginn"
        const val MOVE_IN = "Einzug"
        const val PICK_MONTH = "Monat wählen"

        /** Question 5: the subtitle per row of [de.baupilot.app.HouseQuestions.EXTRAS]. */
        val EXTRA_SUBS = listOf("Garten, Einfahrt, Terrasse", "Parkett, Vinyl, Teppich", "Dachausbau, Vorwände", "Montage der Küche", "Innentreppe")
        val SEGMENTS = listOf("Ja", "Vielleicht", "Nein")

        /** The prototype's sample (renderVals): question 1 with „Nein, auf Bodenplatte“. */
        const val SAMPLE_STEP = 1
        const val SAMPLE_PICK = 1

        const val PLAN_TITLE = "Ihr Zeitplan"
        fun planSub(trades: Int, optional: Int) = if (optional == 0) "$trades Gewerke" else "$trades Gewerke · davon $optional optional"
        const val OPTIONAL = "Optional"
        const val REMOVED = "Nicht im Zeitplan"
        const val PLAN_NOTE = "Optionale Gewerke zählen erst mit, wenn Sie sie fest einplanen. Alles lässt sich später im Zeitplan ändern."
        const val APPLY = "Zeitplan übernehmen"

        /** UX-33: the button while the plan is written (inert, 40 %). */
        const val APPLYING = "Zeitplan wird übernommen …"

        /** UX-33: „Zeitplan übernehmen“ failed (the write was refused or threw). */
        const val APPLY_FAILED = "Der Zeitplan konnte nicht übernommen werden."
        const val RETRY = "Erneut versuchen"

        /** docs/ux-review-onboarding.md OB-36: question 6 (no subtitle in the spec). */
        const val PROGRESS_TITLE = "Wie weit sind Sie?"
        const val NOT_BEGUN = "Wir haben noch nicht begonnen"
        const val RUNNING_NOW = "Aktuell läuft:"

        /** OB-39: the choice per row of screen 66 and „+ Gewerk“. */
        const val CHOOSE_FIXED = "Fest einplanen"
        const val CHOOSE_OPTIONAL = "Optional"
        const val CHOOSE_EXCLUDED = "Nicht einplanen"
        const val CANCEL = "Abbrechen"
        /** AndZeitplanVorschau (FA-7): the list row „+ Gewerk hinzufügen“; the `+` is the icon. */
        const val ADD_TRADE = "Gewerk hinzufügen"

        /** OB-35a: the Zeitplan card. */
        const val CARD_TITLE = "Zeitplan an Ihr Haus anpassen"
        const val CARD_TEXT = "Ein paar Fragen zu Keller, Dach und Ausbau. Danach passt der Plan zu Ihrem Haus."
        const val CARD_ANSWER = "Fragen beantworten"
        const val CARD_DISMISS = "Nicht mehr anzeigen"

        /** OB-35c: the Profil row in the project's group. */
        const val PROFILE_ROW = "Fragen zum Bauvorhaben"

        /** OB-41a: screen 67 „Ihr Plan steht“ (AndPlanSteht.dc.html). */
        const val DONE_TITLE = "Ihr Plan steht"
        const val DONE_TEXT = "Als Nächstes holen Sie Angebote für das erste offene Gewerk ein."
        const val DONE_ALL = "Alle Gewerke sind erledigt."
        fun doneOffers(trade: String) = "Angebote für $trade einholen"
        const val DONE_HOME = "Zur Übersicht"

        /** The prototype's sample of screen 67 (first open trade of the sample plan). */
        const val DONE_SAMPLE = "Rohbau"
    }

    /** docs/gewerke-verwalten.md „Gewerk hinzufügen“ (AndGewerkHinzufuegen.dc.html, screen 63) and the Zeitplan „+“. */
    object TradeNew {
        const val ADD_LABEL = "Gewerk hinzufügen"
        const val TITLE = "Gewerk hinzufügen"
        const val ADD = "Hinzufügen"
        const val NAME = "Name"
        const val SUGGESTIONS = "Vorschläge"
        const val AFTER = "Einordnen nach"
        const val START = "Beginn (optional)"
        const val END = "Ende (optional)"
        const val OPEN = "offen"
        const val NOTE = "Das Gewerk startet als „geplant“. Angebote, Firma und Termine tragen Sie danach im Gewerk ein, " +
            "Prüfpunkte für die Abnahme legen Sie selbst an."
        /** The suggestions after the deleted and the missing standard trades. */
        val EXTRA = listOf("Photovoltaik", "Trockenbau", "Bodenleger", "Gerüstbau", "Küche", "Treppe")
        /** The prototype's sample (snapshots, gallery). */
        const val SAMPLE_NAME = "Photovoltaik"
        const val SAMPLE_AFTER = "Dachdecker"
        const val SAMPLE_START = "01.12.2026"
    }

    /** M10 N5–N9 (AndVorlagen, AndBehobeneMaengel, AndAnleitung, AndDokumenteNachGewerk, AndGewerkMenue, AndTermineBearbeiten, AndFirmaHinzufuegen). */
    object M10Lists {
        const val TEMPLATES = "Vorlagen"
        const val TEMPLATES_SEARCH = "Vorlagen durchsuchen"
        const val TEMPLATES_SECTION = "Mängeltexte"
        const val TEMPLATES_ADD = "Vorlage anlegen"
        val TEMPLATE_ROWS = listOf(
            "Flügel schließt nicht dicht" to "Fenster & Türen · Fensterflügel liegt nicht umlaufend an der Dichtung an; Zugluft spürbar.",
            "Riss im Putz" to "Rohbau · Haarriss > 0,2 mm im Innenputz, Länge ca. 40 cm, über Fenstersturz.",
            "Hohlstelle Fliese" to "Fliesen · Fliese klingt beim Abklopfen hohl; Haftung prüfen, ggf. neu verlegen.",
            "Steckdose ohne Funktion" to "Elektro · Steckdose führt keine Spannung; Anschluss und Sicherung prüfen.",
            "Gefälle zu gering" to "Sanitär · Gefälle der Grundleitung unter 1 % (DIN EN 12056); Nachbesserung erforderlich.",
            "Farbunterschied an der Wand" to "Maler · Ansatz im Streiflicht sichtbar; Fläche gleichmäßig nachstreichen.",
        )

        const val RESOLVED = "Behobene Mängel"
        const val RESOLVED_SUB = "12 behoben · 6 neueste"
        fun resolvedSub(total: Int, shown: Int) = "$total behoben · $shown neueste"
        const val RESOLVED_SHOWN = 6
        val RESOLVED_ROWS = listOf(
            Triple("Kratzer am Fensterrahmen", "F3 · Kind · Fensterbau Weber", "behoben 14.12."),
            Triple("Silikonfuge offen", "Bad OG · Sanitär Becker", "behoben 11.12."),
            Triple("Abdeckung fehlt", "Küche · Elektro Schmitt", "behoben 09.12."),
            Triple("Putzabplatzung", "Treppenhaus · Rohbau Kraft", "behoben 02.12."),
            Triple("Dachfenster undicht", "Dach · Dachdeckerei Ost", "behoben 27.11."),
            Triple("Schwelle zu hoch", "Terrassentür · Fensterbau Weber", "behoben 20.11."),
        )

        const val GUIDE = "Anleitung"
        const val GUIDE_SUB = "Fenster & Türen · 6 Schritte je Element"
        val GUIDE_ROWS = listOf(
            "Sichtprüfung Rahmen und Glas" to "Kratzer, Glasbruch, Etikett mit Ug-Wert. Quelle: DIN 18355",
            "Beschläge und Drehstellung" to "Flügel bleibt in jeder Stellung stehen, schließt leichtgängig.",
            "Dichtung umlaufend" to "Papierstreifen klemmt überall gleich fest. Quelle: VOB/C ATV DIN 18355",
            "Anschluss innen und außen" to "Fugen geschlossen, Anschlussband sichtbar überlappt (RAL-Montage).",
            "Öffnungsbegrenzer und Griff" to "Griff fest, Kippstellung rastet ein.",
            "Foto und Ergebnis" to "Ein Foto je Element; Mängel mit Frist erfassen.",
        )
        const val GUIDE_NOTE = "Prüfinhalte nach gängiger Praxis entworfen."

        const val BY_TRADE = "Nach Gewerk"
        const val BY_TRADE_SUB = "26 Dokumente in 11 Gewerken"
        class TradeGroup(val title: String, val count: String, val docs: List<Pair<String, String>>)
        val BY_TRADE_GROUPS = listOf(
            TradeGroup("Estrich", "3", listOf("Angebot Estrichbau Wagner" to "Angebot · 10.12.", "Angebot Fließestrich Hahn" to "Angebot · 14.12.")),
            TradeGroup("Fenster & Türen", "4", listOf("2. Abschlagsrechnung" to "Rechnung · 08.12. · offen", "Werkvertrag Fensterbau Weber" to "Vertrag · 03.09.")),
            TradeGroup("Elektro", "2", listOf("Werkvertrag Elektro Schmitt" to "Vertrag · 01.12.")),
        )
        fun all(count: String) = "Alle $count"

        /** AndGewerkMenue.dc.html: first row; docs/gewerk-erledigt.md (GE-D2) for a done trade. */
        const val MENU_DONE = "Als erledigt markieren"
        const val MENU_REOPEN = "Wieder öffnen"
        /** docs/eigenleistung.md: second row, „bearbeiten“ once the trade is an Eigenleistung. */
        const val MENU_SELF = "Als Eigenleistung markieren"
        const val MENU_SELF_EDIT = "Eigenleistung bearbeiten"
        /** docs/haus-fragen.md: third row, „Fest einplanen“ for an optional trade. */
        const val MENU_OPTIONAL = "Als optional markieren"
        const val MENU_FIXED = "Fest einplanen"
        const val MENU_DATES = "Termine bearbeiten"
        const val MENU_FIRM = "Firma hinzufügen"
        const val MENU_DELETE = "Gewerk löschen"

        const val DATES_TITLE = "Termine · Estrich"
        fun datesTitle(trade: String) = "Termine · $trade"
        const val SAVE = "Sichern"
        val DATES = listOf("Beginn" to "11.01.2027", "Ende" to "22.01.2027", "Abnahme" to "25.01.2027")
        const val DATES_SCHEDULE = "Im Zeitplan anzeigen"
        const val DATES_REMIND = "Erinnerung vor der Abnahme"
        const val DATES_NOTE = "Belegreife frühestens 28 Tage nach Einbau (Zementestrich). Der Zeitplan verschiebt Fliesen und Maler mit."

        const val FIRM_TITLE = "Firma hinzufügen"
        val FIRM_FIELDS = listOf(
            "Firma" to "Estrichbau Wagner GmbH", "Ansprechpartner" to "Thomas Wagner",
            "E-Mail" to "angebote@wagner-estrich.example", "Telefon" to "+49 30 1234567",
        )
        const val FIRM_TRADE = "Gewerk"
        val FIRM_TRADES = listOf("Estrich", "Fliesen", "Maler")
        const val FIRM_NOTE = "Mit E-Mail-Adresse kann Baupilot Erinnerungen und Auftragsmitteilungen an die Firma senden."
    }

    /** Abnahmen root, shared by the Gewerke and Mängel views (M4 D6). */
    object AbnGewerke {
        /** AndAbnGewerke.dc.html:20 (placeholder link, no action) */
        const val TEMPLATES = "Vorlagen"

        /** AndAbnGewerke.dc.html:24 */
        const val TRADES_VIEW = "Gewerke"

        /** AndAbnGewerke.dc.html:25 and AndAbnMaengel.dc.html:25: the count is `defects.size`. */
        const val DEFECTS_VIEW_FORMAT = "Offene Mängel (%d)"

        /** AndAbnGewerke.dc.html:23, the aria label of the tablist */
        const val VIEWS = "Ansicht"
    }

    object AbnMaengel {
        /** AndAbnMaengel.dc.html:39 (own entry; the Vergleich prototype has its own, placeholder, no action) */
        const val REMIND = "Erinnern"

        /** MA-22b, docs/ux-review-2-demo.md DM-1: on every open card, the demo included (AndAbnMaengel.dc.html) */
        const val RESOLVE_LIVE = "Als behoben markieren"

        /** AndAbnMaengel.dc.html:47 (placeholder row, no action) */
        const val RESOLVED = "Behobene Mängel"
    }

    object AbnElemente {
        /** AndAbnElemente.dc.html:26, the aria label of the help button (placeholder, no action) */
        const val GUIDE = "Prüfanleitung"
    }

    object AbnPruefung {
        /** AndAbnPruefung.dc.html:57 */
        const val GUIDE = "So prüfen"

        /** AndAbnPruefung.dc.html:29: the bar is hard-coded at 42 % in the prototype. */
        const val PROGRESS = 0.42f

        /** AndAbnPruefung.dc.html:19, the aria label of the close link */
        const val CLOSE = "Schließen"
    }

    object AbnMangel {
        /** AndAbnMangel.dc.html:19, the aria label of the cancel link */
        const val CANCEL = "Abbrechen"

        /** AndAbnMangel.dc.html:22 */
        const val TITLE = "Mangel erfassen"

        /** AndAbnMangel.dc.html:23 */
        const val SAVE = "Sichern"

        /** AndAbnMangel.dc.html:36 */
        const val DESCRIPTION = "Beschreibung"

        /** AndAbnMangel.dc.html:49, the aria label of the photo button */
        const val ADD_PHOTO = "Foto aufnehmen"

        /** AndAbnMangel.dc.html:56 */
        const val SEVERITY = "Schwere"

        /** AndAbnMangel.dc.html:59, prefix of the selected severity */
        const val SELECTED_PREFIX = "✓ "

        /** AndAbnMangel.dc.html:66 */
        const val DEADLINE = "Behebung bis"

        /** AndAbnMangel.dc.html:80 */
        const val RESPONSIBLE = "Zuständig"

        /** AndAbnMangel.dc.html:71-73: chip i adds `DEADLINE_OFFSET_DAYS[i]` days to `meta.now` (+ 14 Tage, + 4 Wochen, + 6 Wochen). */
        val DEADLINE_OFFSET_DAYS = listOf(14, 28, 42)
    }

    object AbnSignatur {
        /** AndAbnSignatur.dc.html:39 */
        const val RESERVED = "Vorbehaltene Mängel"

        /** AndAbnSignatur.dc.html:47, prefix of the due date */
        const val DUE_PREFIX = "bis"

        /** AndAbnSignatur.dc.html:56 */
        const val CRAFTSMAN = "Handwerker"

        /** AndAbnSignatur.dc.html:60, the aria label of the craftsman signature */
        const val SIGNATURE = "Unterschrift Handwerker"

        /** AndAbnSignatur.dc.html:64 */
        const val SIGN_HERE = "Zum Unterschreiben tippen"

        /** AndAbnSignatur.dc.html:71 */
        const val FINISH = "Protokoll abschließen"
    }

    object Signature {
        // M7 D11, no prototype text (role=img); state for VoiceOver/TalkBack
        const val STATE_EMPTY = "leer"

        // M7 D11, no prototype text (role=img); state for VoiceOver/TalkBack
        const val STATE_SIGNED = "unterschrieben"
    }

    /** Protocol screens Erd, Rohbau and Zimmerer (M5 D2, D7). */
    object Protocol {
        /** design/screens.md rows 16, 17 and 19: the trades that open a protocol screen. */
        val TRADES = listOf("earthworks", "shell", "carpentry")

        /**
         * Banner tone by the overview status of the trade: accepted is ok with the PDF button (AndErd.dc.html:34),
         * reserved is warn with a chevron towards the Mängel view (AndRohbau.dc.html:28-35). Any other status has no banner.
         */
        fun bannerTone(status: InspectionStatus): BannerTone? = when (status) {
            InspectionStatus.Accepted -> BannerTone.Ok
            InspectionStatus.Reserved -> BannerTone.Warn
            InspectionStatus.Today, InspectionStatus.Planned -> null
        }

        /** AndRohbau.dc.html:71: a row is a defect row exactly when its meta is the defect status label ("Mangel"). */
        fun rowMark(meta: String, defectLabel: String): RowMark = if (meta == defectLabel) RowMark.Defect else RowMark.Ok
    }

    object RohbauMasse {
        /** AndRohbauMasse.dc.html:24: the tolerance in mm replaces the format argument. */
        const val SUBTITLE_FORMAT = "OG Schlafen · Toleranz ± %d mm"

        /** AndRohbauMasse.dc.html:31 */
        const val INSTRUCTION = "Zollstock oben, mittig und unten anlegen. Den kleinsten Wert eintragen – das Fenster muss überall passen."

        /** AndRohbauMasse.dc.html:36: followed by the target, " mm · " and the difference. */
        const val TARGET_PREFIX = "Soll"

        /** AndRohbauMasse.dc.html:39, the minus sign is U+2212. */
        const val DECREMENT_GLYPH = "−"

        /** AndRohbauMasse.dc.html:41 */
        const val INCREMENT_GLYPH = "+"

        /** AndRohbauMasse.dc.html:39: the aria label of the minus button, the dimension label is the argument. */
        const val DECREMENT_ARIA_FORMAT = "%s verringern"

        /** AndRohbauMasse.dc.html:41: the aria label of the plus button, the dimension label is the argument. */
        const val INCREMENT_ARIA_FORMAT = "%s erhöhen"

        /** AndRohbauMasse.dc.html:47, the aria label of the photo button (placeholder, no action) */
        const val PHOTO = "Foto aufnehmen"

        /** AndRohbauMasse.dc.html:51 (placeholder, no action) */
        const val SAVE = "Speichern"

        /** AndRohbauMasse.dc.html:56 */
        const val MEASURED_HEADING = "Bereits gemessen"

        /** AndRohbauMasse.dc.html:67 */
        const val PLUMB_TITLE = "Wände im Lot"

        /** AndRohbauMasse.dc.html:68 */
        const val PLUMB_SUBTITLE = "2-m-Wasserwaage an allen Außenecken"

        /** AndRohbauMasse.dc.html:70 */
        const val PLUMB_VALUE = "8 / 8"
    }

    object ElUebersicht {
        /** AndElUebersicht.dc.html:36: the active phase bar is hard-coded at 36 percent (4/11 would be 0.3636). */
        const val ACTIVE_PHASE_FRACTION = 0.36f

        /**
         * AndElUebersicht.dc.html:66: the status label decides the row tone. Offen is open, Läuft running,
         * In Ordnung and Vorhanden ok, Fehlt missing; any other label is not in the table.
         */
        private val LIVE_DEFECT = Regex("^[1-9][0-9]* (Mangel|Mängel)$")

        fun tone(statusLabel: String): ElectricalTone? = when (statusLabel) {
            "Offen" -> ElectricalTone.Open
            "Läuft" -> ElectricalTone.Running
            "In Ordnung", "Vorhanden" -> ElectricalTone.Ok
            "Fehlt" -> ElectricalTone.Missing
            // F2: a captured defect; the prototype has no defect badge here, Fehlt's error tone is the closest.
            else -> if (LIVE_DEFECT.matches(statusLabel)) ElectricalTone.Missing else null
        }

        /**
         * AndElUebersicht.dc.html:72-85: Haustechnik draws the meter cabinet (row 0) and the smoke alarm (row 1),
         * Räume a house, Dokumente a document. A group or row beyond the table has no icon.
         */
        fun icon(group: Int, row: Int): BaupilotIcon? = when (group) {
            0 -> listOf(BaupilotIcon.MeterCabinet, BaupilotIcon.SmokeAlarm).getOrNull(row)
            1 -> BaupilotIcon.Home
            2 -> BaupilotIcon.Document
            else -> null
        }
    }

    object ElRaum {
        /** AndElRaum.dc.html:29: the progress bar is hard-coded at 30 percent. */
        const val PROGRESS = 0.30f
    }

    object ElVerteiler {
        /** AndElVerteiler.dc.html:26: the progress bar is hard-coded at 50 percent. */
        const val PROGRESS = 0.50f

        /** AndElVerteiler.dc.html:101-102: Ausgelöst is ok (green), Jetzt testen is open. */
        fun tone(statusLabel: String): FiTone? = when (statusLabel) {
            "Ausgelöst" -> FiTone.Ok
            "Jetzt testen" -> FiTone.Open
            else -> null
        }
    }

    object ElRauchmelder {
        /** AndElRauchmelder.dc.html:81: Getestet is ok, Jetzt is now, Offen is open. */
        fun roomStatus(statusLabel: String): SmokeRoomStatus? = when (statusLabel) {
            "Getestet" -> SmokeRoomStatus.Ok
            "Jetzt" -> SmokeRoomStatus.Now
            "Offen" -> SmokeRoomStatus.Open
            else -> null
        }

        /** AndElRauchmelder.dc.html:85-86: by position the first check is done, the second open. */
        val CHECKS_DONE = listOf(true, false)

        /** AndElRauchmelder.dc.html:66: the reminder switch starts on (aria-checked is true). */
        const val REMINDER_INITIALLY_ON = true
    }

    /** Overviews of the later trades Sanitär, Estrich, Fliesen and Maler (M6 D2, D7, D8). */
    object TradeOverview {
        /** design/screens.md rows 24, 28, 31 and 33: the trades that open an overview with checks. */
        val TRADES = listOf("plumbing", "screed", "tiles", "painting")

        /** "1 Mangel" (fixture) or a live count "2 Mängel" (F2). */
        private val DEFECT_LABEL = Regex("^[1-9][0-9]* (Mangel|Mängel)$")

        /**
         * AndSanUebersicht.dc.html:66, AndEsUebersicht.dc.html:68, AndFlUebersicht.dc.html:63 and AndMaUebersicht.dc.html:61:
         * the status label decides the row tone; "n Mangel" is a defect. Any other label is not in the table.
         */
        fun tone(statusLabel: String): OverviewTone? = when {
            statusLabel == "In Ordnung" -> OverviewTone.Ok
            statusLabel == "Offen" -> OverviewTone.Open
            statusLabel == "Läuft" -> OverviewTone.Running
            statusLabel == "Heute" -> OverviewTone.Today
            statusLabel == "Geplant" -> OverviewTone.Planned
            statusLabel == "Pflicht" -> OverviewTone.Required
            DEFECT_LABEL.matches(statusLabel) -> OverviewTone.Defect
            else -> null
        }

        /**
         * The active phase bar is hard-coded in the prototypes: plumbing AndSanUebersicht.dc.html:32 (50 percent),
         * screed AndEsUebersicht.dc.html:32 (75 percent), tiles AndFlUebersicht.dc.html:36 (50 percent).
         */
        fun activePhaseFraction(tradeId: String): Float? = when (tradeId) {
            "plumbing" -> 0.50f
            "screed" -> 0.75f
            "tiles" -> 0.50f
            else -> null
        }

        /**
         * AndSanUebersicht.dc.html:68-86: Leitungen pipe, drop, pipe; Heizung heat, heat; Bäder & Küche home, home.
         * A group or row beyond the table has no icon.
         */
        fun plumbingIcon(group: Int, row: Int): BaupilotIcon? = when (group) {
            0 -> listOf(BaupilotIcon.Pipe, BaupilotIcon.Drop, BaupilotIcon.Pipe).getOrNull(row)
            1 -> listOf(BaupilotIcon.Heat, BaupilotIcon.Heat).getOrNull(row)
            2 -> listOf(BaupilotIcon.Home, BaupilotIcon.Home).getOrNull(row)
            else -> null
        }
    }

    object MaUebersicht {
        /** AndMaUebersicht.dc.html: the first word of a row sub names the paint colour of its swatch. */
        fun swatch(word: String): PaintColor? = when (word) {
            "Weiß" -> PaintColor.White
            "Sand" -> PaintColor.Sand
            "Salbei" -> PaintColor.Sage
            else -> null
        }
    }

    object SanGefaelle {
        /** AndSanGefaelle.dc.html:44 */
        const val LENGTH = "Länge"

        /** AndSanGefaelle.dc.html:52 */
        const val DROP = "Höhenunterschied"

        /** AndSanGefaelle.dc.html:46, the minus sign is U+2212. */
        const val DECREMENT_GLYPH = "−"

        /** AndSanGefaelle.dc.html:48 */
        const val INCREMENT_GLYPH = "+"

        /** AndSanGefaelle.dc.html:46: the aria label of the minus button, the label is the argument. */
        const val DECREMENT_ARIA_FORMAT = "%s verringern"

        /** AndSanGefaelle.dc.html:48: the aria label of the plus button, the label is the argument. */
        const val INCREMENT_ARIA_FORMAT = "%s erhöhen"

        /** AndSanGefaelle.dc.html:62, the level line of the schema */
        const val SCHEMA_LEVEL = "waagerecht"

        /** AndSanGefaelle.dc.html:62, the drop mark of the schema, the delta is U+0394. */
        const val SCHEMA_DELTA = "Δh"

        /** AndSanGefaelle.dc.html:74 (placeholder, no action) */
        const val SAVE = "Speichern"

        /** AndSanGefaelle.dc.html:70, the aria label of the photo button (placeholder, no action) */
        const val PHOTO = "Foto aufnehmen"

        /** AndSanGefaelle.dc.html:105: the section label of the current section. */
        const val SECTION_NOW = "jetzt"

        /** AndSanGefaelle.dc.html:106: the section label of a section not yet measured. */
        const val SECTION_OPEN = "offen"
    }

    object SanDruck {
        /** AndSanDruck.dc.html:29: the progress bar is hard-coded at 50 percent. */
        const val PROGRESS = 0.50f

        /** AndSanDruck.dc.html:51: the timer ring is hard-coded at 58 percent. */
        const val RING_FRACTION = 0.58f

        /**
         * M9 W12: the test duration the live timer counts down. The fixture shows 12:40 left at 58 % elapsed, which is a
         * test of about 30 minutes; the prototype names no duration ("legt der Installateur fest").
         */
        const val TEST_MINUTES = 30L

        /** AndSanDruck.dc.html:71 (placeholder, no action) */
        const val PHOTO = "Manometer fotografieren"
    }

    object SanBad {
        /** AndSanBad.dc.html:28, the aria label of the tablist */
        const val TABS = "Objekte"
    }

    object EsEbenheit {
        /** AndEsEbenheit.dc.html:24: the limit text ("4 mm") replaces the format argument. */
        const val SUBTITLE_FORMAT = "Grenzwert laut Vertrag: %s unter 2-m-Latte"

        /** AndEsEbenheit.dc.html:31 */
        const val INSTRUCTION = "Richtlatte in mehreren Richtungen auflegen. Größten Spalt darunter mit dem Messkeil ablesen und eintragen."

        /** AndEsEbenheit.dc.html:33: followed by the number of the next point. */
        const val STEPPER_LABEL_PREFIX = "Spalt Messpunkt M"

        /** AndEsEbenheit.dc.html:35: the noun of the stepper aria labels ("Spalt verringern" / "Spalt erhöhen"). */
        const val STEPPER_NOUN = "Spalt"

        /** AndEsEbenheit.dc.html:42, the aria label of the photo button (placeholder, no action) */
        const val PHOTO = "Foto aufnehmen"

        /** AndEsEbenheit.dc.html:45 */
        const val SAVE = "Messpunkt speichern"

        /** AndEsEbenheit.dc.html:50: the count of saved points replaces the format argument. */
        const val MEASURED_FORMAT = "Gemessen (%d)"
    }

    object EsBelegreife {
        /** AndEsBelegreife.dc.html:22 */
        const val TITLE = "Aufheizen & Belegreife"

        /** AndEsBelegreife.dc.html: a bar is `round(value / 45 * 72)` high. */
        const val BAR_SCALE_MAX = 45

        /** AndEsBelegreife.dc.html: the height of a bar at [BAR_SCALE_MAX]. */
        const val BAR_SCALE_HEIGHT = 72
    }

    object FlBad {
        /** AndFlBad.dc.html:58 */
        const val DEFECT = "Als Mangel"

        /** AndFlBad.dc.html:59 (placeholder, no action) */
        const val NONE = "Keine Hohlstellen"

        /** AndFlBad.dc.html:51: the grid has 8 columns. */
        const val COLUMNS = 8

        /** AndFlBad.dc.html:51: the grid has 3 rows. */
        const val ROWS = 3

        /** AndFlBad.dc.html:29: the progress bar is hard-coded at 42 percent. */
        const val PROGRESS = 0.42f
    }

    object MaRaum {
        /** AndMaRaum.dc.html:52, the aria label of the tablist */
        const val WALLS = "Flächen"

        /** AndMaRaum.dc.html:58, the aria label of the photo button (placeholder, no action) */
        const val PHOTO = "Foto aufnehmen"

        /** AndMaRaum.dc.html: the done row of the steps shows the Sand swatch. */
        val DONE_SWATCH = PaintColor.Sand

        /** AndMaRaum.dc.html:29: the progress bar is hard-coded at 30 percent. */
        const val PROGRESS = 0.30f
    }

    /** docs/ux-review-2-messschritte.md MS-3/MS-4 (AndMessschritt.dc.html). */
    object Messschritt {
        const val OPTIONAL = "Optional"
        fun day(n: Int) = "Tag $n"
        fun addDay(n: Int) = "Tag $n eintragen"
    }

    /** docs/kosten-endpreis.md: Kosten, Ausgabe hinzufügen, Budget, Endpreis eintragen (And*.dc.html, screens 53–56). */
    object Costs {
        /** AndHome.dc.html:42: the phase card's row. */
        const val HOME_ROW = "Kosten"
        fun paidLabel(cents: Long) = "${de.baupilot.data.CostModel.sum(cents)} bezahlt"

        // AndKosten.dc.html
        const val TITLE = "Kosten"
        const val BUDGET = "Finanzierung"
        const val EDIT = "Bearbeiten"
        /** FI (spec): without any Geldquelle the card asks for one instead of the sum and the buffer. */
        const val ENTER_BUDGET = "Finanzierung eintragen"
        const val PAID = "Bezahlt"
        const val OPEN = "Beauftragt, noch offen"
        const val CHEAPEST = "Günstigste Angebote"
        const val FORECAST = "Prognose gesamt"

        /** docs/ux-review-onboarding.md OB-40: „Optional, nicht eingerechnet: Photovoltaik ab 12.400 €, Küche“. */
        fun optionalLine(trades: List<Pair<String, String?>>): String =
            "Optional, nicht eingerechnet: " + trades.joinToString(", ") { (name, from) -> if (from == null) name else "$name ab $from" }
        const val BUFFER = "Puffer"
        const val TRADES = "Gewerke"
        const val EXPENSES = "Weitere Ausgaben"
        const val ADD = "Ausgabe hinzufügen" // FA-7
        const val BADGE_OPEN = "Offen"
        const val BADGE_FORECAST = "Prognose"
        const val BADGE_MISSING = "Fehlt"
        const val SUB_OPEN = "Beauftragt · Abnahme offen"
        const val SUB_MISSING = "Noch kein Angebot"
        const val NO_VALUE = "–"
        fun subPaid(offer: String?) = if (offer == null) "abgenommen" else "Angebot $offer · abgenommen"
        fun subForecast(count: Int) = if (count == 1) "Einziges Angebot" else "Günstigstes von $count Angeboten"

        /** The hint under the card; `null` when there is nothing to say. */
        fun note(missing: List<String>, extra: String?, more: Boolean): String? {
            val parts = listOfNotNull(
                missing.takeIf { it.isNotEmpty() }?.let { "Noch ohne Angebot: ${it.joinToString(", ")}." },
                extra?.let { "Bisher $it ${if (more) "mehr" else "weniger"} als in den Angeboten." },
            )
            return parts.takeIf { it.isNotEmpty() }?.joinToString(" ")
        }

        // AndAusgabe.dc.html
        const val EXPENSE_TITLE = "Ausgabe hinzufügen"
        /** KO: the same form edits an existing expense. */
        const val EXPENSE_EDIT_TITLE = "Ausgabe bearbeiten"
        const val SAVE = "Sichern"
        const val DELETE = "Löschen"
        const val FIELD_TITLE = "Was wurde gekauft?"
        const val FIELD_VENDOR = "Wo? (optional)"
        const val FIELD_AMOUNT = "Betrag"
        const val FIELD_DATE = "Datum"
        const val TRADE = "Gewerk"
        const val TRADE_SUB = "Optional, für die Übersicht je Gewerk"
        const val NO_TRADE = "Kein Gewerk"
        const val EXPENSE_NOTE = "Die Ausgabe zählt sofort zu „Bisher bezahlt“."

        /** docs/ux-review-2-scannen.md SC-4 (AndAusgabe.dc.html:52-63). */
        const val RECEIPT_ADD = "Beleg hinzufügen"
        const val RECEIPT_REMOVE = "Beleg entfernen"
        const val RECEIPT_PREFIX = "Beleg · "
        fun receiptOpen(title: String) = "Beleg ansehen, $title"
        /** The prototype's sample (snapshots only). */
        val EXPENSE_SAMPLE = listOf("Fliesenkleber und Silikon", "Bauhaus", "86,40 €", "12.12.2026")
        const val EXPENSE_SAMPLE_TRADE = "tiles"

        // AndBudget.dc.html (docs/finanzierung.md, screen 56 „Finanzierung“)
        const val FUNDING_TITLE = "Finanzierung"
        const val COMMITTED = "Zugesagt"
        const val PLANNED = "Geplant"
        const val NOT_DRAWN = "Noch nicht abgerufen"
        const val OWN_LEFT = "Eigenkapital übrig (geschätzt)"
        const val SOURCES = "Geldquellen"
        const val FUNDING_HINT = "Zweites Darlehen oder Geld von der Familie? Einfach als weitere Geldquelle eintragen."
        const val BUDGET_NOTE = "Budget und Kosten sehen nur Bauherr und Bauleitung."
        const val SOURCE_ADD = "Geldquelle hinzufügen" // FA-7
        /** FI (spec): own money used up while a loan is not drawn yet. */
        const val LOAN_NEXT = "Nächste Zahlungen kommen aus dem Darlehen. Auszahlung rechtzeitig bei der Bank anfordern."
        /** Committed groups: „Eigenkapital 250.000 € · Darlehen 442.000 €“ (zero groups left out). */
        fun groups(own: Long, loan: Long, other: Long) = listOf("Eigenkapital" to own, "Darlehen" to loan, "Weitere" to other)
            .filter { it.second > 0 }.joinToString(" · ") { (label, cents) -> "$label ${de.baupilot.data.CostModel.sum(cents)}" }
        /** „Zugesagt · 3,45 % · 120.000 € ausgezahlt“. */
        fun sourceSub(source: de.baupilot.data.FundingRecord) = listOfNotNull(
            if (source.committed) COMMITTED else PLANNED,
            source.interestBp?.takeIf { source.isLoan }?.let(de.baupilot.data.CostModel::percent),
            source.drawnCents?.takeIf { source.isLoan && it > 0 }?.let { "${de.baupilot.data.CostModel.sum(it)} ausgezahlt" },
        ).joinToString(" · ")

        // AndKosten.dc.html (docs/finanzierung.md)
        const val WITH_PLANNED = "Mit geplanten Mitteln"
        /** FI (spec): a negative buffer. */
        const val GAP = "Finanzierungslücke"
        const val RESERVE = "Puffer unter 10 % der Prognose. Banken empfehlen 10–15 % Reserve."
        fun interest(date: String, title: String, started: Boolean) = "${if (started) "Seit" else "Ab"} $date Bereitstellungszinsen für $title"

        // AndGeldquelle.dc.html (screen 64)
        const val SOURCE_TITLE = "Geldquelle"
        val KIND_LABELS = linkedMapOf(
            "own" to "Eigenkapital", "loan" to "Bankdarlehen", "kfw" to "Förderkredit (KfW)",
            "grant" to "Zuschuss / Förderung", "private" to "Familie / Privat", "other" to "Sonstiges",
        )
        val SUGGESTIONS = mapOf(
            "own" to listOf("Ersparnisse", "Bausparguthaben", "Tagesgeld"),
            "loan" to listOf("Sparkasse Baudarlehen", "Nachfinanzierung", "Bauspardarlehen"),
            "kfw" to listOf("KfW 297", "KfW 300", "KfW 124"),
            "grant" to listOf("BAFA-Zuschuss", "Landesförderung"),
            "private" to listOf("Eltern", "Familiendarlehen"),
            "other" to listOf("Arbeitgeberdarlehen", "Grundstücksverkauf"),
        )
        const val FIELD_SOURCE = "Bezeichnung"
        const val COMMITMENT = "Zusage"
        const val FIELD_DRAWN = "Bereits ausgezahlt"
        const val FIELD_INTEREST = "Zinssatz"
        const val FIELD_FREE_UNTIL = "Bereitstellungszinsfrei bis"
        const val SOURCE_NOTE = "Geplantes Geld zählt nicht zum Puffer. Banken zahlen Darlehen meist erst aus, wenn das Eigenkapital verbaut ist."
        /** The 64 snapshot: the prototype's sample (Bankdarlehen, Sparkasse). */
        val SOURCE_SAMPLE = listOf("Sparkasse Baudarlehen", "380.000 €", "0 €", "3,45 %", "15.02.2027")
        /** What the snapshots count as today (FI-D5). */
        val SAMPLE_TODAY: java.time.LocalDate = java.time.LocalDate.of(2026, 12, 23)

        // AndEndpreis.dc.html
        const val FINAL_TITLE = "Endpreis eintragen"
        const val FINAL_FIELD = "Endpreis (brutto)"
        const val FINAL_SAVE = "Speichern und abschließen"
        const val FINAL_LATER = "Später eintragen"
        /** The prototype's typed value (snapshots only). */
        const val FINAL_SAMPLE = "37.450,00 €"
        fun finalQuestion(firm: String?, trade: String) =
            if (firm == null) "Was wurde für $trade am Ende berechnet?" else "Was hat $firm für $trade am Ende berechnet?"
        fun prefilledFromOrder(price: String) = "Vorbefüllt aus dem Auftrag: $price"
        fun prefilledFromCheapest(price: String) = "Vorbefüllt aus dem günstigsten Angebot: $price"
        fun offerWas(price: String) = "Im Angebot: $price"
        fun finalDelta(amount: String, more: Boolean) = "$amount ${if (more) "mehr" else "weniger"} als im Angebot"

        // docs/eigenleistung.md: Kosten rows, screen 57 (AndEigenleistung) and 58 (AndGewerkEigen).
        const val SELF_OPEN = "Eigenleistung, Material offen"
        const val BADGE_SELF = "Eigenleistung"
        fun subSelf(material: String, estimate: String?) =
            if (estimate == null) "Material $material" else "Material $material von geschätzt $estimate"
        fun selfTitle(trade: String) = "Eigenleistung · $trade"
        const val SELF_SWITCH = "Mache ich selbst"
        const val SELF_SWITCH_SUB = "Ohne Firma, ohne Angebote und Endpreis"
        const val SELF_ESTIMATE = "Geschätzte Materialkosten (optional)"
        const val SELF_ESTIMATE_HELP = "Fließt in die Prognose, bis das Material gekauft ist."
        fun selfNote(trade: String) =
            "Es zählen nur Materialkosten: Ausgaben mit Gewerk $trade. Angebote bleiben gespeichert und zählen nicht mehr."
        const val SELF_SAMPLE_TRADE = "Maler"
        const val SELF_SAMPLE_ESTIMATE = "3.500 €"
        const val SELF_SAMPLE_WINDOW = "KW 30–32"
        const val SELF_CHIP = "Eigenleistung"
        const val FACT_WINDOW = "Zeitfenster"
        const val FACT_MATERIAL = "Material bisher"
        const val FACT_ESTIMATE = "Geschätzt"
        const val MATERIAL = "Material"
        fun materialProgress(percent: Int, estimate: String) = "$percent % von $estimate"
        const val MATERIAL_ADD = "Material hinzufügen"
        const val ATTACH = "Dokument hinzufügen"
        val STEPS = listOf("Als Eigenleistung markiert", "Material kaufen und eintragen", "Fertigstellen und abnehmen")
        const val STEPS_TITLE = "Nächste Schritte"

        // docs/abschlagszahlungen.md: Kosten rows, screen 61 (AndAbschlaege), 62 (AndAbschlag), 55 (AndEndpreis).
        fun subPayments(paid: Int, all: Int) = "$paid von $all Abschlägen bezahlt"
        fun badgePaid(percent: String) = "$percent bezahlt"
        fun paymentsSubtitle(firm: String?, award: String) = listOfNotNull(firm, "Auftrag $award").joinToString(" · ")
        const val PAID_SO_FAR = "Bisher bezahlt"
        fun paidShare(percent: String, paid: Int, all: Int) = "$percent des Auftrags · $paid von $all Abschlägen"
        const val STILL_OPEN = "Noch offen"
        const val PAYMENTS = "Abschläge"
        fun planned(percent: String) = "$percent verplant"
        fun paymentSub(share: String, paidAt: String?, dueAt: String? = null) = when {
            paidAt != null -> "$share · bezahlt am $paidAt"
            // FE-4: an open installment with a due date names it.
            dueAt != null -> "$share · fällig am $dueAt"
            else -> "$share · noch offen"
        }
        /** AZ-A (Claude): a fixed amount names itself instead of a share. */
        const val FIXED_SHARE = "Fester Betrag"
        const val FINAL_ROW = "Endpreis"
        const val FINAL_ROW_SUB = "Nach der Abnahme eintragen"
        /** AZ-A (Claude): with a final price the row shows the final payment. */
        fun finalRowSub(rest: String) = "Schlusszahlung $rest"
        const val PAYMENTS_NOTE = "Nach der Abnahme bleibt nur die Schlusszahlung: Endpreis minus Abschläge."
        const val PAYMENT_ADD = "Abschlag hinzufügen" // FA-7
        const val PAYMENT_TITLE = "Abschlag"
        const val PAYMENT_FIELD = "Wofür?"
        val PAYMENT_CHIPS = listOf("Anzahlung", "Material geliefert", "Geschoss fertig", "Nach Abnahme")
        const val PAYMENT_AS = "Betrag als"
        const val MODE_PERCENT = "% vom Auftrag"
        const val MODE_FIXED = "Fester Betrag"
        const val FIELD_SHARE = "Anteil"
        fun shareOf(amount: String, award: String, firm: String?) =
            "= $amount von $award" + (firm?.let { " (Auftrag $it)" } ?: "")
        /** AZ-A (Claude): the over-100 % hint of the form (docs/abschlagszahlungen.md, Rechenregeln). */
        fun overPlanned(percent: String) = "Damit sind $percent des Auftrags verplant."
        const val PAID_SWITCH = "Bezahlt"
        const val PAID_SWITCH_SUB = "Zählt dann zu „Bezahlt“ in den Kosten"
        const val PAID_AT = "Bezahlt am"
        /** docs/ux-review-2-felder.md FE-4: the optional due date. */
        const val DUE_AT = "Fällig am"
        const val PAYMENT_NOTE = "Steht so im Vertrag? Beim Rohbau z. B. je Geschoss einen Abschlag anlegen."
        fun alreadyPaid(count: Int) = "Schon bezahlt ($count ${if (count == 1) "Abschlag" else "Abschläge"})"
        const val FINAL_PAYMENT = "Schlusszahlung"

        // docs/rechnungen.md: screen 56 (AndBudget), 61/62 changes, 71 (AndRechnungPruefen), 72 (AndBezahltAus).
        const val SAVED_INTEREST = "Zinsen gespart (geschätzt)"
        fun perYear(amount: String) = "$amount im Jahr"
        /** Screen 61: the split's groups („Eigenkapital + Darlehen“) and the assigned invoice. */
        const val GROUP_OWN = "Eigenkapital"
        const val GROUP_LOAN = "Darlehen"
        const val GROUP_OTHER = "Weitere"
        fun invoiceSub(amount: String) = "Rechnung $amount"
        const val PAID_FROM = "Bezahlt aus"
        const val NOT_SPLIT = "Nicht aufgeteilt"
        const val INVOICE_TITLE = "Rechnung prüfen"
        const val INVOICE_AMOUNT = "Rechnungsbetrag (brutto)"
        const val READ_NOTE = "Aus dem PDF übernommen. Bitte kurz prüfen."
        const val BELONGS_TO = "Gehört zu"
        fun paymentChip(title: String, amount: String) = "$title · $amount"
        const val FINAL_INVOICE = "Schlussrechnung"
        const val NEW_PAYMENT = "Neuer Abschlag"
        const val CHECK = "Prüfung"
        const val ADDENDUM = "Nachtrag vereinbart? Sonst beim Handwerker nachfragen, bevor Sie zahlen."
        const val MARK_PAID = "Als bezahlt markieren"
        const val SAVE_ONLY = "Nur sichern"
        const val PAY_TITLE = "Bezahlt aus"
        const val SOURCES_TITLE = "Geldquellen"
        fun leftOwn(amount: String) = "noch $amount übrig"
        fun leftLoan(amount: String) = "noch $amount abrufbar"
        const val DISTRIBUTED = "Verteilt"
        fun distributed(sum: String, of: String) = "$sum von $of"
        fun toDistribute(amount: String) = "Noch $amount verteilen"
        fun overDistributed(amount: String) = "$amount zu viel verteilt"
        fun saving(own: String, saved: String, loan: String, rate: String) =
            "$own aus Eigenkapital statt Darlehen: spart ca. $saved Zinsen im Jahr ($loan, $rate)."
        const val NO_SOURCES = "Geldquellen tragen Sie unter Kosten → Finanzierung ein."
        const val SAVE_PAID = "Bezahlt sichern"
        const val CANCEL = "Abbrechen"
        const val MARK_OPEN = "Als offen markieren"
        /** What screen 72 counts as today in the snapshots (prototype 72: 26.12.2026). */
        val PAY_SAMPLE_TODAY: java.time.LocalDate = java.time.LocalDate.of(2026, 12, 26)
        /** The firm the 71 snapshot shows as read from the demo invoice's PDF (RE-D10). */
        const val INVOICE_SAMPLE_FIRM = "Fensterbau Weber"
    }
}
