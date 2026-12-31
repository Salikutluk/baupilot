import Foundation

/// Template chrome that the fixture does not carry (D9). Each entry names its prototype line.
enum ScreenCopy {
    /// docs/ux-review-rollen.md RO-24b/d/f.
    enum Roles {
        /// RO-24f: what the chosen role of „Beteiligte einladen“ (Bauherr, Bauleitung, Handwerker) may do.
        static let lines = [
            String(localized: "Plant mit Ihnen Gewerke, Kosten und Budget."),
            String(localized: "Plant Gewerke und Termine, trägt Kosten und Angebote ein."),
            String(localized: "Sieht Zeitplan, Dokumente und Mängel, aber keine Kosten."),
        ]
        /// RO-24b: the second sentence of `AppAlert.offerForbidden`, under the locked price.
        static let offerPrice = String(localized: "Angebote mit Preis eintragen können Bauherr und Bauleitung.")
    }

    /// docs/ux-review-rollen.md MA-23a/b: screen 70 „E-Mail-Vorschau“ (IosMailVorschau.dc.html).
    enum Mail {
        static let title = String(localized: "E-Mail-Vorschau")
        static let cancel = String(localized: "Abbrechen")
        static let send = String(localized: "Senden")
        static let to = "An"
        static let subject = String(localized: "Betreff")
        static let text = String(localized: "Text")
        static let note = String(localized: "Baupilot sendet diesen Text in Ihrem Namen an die Firma.")
    }

    // IosMitteilungen.dc.html:26 (title of the notifications placeholder; the fixture carries no text for it)
    static let notificationsTitle = String(localized: "Mitteilungen")

    // Main.dc.html:48 (iOS login password input placeholder)
    static let passwordPlaceholder = "••••••••"

    enum Signature {
        // M7 D11, no prototype text (role=img); state for VoiceOver/TalkBack
        static let empty = String(localized: "leer")
        static let signed = String(localized: "unterschrieben")
    }

    enum Login {
        /// Feature bullet icons by position (Main.dc.html:71-73): calendar, document with check, rising line.
        static var featureIcons: [BaupilotIcon] { [.calendar, .documentCheck, .chartLine] }
        /// Brand tile icon (Main.dc.html:20).
        static var brandIcon: BaupilotIcon { .house }
        // Main.dc.html:57 (separator between "Neu hier?" and the link)
        static let newHereSeparator = " "
    }

    /// M10 A-P8: texts a real project builds from its own record.
    /// docs/ux-review-feedback.md FB-19b–e: the empty lists (the demo has content everywhere).
    enum Empty {
        static let documents = String(localized: "Hier erscheinen Angebote, Rechnungen, Pläne und Fotos zu Ihrem Bauvorhaben.")
        static let documentsAction = String(localized: "Erstes Dokument hinzufügen")
        static let filter = String(localized: "Keine Dokumente in dieser Kategorie.")
        static let filterAction = String(localized: "Alle Dokumente zeigen")
        static let notifications = String(localized: "Hier erscheinen Hinweise zu Terminen, Prüfungen und Nachrichten Ihrer Handwerker.")
        static let notificationsAction = String(localized: "Zum Zeitplan")
        static let defects = String(localized: "Keine offenen Mängel. Mängel, die Sie bei einer Prüfung erfassen, erscheinen hier.")
        static let defectsAction = String(localized: "Zu den Prüfungen")
        static let costs = String(localized: "Hier sehen Sie Budget, Angebote und Zahlungen. Legen Sie zuerst eine Geldquelle an.")
        static let costsAction = String(localized: "Geldquelle hinzufügen")
    }

    enum RealProject {
        static let separator = " · "
        static let scheduleAria = String(localized: "Zeitplan aller Gewerke")
        static let profileGroup = "Bauvorhaben" // fixture group title, compared as data
    }

    enum Home {
        // IosHome.dc.html:22
        static let title = String(localized: "Übersicht")
        // IosHome.dc.html:32
        static let currentPhase = String(localized: "Aktuelle Phase")
        // IosHome.dc.html:47
        static let nextNeeded = String(localized: "Als Nächstes benötigt")
        // IosHome.dc.html:48 (link to the schedule tab)
        static let scheduleLink = String(localized: "Zeitplan")
        // IosHome.dc.html:66
        static let documents = String(localized: "Dokumente")
        /// M10 A-P8: the trade card of a real project that has asked for nothing yet (no prototype text).
        static let nothingNeeded = String(localized: "Noch nichts angefragt")

