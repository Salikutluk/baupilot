package de.baupilot.snapshot

import de.baupilot.app.BaupilotAppContent
import org.junit.Rule
import org.junit.Test

/** Login while logged out, compared with its app golden (docs/ux-review-2-erster-start.md: replaced reference, rule of 27.12.2026, M10-D5); [M10DesignCheckTest] keeps it within 1.5 % of `design/reference/android/Login_light.png`. */
class LoginLightSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(GoldenSnapshotHandler(SnapshotMode.LIGHT), SnapshotMode.LIGHT)

    @Test
    fun login() {
        val data = TestAppData.load()
        paparazzi.snapshot(name = "Login") { BaupilotAppContent(state = ScreenCatalog.state("Login"), onStateChange = {}, data = data) }
    }
}

/** Login while logged out, compared with its app golden (docs/ux-review-2-erster-start.md: replaced reference, rule of 27.12.2026, M10-D5); [M10DesignCheckTest] keeps it within 1.5 % of `design/reference/android/Login_dark.png`. */
class LoginDarkSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(GoldenSnapshotHandler(SnapshotMode.DARK), SnapshotMode.DARK)

    @Test
    fun login() {
        val data = TestAppData.load()
        paparazzi.snapshot(name = "Login") { BaupilotAppContent(state = ScreenCatalog.state("Login"), onStateChange = {}, data = data) }
    }
}

/** Home tab, logged in, compared with its app golden (docs/ux-review-2-navigation.md, Präzisierungen Android: replaced reference, M10-D5); [M10DesignCheckTest] keeps it within 1.5 % of `design/reference/android/Home_light.png`. */
class HomeLightSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(GoldenSnapshotHandler(SnapshotMode.LIGHT), SnapshotMode.LIGHT)

    @Test
    fun home() {
        val data = TestAppData.load()
        paparazzi.snapshot(name = "Home") { BaupilotAppContent(state = ScreenCatalog.state("Home"), onStateChange = {}, data = data) }
    }
}

/** Home tab, logged in, compared with its app golden (docs/ux-review-2-navigation.md, Präzisierungen Android: replaced reference, M10-D5); [M10DesignCheckTest] keeps it within 1.5 % of `design/reference/android/Home_dark.png`. */
class HomeDarkSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(GoldenSnapshotHandler(SnapshotMode.DARK), SnapshotMode.DARK)

    @Test
    fun home() {
        val data = TestAppData.load()
        paparazzi.snapshot(name = "Home") { BaupilotAppContent(state = ScreenCatalog.state("Home"), onStateChange = {}, data = data) }
    }
}

/**
 * Zeitplan tab, logged in. docs/gewerke-verwalten.md: the „+“ changed the approved design, so like M10 (M10-D5) it is
 * compared with its app golden; [M10DesignCheckTest] keeps that within 1.5 % of `design/reference/android/Zeitplan_light.png`.
 */
class ZeitplanLightSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(GoldenSnapshotHandler(SnapshotMode.LIGHT), SnapshotMode.LIGHT)

    @Test
    fun zeitplan() {
        val data = TestAppData.load()
        val state = ScreenCatalog.state("Zeitplan")
        paparazzi.snapshot(name = "Zeitplan") { BaupilotAppContent(state = state, onStateChange = {}, data = data) }
    }
}

/** Zeitplan tab, logged in, dark: app golden as in [ZeitplanLightSnapshotTest]. */
class ZeitplanDarkSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(GoldenSnapshotHandler(SnapshotMode.DARK), SnapshotMode.DARK)

    @Test
    fun zeitplan() {
        val data = TestAppData.load()
        val state = ScreenCatalog.state("Zeitplan")
        paparazzi.snapshot(name = "Zeitplan") { BaupilotAppContent(state = state, onStateChange = {}, data = data) }
    }
}

/** Profil tab, logged in, compared with its app golden (docs/ux-review-2-navigation.md, Präzisierungen Android: replaced reference, M10-D5); [M10DesignCheckTest] keeps it within 1.5 % of `design/reference/android/Profil_light.png`. */
class ProfilLightSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(GoldenSnapshotHandler(SnapshotMode.LIGHT), SnapshotMode.LIGHT)

    @Test
    fun profil() {
        val data = TestAppData.load()
        val state = ScreenCatalog.state("Profil")
        paparazzi.snapshot(name = "Profil") { BaupilotAppContent(state = state, onStateChange = {}, data = data) }
    }
}

/** Profil tab, logged in, compared with its app golden (docs/ux-review-2-navigation.md, Präzisierungen Android: replaced reference, M10-D5); [M10DesignCheckTest] keeps it within 1.5 % of `design/reference/android/Profil_dark.png`. */
class ProfilDarkSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(GoldenSnapshotHandler(SnapshotMode.DARK), SnapshotMode.DARK)

    @Test
    fun profil() {
        val data = TestAppData.load()
        val state = ScreenCatalog.state("Profil")
        paparazzi.snapshot(name = "Profil") { BaupilotAppContent(state = state, onStateChange = {}, data = data) }
    }
}

/**
 * Gewerk-Detail Estrich, opened from Home. docs/ux-review-fixes/android.md (UX-A7, decision of 25.12.2026): without the
 * tabs and with „Angebot hinzufügen“ it is compared with its app golden like the Zeitplan; [M10DesignCheckTest] keeps
 * that within 1.5 % of `design/reference/android/Gewerk_light.png`.
 */
class GewerkLightSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(GoldenSnapshotHandler(SnapshotMode.LIGHT), SnapshotMode.LIGHT)

    @Test
    fun gewerk() {
        val data = TestAppData.load()
        val state = ScreenCatalog.state("Gewerk")
        paparazzi.snapshot(name = "Gewerk") { BaupilotAppContent(state = state, onStateChange = {}, data = data) }
    }
}

