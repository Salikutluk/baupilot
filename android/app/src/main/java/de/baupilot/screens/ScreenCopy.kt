package de.baupilot.screens

import androidx.compose.runtime.Composable
import androidx.compose.ui.res.stringResource
import de.baupilot.R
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
        val SOCIAL_MARK @Composable get() = stringResource(R.string.login_social_mark)
    }

    /** M10 A-P8: texts a real project builds from its own record. */
    /** docs/ux-review-feedback.md FB-19b–e: the empty lists of a real project (the demo has content everywhere). */
    object Empty {
        val DOCUMENTS @Composable get() = stringResource(R.string.empty_documents)
        val DOCUMENTS_ACTION @Composable get() = stringResource(R.string.empty_documents_action)
        val FILTER @Composable get() = stringResource(R.string.empty_filter)
        val FILTER_ACTION @Composable get() = stringResource(R.string.empty_filter_action)
        val NOTIFICATIONS @Composable get() = stringResource(R.string.empty_notifications)
        val NOTIFICATIONS_ACTION @Composable get() = stringResource(R.string.empty_notifications_action)
        val DEFECTS @Composable get() = stringResource(R.string.empty_defects)
        val DEFECTS_ACTION @Composable get() = stringResource(R.string.empty_defects_action)
        val COSTS @Composable get() = stringResource(R.string.empty_costs)
        val COSTS_ACTION @Composable get() = stringResource(R.string.empty_costs_action)
    }

    object RealProject {
        const val SCHEDULE_ARIA = "Zeitplan aller Gewerke"
        const val PROFILE_GROUP = "Bauvorhaben"
        const val PARTICIPANTS = "Beteiligte"
    }

    object Home {
        /** AndHome.dc.html:20 */
        val TITLE @Composable get() = stringResource(R.string.home_title)

        /** M10 A-P8: the trade card of a real project that has asked for nothing yet (no prototype text). */
        val NOTHING_NEEDED @Composable get() = stringResource(R.string.home_nothing_needed)

        /** AndHome.dc.html:32 */
        val PHASE_KICKER @Composable get() = stringResource(R.string.home_phase_kicker)

        /** AndHome.dc.html:44 */
        val NEXT_NEEDED @Composable get() = stringResource(R.string.home_next_needed)

        /** AndHome.dc.html:45; UX-6: opens the Zeitplan */
        val ALL @Composable get() = stringResource(R.string.home_all)

        /** AndHome.dc.html:60 */
        val DOCUMENTS @Composable get() = stringResource(R.string.home_documents)

        /** AndHome.dc.html:75; UX-6: imports a document; docs/ux-review-2-farbe.md FA-7: full label. */
        val DOCUMENT_FAB @Composable get() = stringResource(R.string.home_document_fab)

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
        val TITLE @Composable get() = stringResource(R.string.zeitplan_title)

        /** AndZeitplan.dc.html:25 */
        val ASK_HEADING @Composable get() = stringResource(R.string.zeitplan_ask_heading)

        /** docs/ux-review-zeitplan.md ZP-1 (AndZeitplan.dc.html:29, 31). */
        val VIEW_LIST @Composable get() = stringResource(R.string.zeitplan_view_list)
        val VIEW_BARS @Composable get() = stringResource(R.string.zeitplan_view_bars)

        /** ZP-7: the action of a list row. */
        val OPEN_TRADE @Composable get() = stringResource(R.string.zeitplan_open_trade)

        /** AndZeitplan.dc.html:39 */
        val LEGEND_DONE @Composable get() = stringResource(R.string.zeitplan_legend_done)

        /** AndZeitplan.dc.html:40 */
        val LEGEND_RUNNING @Composable get() = stringResource(R.string.zeitplan_legend_running)

        /** AndZeitplan.dc.html:41 */
        val LEGEND_PLANNED @Composable get() = stringResource(R.string.zeitplan_legend_planned)
        /** docs/haus-fragen.md: only when the plan has an optional trade. */
        val LEGEND_OPTIONAL @Composable get() = stringResource(R.string.zeitplan_legend_optional)

        /** AndZeitplan.dc.html:42 */
        val LEGEND_ASK @Composable get() = stringResource(R.string.zeitplan_legend_ask)

        /** AndZeitplan.dc.html:70 */
        val TODAY @Composable get() = stringResource(R.string.zeitplan_today)
    }

    object Gewerk {
        /** AndGewerk.dc.html:63 */
        const val BEST = "Günstigstes"

        /** AndGewerk.dc.html:75 */
        const val COMPARE = "Angebote vergleichen"

        /** A real project with a single offer: the compare button awards it instead (no prototype copy). */
        val AWARD @Composable get() = stringResource(R.string.gewerk_award)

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
        val TITLE @Composable get() = stringResource(R.string.dokumente_title)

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
        val TITLE @Composable get() = stringResource(R.string.profil_title)

        /** AndProfil.dc.html:28 (placeholder link, no action) */
        val EDIT @Composable get() = stringResource(R.string.profil_edit)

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
        val SIGN_OUT @Composable get() = stringResource(R.string.profil_sign_out)
    }

    /** M10 N4 „Profil bearbeiten“ (AndProfilBearbeiten.dc.html). */
    object ProfilBearbeiten {
        val TITLE @Composable get() = stringResource(R.string.profil_bearbeiten_title)
        val SAVE @Composable get() = stringResource(R.string.profil_bearbeiten_save)
        val PHOTO @Composable get() = stringResource(R.string.profil_bearbeiten_photo)
        val FIRST_NAME @Composable get() = stringResource(R.string.profil_bearbeiten_first_name)
        val LAST_NAME @Composable get() = stringResource(R.string.profil_bearbeiten_last_name)
        val PHONE @Composable get() = stringResource(R.string.profil_bearbeiten_phone)
        val EMAIL @Composable get() = stringResource(R.string.profil_bearbeiten_email)
        const val PHONE_VALUE = "+49 170 1234567"
        val NOTE @Composable get() = stringResource(R.string.profil_bearbeiten_note)
    }

    /** M10 N4 settings pages (AndKonto, AndBenachrichtigungen, AndDatenexport, AndHilfe .dc.html). */
    object Einstellungen {
        val KONTO @Composable get() = stringResource(R.string.einstellungen_konto)
        val KONTO_LOGIN @Composable get() = stringResource(R.string.einstellungen_konto_login)
        val KONTO_EMAIL @Composable get() = stringResource(R.string.einstellungen_konto_email)
        val KONTO_PASSWORD @Composable get() = stringResource(R.string.einstellungen_konto_password)
        val KONTO_DELETE @Composable get() = stringResource(R.string.einstellungen_konto_delete)
        val KONTO_NOTE @Composable get() = stringResource(R.string.einstellungen_konto_note)

        val NOTIFY @Composable get() = stringResource(R.string.einstellungen_notify)
        val NOTIFY_DEADLINES @Composable get() = stringResource(R.string.einstellungen_notify_deadlines)
        val NOTIFY_PROJECT @Composable get() = stringResource(R.string.einstellungen_notify_project)
        val NOTIFY_DATES @Composable get() = stringResource(R.string.einstellungen_notify_dates)
        val NOTIFY_DATES_SUB @Composable get() = stringResource(R.string.einstellungen_notify_dates_sub)
        val NOTIFY_LEAD @Composable get() = stringResource(R.string.einstellungen_notify_lead)
        val NOTIFY_LEAD_SUB @Composable get() = stringResource(R.string.einstellungen_notify_lead_sub)
        val NOTIFY_DEFECTS @Composable get() = stringResource(R.string.einstellungen_notify_defects)
        val NOTIFY_DOCS @Composable get() = stringResource(R.string.einstellungen_notify_docs)
        val NOTIFY_OFFERS @Composable get() = stringResource(R.string.einstellungen_notify_offers)
        val NOTIFY_WEEKLY @Composable get() = stringResource(R.string.einstellungen_notify_weekly)
        val NOTIFY_WEEKLY_SUB @Composable get() = stringResource(R.string.einstellungen_notify_weekly_sub)
        val NOTIFY_NOTE @Composable get() = stringResource(R.string.einstellungen_notify_note)

        val EXPORT @Composable get() = stringResource(R.string.einstellungen_export)
        val EXPORT_PROJECT @Composable get() = stringResource(R.string.einstellungen_export_project)
        val EXPORT_PARTS @Composable get() = stringResource(R.string.einstellungen_export_parts)
        val EXPORT_ROWS @Composable get() = listOf(
            Triple(stringResource(R.string.einstellungen_export_rows_1), stringResource(R.string.einstellungen_export_rows_2), BaupilotIcon.Document),
            Triple(stringResource(R.string.einstellungen_export_rows_3), stringResource(R.string.einstellungen_export_rows_4), BaupilotIcon.AlertTriangle),
            Triple(stringResource(R.string.einstellungen_export_rows_5), stringResource(R.string.einstellungen_export_rows_6), BaupilotIcon.Document),
            Triple(stringResource(R.string.einstellungen_export_rows_7), stringResource(R.string.einstellungen_export_rows_8), BaupilotIcon.Folder),
            Triple(stringResource(R.string.einstellungen_export_rows_9), stringResource(R.string.einstellungen_export_rows_10), BaupilotIcon.Archive),
        )
        val EXPORT_NOTE @Composable get() = stringResource(R.string.einstellungen_export_note)
        val EXPORT_ACTION @Composable get() = stringResource(R.string.einstellungen_export_action)

        val HELP @Composable get() = stringResource(R.string.einstellungen_help)
        val HELP_GUIDES @Composable get() = stringResource(R.string.einstellungen_help_guides)
        val HELP_FAQ @Composable get() = stringResource(R.string.einstellungen_help_faq)
        val HELP_CONTACT @Composable get() = stringResource(R.string.einstellungen_help_contact)
        /** UX-2: the one support address (confirmation by the user open). */
        val HELP_CONTACT_SUB @Composable get() = stringResource(R.string.einstellungen_help_contact_sub)
        val HELP_LEGAL @Composable get() = stringResource(R.string.einstellungen_help_legal)
        val HELP_PRIVACY @Composable get() = stringResource(R.string.einstellungen_help_privacy)
        val HELP_IMPRINT @Composable get() = stringResource(R.string.einstellungen_help_imprint)
        val HELP_NOTE @Composable get() = stringResource(R.string.einstellungen_help_note)
    }

    /** M10 N3/S4: projects (AndProjektAnlegen, AndProjektWechseln, AndMitgliedEinladen, AndLeerzustand .dc.html). */
    /** „Konto erstellen“ (AndRegistrieren.dc.html, approved by the user on 06.12.2026). */
    object Registrieren {
        val TITLE @Composable get() = stringResource(R.string.registrieren_title)
        val INTRO @Composable get() = stringResource(R.string.registrieren_intro)
        val FIRST_NAME @Composable get() = stringResource(R.string.registrieren_first_name)
        val LAST_NAME @Composable get() = stringResource(R.string.registrieren_last_name)
        val EMAIL @Composable get() = stringResource(R.string.registrieren_email)
        val PASSWORD @Composable get() = stringResource(R.string.registrieren_password)
        val PASSWORD_HINT @Composable get() = stringResource(R.string.registrieren_password_hint)
        val PRIVACY_BEFORE @Composable get() = stringResource(R.string.registrieren_privacy_before)
        val PRIVACY_LINK @Composable get() = stringResource(R.string.registrieren_privacy_link)
        val PRIVACY_AFTER @Composable get() = stringResource(R.string.registrieren_privacy_after)
        val SUBMIT @Composable get() = stringResource(R.string.registrieren_submit)
        val HAVE_ACCOUNT @Composable get() = stringResource(R.string.registrieren_have_account)
        /** The prototype's sample values (snapshots). */
        const val FIRST_VALUE = "Max"
        const val LAST_VALUE = "Mustermann"
        const val EMAIL_VALUE = "max@beispiel.de"
        const val PASSWORD_VALUE = "baupilot"
    }

    /** docs/ux-review-2-erster-start.md ES-1/ES-2, ES-5–ES-7 (AndHome, AndLogin, AndRegistrieren, AndProjektWechseln). */
    object FirstRun {
        val STEPS_TITLE @Composable get() = stringResource(R.string.first_run_steps_title)
        val HIDE @Composable get() = stringResource(R.string.first_run_hide)
        val HIDE_LABEL @Composable get() = stringResource(R.string.first_run_hide_label)
        val DONE @Composable get() = stringResource(R.string.first_run_done)
        val OPEN @Composable get() = stringResource(R.string.first_run_open)
        val STEPS @Composable get() = listOf(stringResource(R.string.first_run_steps_1), stringResource(R.string.first_run_steps_2), stringResource(R.string.first_run_steps_3), stringResource(R.string.first_run_steps_4))
        @Composable fun progress(done: Int) = stringResource(R.string.first_run_progress, done, STEPS.size)

        val EXAMPLE @Composable get() = stringResource(R.string.first_run_example)
        val EXAMPLE_BANNER @Composable get() = stringResource(R.string.first_run_example_banner)
        val CREATE_OWN @Composable get() = stringResource(R.string.first_run_create_own)
        val SHEET_SUB @Composable get() = stringResource(R.string.first_run_sheet_sub)
        val SHEET_TITLE @Composable get() = stringResource(R.string.first_run_sheet_title)
        val SHEET_ROW_SUB @Composable get() = stringResource(R.string.first_run_sheet_row_sub)
    }

    object Projekte {
        val CREATE_TITLE @Composable get() = stringResource(R.string.projekte_create_title)
        val NAME @Composable get() = stringResource(R.string.projekte_name)
        const val NAME_VALUE = "Einfamilienhaus Musterweg 12"
        val ADDRESS @Composable get() = stringResource(R.string.projekte_address)
        const val ADDRESS_VALUE = "Musterweg 12, 12345 Musterstadt"
        val START @Composable get() = stringResource(R.string.projekte_start)
        const val START_VALUE = "März 2026"

        /** UX-5: the month names of the Baubeginn dialog (not in the prototype); the field keeps „März 2026“. */
        val MONTHS = listOf("Januar", "Februar", "März", "April", "Mai", "Juni", "Juli", "August", "September", "Oktober", "November", "Dezember")
        val BUILD @Composable get() = stringResource(R.string.projekte_build)
        val BUILD_OPTIONS = listOf("Massiv", "Holz", "Fertighaus")
        /** docs/ux-review-onboarding.md OB-41b. */
        val CREATE_NOTE @Composable get() = stringResource(R.string.projekte_create_note)

        val LIST_TITLE @Composable get() = stringResource(R.string.projekte_list_title)
        val MINE @Composable get() = stringResource(R.string.projekte_mine)
        val INVITES @Composable get() = stringResource(R.string.projekte_invites)
        val PROJECTS @Composable get() = listOf(
            stringResource(R.string.projekte_projects_1) to stringResource(R.string.projekte_projects_2),
            stringResource(R.string.projekte_projects_3) to stringResource(R.string.projekte_projects_4),
            stringResource(R.string.projekte_projects_5) to stringResource(R.string.projekte_projects_6),
        )
        val INVITE_PROJECT @Composable get() = stringResource(R.string.projekte_invite_project)
        val INVITE_SUB @Composable get() = stringResource(R.string.projekte_invite_sub)
        val ACCEPT @Composable get() = stringResource(R.string.projekte_accept)
        val NEW @Composable get() = stringResource(R.string.projekte_new)

        /** UX-Review 2 NV-7: the sheet's label and its line „3 Bauvorhaben, eines aktiv“. */
        val SHEET_LABEL @Composable get() = stringResource(R.string.projekte_sheet_label)
        @Composable fun count(projects: Int): String = stringResource(R.string.projekte_count, projects)

        val INVITE_TITLE @Composable get() = stringResource(R.string.projekte_invite_title)
        val SEND @Composable get() = stringResource(R.string.projekte_send)
        val EMAIL @Composable get() = stringResource(R.string.projekte_email)
        const val EMAIL_VALUE = "anna.berger@example.com"
        val ROLE @Composable get() = stringResource(R.string.projekte_role)
        val ROLES @Composable get() = listOf(stringResource(R.string.projekte_roles_1), stringResource(R.string.projekte_roles_2), stringResource(R.string.projekte_roles_3))

        /** docs/ux-review-rollen.md RO-24f: what the chosen role of [ROLES] may do. */
        val ROLE_LINES @Composable get() = listOf(
            stringResource(R.string.projekte_role_lines_1),
            stringResource(R.string.projekte_role_lines_2),
            stringResource(R.string.projekte_role_lines_3),
        )
        val INVITE_NOTE @Composable get() = stringResource(R.string.projekte_invite_note)
        val MEMBERS @Composable get() = stringResource(R.string.projekte_members)
        val MEMBER_ROWS @Composable get() = listOf(
            Triple(stringResource(R.string.projekte_member_rows_1), stringResource(R.string.projekte_member_rows_2), BaupilotIcon.User),
            Triple(stringResource(R.string.projekte_member_rows_3), stringResource(R.string.projekte_member_rows_4), BaupilotIcon.User),
            Triple(stringResource(R.string.projekte_member_rows_5), stringResource(R.string.projekte_member_rows_6), BaupilotIcon.Building),
            Triple(stringResource(R.string.projekte_member_rows_7), stringResource(R.string.projekte_member_rows_8), BaupilotIcon.Mail),
        )
        val PENDING @Composable get() = stringResource(R.string.projekte_pending)

        val EMPTY_TITLE @Composable get() = stringResource(R.string.projekte_empty_title)
        val EMPTY_TEXT @Composable get() = stringResource(R.string.projekte_empty_text)
        val SIGN_OUT @Composable get() = stringResource(R.string.projekte_sign_out)
    }

    /** docs/haus-fragen.md: AndHausFragen.dc.html (screen 65) and AndZeitplanVorschau.dc.html (screen 66). */
    object HouseQuestions {
        /** UX-34: the leading control on question 1 (it leaves the flow, like „Überspringen“). */
        val LATER @Composable get() = stringResource(R.string.house_questions_later)
        val SKIP @Composable get() = stringResource(R.string.house_questions_skip)
        @Composable fun progress(step: Int, total: Int) = stringResource(R.string.house_questions_progress, step, total)
        val NEXT @Composable get() = stringResource(R.string.house_questions_next)
        val SHOW_PLAN @Composable get() = stringResource(R.string.house_questions_show_plan)

        class Question(val title: String, val sub: String, val options: List<Pair<String, String>>)

        val QUESTIONS @Composable get() = listOf(
            Question(
                stringResource(R.string.house_questions_q1_title), stringResource(R.string.house_questions_q1_sub),
                listOf(
                    stringResource(R.string.house_questions_q1_option1) to stringResource(R.string.house_questions_q1_option1_sub),
                    stringResource(R.string.house_questions_q1_option2) to stringResource(R.string.house_questions_q1_option2_sub),
                    stringResource(R.string.house_questions_q1_option3) to stringResource(R.string.house_questions_q1_option3_sub),
                ),
            ),
            Question(
                stringResource(R.string.house_questions_q2_title),
                stringResource(R.string.house_questions_q2_sub),
                listOf(
                    stringResource(R.string.house_questions_q2_option1) to stringResource(R.string.house_questions_q2_option1_sub),
                    stringResource(R.string.house_questions_q2_option2) to stringResource(R.string.house_questions_q2_option2_sub),
                    stringResource(R.string.house_questions_q2_option3) to stringResource(R.string.house_questions_q2_option3_sub),
                ),
            ),
            Question(
                stringResource(R.string.house_questions_q3_title), stringResource(R.string.house_questions_q3_sub),
                listOf(
                    stringResource(R.string.house_questions_q3_option1) to stringResource(R.string.house_questions_q3_option1_sub),
                    stringResource(R.string.house_questions_q3_option2) to stringResource(R.string.house_questions_q3_option2_sub),
                    stringResource(R.string.house_questions_q3_option3) to stringResource(R.string.house_questions_q3_option3_sub),
                ),
            ),
            Question(
                stringResource(R.string.house_questions_q4_title), stringResource(R.string.house_questions_q4_sub),
                listOf(
                    stringResource(R.string.house_questions_q4_option1) to stringResource(R.string.house_questions_q4_option1_sub),
                    stringResource(R.string.house_questions_q4_option2) to stringResource(R.string.house_questions_q4_option2_sub),
                    stringResource(R.string.house_questions_q4_option3) to stringResource(R.string.house_questions_q4_option3_sub),
                ),
            ),
            Question(
                stringResource(R.string.house_questions_q5_title),
                stringResource(R.string.house_questions_q5_sub),
                emptyList(),
            ),
            // docs/ux-review-2-felder.md FE-1/FE-2: questions 6 and 7, each a month field.
            Question(
                stringResource(R.string.house_questions_q6_title),
                stringResource(R.string.house_questions_q6_sub),
                emptyList(),
            ),
            Question(stringResource(R.string.house_questions_q7_title), stringResource(R.string.house_questions_q7_sub), emptyList()),
        )

        /** FE-1/FE-2: the month fields of questions 6 and 7 and their empty value. */
        val START @Composable get() = stringResource(R.string.house_questions_start)
        val MOVE_IN @Composable get() = stringResource(R.string.house_questions_move_in)
        val PICK_MONTH @Composable get() = stringResource(R.string.house_questions_pick_month)

        /** Question 5: the subtitle per row of [de.baupilot.app.HouseQuestions.EXTRAS]. */
        val EXTRA_SUBS @Composable get() = listOf(
            stringResource(R.string.house_questions_extra_subs_1), stringResource(R.string.house_questions_extra_subs_2),
            stringResource(R.string.house_questions_extra_subs_3), stringResource(R.string.house_questions_extra_subs_4),
            stringResource(R.string.house_questions_extra_subs_5), stringResource(R.string.house_questions_extra_subs_6),
            stringResource(R.string.house_questions_extra_subs_7), stringResource(R.string.house_questions_extra_subs_8),
            stringResource(R.string.house_questions_extra_subs_9),
        )

        /** VORLÄUFIG (docs/ux-review-4.md) UX4-A: „Wie weit baut Ihr Hausanbieter aus?“ (Fertighaus, asked first). */
        val PREFAB @Composable get() = Question(
            stringResource(R.string.house_questions_q9_title), stringResource(R.string.house_questions_q9_sub),
            listOf(
                stringResource(R.string.house_questions_q9_option1) to stringResource(R.string.house_questions_q9_option1_sub),
                stringResource(R.string.house_questions_q9_option2) to stringResource(R.string.house_questions_q9_option2_sub),
                stringResource(R.string.house_questions_q9_option3) to stringResource(R.string.house_questions_q9_option3_sub),
                stringResource(R.string.house_questions_q9_option4) to stringResource(R.string.house_questions_q9_option4_sub),
                stringResource(R.string.house_questions_q9_option5) to stringResource(R.string.house_questions_q9_option5_sub),
            ),
        )
        val SEGMENTS @Composable get() = listOf(stringResource(R.string.house_questions_segments_1), stringResource(R.string.house_questions_segments_2), stringResource(R.string.house_questions_segments_3))

        /** The prototype's sample (renderVals): question 1 with „Nein, auf Bodenplatte“. */
        const val SAMPLE_STEP = 1
        const val SAMPLE_PICK = 1

        val PLAN_TITLE @Composable get() = stringResource(R.string.house_questions_plan_title)
        fun planSub(trades: Int, optional: Int) = if (optional == 0) "$trades Gewerke" else "$trades Gewerke · davon $optional optional"
        val OPTIONAL @Composable get() = stringResource(R.string.house_questions_optional)
        val REMOVED @Composable get() = stringResource(R.string.house_questions_removed)
        val PLAN_NOTE @Composable get() = stringResource(R.string.house_questions_plan_note)
        val APPLY @Composable get() = stringResource(R.string.house_questions_apply)

        /** UX-33: the button while the plan is written (inert, 40 %). */
        val APPLYING @Composable get() = stringResource(R.string.house_questions_applying)

        /** UX-33: „Zeitplan übernehmen“ failed (the write was refused or threw). */
        val APPLY_FAILED @Composable get() = stringResource(R.string.house_questions_apply_failed)
        val RETRY @Composable get() = stringResource(R.string.house_questions_retry)

        /** docs/ux-review-onboarding.md OB-36: question 6 (no subtitle in the spec). */
        val PROGRESS_TITLE @Composable get() = stringResource(R.string.house_questions_progress_title)
        val NOT_BEGUN @Composable get() = stringResource(R.string.house_questions_not_begun)
        val RUNNING_NOW @Composable get() = stringResource(R.string.house_questions_running_now)

        /** OB-39: the choice per row of screen 66 and „+ Gewerk“. */
        val CHOOSE_FIXED @Composable get() = stringResource(R.string.house_questions_choose_fixed)
        val CHOOSE_OPTIONAL @Composable get() = stringResource(R.string.house_questions_choose_optional)
        val CHOOSE_EXCLUDED @Composable get() = stringResource(R.string.house_questions_choose_excluded)
        val CANCEL @Composable get() = stringResource(R.string.house_questions_cancel)
        /** AndZeitplanVorschau (FA-7): the list row „+ Gewerk hinzufügen“; the `+` is the icon. */
        val ADD_TRADE @Composable get() = stringResource(R.string.house_questions_add_trade)

        /** OB-35a: the Zeitplan card. */
        val CARD_TITLE @Composable get() = stringResource(R.string.house_questions_card_title)
        val CARD_TEXT @Composable get() = stringResource(R.string.house_questions_card_text)
        val CARD_ANSWER @Composable get() = stringResource(R.string.house_questions_card_answer)
        val CARD_DISMISS @Composable get() = stringResource(R.string.house_questions_card_dismiss)

        /** OB-35c: the Profil row in the project's group. */
        val PROFILE_ROW @Composable get() = stringResource(R.string.house_questions_profile_row)

        /** OB-41a: screen 67 „Ihr Plan steht“ (AndPlanSteht.dc.html). */
        val DONE_TITLE @Composable get() = stringResource(R.string.house_questions_done_title)
        val DONE_TEXT @Composable get() = stringResource(R.string.house_questions_done_text)
        val DONE_ALL @Composable get() = stringResource(R.string.house_questions_done_all)
        @Composable fun doneOffers(trade: String) = stringResource(R.string.house_questions_done_offers, trade)
        val DONE_HOME @Composable get() = stringResource(R.string.house_questions_done_home)

        /** The prototype's sample of screen 67 (first open trade of the sample plan). */
        const val DONE_SAMPLE = "Rohbau"
    }

    /** docs/gewerke-verwalten.md „Gewerk hinzufügen“ (AndGewerkHinzufuegen.dc.html, screen 63) and the Zeitplan „+“. */
    object TradeNew {
        val ADD_LABEL @Composable get() = stringResource(R.string.trade_new_add_label)
        val TITLE @Composable get() = stringResource(R.string.trade_new_title)
        val ADD @Composable get() = stringResource(R.string.trade_new_add)
        val NAME @Composable get() = stringResource(R.string.trade_new_name)
        val SUGGESTIONS @Composable get() = stringResource(R.string.trade_new_suggestions)
        val AFTER @Composable get() = stringResource(R.string.trade_new_after)
        val START @Composable get() = stringResource(R.string.trade_new_start)
        val END @Composable get() = stringResource(R.string.trade_new_end)
        val OPEN @Composable get() = stringResource(R.string.trade_new_open)
        val NOTE @Composable get() = stringResource(R.string.trade_new_note)
        /** The suggestions after the deleted and the missing standard trades. */
        val EXTRA = listOf("Photovoltaik", "Trockenbau", "Bodenleger", "Gerüstbau", "Küche", "Treppe")
        /** The prototype's sample (snapshots, gallery). */
        const val SAMPLE_NAME = "Photovoltaik"
        const val SAMPLE_AFTER = "Dachdecker"
        const val SAMPLE_START = "01.12.2026"
    }

    /** M10 N5–N9 (AndVorlagen, AndBehobeneMaengel, AndAnleitung, AndDokumenteNachGewerk, AndGewerkMenue, AndTermineBearbeiten, AndFirmaHinzufuegen). */
    object M10Lists {
        val TEMPLATES @Composable get() = stringResource(R.string.m10_lists_templates)
        val TEMPLATES_SEARCH @Composable get() = stringResource(R.string.m10_lists_templates_search)
        val TEMPLATES_SECTION @Composable get() = stringResource(R.string.m10_lists_templates_section)
        val TEMPLATES_ADD @Composable get() = stringResource(R.string.m10_lists_templates_add)
        val TEMPLATE_ROWS = listOf(
            "Flügel schließt nicht dicht" to "Fenster & Türen · Fensterflügel liegt nicht umlaufend an der Dichtung an; Zugluft spürbar.",
            "Riss im Putz" to "Rohbau · Haarriss > 0,2 mm im Innenputz, Länge ca. 40 cm, über Fenstersturz.",
            "Hohlstelle Fliese" to "Fliesen · Fliese klingt beim Abklopfen hohl; Haftung prüfen, ggf. neu verlegen.",
            "Steckdose ohne Funktion" to "Elektro · Steckdose führt keine Spannung; Anschluss und Sicherung prüfen.",
            "Gefälle zu gering" to "Sanitär · Gefälle der Grundleitung unter 1 % (DIN EN 12056); Nachbesserung erforderlich.",
            "Farbunterschied an der Wand" to "Maler · Ansatz im Streiflicht sichtbar; Fläche gleichmäßig nachstreichen.",
        )

        val RESOLVED @Composable get() = stringResource(R.string.m10_lists_resolved)
        val RESOLVED_SUB @Composable get() = stringResource(R.string.m10_lists_resolved_sub)
        @Composable fun resolvedSub(total: Int, shown: Int) = stringResource(R.string.m10_lists_resolved_sub_fmt, total, shown)
        const val RESOLVED_SHOWN = 6
        val RESOLVED_ROWS @Composable get() = listOf(
            Triple(stringResource(R.string.m10_lists_resolved_rows_1), stringResource(R.string.m10_lists_resolved_rows_2), stringResource(R.string.m10_lists_resolved_rows_3)),
            Triple(stringResource(R.string.m10_lists_resolved_rows_4), stringResource(R.string.m10_lists_resolved_rows_5), stringResource(R.string.m10_lists_resolved_rows_6)),
            Triple(stringResource(R.string.m10_lists_resolved_rows_7), stringResource(R.string.m10_lists_resolved_rows_8), stringResource(R.string.m10_lists_resolved_rows_9)),
            Triple(stringResource(R.string.m10_lists_resolved_rows_10), stringResource(R.string.m10_lists_resolved_rows_11), stringResource(R.string.m10_lists_resolved_rows_12)),
            Triple(stringResource(R.string.m10_lists_resolved_rows_13), stringResource(R.string.m10_lists_resolved_rows_14), stringResource(R.string.m10_lists_resolved_rows_15)),
            Triple(stringResource(R.string.m10_lists_resolved_rows_16), stringResource(R.string.m10_lists_resolved_rows_17), stringResource(R.string.m10_lists_resolved_rows_18)),
        )

        val GUIDE @Composable get() = stringResource(R.string.m10_lists_guide)
        val GUIDE_SUB @Composable get() = stringResource(R.string.m10_lists_guide_sub)
        val GUIDE_ROWS @Composable get() = listOf(
            stringResource(R.string.m10_lists_guide_rows_1) to stringResource(R.string.m10_lists_guide_rows_2),
            stringResource(R.string.m10_lists_guide_rows_3) to stringResource(R.string.m10_lists_guide_rows_4),
            stringResource(R.string.m10_lists_guide_rows_5) to stringResource(R.string.m10_lists_guide_rows_6),
            stringResource(R.string.m10_lists_guide_rows_7) to stringResource(R.string.m10_lists_guide_rows_8),
            stringResource(R.string.m10_lists_guide_rows_9) to stringResource(R.string.m10_lists_guide_rows_10),
            stringResource(R.string.m10_lists_guide_rows_11) to stringResource(R.string.m10_lists_guide_rows_12),
        )
        val GUIDE_NOTE @Composable get() = stringResource(R.string.m10_lists_guide_note)

        val BY_TRADE @Composable get() = stringResource(R.string.m10_lists_by_trade)
        val BY_TRADE_SUB @Composable get() = stringResource(R.string.m10_lists_by_trade_sub)
        class TradeGroup(val title: String, val count: String, val docs: List<Pair<String, String>>)
        val BY_TRADE_GROUPS @Composable get() = listOf(
            TradeGroup(stringResource(R.string.m10_lists_by_trade_groups_1), "3", listOf(stringResource(R.string.m10_lists_by_trade_groups_2) to stringResource(R.string.m10_lists_by_trade_groups_3), stringResource(R.string.m10_lists_by_trade_groups_4) to stringResource(R.string.m10_lists_by_trade_groups_5))),
            TradeGroup(stringResource(R.string.m10_lists_by_trade_groups_6), "4", listOf(stringResource(R.string.m10_lists_by_trade_groups_7) to stringResource(R.string.m10_lists_by_trade_groups_8), stringResource(R.string.m10_lists_by_trade_groups_9) to stringResource(R.string.m10_lists_by_trade_groups_10))),
            TradeGroup(stringResource(R.string.m10_lists_by_trade_groups_11), "2", listOf(stringResource(R.string.m10_lists_by_trade_groups_12) to stringResource(R.string.m10_lists_by_trade_groups_13))),
        )
        @Composable fun all(count: String) = stringResource(R.string.m10_lists_all, count)

        /** AndGewerkMenue.dc.html: first row; docs/gewerk-erledigt.md (GE-D2) for a done trade. */
        val MENU_DONE @Composable get() = stringResource(R.string.m10_lists_menu_done)
        val MENU_REOPEN @Composable get() = stringResource(R.string.m10_lists_menu_reopen)
        /** docs/eigenleistung.md: second row, „bearbeiten“ once the trade is an Eigenleistung. */
        val MENU_SELF @Composable get() = stringResource(R.string.m10_lists_menu_self)
        val MENU_SELF_EDIT @Composable get() = stringResource(R.string.m10_lists_menu_self_edit)
        /** docs/haus-fragen.md: third row, „Fest einplanen“ for an optional trade. */
        val MENU_OPTIONAL @Composable get() = stringResource(R.string.m10_lists_menu_optional)
        val MENU_FIXED @Composable get() = stringResource(R.string.m10_lists_menu_fixed)
        val MENU_DATES @Composable get() = stringResource(R.string.m10_lists_menu_dates)
        val MENU_FIRM @Composable get() = stringResource(R.string.m10_lists_menu_firm)
        /** docs/ux-review-4.md UX4-A: the firm row of a trade „über Hausanbieter“. */
        val MENU_PROVIDER @Composable get() = stringResource(R.string.m10_lists_menu_provider)
        val MENU_DELETE @Composable get() = stringResource(R.string.m10_lists_menu_delete)

        val DATES_TITLE @Composable get() = stringResource(R.string.m10_lists_dates_title)
        @Composable fun datesTitle(trade: String) = stringResource(R.string.m10_lists_dates_title_fmt, trade)
        val SAVE @Composable get() = stringResource(R.string.m10_lists_save)
        val DATES @Composable get() = listOf(stringResource(R.string.m10_lists_dates_1) to "11.01.2027", stringResource(R.string.m10_lists_dates_2) to "22.01.2027", stringResource(R.string.m10_lists_dates_3) to "25.01.2027")
        val DATES_SCHEDULE @Composable get() = stringResource(R.string.m10_lists_dates_schedule)
        val DATES_REMIND @Composable get() = stringResource(R.string.m10_lists_dates_remind)
        val DATES_NOTE @Composable get() = stringResource(R.string.m10_lists_dates_note)

        val FIRM_TITLE @Composable get() = stringResource(R.string.m10_lists_firm_title)
        val FIRM_FIELDS @Composable get() = listOf(
            stringResource(R.string.m10_lists_firm_fields_1) to stringResource(R.string.m10_lists_firm_fields_2), stringResource(R.string.m10_lists_firm_fields_3) to stringResource(R.string.m10_lists_firm_fields_4),
            stringResource(R.string.m10_lists_firm_fields_5) to stringResource(R.string.m10_lists_firm_fields_6), stringResource(R.string.m10_lists_firm_fields_7) to "+49 30 1234567",
        )
        val FIRM_TRADE @Composable get() = stringResource(R.string.m10_lists_firm_trade)
        val FIRM_TRADES @Composable get() = listOf(stringResource(R.string.m10_lists_firm_trades_1), stringResource(R.string.m10_lists_firm_trades_2), stringResource(R.string.m10_lists_firm_trades_3))
        val FIRM_NOTE @Composable get() = stringResource(R.string.m10_lists_firm_note)
        /** UX4-A: screen 49 for the Hausanbieter. */
        val PROVIDER_TITLE @Composable get() = stringResource(R.string.m10_lists_provider_title)
        val PROVIDER_NOTE @Composable get() = stringResource(R.string.m10_lists_provider_note)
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
        val CLOSE @Composable get() = stringResource(R.string.abn_pruefung_close)
    }

    object AbnMangel {
        /** AndAbnMangel.dc.html:19, the aria label of the cancel link */
        val CANCEL @Composable get() = stringResource(R.string.abn_mangel_cancel)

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
        val STATE_EMPTY @Composable get() = stringResource(R.string.signature_state_empty)

        // M7 D11, no prototype text (role=img); state for VoiceOver/TalkBack
        val STATE_SIGNED @Composable get() = stringResource(R.string.signature_state_signed)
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
        val TARGET_PREFIX @Composable get() = stringResource(R.string.rohbau_masse_target_prefix)

        /** AndRohbauMasse.dc.html:39, the minus sign is U+2212. */
        const val DECREMENT_GLYPH = "−"

        /** AndRohbauMasse.dc.html:41 */
        const val INCREMENT_GLYPH = "+"

        /** AndRohbauMasse.dc.html:39: the aria label of the minus button, the dimension label is the argument. */
        val DECREMENT_ARIA_FORMAT @Composable get() = stringResource(R.string.rohbau_masse_decrement_aria_format)

        /** AndRohbauMasse.dc.html:41: the aria label of the plus button, the dimension label is the argument. */
        val INCREMENT_ARIA_FORMAT @Composable get() = stringResource(R.string.rohbau_masse_increment_aria_format)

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
        val DECREMENT_ARIA_FORMAT @Composable get() = stringResource(R.string.san_gefaelle_decrement_aria_format)

        /** AndSanGefaelle.dc.html:48: the aria label of the plus button, the label is the argument. */
        val INCREMENT_ARIA_FORMAT @Composable get() = stringResource(R.string.san_gefaelle_increment_aria_format)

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
        val OPTIONAL @Composable get() = stringResource(R.string.messschritt_optional)
        @Composable fun day(n: Int) = stringResource(R.string.messschritt_day, n)
        @Composable fun addDay(n: Int) = stringResource(R.string.messschritt_add_day, n)
    }

    /** docs/kosten-endpreis.md: Kosten, Ausgabe hinzufügen, Budget, Endpreis eintragen (And*.dc.html, screens 53–56). */
    object Costs {
        /** AndHome.dc.html:42: the phase card's row. */
        val HOME_ROW @Composable get() = stringResource(R.string.costs_home_row)
        fun paidLabel(cents: Long) = "${de.baupilot.data.CostModel.sum(cents)} bezahlt"

        // AndKosten.dc.html
        val TITLE @Composable get() = stringResource(R.string.costs_title)
        val BUDGET @Composable get() = stringResource(R.string.costs_budget)
        val EDIT @Composable get() = stringResource(R.string.costs_edit)
        /** FI (spec): without any Geldquelle the card asks for one instead of the sum and the buffer. */
        val ENTER_BUDGET @Composable get() = stringResource(R.string.costs_enter_budget)
        val PAID @Composable get() = stringResource(R.string.costs_paid)
        val OPEN @Composable get() = stringResource(R.string.costs_open)
        val CHEAPEST @Composable get() = stringResource(R.string.costs_cheapest)
        val FORECAST @Composable get() = stringResource(R.string.costs_forecast)

        /** docs/ux-review-onboarding.md OB-40: „Optional, nicht eingerechnet: Photovoltaik ab 12.400 €, Küche“. */
        fun optionalLine(trades: List<Pair<String, String?>>): String =
            "Optional, nicht eingerechnet: " + trades.joinToString(", ") { (name, from) -> if (from == null) name else "$name ab $from" }
        val BUFFER @Composable get() = stringResource(R.string.costs_buffer)
        val TRADES @Composable get() = stringResource(R.string.costs_trades)
        val EXPENSES @Composable get() = stringResource(R.string.costs_expenses)
        val ADD @Composable get() = stringResource(R.string.costs_add) // FA-7
        val BADGE_OPEN @Composable get() = stringResource(R.string.costs_badge_open)
        val BADGE_FORECAST @Composable get() = stringResource(R.string.costs_badge_forecast)
        val BADGE_MISSING @Composable get() = stringResource(R.string.costs_badge_missing)
        val SUB_OPEN @Composable get() = stringResource(R.string.costs_sub_open)
        val SUB_MISSING @Composable get() = stringResource(R.string.costs_sub_missing)
        const val NO_VALUE = "–"
        @Composable fun subPaid(offer: String?) =
            if (offer == null) stringResource(R.string.costs_sub_paid) else stringResource(R.string.costs_sub_paid_offer, offer)
        @Composable fun subForecast(count: Int) = stringResource(if (count == 1) R.string.costs_sub_forecast_one else R.string.costs_sub_forecast_other, count)

        /** The hint under the card; `null` when there is nothing to say. */
        @Composable fun note(missing: List<String>, extra: String?, more: Boolean): String? {
            val parts = listOfNotNull(
                missing.takeIf { it.isNotEmpty() }?.let { stringResource(R.string.costs_note_missing, it.joinToString(", ")) },
                extra?.let { stringResource(if (more) R.string.costs_note_more else R.string.costs_note_less, it) },
            )
            return parts.takeIf { it.isNotEmpty() }?.joinToString(" ")
        }

        // AndAusgabe.dc.html
        val EXPENSE_TITLE @Composable get() = stringResource(R.string.costs_expense_title)
        /** KO: the same form edits an existing expense. */
        val EXPENSE_EDIT_TITLE @Composable get() = stringResource(R.string.costs_expense_edit_title)
        val SAVE @Composable get() = stringResource(R.string.costs_save)
        val DELETE @Composable get() = stringResource(R.string.costs_delete)
        val FIELD_TITLE @Composable get() = stringResource(R.string.costs_field_title)
        val FIELD_VENDOR @Composable get() = stringResource(R.string.costs_field_vendor)
        val FIELD_AMOUNT @Composable get() = stringResource(R.string.costs_field_amount)
        val FIELD_DATE @Composable get() = stringResource(R.string.costs_field_date)
        val TRADE @Composable get() = stringResource(R.string.costs_trade)
        val TRADE_SUB @Composable get() = stringResource(R.string.costs_trade_sub)
        val NO_TRADE @Composable get() = stringResource(R.string.costs_no_trade)
        val EXPENSE_NOTE @Composable get() = stringResource(R.string.costs_expense_note)

        /** docs/ux-review-2-scannen.md SC-4 (AndAusgabe.dc.html:52-63). */
        val RECEIPT_ADD @Composable get() = stringResource(R.string.costs_receipt_add)
        val RECEIPT_REMOVE @Composable get() = stringResource(R.string.costs_receipt_remove)
        val RECEIPT_PREFIX @Composable get() = stringResource(R.string.costs_receipt_prefix)
        @Composable fun receiptOpen(title: String) = stringResource(R.string.costs_receipt_open, title)
        /** The prototype's sample (snapshots only). */
        val EXPENSE_SAMPLE = listOf("Fliesenkleber und Silikon", "Bauhaus", "86,40 €", "12.12.2026")
        const val EXPENSE_SAMPLE_TRADE = "tiles"

        // AndBudget.dc.html (docs/finanzierung.md, screen 56 „Finanzierung“)
        val FUNDING_TITLE @Composable get() = stringResource(R.string.costs_funding_title)
        const val COMMITTED = "Zugesagt"
        const val PLANNED = "Geplant"
        val NOT_DRAWN @Composable get() = stringResource(R.string.costs_not_drawn)
        val OWN_LEFT @Composable get() = stringResource(R.string.costs_own_left)
        val SOURCES @Composable get() = stringResource(R.string.costs_sources)
        val FUNDING_HINT @Composable get() = stringResource(R.string.costs_funding_hint)
        val BUDGET_NOTE @Composable get() = stringResource(R.string.costs_budget_note)
        val SOURCE_ADD @Composable get() = stringResource(R.string.costs_source_add) // FA-7
        /** FI (spec): own money used up while a loan is not drawn yet. */
        val LOAN_NEXT @Composable get() = stringResource(R.string.costs_loan_next)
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
        val WITH_PLANNED @Composable get() = stringResource(R.string.costs_with_planned)
        /** FI (spec): a negative buffer. */
        val GAP @Composable get() = stringResource(R.string.costs_gap)
        val RESERVE @Composable get() = stringResource(R.string.costs_reserve)
        fun interest(date: String, title: String, started: Boolean) = "${if (started) "Seit" else "Ab"} $date Bereitstellungszinsen für $title"

        // AndGeldquelle.dc.html (screen 64)
        val SOURCE_TITLE @Composable get() = stringResource(R.string.costs_source_title)
        val KIND_LABELS @Composable get() = linkedMapOf(
            "own" to stringResource(R.string.costs_kind_labels_1), "loan" to stringResource(R.string.costs_kind_labels_2), "kfw" to stringResource(R.string.costs_kind_labels_3),
            "grant" to stringResource(R.string.costs_kind_labels_4), "private" to stringResource(R.string.costs_kind_labels_5), "other" to stringResource(R.string.costs_kind_labels_6),
        )
        val SUGGESTIONS @Composable get() = mapOf(
            "own" to listOf(stringResource(R.string.costs_suggestions_1), stringResource(R.string.costs_suggestions_2), stringResource(R.string.costs_suggestions_3)),
            "loan" to listOf(stringResource(R.string.costs_suggestions_4), stringResource(R.string.costs_suggestions_5), stringResource(R.string.costs_suggestions_6)),
            "kfw" to listOf(stringResource(R.string.costs_suggestions_7), stringResource(R.string.costs_suggestions_8), stringResource(R.string.costs_suggestions_9)),
            "grant" to listOf(stringResource(R.string.costs_suggestions_10), stringResource(R.string.costs_suggestions_11)),
            "private" to listOf(stringResource(R.string.costs_suggestions_12), stringResource(R.string.costs_suggestions_13)),
            "other" to listOf(stringResource(R.string.costs_suggestions_14), stringResource(R.string.costs_suggestions_15)),
        )
        val FIELD_SOURCE @Composable get() = stringResource(R.string.costs_field_source)
        val COMMITMENT @Composable get() = stringResource(R.string.costs_commitment)
        val FIELD_DRAWN @Composable get() = stringResource(R.string.costs_field_drawn)
        val FIELD_INTEREST @Composable get() = stringResource(R.string.costs_field_interest)
        val FIELD_FREE_UNTIL @Composable get() = stringResource(R.string.costs_field_free_until)
        val SOURCE_NOTE @Composable get() = stringResource(R.string.costs_source_note)
        /** The 64 snapshot: the prototype's sample (Bankdarlehen, Sparkasse). */
        val SOURCE_SAMPLE = listOf("Sparkasse Baudarlehen", "380.000 €", "0 €", "3,45 %", "15.02.2027")
        /** What the snapshots count as today (FI-D5). */
        val SAMPLE_TODAY: java.time.LocalDate = java.time.LocalDate.of(2026, 12, 23)

        // AndEndpreis.dc.html
        val FINAL_TITLE @Composable get() = stringResource(R.string.costs_final_title)
        val FINAL_FIELD @Composable get() = stringResource(R.string.costs_final_field)
        val FINAL_SAVE @Composable get() = stringResource(R.string.costs_final_save)
        val FINAL_LATER @Composable get() = stringResource(R.string.costs_final_later)
        /** The prototype's typed value (snapshots only). */
        const val FINAL_SAMPLE = "37.450,00 €"
        @Composable fun finalQuestion(firm: String?, trade: String) =
            if (firm == null) stringResource(R.string.costs_final_question, trade) else stringResource(R.string.costs_final_question_firm, firm, trade)
        @Composable fun prefilledFromOrder(price: String) = stringResource(R.string.costs_prefilled_from_order, price)
        @Composable fun prefilledFromCheapest(price: String) = stringResource(R.string.costs_prefilled_from_cheapest, price)
        @Composable fun offerWas(price: String) = stringResource(R.string.costs_offer_was, price)
        @Composable fun finalDelta(amount: String, more: Boolean) =
            stringResource(if (more) R.string.costs_final_delta_more else R.string.costs_final_delta_less, amount)

        // docs/eigenleistung.md: Kosten rows, screen 57 (AndEigenleistung) and 58 (AndGewerkEigen).
        val SELF_OPEN @Composable get() = stringResource(R.string.costs_self_open)
        val BADGE_SELF @Composable get() = stringResource(R.string.costs_badge_self)
        @Composable fun subSelf(material: String, estimate: String?) =
            if (estimate == null) stringResource(R.string.costs_sub_self, material) else stringResource(R.string.costs_sub_self_estimate, material, estimate)
        @Composable fun selfTitle(trade: String) = stringResource(R.string.costs_self_title, trade)
        val SELF_SWITCH @Composable get() = stringResource(R.string.costs_self_switch)
        val SELF_SWITCH_SUB @Composable get() = stringResource(R.string.costs_self_switch_sub)
        val SELF_ESTIMATE @Composable get() = stringResource(R.string.costs_self_estimate)
        val SELF_ESTIMATE_HELP @Composable get() = stringResource(R.string.costs_self_estimate_help)
        @Composable fun selfNote(trade: String) =
            stringResource(R.string.costs_self_note, trade)
        const val SELF_SAMPLE_TRADE = "Maler"
        const val SELF_SAMPLE_ESTIMATE = "3.500 €"
        const val SELF_SAMPLE_WINDOW = "KW 30–32"
        val SELF_CHIP @Composable get() = stringResource(R.string.costs_self_chip)
        val FACT_WINDOW @Composable get() = stringResource(R.string.costs_fact_window)
        val FACT_MATERIAL @Composable get() = stringResource(R.string.costs_fact_material)
        val FACT_ESTIMATE @Composable get() = stringResource(R.string.costs_fact_estimate)
        val MATERIAL @Composable get() = stringResource(R.string.costs_material)
        @Composable fun materialProgress(percent: Int, estimate: String) = stringResource(R.string.costs_material_progress, percent, estimate)
        val MATERIAL_ADD @Composable get() = stringResource(R.string.costs_material_add)
        val ATTACH @Composable get() = stringResource(R.string.costs_attach)
        val STEPS @Composable get() = listOf(stringResource(R.string.costs_steps_1), stringResource(R.string.costs_steps_2), stringResource(R.string.costs_steps_3))
        val STEPS_TITLE @Composable get() = stringResource(R.string.costs_steps_title)

        // docs/abschlagszahlungen.md: Kosten rows, screen 61 (AndAbschlaege), 62 (AndAbschlag), 55 (AndEndpreis).
        @Composable fun subPayments(paid: Int, all: Int) = stringResource(R.string.costs_sub_payments, paid, all)
        @Composable fun badgePaid(percent: String) = stringResource(R.string.costs_badge_paid, percent)
        @Composable fun paymentsSubtitle(firm: String?, award: String) = listOfNotNull(firm, stringResource(R.string.costs_payments_subtitle, award)).joinToString(" · ")
        val PAID_SO_FAR @Composable get() = stringResource(R.string.costs_paid_so_far)
        @Composable fun paidShare(percent: String, paid: Int, all: Int) = stringResource(R.string.costs_paid_share, percent, paid, all)
        val STILL_OPEN @Composable get() = stringResource(R.string.costs_still_open)
        val PAYMENTS @Composable get() = stringResource(R.string.costs_payments)
        @Composable fun planned(percent: String) = stringResource(R.string.costs_planned_fmt, percent)
        @Composable fun paymentSub(share: String, paidAt: String?, dueAt: String? = null) = when {
            paidAt != null -> stringResource(R.string.costs_payment_sub_paid, share, paidAt)
            // FE-4: an open installment with a due date names it.
            dueAt != null -> stringResource(R.string.costs_payment_sub_due, share, dueAt)
            else -> stringResource(R.string.costs_payment_sub_open, share)
        }
        /** AZ-A (Claude): a fixed amount names itself instead of a share. */
        val FIXED_SHARE @Composable get() = stringResource(R.string.costs_fixed_share)
        val FINAL_ROW @Composable get() = stringResource(R.string.costs_final_row)
        val FINAL_ROW_SUB @Composable get() = stringResource(R.string.costs_final_row_sub)
        /** AZ-A (Claude): with a final price the row shows the final payment. */
        @Composable fun finalRowSub(rest: String) = stringResource(R.string.costs_final_row_sub_fmt, rest)
        val PAYMENTS_NOTE @Composable get() = stringResource(R.string.costs_payments_note)
        val PAYMENT_ADD @Composable get() = stringResource(R.string.costs_payment_add) // FA-7
        val PAYMENT_TITLE @Composable get() = stringResource(R.string.costs_payment_title)
        val PAYMENT_FIELD @Composable get() = stringResource(R.string.costs_payment_field)
        val PAYMENT_CHIPS @Composable get() = listOf(stringResource(R.string.costs_payment_chips_1), stringResource(R.string.costs_payment_chips_2), stringResource(R.string.costs_payment_chips_3), stringResource(R.string.costs_payment_chips_4))
        val PAYMENT_AS @Composable get() = stringResource(R.string.costs_payment_as)
        val MODE_PERCENT @Composable get() = stringResource(R.string.costs_mode_percent)
        val MODE_FIXED @Composable get() = stringResource(R.string.costs_mode_fixed)
        val FIELD_SHARE @Composable get() = stringResource(R.string.costs_field_share)
        @Composable fun shareOf(amount: String, award: String, firm: String?) =
            stringResource(R.string.costs_share_of_1, amount, award) + (firm?.let { stringResource(R.string.costs_share_of_2, it) } ?: "")
        /** AZ-A (Claude): the over-100 % hint of the form (docs/abschlagszahlungen.md, Rechenregeln). */
        @Composable fun overPlanned(percent: String) = stringResource(R.string.costs_over_planned, percent)
        val PAID_SWITCH @Composable get() = stringResource(R.string.costs_paid_switch)
        val PAID_SWITCH_SUB @Composable get() = stringResource(R.string.costs_paid_switch_sub)
        val PAID_AT @Composable get() = stringResource(R.string.costs_paid_at)
        /** docs/ux-review-2-felder.md FE-4: the optional due date. */
        val DUE_AT @Composable get() = stringResource(R.string.costs_due_at)
        val PAYMENT_NOTE @Composable get() = stringResource(R.string.costs_payment_note)
        @Composable fun alreadyPaid(count: Int) = stringResource(if (count == 1) R.string.costs_already_paid_one else R.string.costs_already_paid_other, count)
        val FINAL_PAYMENT @Composable get() = stringResource(R.string.costs_final_payment)

        // docs/rechnungen.md: screen 56 (AndBudget), 61/62 changes, 71 (AndRechnungPruefen), 72 (AndBezahltAus).
        val SAVED_INTEREST @Composable get() = stringResource(R.string.costs_saved_interest)
        fun perYear(amount: String) = "$amount im Jahr"
        /** Screen 61: the split's groups („Eigenkapital + Darlehen“) and the assigned invoice. */
        val GROUP_OWN @Composable get() = stringResource(R.string.costs_group_own)
        val GROUP_LOAN @Composable get() = stringResource(R.string.costs_group_loan)
        val GROUP_OTHER @Composable get() = stringResource(R.string.costs_group_other)
        @Composable fun invoiceSub(amount: String) = stringResource(R.string.costs_invoice_sub, amount)
        val PAID_FROM @Composable get() = stringResource(R.string.costs_paid_from)
        val NOT_SPLIT @Composable get() = stringResource(R.string.costs_not_split)
        val INVOICE_TITLE @Composable get() = stringResource(R.string.costs_invoice_title)
        val INVOICE_AMOUNT @Composable get() = stringResource(R.string.costs_invoice_amount)
        val READ_NOTE @Composable get() = stringResource(R.string.costs_read_note)
        val BELONGS_TO @Composable get() = stringResource(R.string.costs_belongs_to)
        fun paymentChip(title: String, amount: String) = "$title · $amount"
        val FINAL_INVOICE @Composable get() = stringResource(R.string.costs_final_invoice)
        val NEW_PAYMENT @Composable get() = stringResource(R.string.costs_new_payment)
        val CHECK @Composable get() = stringResource(R.string.costs_check)
        val ADDENDUM @Composable get() = stringResource(R.string.costs_addendum)
        val MARK_PAID @Composable get() = stringResource(R.string.costs_mark_paid)
        val SAVE_ONLY @Composable get() = stringResource(R.string.costs_save_only)
        val PAY_TITLE @Composable get() = stringResource(R.string.costs_pay_title)
        val SOURCES_TITLE @Composable get() = stringResource(R.string.costs_sources_title)
        @Composable fun leftOwn(amount: String) = stringResource(R.string.costs_left_own, amount)
        @Composable fun leftLoan(amount: String) = stringResource(R.string.costs_left_loan, amount)
        val DISTRIBUTED @Composable get() = stringResource(R.string.costs_distributed)
        @Composable fun distributed(sum: String, of: String) = stringResource(R.string.costs_distributed_fmt, sum, of)
        @Composable fun toDistribute(amount: String) = stringResource(R.string.costs_to_distribute, amount)
        @Composable fun overDistributed(amount: String) = stringResource(R.string.costs_over_distributed, amount)
        @Composable fun saving(own: String, saved: String, loan: String, rate: String) =
            stringResource(R.string.costs_saving, own, saved, loan, rate)
        val NO_SOURCES @Composable get() = stringResource(R.string.costs_no_sources)
        val SAVE_PAID @Composable get() = stringResource(R.string.costs_save_paid)
        val CANCEL @Composable get() = stringResource(R.string.costs_cancel)
        val MARK_OPEN @Composable get() = stringResource(R.string.costs_mark_open)
        /** What screen 72 counts as today in the snapshots (prototype 72: 26.12.2026). */
        val PAY_SAMPLE_TODAY: java.time.LocalDate = java.time.LocalDate.of(2026, 12, 26)
        /** The firm the 71 snapshot shows as read from the demo invoice's PDF (RE-D10). */
        const val INVOICE_SAMPLE_FIRM = "Fensterbau Weber"
    }
}