        /// Status tone per trade row, keyed by tradeId (IosHome.dc.html:100-102):
        /// Beauftragt uses the ok tone, Vergleichen the info tone, Anfragen the accent tone.
        static let tradeTones: [String: TradeTone] = [
            "electrical": .ordered,
            "plumbing": .attention,
            "screed": .attention,
        ]
        /// Tone of a trade that the prototype template does not list.
        static let defaultTradeTone: TradeTone = .attention

        /// Doc tile icons by position (IosHome.dc.html:109-112): Angebote, Verträge, Rechnungen, Pläne.
        static let docIcons: [DocIcon] = [.document, .contract, .receipt, .map]
    }

    enum Zeitplan {
        // IosZeitplan.dc.html:22
        static let title = String(localized: "Zeitplan")
        // IosZeitplan.dc.html:32
        static let askHeading = String(localized: "Jetzt Handwerker anfragen")
        // IosZeitplanBalken.dc.html:46
        static let legendDone = String(localized: "Erledigt")
        // IosZeitplanBalken.dc.html:47
        static let legendRunning = String(localized: "Läuft")
        // IosZeitplanBalken.dc.html:48
        static let legendPlanned = String(localized: "Geplant")
        // IosZeitplanBalken.dc.html:49
        static let legendAsk = String(localized: "Anfragen")
        // IosZeitplanBalken.dc.html:80
        static let today = String(localized: "Heute")
        // IosZeitplan.dc.html:26-28 (ZP-1: the segment)
        static let views = [String(localized: "Liste"), String(localized: "Balken")]
        static let viewsLabel = String(localized: "Ansicht")
        /// ZP-7: the hint of a list row (docs/ux-review-zeitplan.md).
        static let rowHint = String(localized: "Öffnet die Gewerk-Seite")
    }

    enum Profil {
        // IosProfil.dc.html:19
        static let title = String(localized: "Profil")
        /// M10 I-P2: the link next to the title (IosProfil.dc.html:21), opens Hilfe.
        static let help = String(localized: "Hilfe")
        /// docs/ux-review-2-navigation.md NV-8: closes the Profil sheet (IosProfil.dc.html:23).
        static let done = String(localized: "Fertig")
        // IosProfil.dc.html:25 (separator between e-mail and role)
        /// M10 A-P3: the appearance row and its choice.
        static let appearance = String(localized: "Darstellung")
        /// The fixture labels of the Darstellung and Abmelden rows (German data, compared as data).
        static let appearanceRow = "Darstellung"
        static let signOutRow = "Abmelden"
        static let appearances = [(String(localized: "System"), "system"), (String(localized: "Hell"), "light"), (String(localized: "Dunkel"), "dark")]
        static let contactSeparator = " · "
        /// Row whose label takes the danger tone (IosProfil.dc.html:80, `link('Abmelden', '', t.danger)`).
        static let signOut = String(localized: "Abmelden")
    }

    enum Gewerk {
        // IosGewerk.dc.html:54
        static let offersHeading = String(localized: "Angebote")
        // IosGewerk.dc.html:70
        static let bestLabel = String(localized: "Günstigstes")
        // IosGewerk.dc.html:79
        static let stepsHeading = String(localized: "Nächste Schritte")
        // IosGewerk.dc.html:94
        static let compareLabel = String(localized: "Angebote vergleichen")
        /// A real project with a single offer: the compare button awards it instead (no prototype copy).
        static let awardLabel = String(localized: "Angebot beauftragen")
        // IosGewerk.dc.html:79 (UX-11)
        static let addLabel = String(localized: "Angebot hinzufügen")
        // IosGewerk.dc.html:24
        static let moreLabel = String(localized: "Weitere Aktionen")
        /// Done state of each step by position (IosGewerk.dc.html:118-120): step 1 done, steps 2 and 3 open.
        static let stepsDone = [true, false, false]
        /// A trade of a real project without offers (no prototype text).
        static let noOffers = String(localized: "Noch keine Angebote")
    }