/** Gewerk-Detail Estrich, dark: app golden as in [GewerkLightSnapshotTest]. */
class GewerkDarkSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(GoldenSnapshotHandler(SnapshotMode.DARK), SnapshotMode.DARK)

    @Test
    fun gewerk() {
        val data = TestAppData.load()
        val state = ScreenCatalog.state("Gewerk")
        paparazzi.snapshot(name = "Gewerk") { BaupilotAppContent(state = state, onStateChange = {}, data = data) }
    }
}

/** Dokumente tab, logged in, compared with its app golden (docs/ux-review-2-navigation.md, Präzisierungen Android: replaced reference, M10-D5); [M10DesignCheckTest] keeps it within 1.5 % of `design/reference/android/Dokumente_light.png`. */
class DokumenteLightSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(GoldenSnapshotHandler(SnapshotMode.LIGHT), SnapshotMode.LIGHT)

    @Test
    fun dokumente() {
        val data = TestAppData.load()
        val state = ScreenCatalog.state("Dokumente")
        paparazzi.snapshot(name = "Dokumente") { BaupilotAppContent(state = state, onStateChange = {}, data = data) }
    }
}

/** Dokumente tab, logged in, compared with its app golden (docs/ux-review-2-navigation.md, Präzisierungen Android: replaced reference, M10-D5); [M10DesignCheckTest] keeps it within 1.5 % of `design/reference/android/Dokumente_dark.png`. */
class DokumenteDarkSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(GoldenSnapshotHandler(SnapshotMode.DARK), SnapshotMode.DARK)

    @Test
    fun dokumente() {
        val data = TestAppData.load()
        val state = ScreenCatalog.state("Dokumente")
        paparazzi.snapshot(name = "Dokumente") { BaupilotAppContent(state = state, onStateChange = {}, data = data) }
    }
}

/** Dokument ansehen (Angebot Wagner), opened from Dokumente, compared with `design/reference/android/DokViewer_light.png`. */
class DokViewerLightSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(ReferenceSnapshotHandler("DokViewer", SnapshotMode.LIGHT), SnapshotMode.LIGHT)

    @Test
    fun dokViewer() {
        val data = TestAppData.load()
        val state = ScreenCatalog.state("DokViewer")
        paparazzi.snapshot { BaupilotAppContent(state = state, onStateChange = {}, data = data) }
    }
}

/** Dokument ansehen (Angebot Wagner), opened from Dokumente, compared with `design/reference/android/DokViewer_dark.png`. */
class DokViewerDarkSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(ReferenceSnapshotHandler("DokViewer", SnapshotMode.DARK), SnapshotMode.DARK)

    @Test
    fun dokViewer() {
        val data = TestAppData.load()
        val state = ScreenCatalog.state("DokViewer")
        paparazzi.snapshot { BaupilotAppContent(state = state, onStateChange = {}, data = data) }
    }
}

/** Angebote vergleichen (Estrich), Home → Gewerk → Vergleich, compared with its app golden (docs/ux-review-2-farbe.md, owner decision of 27.12.2026: replaced reference, M10-D5); [M10DesignCheckTest] keeps it within 1.5 % of `design/reference/android/Vergleich_light.png`. */
class VergleichLightSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(GoldenSnapshotHandler(SnapshotMode.LIGHT), SnapshotMode.LIGHT)

    @Test
    fun vergleich() {
        val data = TestAppData.load()
        val state = ScreenCatalog.state("Vergleich")
        paparazzi.snapshot(name = "Vergleich") { BaupilotAppContent(state = state, onStateChange = {}, data = data) }
    }
}

/** Angebote vergleichen (Estrich), Home → Gewerk → Vergleich, compared with its app golden (docs/ux-review-2-farbe.md, owner decision of 27.12.2026: replaced reference, M10-D5); [M10DesignCheckTest] keeps it within 1.5 % of `design/reference/android/Vergleich_dark.png`. */
class VergleichDarkSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(GoldenSnapshotHandler(SnapshotMode.DARK), SnapshotMode.DARK)

    @Test
    fun vergleich() {
        val data = TestAppData.load()
        val state = ScreenCatalog.state("Vergleich")
        paparazzi.snapshot(name = "Vergleich") { BaupilotAppContent(state = state, onStateChange = {}, data = data) }
    }
}

/** Mitteilungen, Home → Mitteilungen, compared with `design/reference/android/Mitteilungen_light.png`. */
class MitteilungenLightSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(ReferenceSnapshotHandler("Mitteilungen", SnapshotMode.LIGHT), SnapshotMode.LIGHT)

    @Test
    fun mitteilungen() {
        val data = TestAppData.load()
        val state = ScreenCatalog.state("Mitteilungen")
        paparazzi.snapshot { BaupilotAppContent(state = state, onStateChange = {}, data = data) }
    }
}

/** Mitteilungen, Home → Mitteilungen, compared with `design/reference/android/Mitteilungen_dark.png`. */
class MitteilungenDarkSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(ReferenceSnapshotHandler("Mitteilungen", SnapshotMode.DARK), SnapshotMode.DARK)

    @Test
    fun mitteilungen() {
        val data = TestAppData.load()
        val state = ScreenCatalog.state("Mitteilungen")
        paparazzi.snapshot { BaupilotAppContent(state = state, onStateChange = {}, data = data) }
    }
}

/** Prüfungen, Gewerke view, logged in, compared with its app golden (docs/ux-review-2-navigation.md, Präzisierungen Android: replaced reference, M10-D5); [M10DesignCheckTest] keeps it within 1.5 % of `design/reference/android/AbnGewerke_light.png`. */
class AbnGewerkeLightSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(GoldenSnapshotHandler(SnapshotMode.LIGHT), SnapshotMode.LIGHT)

    @Test
    fun abnGewerke() {
        val data = TestAppData.load()
        val state = ScreenCatalog.state("AbnGewerke")
        paparazzi.snapshot(name = "AbnGewerke") { BaupilotAppContent(state = state, onStateChange = {}, data = data) }
    }
}

