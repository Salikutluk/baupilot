package de.baupilot.snapshot

import de.baupilot.app.AppNavigationState
import de.baupilot.app.AppData
import de.baupilot.app.AppRoute
import de.baupilot.app.MeasureSamples
import de.baupilot.data.InvoiceTarget
import de.baupilot.app.AppTab
import de.baupilot.app.FirmMail
import de.baupilot.app.MailPreview
import de.baupilot.app.NavigationTarget
import de.baupilot.screens.profile.SettingsPage

/** Navigation state of every screen, by reference name, in `design/screens.md` order. */
private val MESS_ROUTE = AppRoute.InspectionStep("plumbing", "slope", 1)

object ScreenCatalog {
    val all: List<Pair<String, AppNavigationState>> = listOf(
        "Login" to AppNavigationState(),
        "Home" to AppNavigationState().logIn(),
        "Zeitplan" to AppNavigationState().logIn().select(AppTab.Schedule),
        "Profil" to AppNavigationState().logIn().open(AppRoute.Profile),
        "Gewerk" to AppNavigationState().logIn().open(AppRoute.Trade("screed")),
        "Dokumente" to AppNavigationState().logIn().select(AppTab.Documents),
        "DokViewer" to AppNavigationState().logIn().select(AppTab.Documents).open(AppRoute.Document("doc-offer-wagner")),
        "Vergleich" to AppNavigationState().logIn().open(AppRoute.Trade("screed")).open(AppRoute.Compare("screed")),
        "Mitteilungen" to AppNavigationState().logIn().open(AppRoute.Notifications),
        "AbnGewerke" to AppNavigationState().logIn().select(AppTab.Inspections),
        "AbnElemente" to AppNavigationState().logIn().select(AppTab.Inspections).open(AppRoute.Inspection("windows")),
        "AbnPruefung" to AppNavigationState().logIn().select(AppTab.Inspections)
            .open(AppRoute.Inspection("windows"))
            .open(AppRoute.InspectionStep("windows", "F8", 3)),
        "AbnMangel" to AppNavigationState().logIn().select(AppTab.Inspections)
            .open(AppRoute.Inspection("windows"))
            .open(AppRoute.InspectionStep("windows", "F8", 3))
            .open(AppRoute.NewDefect),
        "AbnSignatur" to AppNavigationState().logIn().select(AppTab.Inspections)
            .open(AppRoute.Inspection("windows"))
            .open(AppRoute.SignOff("windows")),
        "AbnMaengel" to AppNavigationState().logIn().go(NavigationTarget.Defects),
        "Erd" to AppNavigationState().logIn().select(AppTab.Inspections).open(AppRoute.Inspection("earthworks")),
        "Rohbau" to AppNavigationState().logIn().select(AppTab.Inspections).open(AppRoute.Inspection("shell")),
        "RohbauMasse" to AppNavigationState().logIn().select(AppTab.Inspections).open(AppRoute.Inspection("shell"))
            .open(AppRoute.InspectionCheck("shell", "measure")),
        "Zimmerer" to AppNavigationState().logIn().select(AppTab.Inspections).open(AppRoute.Inspection("carpentry")),
        "ElUebersicht" to AppNavigationState().logIn().select(AppTab.Inspections).open(AppRoute.Inspection("electrical")),
        "ElRaum" to AppNavigationState().logIn().select(AppTab.Inspections).open(AppRoute.Inspection("electrical"))
            .open(AppRoute.InspectionRoom("electrical", "kitchen")),
        "ElVerteiler" to AppNavigationState().logIn().select(AppTab.Inspections).open(AppRoute.Inspection("electrical"))
            .open(AppRoute.InspectionCheck("electrical", "panel")),
        "ElRauchmelder" to AppNavigationState().logIn().select(AppTab.Inspections).open(AppRoute.Inspection("electrical"))
            .open(AppRoute.InspectionCheck("electrical", "smoke")),
        "SanUebersicht" to AppNavigationState().logIn().select(AppTab.Inspections).open(AppRoute.Inspection("plumbing")),
        "SanGefaelle" to AppNavigationState().logIn().select(AppTab.Inspections).open(AppRoute.Inspection("plumbing"))
            .open(AppRoute.InspectionCheckItem("plumbing", "slope", "A3")),
        "SanDruck" to AppNavigationState().logIn().select(AppTab.Inspections).open(AppRoute.Inspection("plumbing"))
            .open(AppRoute.InspectionCheck("plumbing", "pressure")),
        "SanBad" to AppNavigationState().logIn().select(AppTab.Inspections).open(AppRoute.Inspection("plumbing"))
            .open(AppRoute.InspectionRoom("plumbing", "bathUpper")),
        "EsUebersicht" to AppNavigationState().logIn().select(AppTab.Inspections).open(AppRoute.Inspection("screed")),
        "EsEbenheit" to AppNavigationState().logIn().select(AppTab.Inspections).open(AppRoute.Inspection("screed"))
            .open(AppRoute.InspectionCheck("screed", "flatness")),
        "EsBelegreife" to AppNavigationState().logIn().select(AppTab.Inspections).open(AppRoute.Inspection("screed"))
            .open(AppRoute.InspectionCheck("screed", "readiness")),
        "FlUebersicht" to AppNavigationState().logIn().select(AppTab.Inspections).open(AppRoute.Inspection("tiles")),
        "FlBad" to AppNavigationState().logIn().select(AppTab.Inspections).open(AppRoute.Inspection("tiles"))
            .open(AppRoute.InspectionRoom("tiles", "bath")),
        "MaUebersicht" to AppNavigationState().logIn().select(AppTab.Inspections).open(AppRoute.Inspection("painting")),
        "MaRaum" to AppNavigationState().logIn().select(AppTab.Inspections).open(AppRoute.Inspection("painting"))
            .open(AppRoute.InspectionRoom("painting", "living")),
    )