    enum Vergleich {
        // IosVergleich.dc.html:28
        static let title = String(localized: "Angebote vergleichen")
        // IosVergleich.dc.html:24
        static let deadlineNote = String(localized: "Frist 15.01.")
        // IosVergleich.dc.html:32
        static let tableLabel = String(localized: "Vergleich der Estrich-Angebote")
        // IosVergleich.dc.html:36
        static let bestLabel = String(localized: "Günstigstes")
        // IosVergleich.dc.html:62
        static let remindLabel = String(localized: "Erinnern")
        // IosVergleich.dc.html:67
        static let askLabel = String(localized: "Rückfrage")
        // IosVergleich.dc.html:68
        static let awardLabel = String(localized: "Wagner beauftragen")
    }

    enum Dokumente {
        // IosDokumente.dc.html:24
        static let addLabel = String(localized: "Dokument hinzufügen")
        // IosDokumente.dc.html:34
        static let filtersLabel = String(localized: "Dokumenttyp")
    }

    enum DokViewer {
        // IosDokViewer.dc.html:57
        static let totalLabel = String(localized: "Gesamt brutto")
        // IosDokViewer.dc.html:76
        static let compareLabel = String(localized: "Im Vergleich ansehen")
        // IosDokViewer.dc.html:24
        static let shareLabel = String(localized: "Teilen")
    }

    enum Mitteilungen {
        // IosMitteilungen.dc.html:24
        static let markAllLabel = String(localized: "Alle gelesen")

        /// Icon tile per notification kind (IosMitteilungen.dc.html:43-46): alert triangle, receipt, document, calendar.
        static func tile(_ kind: NotificationKind) -> (icon: BaupilotIcon, background: ColorToken, foreground: ColorToken) {
            switch kind {
            case .frist: return (.alertTriangleW22, Tokens.eSoft.mitteilungen, Tokens.eFg)
            case .geld: return (.receiptW22, Tokens.aSoft, Tokens.aFg)
            case .angebot: return (.documentW22, Tokens.iSoft, Tokens.iFg)
            case .termin: return (.calendarW22, Tokens.oSoft, Tokens.oFg)
            }
        }
    }

    enum AbnGewerke {
        // IosAbnGewerke.dc.html:21
        static let templatesLabel = String(localized: "Vorlagen")
        // IosAbnGewerke.dc.html:25 (first segment of the view tablist)
        static let tradesView = String(localized: "Gewerke")
        // IosAbnGewerke.dc.html:26 (second segment; the count is the number of open defects)
        static let defectsViewFormat = String(localized: "Offene Mängel (%d)")
        // IosAbnGewerke.dc.html:24 (aria-label of the view tablist)
        static let viewsLabel = String(localized: "Ansicht")
    }

    enum AbnMaengel {
        // IosAbnMaengel.dc.html:21
        static let templatesLabel = String(localized: "Vorlagen")
        // IosAbnMaengel.dc.html:24 (aria-label of the view tablist)
        static let viewsLabel = String(localized: "Ansicht")
        // IosAbnMaengel.dc.html:40 (own entry: Vergleich.remindLabel cites the other prototype)
        static let remindLabel = String(localized: "Erinnern")
        // IosAbnMaengel.dc.html:41
        static let resolveLabel = String(localized: "Als behoben markieren")
        // IosAbnMaengel.dc.html:50
        static let resolvedLabel = String(localized: "Behobene Mängel")
    }

    enum AbnElemente {
        // IosAbnElemente.dc.html:34
        static let guideLinkLabel = String(localized: "Anleitung")
    }

    enum AbnPruefung {
        // IosAbnPruefung.dc.html:50
        static let guideLabel = String(localized: "So prüfen")
    }