/** Prüfungen, Gewerke view, logged in, compared with its app golden (docs/ux-review-2-navigation.md, Präzisierungen Android: replaced reference, M10-D5); [M10DesignCheckTest] keeps it within 1.5 % of `design/reference/android/AbnGewerke_dark.png`. */
class AbnGewerkeDarkSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(GoldenSnapshotHandler(SnapshotMode.DARK), SnapshotMode.DARK)

    @Test
    fun abnGewerke() {
        val data = TestAppData.load()
        val state = ScreenCatalog.state("AbnGewerke")
        paparazzi.snapshot(name = "AbnGewerke") { BaupilotAppContent(state = state, onStateChange = {}, data = data) }
    }
}

/** Prüfungen, Fenster – Elemente (D7: Abnahmen tab, then `inspection/windows`), compared with its app golden (docs/ux-review-2-farbe.md, owner decision of 27.12.2026: replaced reference, M10-D5); [M10DesignCheckTest] keeps it within 1.5 % of `design/reference/android/AbnElemente_light.png`. */
class AbnElementeLightSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(GoldenSnapshotHandler(SnapshotMode.LIGHT), SnapshotMode.LIGHT)

    @Test
    fun abnElemente() {
        val data = TestAppData.load()
        val state = ScreenCatalog.state("AbnElemente")
        paparazzi.snapshot(name = "AbnElemente") { BaupilotAppContent(state = state, onStateChange = {}, data = data) }
    }
}

/** Prüfungen, Fenster – Elemente (D7), compared with its app golden (docs/ux-review-2-farbe.md, owner decision of 27.12.2026: replaced reference, M10-D5); [M10DesignCheckTest] keeps it within 1.5 % of `design/reference/android/AbnElemente_dark.png`. */
class AbnElementeDarkSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(GoldenSnapshotHandler(SnapshotMode.DARK), SnapshotMode.DARK)

    @Test
    fun abnElemente() {
        val data = TestAppData.load()
        val state = ScreenCatalog.state("AbnElemente")
        paparazzi.snapshot(name = "AbnElemente") { BaupilotAppContent(state = state, onStateChange = {}, data = data) }
    }
}

/** Prüfungen, Prüfschritt F8 (D7: … → `inspection/windows` → `inspection/windows/F8/step/3`), compared with its app golden (docs/ux-review-2-farbe.md, owner decision of 27.12.2026: replaced reference, M10-D5); [M10DesignCheckTest] keeps it within 1.5 % of `design/reference/android/AbnPruefung_light.png`. */
class AbnPruefungLightSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(GoldenSnapshotHandler(SnapshotMode.LIGHT), SnapshotMode.LIGHT)

    @Test
    fun abnPruefung() {
        val data = TestAppData.load()
        val state = ScreenCatalog.state("AbnPruefung")
        paparazzi.snapshot(name = "AbnPruefung") { BaupilotAppContent(state = state, onStateChange = {}, data = data) }
    }
}

/** Prüfungen, Prüfschritt F8 (D7: … → `inspection/windows` → `inspection/windows/F8/step/3`), compared with its app golden (docs/ux-review-2-farbe.md, owner decision of 27.12.2026: replaced reference, M10-D5); [M10DesignCheckTest] keeps it within 1.5 % of `design/reference/android/AbnPruefung_dark.png`. */
class AbnPruefungDarkSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(GoldenSnapshotHandler(SnapshotMode.DARK), SnapshotMode.DARK)

    @Test
    fun abnPruefung() {
        val data = TestAppData.load()
        val state = ScreenCatalog.state("AbnPruefung")
        paparazzi.snapshot(name = "AbnPruefung") { BaupilotAppContent(state = state, onStateChange = {}, data = data) }
    }
}

/** Prüfungen, Mangel erfassen (D7: … → `inspection/windows` → Prüfschritt F8 → `defect/new`), compared with its app golden (docs/ux-review-2-farbe.md, owner decision of 27.12.2026: replaced reference, M10-D5); [M10DesignCheckTest] keeps it within 1.5 % of `design/reference/android/AbnMangel_light.png`. */
class AbnMangelLightSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(GoldenSnapshotHandler(SnapshotMode.LIGHT), SnapshotMode.LIGHT)

    @Test
    fun abnMangel() {
        val data = TestAppData.load()
        val state = ScreenCatalog.state("AbnMangel")
        paparazzi.snapshot(name = "AbnMangel") { BaupilotAppContent(state = state, onStateChange = {}, data = data) }
    }
}

/** Prüfungen, Mangel erfassen (D7: … → `inspection/windows` → Prüfschritt F8 → `defect/new`), compared with its app golden (docs/ux-review-2-farbe.md, owner decision of 27.12.2026: replaced reference, M10-D5); [M10DesignCheckTest] keeps it within 1.5 % of `design/reference/android/AbnMangel_dark.png`. */
class AbnMangelDarkSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(GoldenSnapshotHandler(SnapshotMode.DARK), SnapshotMode.DARK)

    @Test
    fun abnMangel() {
        val data = TestAppData.load()
        val state = ScreenCatalog.state("AbnMangel")
        paparazzi.snapshot(name = "AbnMangel") { BaupilotAppContent(state = state, onStateChange = {}, data = data) }
    }
}

/** Prüfungen, Abnahme & Unterschrift (D7: … → `inspection/windows` → `inspection/windows/sign`), compared with its app golden (M10-D5, docs/eigene-pruefpunkte.md EP-A1). */
class AbnSignaturLightSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(GoldenSnapshotHandler(SnapshotMode.LIGHT), SnapshotMode.LIGHT)

    @Test
    fun abnSignatur() {
        val data = TestAppData.load()
        val state = ScreenCatalog.state("AbnSignatur")
        paparazzi.snapshot(name = "AbnSignatur") { BaupilotAppContent(state = state, onStateChange = {}, data = data) }
    }
}

/** Prüfungen, Abnahme & Unterschrift (D7: … → `inspection/windows` → `inspection/windows/sign`), compared with its app golden (M10-D5, docs/eigene-pruefpunkte.md EP-A1). */
class AbnSignaturDarkSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(GoldenSnapshotHandler(SnapshotMode.DARK), SnapshotMode.DARK)

    @Test
    fun abnSignatur() {
        val data = TestAppData.load()
        val state = ScreenCatalog.state("AbnSignatur")
        paparazzi.snapshot(name = "AbnSignatur") { BaupilotAppContent(state = state, onStateChange = {}, data = data) }
    }
}