    private val INVOICE = AppNavigationState().logIn().select(AppTab.Documents).open(AppRoute.Invoice("doc-invoice-windows-2"))

    /** M10 screens (design/screens.md rows 35 ff.), snapshotted against app goldens (CLAUDE.md, M10-D5). */
    private val OWN_POINT = AppNavigationState().logIn().select(AppTab.Inspections).open(AppRoute.Inspection("windows"))
        .open(AppRoute.SignOff("windows")).open(AppRoute.OwnPoint("windows", "op_demo_rollladen"))

    private val MAIL_SAMPLE = MailPreview(
        FirmMail.DEFECT_REMINDER, "defect-window-f2", "firm-weber", "Fensterbau Weber GmbH", "weber@example.com",
        FirmMail.compose(FirmMail.DEFECT_REMINDER, "Fensterbau Weber GmbH", "Musterweg 12", "F2 · Flügel fällt zu", "Frist 15.01.2027")!!,
    )

    val m10: List<Pair<String, AppNavigationState>> = listOf(
        "ProjektAnlegen" to AppNavigationState().logIn().open(AppRoute.ProjectNew),
        // docs/ux-review-2-navigation.md NV-7b: the sheet over the Übersicht.
        "ProjektWechseln" to AppNavigationState().logIn().open(AppRoute.Projects),
        "MitgliedEinladen" to AppNavigationState().logIn().open(AppRoute.Profile).open(AppRoute.Invite),
        "ProfilBearbeiten" to AppNavigationState().logIn().open(AppRoute.Profile).open(AppRoute.ProfileEdit),
        "Konto" to AppNavigationState().logIn().open(AppRoute.Profile).open(AppRoute.ProfileEdit)
            .open(AppRoute.Settings(SettingsPage.Account)),
        "Benachrichtigungen" to AppNavigationState().logIn().open(AppRoute.Profile).open(AppRoute.Settings(SettingsPage.Notifications)),
        "Datenexport" to AppNavigationState().logIn().open(AppRoute.Profile).open(AppRoute.Settings(SettingsPage.Export)),
        "Hilfe" to AppNavigationState().logIn().open(AppRoute.Profile).open(AppRoute.Settings(SettingsPage.Help)),
        "Vorlagen" to AppNavigationState().logIn().select(AppTab.Inspections).open(AppRoute.Templates),
        "BehobeneMaengel" to AppNavigationState().logIn().select(AppTab.Inspections).open(AppRoute.ResolvedDefects),
        "Anleitung" to AppNavigationState().logIn().select(AppTab.Inspections).open(AppRoute.Inspection("windows"))
            .open(AppRoute.Guide("windows")),
        "DokumenteNachGewerk" to AppNavigationState().logIn().select(AppTab.Documents).open(AppRoute.DocumentsByTrade),
        "GewerkMenue" to AppNavigationState().logIn().open(AppRoute.Trade("screed")).open(AppRoute.TradeMenu("screed")),
        "TermineBearbeiten" to AppNavigationState().logIn().open(AppRoute.Trade("screed")).open(AppRoute.TradeDates("screed")),
        "FirmaHinzufuegen" to AppNavigationState().logIn().open(AppRoute.Trade("screed")).open(AppRoute.TradeFirm("screed")),
        "Leerzustand" to AppNavigationState().logIn().open(AppRoute.NoProject),
        "Registrieren" to AppNavigationState(registering = true),
        // docs/gewerk-erledigt.md: Estrich done on 15.12.2026, 4 weeks early (AndPlanAnpassen.dc.html).
        "PlanAnpassen" to AppNavigationState().logIn().open(AppRoute.Trade("screed"))
            .open(AppRoute.TradeReplan("screed", -28, "2026-12-15")),
        // docs/ux-review-2-navigation.md NV-9: the Kosten tab root; the sheet over „Abnahme abschließen“ (Fenster & Türen).
        "Kosten" to AppNavigationState().logIn().select(AppTab.Costs),
        "Ausgabe" to AppNavigationState().logIn().select(AppTab.Costs).open(AppRoute.Expense()),
        "Endpreis" to AppNavigationState().logIn().select(AppTab.Inspections).open(AppRoute.Inspection("windows"))
            .open(AppRoute.SignOff("windows")).open(AppRoute.FinalPrice("windows")),
        "Budget" to AppNavigationState().logIn().select(AppTab.Costs).open(AppRoute.CostBudget),
        // docs/eigenleistung.md: Maler (Eigenleistung in the demo) and its form.
        "Eigenleistung" to AppNavigationState().logIn().open(AppRoute.Trade("painting")).open(AppRoute.TradeSelf("painting")),
        "GewerkEigen" to AppNavigationState().logIn().open(AppRoute.Trade("painting")),
        // docs/eigene-pruefpunkte.md: the demo point on „Abnahme abschließen“ (Fenster & Türen) and the photo sheet over it.
        "EigenerPruefpunkt" to OWN_POINT,
        "FotoQuelle" to OWN_POINT.open(AppRoute.PhotoSource),
        // docs/abschlagszahlungen.md: Fenster & Türen from Kosten, and its installment „Material geliefert“.
        "Abschlaege" to AppNavigationState().logIn().select(AppTab.Costs).open(AppRoute.TradePayments("windows")),
        "Abschlag" to AppNavigationState().logIn().select(AppTab.Costs).open(AppRoute.TradePayments("windows"))
            .open(AppRoute.Payment("windows", "pay-windows-2")),
        // docs/gewerke-verwalten.md: „Gewerk hinzufügen“ from the Zeitplan „+“ (the prototype's sample).
        "GewerkHinzufuegen" to AppNavigationState().logIn().select(AppTab.Schedule).open(AppRoute.TradeNew),
        // docs/finanzierung.md: a new Geldquelle from „Finanzierung“ with the prototype's sample (Sparkasse Baudarlehen).
        "Geldquelle" to AppNavigationState().logIn().select(AppTab.Costs).open(AppRoute.CostBudget).open(AppRoute.FundingSource()),
        // docs/haus-fragen.md: after „Bauvorhaben anlegen“, question 1 and the plan of the prototype's sample answers.
        "HausFragen" to AppNavigationState().logIn().open(AppRoute.HouseQuestions),
        "ZeitplanVorschau" to AppNavigationState().logIn().open(AppRoute.HouseQuestions).open(AppRoute.HousePlan),
        // docs/ux-review-onboarding.md OB-41a: „Ihr Plan steht“ after „Zeitplan übernehmen“ (the prototype's sample).
        "PlanSteht" to AppNavigationState().logIn().open(AppRoute.HouseDone()),
        // docs/ux-review-zeitplan.md: the former Zeitplan chart under „Liste | Balken“ (`schedule?view=bars`, screen 68).
        "ZeitplanBalken" to AppNavigationState().logIn().select(AppTab.Schedule).copy(scheduleBars = true),
        // docs/ux-review-maengel.md MA-16b: „Protokoll prüfen“ after „Protokoll abschließen“ (Fenster & Türen, not signed yet).
        "ProtokollPruefen" to AppNavigationState().logIn().select(AppTab.Inspections).open(AppRoute.Inspection("windows"))
            .open(AppRoute.SignOff("windows")).open(AppRoute.SignOffReview("windows")),
        // docs/ux-review-rollen.md MA-23: „Erinnern“ on F2 · Flügel fällt zu, to Fensterbau Weber GmbH (fixtures).
        "MailVorschau" to AppNavigationState().logIn().go(NavigationTarget.Defects).open(AppRoute.Mail(MAIL_SAMPLE)),
        // docs/rechnungen.md: the demo invoice „2. Abschlagsrechnung“ from Dokumente, then „Als bezahlt markieren“ (Nach Abnahme, 18.400 €).
        "RechnungPruefen" to INVOICE,
        "BezahltAus" to INVOICE.open(AppRoute.InvoicePay("doc-invoice-windows-2", InvoiceTarget.Payment("pay-windows-3"), 1_840_000)),
        // docs/ux-review-2-felder.md FE-6: „Als behoben markieren“ over „Offene Mängel“ (F2 · Flügel fällt zu).
        "BehobenMarkieren" to AppNavigationState().logIn().go(NavigationTarget.Defects).open(AppRoute.ResolveDefect("defect-window-f2")),
        // docs/ux-review-2-scannen.md SC-1: „Dokument hinzufügen“ over Dokumente (`document/source`).
        "DokQuelle" to AppNavigationState().logIn().select(AppTab.Documents).open(AppRoute.DocumentSource()),
        // docs/ux-review-2-messschritte.md MS-2: a created project's „Gefälle Abwasser“, step 1 (data from [data]).
        "Messschritt" to AppNavigationState().logIn().select(AppTab.Inspections).open(MESS_ROUTE),
        // docs/ux-review-3.md UX3-11: „Foto ansehen“ (76) on the demo defect „Ortgang links nicht verklebt“, photo 1 of 2
        // (the fixture has no files, so the image symbol shows as in the reference).
        "FotoAnsicht" to AppNavigationState().logIn().go(NavigationTarget.Defects).open(
            AppRoute.Photo(de.baupilot.app.PhotoSet("Ortgang links nicht verklebt", "Foto vom Mangel · Dachdecker", listOf(null, null), 0)),
        ),
    )