    enum AbnMangel {
        // IosAbnMangel.dc.html:21
        static let title = String(localized: "Mangel erfassen")
        // IosAbnMangel.dc.html:22
        static let saveLabel = String(localized: "Sichern")
        // IosAbnMangel.dc.html:20
        static let cancelLabel = String(localized: "Abbrechen")
        // IosAbnMangel.dc.html:34
        static let descriptionLabel = String(localized: "Beschreibung")
        // IosAbnMangel.dc.html:54
        static let severityLabel = String(localized: "Schwere")
        // IosAbnMangel.dc.html:63
        static let deadlineLabel = String(localized: "Behebung bis")
        // IosAbnMangel.dc.html:74
        static let responsibleLabel = String(localized: "Zuständig")
        // IosAbnMangel.dc.html:47 (aria-label of the add-photo button)
        static let addPhotoLabel = String(localized: "Foto aufnehmen")
        /// Days added to the base day by deadline chip position; the third chip ("Eigenes Datum") has no offset
        /// (D9; the chips are drawn at IosAbnMangel.dc.html:63-72).
        static let deadlineOffsets: [Int?] = [14, 28, nil]
    }

    enum AbnSignatur {
        // IosAbnSignatur.dc.html:55
        static let craftsmanLabel = String(localized: "Handwerker")
        // IosAbnSignatur.dc.html:63
        static let ownerLabel = String(localized: "Bauherr")
        // IosAbnSignatur.dc.html:66
        static let ownerPending = String(localized: "Ausstehend")
        // IosAbnSignatur.dc.html:64
        static let signHereLabel = String(localized: "Hier unterschreiben")
        // IosAbnSignatur.dc.html:47 (prefix of the deadline, followed by a space and the fixture date)
        static let duePrefix = String(localized: "bis")
        // IosAbnSignatur.dc.html:72
        static let finishLabel = String(localized: "Protokoll abschließen")
        // IosAbnSignatur.dc.html:57 (aria-label of the craftsman's signature)
        static let signatureLabel = String(localized: "Unterschrift Handwerker")
        /// Tone of the three stat tiles by position: surface, ok, error (renderVals of IosAbnSignatur.dc.html:81-83).
        static let statTones: [CountTone] = [.surface, .ok, .error]
    }

    /// Trades that open the shared protocol screen (design/screens.md rows 16, 17 and 19: Erd, Rohbau, Zimmerer).
    enum ProtocolCopy {
        static let protocolTrades = ["earthworks", "shell", "carpentry"]

        /// Banner tone by overview status (IosErd.dc.html:17-54 accepted, IosRohbau.dc.html:30 reserved); nil for any other.
        static func bannerTone(overviewStatus: String) -> ProtocolTone? {
            switch overviewStatus {
            case "accepted": return .ok
            case "reserved": return .warn
            default: return nil
            }
        }

        /// Row mark: a row whose meta is the "defect" status label shows the defect mark, every other row the ok mark.
        static func mark(meta: String, defectLabel: String) -> ProtocolMark {
            meta == defectLabel ? .defect : .ok
        }
    }

    enum RohbauMasse {
        // IosRohbauMasse.dc.html:28 (subtitle, with the tolerance in mm)
        static let subtitleFormat = String(localized: "OG Schlafen · Toleranz laut Vertrag ± %d mm")
        // IosRohbauMasse.dc.html:32
        static let instruction = String(localized: "Zollstock oben, mittig und unten anlegen. Den kleinsten Wert eintragen – das Fenster muss überall passen.")
        // IosRohbauMasse.dc.html:37 (prefix of the target line, followed by the diff)
        static let targetFormat = String(localized: "Soll %d mm · ")
        // IosRohbauMasse.dc.html:40 (stepper glyph, U+2212)
        static let decrementGlyph = "−"
        // IosRohbauMasse.dc.html:42
        static let incrementGlyph = "+"
        // IosRohbauMasse.dc.html:40 (aria-label of the decrement button)
        static let decrementAriaFormat = String(localized: "%@ verringern")
        // IosRohbauMasse.dc.html:42 (aria-label of the increment button)
        static let incrementAriaFormat = String(localized: "%@ erhöhen")
        // IosRohbauMasse.dc.html:48 (aria-label of the photo button)
        static let photoLabel = String(localized: "Foto aufnehmen")
        // IosRohbauMasse.dc.html:52
        static let saveLabel = String(localized: "Speichern")
        // IosRohbauMasse.dc.html:57
        static let measuredHeading = String(localized: "Bereits gemessen")
        // IosRohbauMasse.dc.html:70
        static let plumbTitle = String(localized: "Wände im Lot")
        // IosRohbauMasse.dc.html:71
        static let plumbSubtitle = String(localized: "2-m-Wasserwaage an allen Außenecken")
        // IosRohbauMasse.dc.html:73
        static let plumbValue = "8 / 8"
    }