/** Prüfungen, Offene Mängel (D7: `logIn` then `go(Defects)`), compared with its app golden (docs/ux-review-2-navigation.md, Präzisierungen Android: replaced reference, M10-D5); [M10DesignCheckTest] keeps it within 1.5 % of `design/reference/android/AbnMaengel_light.png`. */
class AbnMaengelLightSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(GoldenSnapshotHandler(SnapshotMode.LIGHT), SnapshotMode.LIGHT)

    @Test
    fun abnMaengel() {
        val data = TestAppData.load()
        val state = ScreenCatalog.state("AbnMaengel")
        paparazzi.snapshot(name = "AbnMaengel") { BaupilotAppContent(state = state, onStateChange = {}, data = data) }
    }
}

/** Prüfungen, Offene Mängel (D7: `logIn` then `go(Defects)`), compared with its app golden (docs/ux-review-2-navigation.md, Präzisierungen Android: replaced reference, M10-D5); [M10DesignCheckTest] keeps it within 1.5 % of `design/reference/android/AbnMaengel_dark.png`. */
class AbnMaengelDarkSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(GoldenSnapshotHandler(SnapshotMode.DARK), SnapshotMode.DARK)

    @Test
    fun abnMaengel() {
        val data = TestAppData.load()
        val state = ScreenCatalog.state("AbnMaengel")
        paparazzi.snapshot(name = "AbnMaengel") { BaupilotAppContent(state = state, onStateChange = {}, data = data) }
    }
}

/** Prüfungen, Erdarbeiten – Protokoll (D10: `logIn`, `select(Inspections)`, `open(Inspection("earthworks"))`), compared with `design/reference/android/Erd_light.png`. */
class ErdLightSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(ReferenceSnapshotHandler("Erd", SnapshotMode.LIGHT), SnapshotMode.LIGHT)

    @Test
    fun erd() {
        val data = TestAppData.load()
        val state = ScreenCatalog.state("Erd")
        paparazzi.snapshot { BaupilotAppContent(state = state, onStateChange = {}, data = data) }
    }
}

/** Prüfungen, Erdarbeiten – Protokoll (D10: `logIn`, `select(Inspections)`, `open(Inspection("earthworks"))`), compared with `design/reference/android/Erd_dark.png`. */
class ErdDarkSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(ReferenceSnapshotHandler("Erd", SnapshotMode.DARK), SnapshotMode.DARK)

    @Test
    fun erd() {
        val data = TestAppData.load()
        val state = ScreenCatalog.state("Erd")
        paparazzi.snapshot { BaupilotAppContent(state = state, onStateChange = {}, data = data) }
    }
}

/** Prüfungen, Rohbau – Übersicht (D10: `logIn`, `select(Inspections)`, `open(Inspection("shell"))`), compared with its app golden (docs/ux-review-2-farbe.md, owner decision of 27.12.2026: replaced reference, M10-D5); [M10DesignCheckTest] keeps it within 1.5 % of `design/reference/android/Rohbau_light.png`. */
class RohbauLightSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(GoldenSnapshotHandler(SnapshotMode.LIGHT), SnapshotMode.LIGHT)

    @Test
    fun rohbau() {
        val data = TestAppData.load()
        val state = ScreenCatalog.state("Rohbau")
        paparazzi.snapshot(name = "Rohbau") { BaupilotAppContent(state = state, onStateChange = {}, data = data) }
    }
}

/** Prüfungen, Rohbau – Übersicht (D10: `logIn`, `select(Inspections)`, `open(Inspection("shell"))`), compared with its app golden (docs/ux-review-2-farbe.md, owner decision of 27.12.2026: replaced reference, M10-D5); [M10DesignCheckTest] keeps it within 1.5 % of `design/reference/android/Rohbau_dark.png`. */
class RohbauDarkSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(GoldenSnapshotHandler(SnapshotMode.DARK), SnapshotMode.DARK)

    @Test
    fun rohbau() {
        val data = TestAppData.load()
        val state = ScreenCatalog.state("Rohbau")
        paparazzi.snapshot(name = "Rohbau") { BaupilotAppContent(state = state, onStateChange = {}, data = data) }
    }
}

/** Rohbau – Maße & Lot (D10: `logIn`, `select(Inspections)`, `open(Inspection("shell"))`, `open(InspectionCheck("shell", "measure"))`), compared with its app golden (docs/ux-review-2-farbe.md, owner decision of 27.12.2026: replaced reference, M10-D5); [M10DesignCheckTest] keeps it within 1.5 % of `design/reference/android/RohbauMasse_light.png`. */
class RohbauMasseLightSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(GoldenSnapshotHandler(SnapshotMode.LIGHT), SnapshotMode.LIGHT)

    @Test
    fun rohbauMasse() {
        val data = TestAppData.load()
        val state = ScreenCatalog.state("RohbauMasse")
        paparazzi.snapshot(name = "RohbauMasse") { BaupilotAppContent(state = state, onStateChange = {}, data = data) }
    }
}

/** Rohbau – Maße & Lot (D10: `logIn`, `select(Inspections)`, `open(Inspection("shell"))`, `open(InspectionCheck("shell", "measure"))`), compared with its app golden (docs/ux-review-2-farbe.md, owner decision of 27.12.2026: replaced reference, M10-D5); [M10DesignCheckTest] keeps it within 1.5 % of `design/reference/android/RohbauMasse_dark.png`. */
class RohbauMasseDarkSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(GoldenSnapshotHandler(SnapshotMode.DARK), SnapshotMode.DARK)

    @Test
    fun rohbauMasse() {
        val data = TestAppData.load()
        val state = ScreenCatalog.state("RohbauMasse")
        paparazzi.snapshot(name = "RohbauMasse") { BaupilotAppContent(state = state, onStateChange = {}, data = data) }
    }
}