    /** The data a catalog screen is drawn with: the demo, plus the created project's step for „Messschritt“. */
    fun data(name: String, base: AppData): AppData =
        if (name == "Messschritt") base.copy(inspectionSteps = base.inspectionSteps + (MESS_ROUTE to MeasureSamples.slope())) else base

    /** Screens of rows 1–34 whose snapshot follows M10-D5 since docs/eigene-pruefpunkte.md changed them (EP-A1). */
    val goldenLegacy: List<String> = listOf("AbnSignatur")

    /**
     * Rows of [all] whose design changed after M10 and that now follow M10-D5 too (docs/gewerke-verwalten.md: Zeitplan „+“;
     * docs/ux-review-fixes/android.md UX-A7: Gewerk, decision of 25.12.2026; docs/ux-review-2-navigation.md „Präzisierungen
     * Android“: Home, Profil, Dokumente, AbnGewerke, AbnMaengel, decision B of 27.12.2026; docs/ux-review-2-farbe.md
     * „App-Goldens Android“: every further row whose reference P2 replaced, owner decision of 27.12.2026;
     * docs/ux-review-2-erster-start.md: Login, same rule).
     */
    val changed: List<String> = listOf(
        "Zeitplan", "Gewerk", "Home", "Profil", "Dokumente", "AbnGewerke", "AbnMaengel",
        "Vergleich",
        "AbnElemente",
        "AbnPruefung",
        "AbnMangel",
        "Rohbau",
        "RohbauMasse",
        "ElUebersicht",
        "ElRaum",
        "ElVerteiler",
        "SanUebersicht",
        "SanGefaelle",
        "SanDruck",
        "EsUebersicht",
        "EsEbenheit",
        "EsBelegreife",
        "FlUebersicht",
        "FlBad",
        "MaUebersicht",
        "MaRaum",
        "Login",
    )

    fun state(name: String): AppNavigationState =
        (all + m10).firstOrNull { it.first == name }?.second ?: throw IllegalArgumentException("unknown screen $name")
}