    enum ElUebersicht {
        // IosElUebersicht.dc.html:39 (width of the active phase bar: 36 %, not 4 / 11)
        static let activePhaseFraction = 0.36

        /// Status label to tone (IosElUebersicht.dc.html:76, map `S`); nil for a label the prototype does not know.
        static func tone(statusLabel: String) -> ElectricalTone? {
            switch statusLabel {
            case "Offen": return .open
            case "Läuft": return .running
            case "In Ordnung", "Vorhanden": return .ok
            case "Fehlt": return .missing
            // M9 F2: a captured defect; the prototype has no defect badge here, Fehlt's error tone is the closest.
            default: return LiveStatus.isDefectLabel(statusLabel) ? .missing : nil
            }
        }

        /// Row icon by group and row index (IosElUebersicht.dc.html:78-85): Haustechnik by row, Räume, Dokumente.
        static func icon(group: Int, row: Int) -> ElectricalIcon? {
            switch (group, row) {
            case (0, 0): return .meterCabinet
            case (0, 1): return .smokeAlarm
            case (1, _): return .home
            case (2, _): return .document
            default: return nil
            }
        }
    }

    /// IosElRaum.dc.html carries no platform-specific chrome on iOS (the Android bar fraction is Android only).
    enum ElRaum {}

    enum ElVerteiler {
        /// FI status label to tone (IosElVerteiler.dc.html:99-100): Ausgelöst is ok, Jetzt testen is open.
        static func tone(statusLabel: String) -> FiTone? {
            switch statusLabel {
            case "Ausgelöst": return .ok
            case "Jetzt testen": return .open
            default: return nil
            }
        }
    }

    enum ElRauchmelder {
        // IosElRauchmelder.dc.html:88-89 (the first check is done, the second is open)
        static let checksDone = 1
        // IosElRauchmelder.dc.html:68 (aria-checked="true" on the reminder switch)
        static let reminderInitiallyOn = true

        /// Room status label to status (IosElRauchmelder.dc.html:84, map `R`); nil for a label the prototype does not know.
        static func status(roomLabel: String) -> SmokeRoomStatus? {
            switch roomLabel {
            case "Getestet": return .ok
            case "Jetzt": return .now
            case "Offen": return .open
            default: return nil
            }
        }
    }

    // MARK: - M6 later trades

    enum TradeOverview {
        /// The trades of the M6 overviews, in loading order (design/screens.md rows 24, 28, 31, 33).
        static let trades = ["plumbing", "screed", "tiles", "painting"]

        // IosSanGefaelle.dc.html:22, IosSanDruck.dc.html:22, IosSanBad.dc.html:22 (back label of a plumbing check screen)
        static let backLabels = ["plumbing": String(localized: "Sanitär")]

        /// Width of the active phase bar, hard-coded by the prototype (IosSanUebersicht.dc.html:34 50 %,
        /// IosEsUebersicht.dc.html:34 75 %, IosFlUebersicht.dc.html:39 50 %).
        static let activePhaseFraction: [String: Double] = ["plumbing": 0.50, "screed": 0.75, "tiles": 0.50]

        /// Status label to tone (map `S`: IosSanUebersicht.dc.html:72, IosEsUebersicht.dc.html:74,
        /// IosFlUebersicht.dc.html:70, IosMaUebersicht.dc.html:67); nil for a label the prototypes do not know.
        /// A defect label is `^[1-9][0-9]* Mangel$`.
        static func tone(statusLabel: String) -> OverviewTone? {
            switch statusLabel {
            case "In Ordnung": return .ok
            case "Offen": return .open
            case "Läuft": return .running
            case "Heute": return .today
            case "Geplant": return .planned
            case "Pflicht": return .required
            default:
                // "1 Mangel" (fixture) or a live count "2 Mängel" (M9 F2).
                return LiveStatus.isDefectLabel(statusLabel) ? .defect : nil
            }
        }