/** Prüfungen, Zimmerer – Dachstuhl (D10: `logIn`, `select(Inspections)`, `open(Inspection("carpentry"))`), compared with `design/reference/android/Zimmerer_light.png`. */
class ZimmererLightSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(ReferenceSnapshotHandler("Zimmerer", SnapshotMode.LIGHT), SnapshotMode.LIGHT)

    @Test
    fun zimmerer() {
        val data = TestAppData.load()
        val state = ScreenCatalog.state("Zimmerer")
        paparazzi.snapshot { BaupilotAppContent(state = state, onStateChange = {}, data = data) }
    }
}

/** Prüfungen, Zimmerer – Dachstuhl (D10: `logIn`, `select(Inspections)`, `open(Inspection("carpentry"))`), compared with `design/reference/android/Zimmerer_dark.png`. */
class ZimmererDarkSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(ReferenceSnapshotHandler("Zimmerer", SnapshotMode.DARK), SnapshotMode.DARK)

    @Test
    fun zimmerer() {
        val data = TestAppData.load()
        val state = ScreenCatalog.state("Zimmerer")
        paparazzi.snapshot { BaupilotAppContent(state = state, onStateChange = {}, data = data) }
    }
}

/** Prüfungen, Elektro – Übersicht (D10: `logIn`, `select(Inspections)`, `open(Inspection("electrical"))`), compared with its app golden (docs/ux-review-2-farbe.md, owner decision of 27.12.2026: replaced reference, M10-D5); [M10DesignCheckTest] keeps it within 1.5 % of `design/reference/android/ElUebersicht_light.png`. */
class ElUebersichtLightSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(GoldenSnapshotHandler(SnapshotMode.LIGHT), SnapshotMode.LIGHT)

    @Test
    fun elUebersicht() {
        val data = TestAppData.load()
        val state = ScreenCatalog.state("ElUebersicht")
        paparazzi.snapshot(name = "ElUebersicht") { BaupilotAppContent(state = state, onStateChange = {}, data = data) }
    }
}


/** Prüfungen, Elektro – Übersicht (D10: `logIn`, `select(Inspections)`, `open(Inspection("electrical"))`), compared with its app golden (docs/ux-review-2-farbe.md, owner decision of 27.12.2026: replaced reference, M10-D5); [M10DesignCheckTest] keeps it within 1.5 % of `design/reference/android/ElUebersicht_dark.png`. */
class ElUebersichtDarkSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(GoldenSnapshotHandler(SnapshotMode.DARK), SnapshotMode.DARK)

    @Test
    fun elUebersicht() {
        val data = TestAppData.load()
        val state = ScreenCatalog.state("ElUebersicht")
        paparazzi.snapshot(name = "ElUebersicht") { BaupilotAppContent(state = state, onStateChange = {}, data = data) }
    }
}

/** Elektro – Raumprüfung Küche (D10: `logIn`, `select(Inspections)`, `open(Inspection("electrical"))`, `open(InspectionRoom("electrical", "kitchen"))`), compared with its app golden (docs/ux-review-2-farbe.md, owner decision of 27.12.2026: replaced reference, M10-D5); [M10DesignCheckTest] keeps it within 1.5 % of `design/reference/android/ElRaum_light.png`. */
class ElRaumLightSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(GoldenSnapshotHandler(SnapshotMode.LIGHT), SnapshotMode.LIGHT)

    @Test
    fun elRaum() {
        val data = TestAppData.load()
        val state = ScreenCatalog.state("ElRaum")
        paparazzi.snapshot(name = "ElRaum") { BaupilotAppContent(state = state, onStateChange = {}, data = data) }
    }
}

/** Elektro – Raumprüfung Küche (D10: `logIn`, `select(Inspections)`, `open(Inspection("electrical"))`, `open(InspectionRoom("electrical", "kitchen"))`), compared with its app golden (docs/ux-review-2-farbe.md, owner decision of 27.12.2026: replaced reference, M10-D5); [M10DesignCheckTest] keeps it within 1.5 % of `design/reference/android/ElRaum_dark.png`. */
class ElRaumDarkSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(GoldenSnapshotHandler(SnapshotMode.DARK), SnapshotMode.DARK)

    @Test
    fun elRaum() {
        val data = TestAppData.load()
        val state = ScreenCatalog.state("ElRaum")
        paparazzi.snapshot(name = "ElRaum") { BaupilotAppContent(state = state, onStateChange = {}, data = data) }
    }
}

/** Elektro – Zählerschrank & FI-Test (D10: `logIn`, `select(Inspections)`, `open(Inspection("electrical"))`, `open(InspectionCheck("electrical", "panel"))`), compared with its app golden (docs/ux-review-2-farbe.md, owner decision of 27.12.2026: replaced reference, M10-D5); [M10DesignCheckTest] keeps it within 1.5 % of `design/reference/android/ElVerteiler_light.png`. */
class ElVerteilerLightSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(GoldenSnapshotHandler(SnapshotMode.LIGHT), SnapshotMode.LIGHT)

    @Test
    fun elVerteiler() {
        val data = TestAppData.load()
        val state = ScreenCatalog.state("ElVerteiler")
        paparazzi.snapshot(name = "ElVerteiler") { BaupilotAppContent(state = state, onStateChange = {}, data = data) }
    }
}

/** Elektro – Zählerschrank & FI-Test (D10: `logIn`, `select(Inspections)`, `open(Inspection("electrical"))`, `open(InspectionCheck("electrical", "panel"))`), compared with its app golden (docs/ux-review-2-farbe.md, owner decision of 27.12.2026: replaced reference, M10-D5); [M10DesignCheckTest] keeps it within 1.5 % of `design/reference/android/ElVerteiler_dark.png`. */
class ElVerteilerDarkSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(GoldenSnapshotHandler(SnapshotMode.DARK), SnapshotMode.DARK)

    @Test
    fun elVerteiler() {
        val data = TestAppData.load()
        val state = ScreenCatalog.state("ElVerteiler")
        paparazzi.snapshot(name = "ElVerteiler") { BaupilotAppContent(state = state, onStateChange = {}, data = data) }
    }
}