        /// Row icons of the plumbing overview by group and row (IosSanUebersicht.dc.html:74-92): pipe, drop, pipe /
        /// heat, heat / home, home.
        static let plumbingIcons: [[OverviewIcon]] = [[.pipe, .drop, .pipe], [.heat, .heat], [.home, .home]]
    }

    enum MaUebersicht {
        /// First word of a row sub to its swatch (IosMaUebersicht.dc.html:68, map `C`; IosMaUebersicht.dc.html:79-86).
        static func swatch(word: String) -> PaintColor? {
            switch word {
            case "Weiß": return .white
            case "Sand": return .sand
            case "Salbei": return .sage
            default: return nil
            }
        }
    }

    enum SanGefaelle {
        // IosSanGefaelle.dc.html:45
        static let lengthLabel = String(localized: "Länge")
        // IosSanGefaelle.dc.html:53 (label of the drop stepper, aria-label "Höhenunterschied verringern" at :55)
        static let dropLabel = String(localized: "Höhenunterschied")
        // IosSanGefaelle.dc.html:47 (stepper glyph, U+2212)
        static let decrementGlyph = "−"
        // IosSanGefaelle.dc.html:49
        static let incrementGlyph = "+"
        // IosSanGefaelle.dc.html:47 (aria-label of the decrement button)
        static let decrementAriaFormat = String(localized: "%@ verringern")
        // IosSanGefaelle.dc.html:49 (aria-label of the increment button)
        static let incrementAriaFormat = String(localized: "%@ erhöhen")
        // IosSanGefaelle.dc.html:63 (schema label of the level line)
        static let schemaLevelLabel = String(localized: "waagerecht")
        // IosSanGefaelle.dc.html:63 (schema label of the drop, U+0394)
        static let schemaDeltaLabel = "Δh"
        // IosSanGefaelle.dc.html:71 (aria-label of the photo button)
        static let photoLabel = String(localized: "Foto aufnehmen")
        // IosSanGefaelle.dc.html:75
        static let saveLabel = String(localized: "Speichern")
        // IosSanGefaelle.dc.html:106 (label of the section that is checked now)
        static let nowLabel = "jetzt" // fixture label, compared as data
        // IosSanGefaelle.dc.html:107 (label of a section that is not checked yet)
        static let openLabel = "offen" // fixture label, compared as data
    }

    enum SanDruck {
        // IosSanDruck.dc.html:69
        static let photoLabel = String(localized: "Manometer fotografieren")
        // IosSanDruck.dc.html:49 (conic gradient to 58 %)
        static let ringFraction = 0.58
    }

    enum SanBad {
        // IosSanBad.dc.html:31 (aria-label of the object tabs)
        static let tabsLabel = String(localized: "Objekte")
    }

    enum EsEbenheit {
        // IosEsEbenheit.dc.html:28 (subtitle, with the limit text)
        static let subtitleFormat = String(localized: "Grenzwert laut Vertrag: %@ Spalt unter 2-m-Latte")
        // IosEsEbenheit.dc.html:38
        static let instruction = String(localized: "Richtlatte in mehreren Richtungen auflegen. Größten Spalt darunter mit dem Messkeil ablesen und eintragen.")
        // IosEsEbenheit.dc.html:40 (stepper label, followed by the point number)
        static let stepperLabelPrefix = String(localized: "Spalt Messpunkt M")
        // IosEsEbenheit.dc.html:42 (noun of the stepper aria-labels "Spalt verringern" / "Spalt erhöhen")
        static let stepperAccessibilityNoun = String(localized: "Spalt")
        // IosEsEbenheit.dc.html:49 (aria-label of the photo button)
        static let photoLabel = String(localized: "Foto aufnehmen")
        // IosEsEbenheit.dc.html:52
        static let saveLabel = String(localized: "Messpunkt speichern")
        // IosEsEbenheit.dc.html:57 (heading of the measured list, with the count)
        static let measuredFormat = String(localized: "Gemessen (%d)")
    }