/** Elektro – Rauchwarnmelder (D10: `logIn`, `select(Inspections)`, `open(Inspection("electrical"))`, `open(InspectionCheck("electrical", "smoke"))`), compared with `design/reference/android/ElRauchmelder_light.png`. */
class ElRauchmelderLightSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(ReferenceSnapshotHandler("ElRauchmelder", SnapshotMode.LIGHT), SnapshotMode.LIGHT)

    @Test
    fun elRauchmelder() {
        val data = TestAppData.load()
        val state = ScreenCatalog.state("ElRauchmelder")
        paparazzi.snapshot { BaupilotAppContent(state = state, onStateChange = {}, data = data) }
    }
}

/** Elektro – Rauchwarnmelder (D10: `logIn`, `select(Inspections)`, `open(Inspection("electrical"))`, `open(InspectionCheck("electrical", "smoke"))`), compared with `design/reference/android/ElRauchmelder_dark.png`. */
class ElRauchmelderDarkSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(ReferenceSnapshotHandler("ElRauchmelder", SnapshotMode.DARK), SnapshotMode.DARK)

    @Test
    fun elRauchmelder() {
        val data = TestAppData.load()
        val state = ScreenCatalog.state("ElRauchmelder")
        paparazzi.snapshot { BaupilotAppContent(state = state, onStateChange = {}, data = data) }
    }
}

/** Prüfungen, Sanitär – Übersicht (D10: `logIn`, `select(Inspections)`, `open(Inspection("plumbing"))`), compared with its app golden (docs/ux-review-2-farbe.md, owner decision of 27.12.2026: replaced reference, M10-D5); [M10DesignCheckTest] keeps it within 1.5 % of `design/reference/android/SanUebersicht_light.png`. */
class SanUebersichtLightSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(GoldenSnapshotHandler(SnapshotMode.LIGHT), SnapshotMode.LIGHT)

    @Test
    fun sanUebersicht() {
        val data = TestAppData.load()
        val state = ScreenCatalog.state("SanUebersicht")
        paparazzi.snapshot(name = "SanUebersicht") { BaupilotAppContent(state = state, onStateChange = {}, data = data) }
    }
}

/** Prüfungen, Sanitär – Übersicht (D10: `logIn`, `select(Inspections)`, `open(Inspection("plumbing"))`), compared with its app golden (docs/ux-review-2-farbe.md, owner decision of 27.12.2026: replaced reference, M10-D5); [M10DesignCheckTest] keeps it within 1.5 % of `design/reference/android/SanUebersicht_dark.png`. */
class SanUebersichtDarkSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(GoldenSnapshotHandler(SnapshotMode.DARK), SnapshotMode.DARK)

    @Test
    fun sanUebersicht() {
        val data = TestAppData.load()
        val state = ScreenCatalog.state("SanUebersicht")
        paparazzi.snapshot(name = "SanUebersicht") { BaupilotAppContent(state = state, onStateChange = {}, data = data) }
    }
}

/** Gefälle Abwasser (D10: `logIn`, `select(Inspections)`, `open(Inspection("plumbing"))`, `open(InspectionCheckItem("plumbing", "slope", "A3"))`), compared with its app golden (docs/ux-review-2-farbe.md, owner decision of 27.12.2026: replaced reference, M10-D5); [M10DesignCheckTest] keeps it within 1.5 % of `design/reference/android/SanGefaelle_light.png`. */
class SanGefaelleLightSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(GoldenSnapshotHandler(SnapshotMode.LIGHT), SnapshotMode.LIGHT)

    @Test
    fun sanGefaelle() {
        val data = TestAppData.load()
        val state = ScreenCatalog.state("SanGefaelle")
        paparazzi.snapshot(name = "SanGefaelle") { BaupilotAppContent(state = state, onStateChange = {}, data = data) }
    }
}

/** Gefälle Abwasser (D10, see the light test), compared with its app golden (docs/ux-review-2-farbe.md, owner decision of 27.12.2026: replaced reference, M10-D5); [M10DesignCheckTest] keeps it within 1.5 % of `design/reference/android/SanGefaelle_dark.png`. */
class SanGefaelleDarkSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(GoldenSnapshotHandler(SnapshotMode.DARK), SnapshotMode.DARK)

    @Test
    fun sanGefaelle() {
        val data = TestAppData.load()
        val state = ScreenCatalog.state("SanGefaelle")
        paparazzi.snapshot(name = "SanGefaelle") { BaupilotAppContent(state = state, onStateChange = {}, data = data) }
    }
}

/** Druckprobe Trinkwasser (D10: `logIn`, `select(Inspections)`, `open(Inspection("plumbing"))`, `open(InspectionCheck("plumbing", "pressure"))`), compared with its app golden (docs/ux-review-2-farbe.md, owner decision of 27.12.2026: replaced reference, M10-D5); [M10DesignCheckTest] keeps it within 1.5 % of `design/reference/android/SanDruck_light.png`. */
class SanDruckLightSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(GoldenSnapshotHandler(SnapshotMode.LIGHT), SnapshotMode.LIGHT)

    @Test
    fun sanDruck() {
        val data = TestAppData.load()
        val state = ScreenCatalog.state("SanDruck")
        paparazzi.snapshot(name = "SanDruck") { BaupilotAppContent(state = state, onStateChange = {}, data = data) }
    }
}

/** Druckprobe Trinkwasser (D10, see the light test), compared with its app golden (docs/ux-review-2-farbe.md, owner decision of 27.12.2026: replaced reference, M10-D5); [M10DesignCheckTest] keeps it within 1.5 % of `design/reference/android/SanDruck_dark.png`. */
class SanDruckDarkSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(GoldenSnapshotHandler(SnapshotMode.DARK), SnapshotMode.DARK)

    @Test
    fun sanDruck() {
        val data = TestAppData.load()
        val state = ScreenCatalog.state("SanDruck")
        paparazzi.snapshot(name = "SanDruck") { BaupilotAppContent(state = state, onStateChange = {}, data = data) }
    }
}

/** Bad OG Objekte (D10: `logIn`, `select(Inspections)`, `open(Inspection("plumbing"))`, `open(InspectionRoom("plumbing", "bathUpper"))`), compared with `design/reference/android/SanBad_light.png`. */
class SanBadLightSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(ReferenceSnapshotHandler("SanBad", SnapshotMode.LIGHT), SnapshotMode.LIGHT)

    @Test
    fun sanBad() {
        val data = TestAppData.load()
        val state = ScreenCatalog.state("SanBad")
        paparazzi.snapshot { BaupilotAppContent(state = state, onStateChange = {}, data = data) }
    }
}

/** Bad OG Objekte (D10: `logIn`, `select(Inspections)`, `open(Inspection("plumbing"))`, `open(InspectionRoom("plumbing", "bathUpper"))`), compared with `design/reference/android/SanBad_dark.png`. */
class SanBadDarkSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(ReferenceSnapshotHandler("SanBad", SnapshotMode.DARK), SnapshotMode.DARK)

    @Test
    fun sanBad() {
        val data = TestAppData.load()
        val state = ScreenCatalog.state("SanBad")
        paparazzi.snapshot { BaupilotAppContent(state = state, onStateChange = {}, data = data) }
    }
}

/** Prüfungen, Estrich – Übersicht (D10: `logIn`, `select(Inspections)`, `open(Inspection("screed"))`), compared with its app golden (docs/ux-review-2-farbe.md, owner decision of 27.12.2026: replaced reference, M10-D5); [M10DesignCheckTest] keeps it within 1.5 % of `design/reference/android/EsUebersicht_light.png`. */
class EsUebersichtLightSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(GoldenSnapshotHandler(SnapshotMode.LIGHT), SnapshotMode.LIGHT)

    @Test
    fun esUebersicht() {
        val data = TestAppData.load()
        val state = ScreenCatalog.state("EsUebersicht")
        paparazzi.snapshot(name = "EsUebersicht") { BaupilotAppContent(state = state, onStateChange = {}, data = data) }
    }
}

/** Prüfungen, Estrich – Übersicht (D10: `logIn`, `select(Inspections)`, `open(Inspection("screed"))`), compared with its app golden (docs/ux-review-2-farbe.md, owner decision of 27.12.2026: replaced reference, M10-D5); [M10DesignCheckTest] keeps it within 1.5 % of `design/reference/android/EsUebersicht_dark.png`. */
class EsUebersichtDarkSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(GoldenSnapshotHandler(SnapshotMode.DARK), SnapshotMode.DARK)

    @Test
    fun esUebersicht() {
        val data = TestAppData.load()
        val state = ScreenCatalog.state("EsUebersicht")
        paparazzi.snapshot(name = "EsUebersicht") { BaupilotAppContent(state = state, onStateChange = {}, data = data) }
    }
}

/** Ebenheit messen (D10: `logIn`, `select(Inspections)`, `open(Inspection("screed"))`, `open(InspectionCheck("screed", "flatness"))`), compared with its app golden (docs/ux-review-2-farbe.md, owner decision of 27.12.2026: replaced reference, M10-D5); [M10DesignCheckTest] keeps it within 1.5 % of `design/reference/android/EsEbenheit_light.png`. */
class EsEbenheitLightSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(GoldenSnapshotHandler(SnapshotMode.LIGHT), SnapshotMode.LIGHT)

    @Test
    fun esEbenheit() {
        val data = TestAppData.load()
        val state = ScreenCatalog.state("EsEbenheit")
        paparazzi.snapshot(name = "EsEbenheit") { BaupilotAppContent(state = state, onStateChange = {}, data = data) }
    }
}

/** Ebenheit messen (D10, see the light test), compared with its app golden (docs/ux-review-2-farbe.md, owner decision of 27.12.2026: replaced reference, M10-D5); [M10DesignCheckTest] keeps it within 1.5 % of `design/reference/android/EsEbenheit_dark.png`. */
class EsEbenheitDarkSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(GoldenSnapshotHandler(SnapshotMode.DARK), SnapshotMode.DARK)

    @Test
    fun esEbenheit() {
        val data = TestAppData.load()
        val state = ScreenCatalog.state("EsEbenheit")
        paparazzi.snapshot(name = "EsEbenheit") { BaupilotAppContent(state = state, onStateChange = {}, data = data) }
    }
}

/** Aufheizen & Belegreife (D10: `logIn`, `select(Inspections)`, `open(Inspection("screed"))`, `open(InspectionCheck("screed", "readiness"))`), compared with its app golden (docs/ux-review-2-farbe.md, owner decision of 27.12.2026: replaced reference, M10-D5); [M10DesignCheckTest] keeps it within 1.5 % of `design/reference/android/EsBelegreife_light.png`. */
class EsBelegreifeLightSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(GoldenSnapshotHandler(SnapshotMode.LIGHT), SnapshotMode.LIGHT)

    @Test
    fun esBelegreife() {
        val data = TestAppData.load()
        val state = ScreenCatalog.state("EsBelegreife")
        paparazzi.snapshot(name = "EsBelegreife") { BaupilotAppContent(state = state, onStateChange = {}, data = data) }
    }
}

/** Aufheizen & Belegreife (D10, see the light test), compared with its app golden (docs/ux-review-2-farbe.md, owner decision of 27.12.2026: replaced reference, M10-D5); [M10DesignCheckTest] keeps it within 1.5 % of `design/reference/android/EsBelegreife_dark.png`. */
class EsBelegreifeDarkSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(GoldenSnapshotHandler(SnapshotMode.DARK), SnapshotMode.DARK)

    @Test
    fun esBelegreife() {
        val data = TestAppData.load()
        val state = ScreenCatalog.state("EsBelegreife")
        paparazzi.snapshot(name = "EsBelegreife") { BaupilotAppContent(state = state, onStateChange = {}, data = data) }
    }
}