    enum EsBelegreife {
        // IosEsBelegreife.dc.html:25 (h1 of the screen)
        static let screenTitle = String(localized: "Aufheizen & Belegreife")
        // IosEsBelegreife.dc.html:82 (bar height `round(v / 45 × 72)`)
        static let barScaleValue = 45
        // IosEsBelegreife.dc.html:82
        static let barScaleHeight = 72
    }

    enum FlBad {
        // IosFlBad.dc.html:56
        static let defectLabel = String(localized: "Als Mangel")
        // IosFlBad.dc.html:57
        static let noneLabel = String(localized: "Keine Hohlstellen")
        // IosFlBad.dc.html:49 (grid-template-columns: repeat(8, …); three rows of tiles)
        static let columns = 8
        static let rows = 3
    }

    enum MaRaum {
        // IosMaRaum.dc.html:50 (aria-label of the wall tabs)
        static let wallsLabel = String(localized: "Flächen")
        // IosMaRaum.dc.html:36 (swatch of the done row)
        static let doneSwatch = PaintColor.sand
        // IosMaRaum.dc.html:56 (aria-label of the photo button)
        static let photoLabel = String(localized: "Foto aufnehmen")
    }
}

/// docs/eigene-pruefpunkte.md screen 60 (IosFotoQuelle.dc.html:22-25) and the hint of a refused camera access.
enum PhotoSourceCopy {
    static let title = String(localized: "Foto hinzufügen")
    static let camera = String(localized: "Foto aufnehmen")
    static let library = String(localized: "Aus Fotos wählen")
    static let cancel = String(localized: "Abbrechen")
    static let denied = String(localized: "Kein Zugriff auf die Kamera. Sie können ihn in den Einstellungen erlauben.")
    static let settings = String(localized: "Einstellungen")
}

/// docs/ux-review-2-scannen.md screen 74 (IosDokQuelle.dc.html), the receipt row of screen 54 (IosAusgabe.dc.html) and
/// the hints of SC-6.
enum DocumentSourceCopy {
    static let title = String(localized: "Dokument hinzufügen")
    static let receiptTitle = String(localized: "Beleg hinzufügen")
    static let scan = String(localized: "Dokument scannen")
    static let library = String(localized: "Aus Fotos wählen")
    static let file = String(localized: "Datei wählen")
    static let cancel = String(localized: "Abbrechen")
    static let scanPrefix = String(localized: "Scan")
    static let photoPrefix = String(localized: "Foto")
    static let scannerFailed = String(localized: "Der Scanner ist gerade nicht verfügbar. Wählen Sie ein Foto oder eine Datei.")
    static let photoFailed = String(localized: "Das Foto konnte nicht gelesen werden.")
    static let receiptAdd = String(localized: "Beleg hinzufügen")
    static let receiptRemove = String(localized: "Beleg entfernen")
    static func receiptOpen(_ title: String) -> String { String(localized: "Beleg ansehen, \(title)") }
    static func receiptName(_ what: String) -> String { "Beleg · " + what } // stored document title: German
    static let sampleReceipt = (title: String(localized: "Beleg · Fliesenkleber und Silikon"), meta: "PDF · 12.12.2026")
}

/// docs/eigene-pruefpunkte.md screen 59 (IosEigenerPruefpunkt.dc.html) and the section of screen 14.
enum OwnPointCopy {
    static let section = String(localized: "Eigene Prüfpunkte")
    static let add = String(localized: "Prüfpunkt hinzufügen")
    static let title = String(localized: "Eigener Prüfpunkt")
    static let back = String(localized: "Abnahme")
    static let delete = String(localized: "Löschen")
    static let what = String(localized: "Was wurde geprüft?")
    static let description = String(localized: "Beschreibung")
    static let photo = String(localized: "Foto")
    static let note = String(localized: "Kommt mit Text und Fotos ins Abnahmeprotokoll.")
    static let defect = String(localized: "Mangel")
    static let ok = String(localized: "In Ordnung")
    static let deleteQuestion = String(localized: "Prüfpunkt löschen?")
    static let cancel = String(localized: "Abbrechen")

    static func photos(_ count: Int) -> String { String(localized: "Fotos (\(count))") }
}