/** Prüfungen, Fliesen – Übersicht (D10: `logIn`, `select(Inspections)`, `open(Inspection("tiles"))`), compared with its app golden (docs/ux-review-2-farbe.md, owner decision of 27.12.2026: replaced reference, M10-D5); [M10DesignCheckTest] keeps it within 1.5 % of `design/reference/android/FlUebersicht_light.png`. */
class FlUebersichtLightSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(GoldenSnapshotHandler(SnapshotMode.LIGHT), SnapshotMode.LIGHT)

    @Test
    fun flUebersicht() {
        val data = TestAppData.load()
        val state = ScreenCatalog.state("FlUebersicht")
        paparazzi.snapshot(name = "FlUebersicht") { BaupilotAppContent(state = state, onStateChange = {}, data = data) }
    }
}

/** Prüfungen, Fliesen – Übersicht (D10: `logIn`, `select(Inspections)`, `open(Inspection("tiles"))`), compared with its app golden (docs/ux-review-2-farbe.md, owner decision of 27.12.2026: replaced reference, M10-D5); [M10DesignCheckTest] keeps it within 1.5 % of `design/reference/android/FlUebersicht_dark.png`. */
class FlUebersichtDarkSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(GoldenSnapshotHandler(SnapshotMode.DARK), SnapshotMode.DARK)

    @Test
    fun flUebersicht() {
        val data = TestAppData.load()
        val state = ScreenCatalog.state("FlUebersicht")
        paparazzi.snapshot(name = "FlUebersicht") { BaupilotAppContent(state = state, onStateChange = {}, data = data) }
    }
}

/** Raumprüfung Bad, Fliesen (D10: `logIn`, `select(Inspections)`, `open(Inspection("tiles"))`, `open(InspectionRoom("tiles", "bath"))`), compared with its app golden (docs/ux-review-2-farbe.md, owner decision of 27.12.2026: replaced reference, M10-D5); [M10DesignCheckTest] keeps it within 1.5 % of `design/reference/android/FlBad_light.png`. */
class FlBadLightSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(GoldenSnapshotHandler(SnapshotMode.LIGHT), SnapshotMode.LIGHT)

    @Test
    fun flBad() {
        val data = TestAppData.load()
        val state = ScreenCatalog.state("FlBad")
        paparazzi.snapshot(name = "FlBad") { BaupilotAppContent(state = state, onStateChange = {}, data = data) }
    }
}

/** Raumprüfung Bad, Fliesen (D10, see the light test), compared with its app golden (docs/ux-review-2-farbe.md, owner decision of 27.12.2026: replaced reference, M10-D5); [M10DesignCheckTest] keeps it within 1.5 % of `design/reference/android/FlBad_dark.png`. */
class FlBadDarkSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(GoldenSnapshotHandler(SnapshotMode.DARK), SnapshotMode.DARK)

    @Test
    fun flBad() {
        val data = TestAppData.load()
        val state = ScreenCatalog.state("FlBad")
        paparazzi.snapshot(name = "FlBad") { BaupilotAppContent(state = state, onStateChange = {}, data = data) }
    }
}

/** Prüfungen, Maler – Übersicht (D10: `logIn`, `select(Inspections)`, `open(Inspection("painting"))`), compared with its app golden (docs/ux-review-2-farbe.md, owner decision of 27.12.2026: replaced reference, M10-D5); [M10DesignCheckTest] keeps it within 1.5 % of `design/reference/android/MaUebersicht_light.png`. */
class MaUebersichtLightSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(GoldenSnapshotHandler(SnapshotMode.LIGHT), SnapshotMode.LIGHT)

    @Test
    fun maUebersicht() {
        val data = TestAppData.load()
        val state = ScreenCatalog.state("MaUebersicht")
        paparazzi.snapshot(name = "MaUebersicht") { BaupilotAppContent(state = state, onStateChange = {}, data = data) }
    }
}

/** Prüfungen, Maler – Übersicht (D10, see the light test), compared with its app golden (docs/ux-review-2-farbe.md, owner decision of 27.12.2026: replaced reference, M10-D5); [M10DesignCheckTest] keeps it within 1.5 % of `design/reference/android/MaUebersicht_dark.png`. */
class MaUebersichtDarkSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(GoldenSnapshotHandler(SnapshotMode.DARK), SnapshotMode.DARK)

    @Test
    fun maUebersicht() {
        val data = TestAppData.load()
        val state = ScreenCatalog.state("MaUebersicht")
        paparazzi.snapshot(name = "MaUebersicht") { BaupilotAppContent(state = state, onStateChange = {}, data = data) }
    }
}

/** Raumprüfung Wohnen, Maler (D10: `logIn`, `select(Inspections)`, `open(Inspection("painting"))`, `open(InspectionRoom("painting", "living"))`), compared with its app golden (docs/ux-review-2-farbe.md, owner decision of 27.12.2026: replaced reference, M10-D5); [M10DesignCheckTest] keeps it within 1.5 % of `design/reference/android/MaRaum_light.png`. */
class MaRaumLightSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(GoldenSnapshotHandler(SnapshotMode.LIGHT), SnapshotMode.LIGHT)

    @Test
    fun maRaum() {
        val data = TestAppData.load()
        val state = ScreenCatalog.state("MaRaum")
        paparazzi.snapshot(name = "MaRaum") { BaupilotAppContent(state = state, onStateChange = {}, data = data) }
    }
}

/** Raumprüfung Wohnen, Maler (D10, see the light test), compared with its app golden (docs/ux-review-2-farbe.md, owner decision of 27.12.2026: replaced reference, M10-D5); [M10DesignCheckTest] keeps it within 1.5 % of `design/reference/android/MaRaum_dark.png`. */
class MaRaumDarkSnapshotTest {
    @get:Rule
    val paparazzi = baupilotPaparazzi(GoldenSnapshotHandler(SnapshotMode.DARK), SnapshotMode.DARK)

    @Test
    fun maRaum() {
        val data = TestAppData.load()
        val state = ScreenCatalog.state("MaRaum")
        paparazzi.snapshot(name = "MaRaum") { BaupilotAppContent(state = state, onStateChange = {}, data = data) }
    }
}
