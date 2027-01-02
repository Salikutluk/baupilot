import PhotosUI
import SwiftUI

/// M10 screens (design/screens.md rows 35–50, Ios<Name>.dc.html). Built from the parts the M10 prototypes share:
/// detail inset 50 20, gap 16; titled cards of 46 rows; 48 fields; notes; the bottom action bar.
enum M10Screen: String, CaseIterable, Sendable {
    case projektAnlegen, projektWechseln, mitgliedEinladen, profilBearbeiten, konto, benachrichtigungen, datenexport,
         hilfe, vorlagen, behobeneMaengel, anleitung, dokumenteNachGewerk, gewerkMenue, termineBearbeiten,
         firmaHinzufuegen, leerzustand
    /// Screen 51 (user decision of 06.12.2026): „Konto erstellen“, opened from the login.
    case registrieren
    /// Screen 52 (docs/gewerk-erledigt.md): „Plan anpassen“ over the Gewerk, after its end moved.
    case planAnpassen
    /// Screens 53–56 (docs/kosten-endpreis.md): Kosten, Ausgabe hinzufügen, Endpreis eintragen, Budget.
    case kosten, ausgabe, endpreis, budget
    /// Screens 57–58 (docs/eigenleistung.md): the Eigenleistung form and the Gewerk as Eigenleistung.
    case eigenleistung, gewerkEigen
    /// Screens 61–62 (docs/abschlagszahlungen.md): Abschläge of a trade and one Abschlag.
    case abschlaege, abschlag
    /// Screen 63 (docs/gewerke-verwalten.md): „Gewerk hinzufügen“ from the Zeitplan „+“.
    case gewerkHinzufuegen
    /// Screen 64 (docs/finanzierung.md): one Geldquelle of „Finanzierung“ (screen 56, `budget`).
    case geldquelle
    /// Screens 65–66 (docs/haus-fragen.md): „Fragen zum Bauvorhaben“ after „Bauvorhaben anlegen“, then „Ihr Zeitplan“.
    case hausFragen, zeitplanVorschau
    /// Screen 67 (docs/ux-review-onboarding.md OB-41a): „Ihr Plan steht“ after „Zeitplan übernehmen“.
    case planSteht
    /// Screens 71–72 (docs/rechnungen.md): „Rechnung prüfen“ and „Bezahlt aus“.
    case rechnungPruefen, bezahltAus

    /// The reference name (design/screens.md).
    var name: String { rawValue.prefix(1).uppercased() + rawValue.dropFirst() }

    var identifier: String { "screen.m10.\(rawValue)" }

    /// Back-button labels of the screen pushed above (the prototypes' titles).
    static let titles: [M10Screen: String] = [
        .projektAnlegen: String(localized: "Bauvorhaben"), .projektWechseln: String(localized: "Bauvorhaben"), .mitgliedEinladen: String(localized: "Beteiligte"),
        .profilBearbeiten: String(localized: "Profil bearbeiten"), .konto: String(localized: "Konto"), .benachrichtigungen: String(localized: "Benachrichtigungen"),
        .datenexport: String(localized: "Daten exportieren"), .hilfe: String(localized: "Hilfe"), .vorlagen: String(localized: "Vorlagen"), .behobeneMaengel: String(localized: "Behobene Mängel"),
        .anleitung: String(localized: "Anleitung"), .dokumenteNachGewerk: String(localized: "Nach Gewerk"), .gewerkMenue: String(localized: "Estrich"),
        .termineBearbeiten: String(localized: "Termine"), .firmaHinzufuegen: String(localized: "Firma hinzufügen"), .leerzustand: String(localized: "Bauvorhaben"),
        .registrieren: String(localized: "Konto erstellen"), .planAnpassen: String(localized: "Estrich"),
        .kosten: String(localized: "Kosten"), .ausgabe: String(localized: "Ausgabe"), .endpreis: String(localized: "Endpreis"), .budget: String(localized: "Finanzierung"),
        .eigenleistung: String(localized: "Eigenleistung"), .gewerkEigen: String(localized: "Maler"),
        .abschlaege: String(localized: "Fenster & Türen"), .abschlag: String(localized: "Abschlag"), .gewerkHinzufuegen: String(localized: "Neues Gewerk"),
        .geldquelle: String(localized: "Geldquelle"),
        .hausFragen: String(localized: "Fragen"), .zeitplanVorschau: String(localized: "Ihr Zeitplan"), .planSteht: String(localized: "Ihr Plan steht"),
        .rechnungPruefen: String(localized: "Rechnung prüfen"), .bezahltAus: String(localized: "Bezahlt aus"),
    ]
}

enum M10Action: Equatable {
    case back
    case open(M10Screen)
    case signOut
    /// M10 S1 (live only): „Anlegen“, a project row of „Bauvorhaben wechseln“, „Senden“ (role index of the segments).
    case createProject(NewProject)
    case switchProject(String)
    /// `replacing`: the membership of the open invitation this one changes („Einladung ändern“, „Erneut senden“).
    case invite(email: String, role: Int, replacing: String?)
    /// „Einladung zurückziehen“ on an open invitation of „Beteiligte“ (its membership).
    case cancelInvite(String)
    /// M10 A-P2/A-P6 (live only): „Sichern“ in Profil bearbeiten and Firma hinzufügen, „Gewerk löschen“, a template.
    case saveProfile(first: String, last: String, phone: String)
    /// `trade` is the index of the „Gewerk“ segments (`M10Copy.firmTrades`).
    case addFirm(name: String, email: String, phone: String, contact: String, trade: Int)
    /// docs/ux-review-4.md UX4-A: „Sichern“ in „Hausanbieter“.
    case saveHouseProvider(name: String, email: String, phone: String, contact: String)
    /// M10 data (decision 2, 6; live only): „Termine“ → „Sichern“, „Vorlage anlegen“, „Konto löschen“, „Foto ändern“,
    /// „ZIP erstellen und teilen“.
    case saveDates(dates: [String], schedule: Bool, remind: Bool)
    case addTemplate
    case deleteAccount
    case photo(Data)
    case export
    /// „Konto erstellen“ (live only).
    case register(first: String, last: String, email: String, password: String)
    case deleteTrade
    /// docs/haus-fragen.md: „Als optional markieren“ / „Fest einplanen“.
    case toggleOptional
    /// docs/gewerk-erledigt.md: „Als erledigt markieren“ / „Wieder öffnen“ and the dialog's two buttons.
    case markDone
    case keepPlan
    case movePlan
    /// „Nach Gewerk“ (live only): a trade or a document.
    case route(AppRoute)
    case useTemplate(String)
    /// M10 A-P2 (live only): Konto → „Passwort ändern“.
    case changePassword
    /// docs/kosten-endpreis.md: the cost screens.
    case cost(CostAction)
    /// docs/ux-review-3.md UX3-2: the report „Behobene Mängel“ of a trade; `nil`: the choice when several trades have one.
    case report(tradeId: String?)
}

/// M10 S1: the live content of the project screens; `nil` keeps the prototype's content (snapshots).
/// „Behobene Mängel“ row: title, „Gewerk · zuständig“, „behoben 18.12.“ and (FE-8) the resolution photo: `nil` none,
/// `.some(nil)` a photo whose file is not on this device (the placeholder), else its file.
/// docs/ux-review-3.md UX3-11: `trade`, the trade's name for screen 76.
typealias ResolvedRow = (String, String, String, photo: URL??, trade: String)

struct M10ProjectsLive {
    /// „Bauvorhaben wechseln“: id, title, subtitle, active.
    var projects: [(id: String, title: String, sub: String, active: Bool)] = []
    /// „Beteiligte einladen“: name, subtitle, pending; the membership, e-mail and role index (segments) of an invitation.
    var members: [(name: String, sub: String, pending: Bool, id: String, email: String, role: Int)] = []
    /// „Profil bearbeiten“: the current first and last name, phone and e-mail.
    var profile = (first: "", last: "", phone: "", email: "", initials: "")
    /// „Behobene Mängel“: the defects resolved in the app and the total resolved count; `nil` until loaded.
    var resolved: (rows: [ResolvedRow], total: Int)?
    /// docs/ux-review-3.md UX3-2: the trades with resolved defects, by phase („Bericht“ in 44, the menu row in 47).
    var reportTrades: [String] = []
    /// „Termine“: the trade's dates (TT.MM.JJJJ) and switches; `nil` until loaded.
    var dates: (dates: [String], schedule: Bool, remind: Bool)?
    /// „Vorlagen“: the project's own templates (title, text), listed before the bundled ones.
    var templates: [(String, String)] = []
    /// „Profil bearbeiten“: the profile photo, if one was chosen.
    var photo: URL?
    /// The trade the menu, „Termine“ and „Firma hinzufügen“ belong to.
    var trade: (id: String, name: String)?
    /// docs/gewerk-erledigt.md: the trade is done (menu „Wieder öffnen“) and the „Plan anpassen“ texts.
    var done = false
    /// docs/eigenleistung.md: the trade is an Eigenleistung (menu „Eigenleistung bearbeiten“).
    var selfPerformed = false
    /// docs/haus-fragen.md: the trade is optional (menu „Fest einplanen“).
    var optional = false
    /// docs/ux-review-4.md UX4-A: the trade is over the Hausanbieter (menu „Hausanbieter bearbeiten“, screen 49 edits it).
    var houseProvider: HouseProvider?
    var replan: PlanShift.Dialog?
    /// „Nach Gewerk“: every trade by phase with its documents, then those without a trade (`route` is `nil`).
    var byTrade: [(name: String, route: AppRoute?, documents: [(title: String, sub: String, route: AppRoute?)])] = []
    /// docs/kosten-endpreis.md: Kosten, Ausgabe, Budget and Endpreis.
    var costs: CostsLive?
    /// docs/ux-review-rollen.md RO-24a/c: a Handwerker in a real project (known role); the menu hides the lead entries.
    var craftsman = false
    /// RO-24d: false once the members show the signed-in user did not create the project.
    var mayInvite = true
}

// MARK: - parts

struct M10Row: Identifiable {
    var id: String { label }
    let label: String
    var sub: String?
    var value: String?
    var icon: BaupilotIcon?
    var tile: (ColorToken, ColorToken)?
    var badge: (String, ColorToken, ColorToken)?
    var check = false
    var toggle: Bool?
    var link = true
    var color: ColorToken = Tokens.text
    var weight: InterWeight = .regular
    var number: String?
    /// M10 (live): the row acts on its own (e.g. „Passwort ändern“).
    var action: (() -> Void)?
    var identifier: String?
    /// FE-8: the 44 pt resolution photo in place of the tile (`.some(nil)`: the placeholder).
    var photo: URL?? = nil
    /// docs/ux-review-3.md UX3-11: a tap on the photo opens it (screen 76).
    var onPhoto: (() -> Void)? = nil
}

struct M10Frame<Content: View, Bottom: View>: View {
    let screen: M10Screen
    var top: CGFloat = 50
    @ViewBuilder let content: () -> Content
    @ViewBuilder let bottom: () -> Bottom

    var body: some View {
        ZStack(alignment: .bottom) {
            Tokens.bg.color
            ScrollView(.vertical) {
                VStack(alignment: .leading, spacing: 16) { content() }
                    .padding(EdgeInsets(top: top, leading: 20, bottom: 120, trailing: 20))
                    .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
            }
            .scrollIndicators(.hidden)
            bottom()
        }
        .foregroundStyle(Tokens.text.color)
        .ignoresSafeArea()
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(screen.identifier)
    }
}

extension M10Frame where Bottom == EmptyView {
    init(screen: M10Screen, top: CGFloat = 50, @ViewBuilder content: @escaping () -> Content) {
        self.init(screen: screen, top: top, content: content, bottom: { EmptyView() })
    }
}

private struct M10Title: View {
    let text: String
    var sub: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(text).interText(28, .bold, tracking: -0.5).accessibilityAddTraits(.isHeader)
            if let sub { Text(sub).interText(15, .regular).foregroundStyle(Tokens.muted.color) }
        }
    }
}

struct M10Section: View {
    var title: String?
    let rows: [M10Row]
    /// M10 S1: a tap on row `index` (live project rows); `nil` keeps the rows inert.
    var onTap: ((Int) -> Void)?
    var rowIdentifier = "projects.row"
    /// M10 (live): reports a flipped switch by its row label.
    var onToggle: ((String, Bool) -> Void)?
    /// UX-Review 2 (ProjektWechseln): the sheet's reference has Chrome's unrounded line box for the row label
    /// (16 × 1.21 = 19.36); the older M10 references keep the rounded 20 (DokumenteNachGewerk went from 2.62 to 2.87 %
    /// with it), so only the sheet sets this. The header's 15.73 made the sheet worse (1.69 against 1.52 %).
    var chromeLineBox = false
    /// docs/ux-review-3.md UX3-2a: the subtitle breaks like Chrome (`GreedyLabel`: no last-word push-down), so
    /// „Treppenhaus · Rohbau / Kraft“ wraps where the prototype wraps. Only Behobene Mängel (44) sets it; the other M10
    /// screens keep their goldens.
    var greedySub = false
    @State private var toggles: [String: Bool] = [:]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let title { SectionHeader(title, style: .caps(inset: 14)) }
            VStack(spacing: 0) {
                ForEach(Array(rows.enumerated()), id: \.offset) { index, row in
                    if let action = row.action {
                        Button(action: action) { rowView(row, divider: index > 0).contentShape(Rectangle()) }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier(row.identifier ?? "\(rowIdentifier).\(index)")
                    } else if let onTap {
                        Button { onTap(index) } label: { rowView(row, divider: index > 0).contentShape(Rectangle()) }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("\(rowIdentifier).\(index)")
                    } else {
                        rowView(row, divider: index > 0)
                    }
                }
            }
            .background(Tokens.surface.color, in: RoundedRectangle(cornerRadius: 16))
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
    }

    private func rowView(_ row: M10Row, divider: Bool) -> some View {
        VStack(spacing: 0) {
            if divider { Rectangle().fill(Tokens.border.color).frame(height: 1) }
            HStack(spacing: 12) {
                if let photo = row.photo {
                    Group {
                        if let file = photo {
                            FileThumbnail(url: file)
                        } else {
                            Icon(.image, size: 22, color: Tokens.muted.color)
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                                .background(Tokens.chip.core.color)
                        }
                    }
                    .frame(width: 44, height: 44)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .contentShape(Rectangle())
                    .onTapGesture { row.onPhoto?() }
                    .accessibilityElement()
                    .accessibilityLabel(DefectResolve.photo)
                    .accessibilityAddTraits(row.onPhoto == nil ? .isImage : [.isImage, .isButton])
                    .accessibilityIdentifier("resolved.photo")
                }
                if let icon = row.icon {
                    let (bg, fg) = row.tile ?? (Tokens.aSoft, Tokens.aFg)
                    Icon(icon, size: 18, color: fg.color)
                        .frame(width: 32, height: 32)
                        .background(bg.color, in: RoundedRectangle(cornerRadius: 10))
                }
                VStack(alignment: .leading, spacing: 2) {
                    // Long labels wrap like Chrome; next to a value the label keeps one line (the value takes its width).
                    Text(row.label).interText(16, row.weight, lines: row.value == nil ? .block : .single)
                        .padding(.vertical, chromeLineBox ? -0.32 : 0)
                        .foregroundStyle(row.color.color)
                    if let sub = row.sub {
                        if greedySub {
                            GreedyLabel(text: sub, size: 13, weight: .regular, color: Tokens.muted, lineHeight: .factor(1.35))
                        } else {
                            Text(sub).interText(13, .regular, lineHeight: .factor(1.35), lines: .greedy)
                                .foregroundStyle(Tokens.muted.color)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if let value = row.value {
                    Text(value).interText(15, .regular).foregroundStyle(Tokens.muted.color).fixedSize()
                }
                if let (text, bg, fg) = row.badge {
                    Text(text).interText(12, .semibold).foregroundStyle(fg.color)
                        .padding(.horizontal, 8).padding(.vertical, 3)
                        .background(bg.color, in: RoundedRectangle(cornerRadius: 8)).fixedSize()
                }
                if row.check { Icon(.checkW26, size: 20, color: Tokens.accent.color).accessibilityLabel("Aktiv") }
                if let initial = row.toggle {
                    let on = toggles[row.label] ?? initial
                    IosToggle(isOn: on, accessibilityLabel: row.label) {
                        toggles[row.label] = !on
                        onToggle?(row.label, !on)
                    }
                } else if row.link {
                    Icon(.chevronRightW22, size: 16, color: Tokens.muted.color)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
        }
        // CSS border-box: min-height 46 includes the 1 top border of a divided row.
        .frame(minHeight: 46)
        .accessibilityElement(children: .combine)
    }
}

struct M10Field: View {
    let label: String
    let value: String
    var muted = false
    /// M10 S1 (live): an editable field; `nil` draws the prototype's fixed value.
    var text: Binding<String>?
    var identifier: String?
    /// „Konto erstellen“: a hidden password, and a 13 `muted` hint below the field.
    var secure = false
    var hint: String?
    /// docs/kosten-endpreis.md: the muted text of an empty editable field („z. B. KfW, Förderung“).
    var prompt: String?
    /// docs/eigene-pruefpunkte.md: screen 59's field border (IosEigenerPruefpunkt:33).
    var border = Tokens.fieldBorder
    /// Label-to-field gap and text inset; screen 59 uses 5 (EP-I13) and 15 (14 padding inside the 1 pt border).
    var labelSpacing: CGFloat = 6
    var inset: CGFloat = 14
    /// UX-5 (live): the field opens the system date picker instead of the keyboard; look and text stay.
    var date: DateEntry?
    /// docs/ux-review-feedback.md FB-18a/b: „ *“ after the label, and the error under the field (it replaces the hint).
    var required = false
    var error: String?
    /// FB-18b (live): the form's focus; the field is focused while it equals `identifier`.
    var focus: FocusState<String?>.Binding?

    var body: some View {
        VStack(alignment: .leading, spacing: labelSpacing) {
            // Chrome's line box 13 × 1.21 = 15.73 (not the rounded 16): with the darker `fieldBorder` (UX-Review 2 FA-1)
            // the 0.27 pt per field showed as a growing offset of every following field.
            Text(FieldMark.label(label, required: required)).interText(13, .semibold).foregroundStyle(Tokens.muted.color)
                .scaledFrame(height: 15.73, alignment: .leading)
                .accessibilityLabel(label)
            if let text, let date {
                DateEntryButton(title: label, entry: date, text: text, identifier: identifier ?? label) {
                    let empty = text.wrappedValue.isEmpty
                    box(Text(empty ? (prompt ?? "") : text.wrappedValue).interText(16, .regular)
                        .foregroundStyle((empty ? Tokens.muted : Tokens.text).color))
                }
                .accessibilityHint(error ?? "")
            } else {
                box(field)
            }
            if let error {
                FieldError(error)
            } else if let hint {
                Text(hint).interText(13, .regular).foregroundStyle(Tokens.muted.color)
            }
        }
        .accessibilityElement(children: text == nil ? .combine : .contain)
    }

    private func box(_ content: some View) -> some View {
        content
            .padding(.horizontal, inset)
            .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
            .background(Tokens.surface.color, in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(FieldMark.border(border, error: error).color, lineWidth: 1))
    }

    @ViewBuilder
    private var field: some View {
        if let focus, let identifier {
            input.focused(focus, equals: identifier)
        } else {
            input
        }
    }

    @ViewBuilder
    private var input: some View {
                if let text, secure {
                    SecureField("", text: text)
                        .textContentType(.password)
                        .font(.inter(16, .regular))
                        .foregroundStyle(Tokens.text.color)
                        .accessibilityLabel(label)
                        .accessibilityHint(error ?? "")
                        .accessibilityIdentifier(identifier ?? label)
                } else if let text {
                    TextField("", text: text, prompt: prompt.map { Text($0).foregroundStyle(Tokens.muted.color) })
                        .font(.inter(16, .regular))
                        .foregroundStyle(Tokens.text.color)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(identifier == "invite.email" || identifier == "trade.firm.2" || identifier == "register.email" ? .never : .sentences)
                        .accessibilityLabel(label)
                        .accessibilityHint(error ?? "")
                        .accessibilityIdentifier(identifier ?? label)
                } else {
                    Text(value).interText(16, .regular).foregroundStyle((muted ? Tokens.muted : Tokens.text).color)
                }
    }
}

struct M10Note: View {
    enum Tone { case info, warn }
    let text: String
    var tone: Tone = .info
    var icon: BaupilotIcon = .infoW22

    var body: some View {
        let (bg, fg) = tone == .info ? (Tokens.iSoft, Tokens.iFg) : (Tokens.wSoft, Tokens.wFg.core)
        HStack(alignment: .top, spacing: 10) {
            Icon(icon, size: 20, color: fg.color)
            Text(text).interText(14, .regular, lineHeight: .factor(1.4), lines: .greedy)
                .foregroundStyle(fg.color)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(EdgeInsets(top: 12, leading: 14, bottom: 12, trailing: 14))
        .background(bg.color, in: RoundedRectangle(cornerRadius: 12))
        .accessibilityElement(children: .combine)
    }
}

private struct M10Foot: View {
    let text: String

    var body: some View {
        Text(text).interText(13, .regular, lineHeight: .factor(1.4), lines: .greedy)
            .foregroundStyle(Tokens.muted.color)
            .padding(.horizontal, 14)
            .padding(.top, -6)
    }
}

struct M10Segments: View {
    let label: String
    let options: [String]
    @State var selected: Int
    /// M10 S1 (live): reports the chosen index.
    var onChange: ((Int) -> Void)?
    /// docs/ux-review-rollen.md RO-24f: a quiet line under the segments for the chosen option.
    var lines: [String]?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label).interText(13, .semibold).foregroundStyle(Tokens.muted.color)
            SegmentedControl(
                segments: options, selection: selected, height: .medium, background: .seg,
                accessibilityLabel: label, onSelect: { selected = $0; onChange?($0) })
            if let lines, lines.indices.contains(selected) {
                QuietLine(lines[selected], identifier: "invite.roleLine")
            }
        }
    }
}

private struct M10Bar: View {
    /// `nil`: only the secondary link (screen 67 without an open trade).
    let label: String?
    var secondary: String?
    var action: (() -> Void)?
    var secondaryAction: (() -> Void)?

    var body: some View {
        VStack(spacing: 4) {
            if let label {
                Button { action?() } label: {
                    Text(label).interText(17, .semibold).foregroundStyle(Tokens.onAccent.color)
                        .frame(maxWidth: .infinity, minHeight: 50)
                        .background(Tokens.accent.color, in: RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("m10.primary")
            }
            if let secondary {
                Button { secondaryAction?() } label: {
                    Text(secondary).interText(16, .semibold).foregroundStyle(Tokens.accent.color)
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("m10.secondary")
            }
        }
        .padding(EdgeInsets(top: 12, leading: 20, bottom: 34, trailing: 20))
        .background(Tokens.bar.color)
        .overlay(alignment: .top) { Rectangle().fill(Tokens.border.color).frame(height: 1) }
    }
}

/// Screen 67 (IosPlanSteht.dc.html, OB-41a), laid out like the Leerzustand: the 96 `oSoft` tile with the 48 `oFg` check,
/// „Ihr Plan steht“ 26 700, the text 16 `muted`; „Angebote für <Gewerk> einholen“ and „Zur Übersicht“. Without an open
/// trade „Alle Gewerke sind erledigt.“ and only „Zur Übersicht“.
struct PlanStehtScreen: View {
    let next: String?
    var onOffers: (() -> Void)?
    var onOverview: (() -> Void)?

    var body: some View {
        M10Frame(screen: .planSteht) {
            VStack(spacing: 14) {
                Icon(.check, size: 48, color: Tokens.oFg.color)
                    .frame(width: 96, height: 96)
                    .background(Tokens.oSoft.color, in: RoundedRectangle(cornerRadius: 28))
                    .accessibilityHidden(true)
                Text(HausCopy.doneTitle).interText(26, .bold, tracking: -0.4).accessibilityAddTraits(.isHeader)
                Text(next == nil ? HausCopy.allDone : HausCopy.doneText)
                    .interText(16, .regular, lineHeight: .factor(1.45), lines: .greedy)
                    .foregroundStyle(Tokens.muted.color)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(EdgeInsets(top: 120, leading: 12, bottom: 0, trailing: 12))
        } bottom: {
            M10Bar(
                label: next.map(HausCopy.offers), secondary: HausCopy.overview, action: onOffers, secondaryAction: onOverview)
        }
    }
}

/// docs/ux-review-2-navigation.md NV-7/NV-7a, screen 36 (IosProjektWechseln.dc.html:19-31): „Bauvorhaben wechseln“ as a
/// sheet over the current screen: 40 % scrim, r14 top corners, `bg`, padding 8 20 34, 14 apart; the 36 × 5 grabber in
/// `off`, the title row with „Fertig“, then the groups. The scrim and „Fertig“ close it.
struct ProjectsSheet<Content: View>: View {
    let onDone: () -> Void
    @ViewBuilder let content: () -> Content

    var body: some View {
        ZStack(alignment: .bottom) {
            Tokens.scrim.color
                .onTapGesture(perform: onDone)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 14) {
                Capsule().fill(Tokens.off.color).frame(width: 36, height: 5)
                    .frame(maxWidth: .infinity)
                    .accessibilityHidden(true)
                content()
            }
            .padding(EdgeInsets(top: 8, leading: 20, bottom: 34, trailing: 20))
            .background(Tokens.bg.color, in: UnevenRoundedRectangle(topLeadingRadius: 14, topTrailingRadius: 14))
            .foregroundStyle(Tokens.text.color)
            .accessibilityElement(children: .contain)
            .accessibilityAddTraits(.isModal)
            .accessibilityLabel("Bauvorhaben wechseln")
            .accessibilityIdentifier("projects.sheet")
        }
        .ignoresSafeArea()
    }
}

/// „Bauvorhaben“ 22/700, the count 15 `muted`, „Fertig“ 17/600 `accent` (≥ 44) on the right.
struct ProjectsSheetTitle: View {
    let sub: String
    /// ES-7: the example's sub wraps to two lines.
    var subLines = 1
    let onDone: () -> Void

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                // Inter's normal line height (1.21 em: 26.62 and 18.15 in Chrome); SwiftUI rounds each line up.
                Text("Bauvorhaben").interText(22, .bold, tracking: -0.3).accessibilityAddTraits(.isHeader)
                    .scaledFrame(height: 26.62, alignment: .leading)
                Text(sub).interText(15, .regular, lines: subLines > 1 ? .greedy : .single).foregroundStyle(Tokens.muted.color)
                    .scaledFrame(height: 18.15 * CGFloat(subLines), alignment: subLines > 1 ? .topLeading : .leading)
            }
            .accessibilityElement(children: .combine)
            Spacer(minLength: 0)
            Button(action: onDone) {
                Text("Fertig").interText(17, .semibold).foregroundStyle(Tokens.accent.color)
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("projects.done")
        }
    }
}

// MARK: - screens

struct M10ScreenView: View {
    let screen: M10Screen
    /// M10 S1: live project content and editable forms; `nil` keeps the prototype (snapshots, demo).
    var live: M10ProjectsLive?
    var onAction: (M10Action) -> Void = { _ in }
    /// docs/ux-review-3.md UX3-2: the Gewerk-Menü's gallery state with „Behobene Mängel als PDF“ (prototype `report`).
    var report = false
    /// docs/ux-review-4.md UX4-A: the gallery states of 47 and 49 for a trade over the Hausanbieter (prototype `haus`).
    var haus = false
    /// UX3-11: the resolution photos of 44 open screen 76.
    @Environment(\.showPhotos) private var showPhotos
    @Environment(\.openExample) private var openExample
    /// docs/ux-review-2-erster-start.md ES-7: the switcher's example variant.
    @Environment(\.exampleMode) private var exampleMode

    @State private var name = ""
    @State private var address = ""
    @State private var start = ""
    @State private var build = 0
    @State private var email = ""
    @State private var role = 2
    @State private var phone = ""
    @State private var contact = ""
    @State private var trade = 0
    @State private var schedule = true
    @State private var remind = true
    @State private var seeded = false
    @State private var datesSeeded = false
    @State private var providerSeeded = false
    @State private var pickedPhoto: PhotosPickerItem?
    @State private var pickingPhoto = false
    @State private var password = ""
    @State private var agreed = false
    /// „Beteiligte einladen“: the open invitation whose choices show, and the one „Senden“ changes.
    @State private var invitePick: Int?
    @State private var replacing: (id: String, email: String)?
    /// docs/ux-review-feedback.md FB-18b: the focused field and which errors show.
    @FocusState private var focused: String?
    @State private var checks = FieldChecks()

    private var back: () -> Void { { onAction(.back) } }

    private func modal(_ cancel: String, _ title: String, _ confirm: String) -> some View {
        BackBar.modal(cancel: cancel, title: title, confirm: confirm, onCancel: back, cancelIdentifier: "m10.cancel")
    }

    private func backBar(_ label: String, trailing: BackBar.Trailing = .none) -> some View {
        BackBar(label: label, action: back, trailing: trailing)
    }

    /// FB-18b: „Sichern“ shows every error and focuses the first faulty field; nothing is saved then.
    private func check(_ errors: FieldErrors, then act: () -> Void) {
        checks.check(errors, focus: { focused = $0 }, then: act)
    }

    private func shown(_ id: String, _ errors: FieldErrors) -> String? { live == nil ? nil : checks.error(id, in: errors) }

    private var projectErrors: FieldErrors { [("project.new.name", FieldRules.required(name, FieldRules.Copy.projectName))] }
    private var inviteErrors: FieldErrors { [("invite.email", FieldRules.email(email))] }
    private var firmErrors: FieldErrors {
        [("trade.firm.0", FieldRules.required(name, FieldRules.Copy.firmName)), ("trade.firm.2", FieldRules.email(email, optional: true))]
    }
    private var registerErrors: FieldErrors {
        [("register.first", FieldRules.name(first: name, last: address)), ("register.email", FieldRules.email(email)),
         ("register.password", FieldRules.password(password))]
    }

    var body: some View {
        content.onChange(of: focused) { old, _ in checks.leave(old) }
    }

    @ViewBuilder
    private var content: some View {
        switch screen {
        case .projektAnlegen:
            M10Frame(screen: screen) {
                if live != nil {
                    BackBar.modal(
                        cancel: String(localized: "Abbrechen"), title: String(localized: "Bauvorhaben"), confirm: String(localized: "Anlegen"), onCancel: back,
                        onConfirm: {
                            check(projectErrors) {
                                onAction(.createProject(NewProject(
                                    name: name, address: address, constructionStart: start,
                                    construction: [String(localized: "Massiv"), String(localized: "Holz"), String(localized: "Fertighaus")][build])))
                            }
                        },
                        cancelIdentifier: "m10.cancel", confirmIdentifier: "project.new.create")
                    M10Field(
                        label: String(localized: "Name"), value: "", text: $name, identifier: "project.new.name", required: true,
                        error: shown("project.new.name", projectErrors), focus: $focused)
                    M10Field(label: String(localized: "Adresse"), value: "", text: $address, identifier: "project.new.address")
                    M10Field(label: String(localized: "Baubeginn"), value: "", text: $start, identifier: "project.new.start", date: .month(removable: true))
                    M10Segments(label: String(localized: "Bauweise"), options: [String(localized: "Massiv"), String(localized: "Holz"), String(localized: "Fertighaus")], selected: 0) { build = $0 }
                } else {
                    modal(String(localized: "Abbrechen"), String(localized: "Bauvorhaben"), String(localized: "Anlegen"))
                    M10Field(label: String(localized: "Name"), value: String(localized: "Einfamilienhaus Musterweg 12"), required: true)
                    M10Field(label: String(localized: "Adresse"), value: String(localized: "Musterweg 12, 12345 Musterstadt"))
                    M10Field(label: String(localized: "Baubeginn"), value: String(localized: "März 2026"))
                    M10Segments(label: String(localized: "Bauweise"), options: [String(localized: "Massiv"), String(localized: "Holz"), String(localized: "Fertighaus")], selected: 0)
                }
                // docs/ux-review-onboarding.md OB-41b.
                M10Note(text: String(localized: "Sie legen das Bauvorhaben als Bauherr an. Danach passen Sie den Zeitplan an Ihr Haus an."))
            }
        case .projektWechseln:
            ProjectsSheet(onDone: back) {
                let add = M10Row(
                    label: String(localized: "Neues Bauvorhaben anlegen"), icon: .plusW24, tile: (Tokens.aSoft, Tokens.accent), link: false,
                    color: Tokens.accent, weight: .semibold, action: { onAction(.open(.projektAnlegen)) }, identifier: "projects.new")
                if let exampleMode {
                    // ES-7: the example only, „Eigenes Bauvorhaben anlegen“ in place of „Neues Bauvorhaben anlegen“.
                    ProjectsSheetTitle(sub: ExampleCopy.switcherSub, subLines: 2, onDone: back)
                    M10Section(rows: [
                        M10Row(label: String(localized: "Einfamilienhaus Musterweg 12"), sub: ExampleCopy.projectSub, icon: .home, check: true, link: false, weight: .semibold),
                        M10Row(
                            label: ExampleCopy.create, icon: .plusW24, tile: (Tokens.aSoft, Tokens.accent), link: false,
                            color: Tokens.accent, weight: .semibold, action: exampleMode.onCreate, identifier: "projects.new"),
                    ], chromeLineBox: true)
                } else if let live {
                    let count = live.projects.count
                    ProjectsSheetTitle(sub: count == 1 ? String(localized: "1 Bauvorhaben, aktiv") : String(localized: "\(count) Bauvorhaben, eines aktiv"), onDone: back)
                    M10Section(title: String(localized: "Meine Bauvorhaben"), rows: live.projects.map { p in
                        p.active
                            ? M10Row(label: p.title, sub: p.sub, icon: .home, check: true, link: false, weight: .semibold)
                            : M10Row(label: p.title, sub: p.sub, icon: .home, tile: (Tokens.chip.core, Tokens.muted))
                    } + [add], onTap: { index in
                        if let project = live.projects[safe: index] { onAction(.switchProject(project.id)) }
                    }, chromeLineBox: true)
                } else {
                    ProjectsSheetTitle(sub: String(localized: "3 Bauvorhaben, eines aktiv"), onDone: back)
                    M10Section(title: String(localized: "Meine Bauvorhaben"), rows: [
                        M10Row(label: String(localized: "Einfamilienhaus Musterweg 12"), sub: String(localized: "Bauherr · Baubeginn März 2026"), icon: .home, check: true, link: false, weight: .semibold),
                        M10Row(label: String(localized: "Garage Lindenstraße 4"), sub: String(localized: "Bauherr · Baubeginn Mai 2027"), icon: .home, tile: (Tokens.chip.core, Tokens.muted)),
                        M10Row(label: String(localized: "Anbau Am Hang 7"), sub: String(localized: "Bauleitung · eingeladen von J. Kraus"), icon: .home, tile: (Tokens.chip.core, Tokens.muted)),
                        add,
                    ], chromeLineBox: true)
                    M10Section(title: String(localized: "Einladungen"), rows: [
                        M10Row(label: String(localized: "Sanierung Gartenweg 2"), sub: String(localized: "Einladung von P. Hoffmann · als Handwerker"), icon: .mail,
                               tile: (Tokens.iSoft, Tokens.iFg), badge: (String(localized: "Annehmen"), Tokens.aSoft, Tokens.aFg), link: false),
                    ], chromeLineBox: true)
                }
            }
        case .mitgliedEinladen:
            M10Frame(screen: screen) {
                if let live {
                    BackBar.modal(
                        cancel: String(localized: "Abbrechen"), title: String(localized: "Beteiligte einladen"), confirm: live.mayInvite ? String(localized: "Senden") : "",
                        onCancel: back,
                        onConfirm: live.mayInvite ? { check(inviteErrors) { onAction(.invite(email: email, role: role, replacing: replacing?.id)) } } : nil,
                        cancelIdentifier: "m10.cancel", confirmIdentifier: live.mayInvite ? "invite.send" : nil)
                    if live.mayInvite {
                        M10Field(
                            label: String(localized: "E-Mail"), value: "", text: $email, identifier: "invite.email", required: true,
                            error: shown("invite.email", inviteErrors), focus: $focused)
                        M10Segments(
                            label: String(localized: "Rolle"), options: [String(localized: "Bauherr"), String(localized: "Bauleitung"), String(localized: "Handwerker")], selected: role,
                            onChange: { role = $0 }, lines: ScreenCopy.Roles.lines)
                            .id(replacing?.id ?? "")
                        if let replacing {
                            QuietLine(String(localized: "Sie ändern die Einladung an \(replacing.email). „Senden“ schickt eine neue Einladung, der bisherige Link gilt dann nicht mehr."),
                                      identifier: "invite.replacing")
                        }
                        M10Note(text: "Die Einladung kommt per E-Mail. Mit dem Link tritt die Person dem Bauvorhaben bei und sieht nur dessen Daten.", icon: .mail)
                    } else {
                        // RO-24d: only who created the project invites; the members stay listed.
                        QuietLine(AppAlert.inviteForbidden.text, identifier: "invite.forbidden")
                    }
                    if !live.members.isEmpty {
                        M10Section(title: String(localized: "Beteiligte"), rows: live.members.enumerated().map { index, m in
                            // An open invitation opens its choices (change, send again, withdraw) for who may invite.
                            M10Row(label: m.name, sub: m.sub, icon: m.pending ? .mail : .user, tile: (Tokens.chip.core, Tokens.muted),
                                   badge: m.pending ? (String(localized: "Offen"), Tokens.wSoft, Tokens.wFg.core) : nil, link: false,
                                   action: m.pending && live.mayInvite && !m.id.isEmpty ? { invitePick = index } : nil,
                                   identifier: "invite.member.\(index)")
                        })
                    }
                } else {
                    modal(String(localized: "Abbrechen"), String(localized: "Beteiligte einladen"), String(localized: "Senden"))
                    M10Field(label: String(localized: "E-Mail"), value: "anna.berger@example.com", required: true)
                    M10Segments(label: String(localized: "Rolle"), options: [String(localized: "Bauherr"), String(localized: "Bauleitung"), String(localized: "Handwerker")], selected: 1)
                    M10Note(text: "Die Einladung kommt per E-Mail. Mit dem Link tritt die Person dem Bauvorhaben bei und sieht nur dessen Daten.", icon: .mail)
                    M10Section(title: String(localized: "Beteiligte · Musterweg 12"), rows: [
                        M10Row(label: String(localized: "Max Mustermann (Sie)"), sub: String(localized: "Bauherr"), icon: .user, link: false),
                        M10Row(label: String(localized: "Julia Kraus"), sub: String(localized: "Bauleitung · Architektin"), icon: .user, tile: (Tokens.chip.core, Tokens.muted), link: false),
                        M10Row(label: String(localized: "Fensterbau Weber GmbH"), sub: String(localized: "Handwerker · Fenster & Türen"), icon: .building, tile: (Tokens.chip.core, Tokens.muted), link: false),
                        M10Row(label: String(localized: "Elektro Schmitt"), sub: String(localized: "Handwerker · eingeladen am 02.12."), icon: .mail, tile: (Tokens.chip.core, Tokens.muted),
                               badge: (String(localized: "Offen"), Tokens.wSoft, Tokens.wFg.core), link: false),
                    ])
                }
            }
            .confirmationDialog(
                live?.members[safe: invitePick ?? -1]?.email ?? "",
                isPresented: Binding(get: { invitePick != nil }, set: { if !$0 { invitePick = nil } }), titleVisibility: .visible,
                presenting: live?.members[safe: invitePick ?? -1]
            ) { m in
                Button(String(localized: "Einladung ändern")) {
                    email = m.email
                    role = m.role
                    replacing = (m.id, m.email)
                    focused = "invite.email"
                }
                .accessibilityIdentifier("invite.change")
                Button(String(localized: "Erneut senden")) { onAction(.invite(email: m.email, role: m.role, replacing: m.id)) }
                    .accessibilityIdentifier("invite.resend")
                Button(String(localized: "Einladung zurückziehen"), role: .destructive) { onAction(.cancelInvite(m.id)) }
                    .accessibilityIdentifier("invite.cancel")
                Button(String(localized: "Abbrechen"), role: .cancel) {}
            } message: { _ in
                Text("Der Link der bisherigen Einladung gilt danach nicht mehr.")
            }
            .onChange(of: live?.members.map(\.id) ?? []) { _, ids in
                // The changed invitation is gone once the new one is sent: the form starts empty again.
                if let id = replacing?.id, !ids.contains(id) {
                    replacing = nil
                    email = ""
                    role = 2
                }
            }
        case .profilBearbeiten:
            M10Frame(screen: screen) {
                if let live {
                    BackBar.modal(
                        cancel: String(localized: "Abbrechen"), title: String(localized: "Profil bearbeiten"), confirm: String(localized: "Sichern"), onCancel: back,
                        onConfirm: { onAction(.saveProfile(first: name, last: address, phone: phone)) },
                        cancelIdentifier: "m10.cancel", confirmIdentifier: "profile.edit.save")
                    VStack(spacing: 8) {
                        if let photo = live.photo.flatMap({ UIImage(contentsOfFile: $0.path) }) {
                            Image(uiImage: photo).resizable().scaledToFill().frame(width: 88, height: 88).clipShape(Circle())
                                .accessibilityIdentifier("avatar.photo")
                        } else {
                            Text(live.profile.initials).interText(30, .bold).foregroundStyle(Tokens.onAccent.color)
                                .frame(width: 88, height: 88).background(Tokens.accent.color, in: Circle())
                        }
                        // M10 „Foto ändern“: the system photo picker; the photo goes on as a JPEG of at most 1024 px.
                        Button { pickingPhoto = true } label: {
                            Text("Foto ändern").interText(15, .semibold).foregroundStyle(Tokens.accent.color).frame(minHeight: 44)
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("profile.edit.photo")
                        .photosPicker(isPresented: $pickingPhoto, selection: $pickedPhoto, matching: .images)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .onChange(of: pickedPhoto) { _, item in
                        guard let item else { return }
                        Task {
                            if let data = try? await item.loadTransferable(type: Data.self), let jpeg = M10Copy.avatarJPEG(data) {
                                onAction(.photo(jpeg))
                            } else {
                                onAction(.photo(Data()))
                            }
                            pickedPhoto = nil
                        }
                    }
                    // Name and address states carry first and last name here (one form per screen).
                    M10Field(label: String(localized: "Vorname"), value: "", text: $name, identifier: "profile.edit.first")
                    M10Field(label: String(localized: "Nachname"), value: "", text: $address, identifier: "profile.edit.last")
                    M10Field(label: String(localized: "Telefon"), value: "", text: $phone, identifier: "profile.edit.phone")
                    M10Field(label: String(localized: "E-Mail"), value: live.profile.email, muted: true)
                } else {
                    modal(String(localized: "Abbrechen"), String(localized: "Profil bearbeiten"), String(localized: "Sichern"))
                    VStack(spacing: 8) {
                        Text("MM").interText(30, .bold).foregroundStyle(Tokens.onAccent.color)
                            .frame(width: 88, height: 88).background(Tokens.accent.color, in: Circle())
                        Text("Foto ändern").interText(15, .semibold).foregroundStyle(Tokens.accent.color).frame(minHeight: 44)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    M10Field(label: String(localized: "Vorname"), value: String(localized: "Max"))
                    M10Field(label: String(localized: "Nachname"), value: String(localized: "Mustermann"))
                    M10Field(label: String(localized: "Telefon"), value: "+49 170 1234567")
                    M10Field(label: String(localized: "E-Mail"), value: "max@beispiel.de", muted: true)
                }
                Button { onAction(.open(.konto)) } label: { M10Foot(text: String(localized: "Die E-Mail-Adresse ändern Sie unter Konto.")) }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("profile.edit.account")
            }
            .onAppear {
                guard let live, !seeded else { return }
                seeded = true
                name = live.profile.first
                address = live.profile.last
                phone = live.profile.phone
            }
        case .konto:
            M10Frame(screen: screen) {
                backBar(String(localized: "Profil"))
                M10Title(text: String(localized: "Konto"))
                M10Section(title: String(localized: "Anmeldung"), rows: [
                    M10Row(label: String(localized: "E-Mail"), value: "max@beispiel.de"),
                    M10Row(label: String(localized: "Passwort ändern"), action: live == nil ? nil : { onAction(.changePassword) }, identifier: "konto.password"),
                ])
                M10Section(rows: [M10Row(
                    label: String(localized: "Konto löschen"), link: false, color: Tokens.danger,
                    action: live == nil ? nil : { onAction(.deleteAccount) }, identifier: "konto.delete")])
                M10Foot(text: String(localized: "Beim Löschen gehen Ihr Konto und alle Bauvorhaben, die nur Sie verwalten, verloren."))
            }
        case .benachrichtigungen:
            M10Frame(screen: screen) {
                backBar(String(localized: "Profil"))
                M10Title(text: String(localized: "Benachrichtigungen"))
                M10Section(title: String(localized: "Fristen"), rows: [
                    M10Row(label: String(localized: "Fristen & Termine"), toggle: true), M10Row(label: String(localized: "Erinnerung vorher"), value: String(localized: "3 Tage")),
                    M10Row(label: String(localized: "Mängelfristen"), toggle: true),
                ])
                M10Section(title: String(localized: "Bauvorhaben"), rows: [
                    M10Row(label: String(localized: "Neue Dokumente"), toggle: true), M10Row(label: String(localized: "Neue Angebote"), toggle: true),
                    M10Row(label: String(localized: "Wochenrückblick"), toggle: false),
                ])
                M10Foot(text: String(localized: "Mitteilungen kommen für das aktive Bauvorhaben. Die Erlaubnis dafür verwalten Sie in den iOS-Einstellungen."))
            }
        case .datenexport:
            M10Frame(screen: screen) {
                backBar(String(localized: "Profil"))
                M10Title(text: String(localized: "Daten exportieren"), sub: String(localized: "Einfamilienhaus Musterweg 12"))
                M10Section(title: String(localized: "Im Export"), rows: [
                    M10Row(label: String(localized: "Abnahmeprotokolle"), value: "4 PDF", link: false), M10Row(label: String(localized: "Mängel"), value: "7 · CSV", link: false),
                    M10Row(label: String(localized: "Fotos"), value: "128 JPG", link: false), M10Row(label: String(localized: "Dokumente"), value: "26 PDF", link: false),
                    M10Row(label: String(localized: "Größe"), value: String(localized: "ca. 240 MB"), link: false, weight: .semibold),
                ])
                M10Note(text: String(localized: "Das ZIP enthält alle Daten dieses Bauvorhabens auf diesem Gerät. Nicht übertragene Erfassungen sind dabei."), icon: .archive)
            } bottom: {
                M10Bar(label: String(localized: "ZIP erstellen und teilen"), action: live == nil ? nil : { onAction(.export) })
            }
        case .hilfe:
            M10Frame(screen: screen) {
                backBar(String(localized: "Profil"))
                M10Title(text: String(localized: "Hilfe"))
                M10Section(rows: [
                    M10Row(label: String(localized: "Anleitungen zu den Prüfungen"), icon: .book), M10Row(label: String(localized: "Häufige Fragen"), icon: .helpCircle),
                    M10Row(label: String(localized: "Kontakt"), sub: M10Copy.supportEmail, icon: .mail),
                ])
                M10Section(title: String(localized: "Rechtliches"), rows: [M10Row(label: String(localized: "Datenschutz")), M10Row(label: String(localized: "Impressum"))])
                M10Foot(text: String(localized: "Baupilot 1.0 (M10) · Prüfinhalte nach DIN und VOB/C"))
            }
        case .vorlagen:
            M10Frame(screen: screen) {
                backBar(String(localized: "Mängel"), trailing: .icon(.plusW24, size: 24, label: String(localized: "Vorlage anlegen"), action: live == nil ? nil : { onAction(.addTemplate) }))
                M10Title(text: String(localized: "Vorlagen"), sub: String(localized: "Mängeltexte zum Einsetzen"))
                HStack(spacing: 8) {
                    Icon(.searchLarge, size: 18, color: Tokens.muted.color)
                    Text("Vorlagen durchsuchen").interText(16, .regular).foregroundStyle(Tokens.muted.color)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 10)
                .frame(height: 40)
                .background(Tokens.chip.core.color, in: RoundedRectangle(cornerRadius: 10))
                // M10 (decision 2): the project's own templates first, then the bundled ones.
                let templates = (live?.templates ?? []) + M10Copy.templates
                M10Section(
                    rows: templates.map { M10Row(label: $0.0, sub: $0.1) },
                    onTap: live == nil ? nil : { index in onAction(.useTemplate(templates[index].1)) },
                    rowIdentifier: "templates.row")
            }
        case .behobeneMaengel:
            M10Frame(screen: screen) {
                // docs/ux-review-3.md UX3-2 (IosBehobeneMaengel): „Bericht“ (17 `accent`, 44 pt) while at least one defect
                // is resolved in the app; the prototype (`live == nil`) shows it without action.
                if live == nil || live?.reportTrades.isEmpty == false {
                    BackBar(
                        label: String(localized: "Mängel"), action: back,
                        trailing: .labeledText(
                            String(localized: "Bericht"), label: String(localized: "Bericht Behobene Mängel als PDF"),
                            action: live == nil ? nil : { onAction(.report(tradeId: nil)) }),
                        trailingIdentifier: "resolved.report")
                } else {
                    backBar(String(localized: "Mängel"))
                }
                // M10 N6 (live): the defects resolved in the app first, then as many prototype rows as the fixture counts.
                let resolved = live?.resolved
                let copy: [ResolvedRow] = M10Copy.resolved.map { ($0.0, $0.1, $0.2, photo: nil, trade: "") }
                let rows: [ResolvedRow] = resolved.map { r in
                    Array((r.rows + Array(copy.prefix(max(0, r.total - r.rows.count)))).prefix(6))
                } ?? copy
                M10Title(text: String(localized: "Behobene Mängel"), sub: resolved.map { String(localized: "\($0.total) behoben · \(rows.count) neueste") } ?? String(localized: "12 behoben · 6 neueste"))
                M10Section(rows: rows.map { row in
                    var item = M10Row(
                        label: row.0, sub: row.1, icon: row.photo == nil ? .tick : nil, tile: (Tokens.oSoft, Tokens.oFg),
                        badge: (row.2, Tokens.oSoft, Tokens.oFg), link: false, photo: row.photo)
                    // docs/ux-review-3.md UX3-11: the resolution photo opens screen 76.
                    if let photo = row.photo, let showPhotos {
                        item.onPhoto = {
                            showPhotos(PhotoRequest(files: [photo], index: 0, title: row.0, kind: .resolution, tradeName: row.trade))
                        }
                    }
                    return item
                }, greedySub: true)
            }
        case .anleitung:
            M10Frame(screen: screen) {
                backBar(String(localized: "Fenster"))
                M10Title(text: String(localized: "Anleitung"), sub: String(localized: "Fenster & Türen · 6 Schritte je Element"))
                M10Section(rows: M10Copy.guide.enumerated().map {
                    M10Row(label: $1.0, sub: $1.1, value: String($0 + 1), link: false)
                })
                M10Note(text: String(localized: "Prüfinhalte nach gängiger Praxis entworfen"), tone: .warn)
            }
        case .dokumenteNachGewerk:
            M10Frame(screen: screen) {
                backBar(String(localized: "Dokumente"))
                if let live {
                    let count = live.byTrade.reduce(0) { $0 + $1.documents.count }
                    M10Title(
                        text: String(localized: "Nach Gewerk"),
                        sub: String(localized: "\(count) \(count == 1 ? String(localized: "Dokument") : String(localized: "Dokumente")) in \(live.byTrade.filter { $0.route != nil }.count) Gewerken"))
                    ForEach(Array(live.byTrade.enumerated()), id: \.offset) { index, group in
                        M10Section(rows: [
                            M10Row(
                                label: group.name, value: String(group.documents.count), link: group.route != nil, weight: .semibold,
                                action: group.route.map { route in { onAction(.route(route)) } }, identifier: "bytrade.\(index)"),
                        ] + group.documents.map { document in
                            M10Row(
                                label: document.title, sub: document.sub, icon: .document, link: document.route != nil,
                                action: document.route.map { route in { onAction(.route(route)) } })
                        }, rowIdentifier: "bytrade.\(index).document")
                    }
                } else {
                    M10Title(text: String(localized: "Nach Gewerk"), sub: String(localized: "26 Dokumente in 11 Gewerken"))
                    ForEach(M10Copy.byTrade, id: \.0) { group in
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(alignment: .firstTextBaseline) {
                                SectionHeader(group.0, style: .caps(inset: 14))
                                Spacer(minLength: 0)
                                Text("Alle \(group.1)").interText(13, .regular).foregroundStyle(Tokens.accent.color).padding(.trailing, 4)
                            }
                            M10Section(rows: group.2.map { M10Row(label: $0.0, sub: $0.1, icon: .document) })
                        }
                    }
                }
            }
        case .gewerkMenue:
            ZStack(alignment: .bottom) {
                Color.clear
                Tokens.scrim.color.ignoresSafeArea()
                VStack(spacing: 8) {
                    VStack(spacing: 0) {
                        Text(live?.trade?.name ?? String(localized: "Estrich · Estrichbau Wagner")).interText(13, .regular).foregroundStyle(Tokens.muted.color)
                            .frame(maxWidth: .infinity).padding(.vertical, 14)
                        // RO-24c, DM-6 (Entscheidung G): a Handwerker gets no menu; AppShell never opens it for one.
                        if live?.craftsman != true {
                            menuButton(
                                live?.done == true ? String(localized: "Wieder öffnen") : String(localized: "Als erledigt markieren"), Tokens.accent, nil,
                                identifier: "done", action: live == nil ? nil : { onAction(.markDone) })
                            menuButton(
                                live?.selfPerformed == true ? String(localized: "Eigenleistung bearbeiten") : String(localized: "Als Eigenleistung markieren"), Tokens.accent,
                                .eigenleistung)
                            menuButton(
                                live?.optional == true ? String(localized: "Fest einplanen") : String(localized: "Als optional markieren"), Tokens.accent, nil,
                                identifier: "optional", action: live == nil ? nil : { onAction(.toggleOptional) })
                            menuButton(String(localized: "Termine bearbeiten"), Tokens.accent, .termineBearbeiten)
                            menuButton(
                                haus || live?.houseProvider != nil ? String(localized: "Hausanbieter bearbeiten") : String(localized: "Firma hinzufügen"),
                                Tokens.accent, .firmaHinzufuegen)
                            // docs/ux-review-3.md UX3-2: only with a resolved defect in this trade (gallery state `report`).
                            if report || live.map({ live in live.trade.map { live.reportTrades.contains($0.id) } ?? false }) == true {
                                menuButton(
                                    String(localized: "Behobene Mängel als PDF"), Tokens.accent, nil, identifier: "report",
                                    action: live == nil ? nil : { onAction(.report(tradeId: live?.trade?.id)) })
                            }
                            menuButton(String(localized: "Gewerk löschen"), Tokens.danger, nil, action: live == nil ? nil : { onAction(.deleteTrade) })
                        }
                    }
                    .background(Tokens.surface.color, in: RoundedRectangle(cornerRadius: 14))
                    Button(action: back) {
                        Text("Abbrechen").interText(20, .semibold).foregroundStyle(Tokens.accent.color)
                            .frame(maxWidth: .infinity, minHeight: 57)
                            .background(Tokens.surface.color, in: RoundedRectangle(cornerRadius: 14))
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("trade.menu.cancel")
                }
                .padding(EdgeInsets(top: 0, leading: 8, bottom: 34, trailing: 8))
            }
            .ignoresSafeArea()
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(screen.identifier)
        case .termineBearbeiten:
            M10Frame(screen: screen) {
                if let live {
                    // M10 (decision 2): TT.MM.JJJJ, prefilled from the trade; an empty field clears the date.
                    BackBar.modal(
                        cancel: String(localized: "Abbrechen"), title: String(localized: "Termine · \(live.trade?.name ?? String(localized: "Estrich"))"), confirm: String(localized: "Sichern"), onCancel: back,
                        onConfirm: { onAction(.saveDates(dates: [name, address, start], schedule: schedule, remind: remind)) },
                        cancelIdentifier: "m10.cancel", confirmIdentifier: "trade.dates.save")
                    M10Field(label: String(localized: "Beginn"), value: "", text: $name, identifier: "trade.dates.0", date: .day(removable: true))
                    M10Field(label: String(localized: "Ende"), value: "", text: $address, identifier: "trade.dates.1", date: .day(removable: true))
                    M10Field(label: String(localized: "Abnahme"), value: "", text: $start, identifier: "trade.dates.2", date: .day(removable: true))
                    if let dates = live.dates {
                        M10Section(rows: [
                            M10Row(label: String(localized: "Im Zeitplan anzeigen"), toggle: dates.schedule),
                            M10Row(label: String(localized: "Erinnerung vor der Abnahme"), toggle: dates.remind),
                        ], onToggle: { label, on in if label == String(localized: "Im Zeitplan anzeigen") { schedule = on } else { remind = on } })
                    }
                } else {
                    modal(String(localized: "Abbrechen"), String(localized: "Termine · Estrich"), String(localized: "Sichern"))
                    M10Field(label: String(localized: "Beginn"), value: String(localized: "Mo, 11.01.2027"))
                    M10Field(label: String(localized: "Ende"), value: String(localized: "Fr, 22.01.2027"))
                    M10Field(label: String(localized: "Abnahme"), value: String(localized: "Mo, 25.01.2027"))
                    M10Section(rows: [M10Row(label: String(localized: "Im Zeitplan anzeigen"), toggle: true), M10Row(label: String(localized: "Erinnerung vor der Abnahme"), toggle: true)])
                }
                if live == nil || live?.trade?.id == "screed" {
                    M10Note(text: String(localized: "Belegreife frühestens 28 Tage nach Einbau (Zementestrich). Der Zeitplan verschiebt Fliesen und Maler mit."), tone: .warn)
                }
            }
            .onChange(of: live?.dates?.dates ?? []) { _, texts in
                guard let dates = live?.dates, !datesSeeded, texts.count == 3 else { return }
                datesSeeded = true
                name = texts[0]
                address = texts[1]
                start = texts[2]
                schedule = dates.schedule
                remind = dates.remind
            }
        case .firmaHinzufuegen:
            if haus || live?.houseProvider != nil {
                houseProviderForm
            } else {
                firmForm
            }
        case .registrieren:
            M10Frame(screen: screen) {
                BackBar.modal(cancel: String(localized: "Abbrechen"), title: String(localized: "Konto erstellen"), confirm: "", onCancel: back, cancelIdentifier: "m10.cancel")
                Text("Mit Ihrem Konto legen Sie Ihr Bauvorhaben an oder treten einem Bauvorhaben bei, zu dem Sie eingeladen wurden.")
                    .interText(15, .regular, lineHeight: .factor(1.45), lines: .greedy)
                    .foregroundStyle(Tokens.muted.color)
                if live != nil {
                    M10Field(
                        label: String(localized: "Vorname"), value: "", text: $name, identifier: "register.first",
                        error: shown("register.first", registerErrors), focus: $focused)
                    M10Field(label: String(localized: "Nachname"), value: "", text: $address, identifier: "register.last", focus: $focused)
                    M10Field(
                        label: String(localized: "E-Mail"), value: "", text: $email, identifier: "register.email", required: true,
                        error: shown("register.email", registerErrors), focus: $focused)
                    M10Field(
                        label: String(localized: "Passwort"), value: "", text: $password, identifier: "register.password", secure: true,
                        hint: String(localized: "Mindestens 8 Zeichen"), required: true, error: shown("register.password", registerErrors),
                        focus: $focused)
                } else {
                    M10Field(label: String(localized: "Vorname"), value: String(localized: "Max"))
                    M10Field(label: String(localized: "Nachname"), value: String(localized: "Mustermann"))
                    M10Field(label: String(localized: "E-Mail"), value: "max@beispiel.de", required: true)
                    M10Field(label: String(localized: "Passwort"), value: "••••••••", hint: String(localized: "Mindestens 8 Zeichen"), required: true)
                }
                // „Datenschutzerklärung“ is a placeholder link until a privacy URL exists (user decision of 06.12.2026).
                HStack(alignment: .top, spacing: 12) {
                    IosCheckbox(isOn: live == nil || agreed, accessibilityLabel: String(localized: "Datenschutzerklärung")) { agreed.toggle() }
                        .accessibilityIdentifier("register.privacy")
                    (Text("Ich habe die ") + Text("Datenschutzerklärung").foregroundColor(Tokens.accent.color).font(.inter(15, .semibold))
                        + Text(" gelesen und stimme ihr zu."))
                        .interText(15, .regular, lineHeight: .factor(1.4), lines: .greedy)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                // `padding-top: 2px` in the prototype; the four fields above sit about 1.7 pt lower here than in Chrome
                // (13 pt labels, I-P1), so the row starts at 0 to land where the design draws it.
                .frame(minHeight: 44, alignment: .top)
                // docs/ux-review-2-erster-start.md ES-5: under the privacy row (stack gap 16); the 2 pt are the row's
                // `padding-top` the row above leaves out (see there).
                ExampleLink(identifier: "register.example", onTap: { openExample?() })
                    .padding(.top, 2)
            } bottom: {
                VStack(spacing: 4) {
                    Button {
                        if live != nil {
                            check(registerErrors) {
                                if agreed { onAction(.register(first: name, last: address, email: email, password: password)) }
                            }
                        }
                    } label: {
                        Text("Konto erstellen").interText(17, .semibold).foregroundStyle(Tokens.onAccent.color)
                            .frame(maxWidth: .infinity, minHeight: 50)
                            .background(Tokens.accent.color, in: RoundedRectangle(cornerRadius: 14))
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("register.submit")
                    Button(action: back) {
                        (Text("Schon ein Konto? ").foregroundColor(Tokens.muted.color)
                            + Text("Anmelden").foregroundColor(Tokens.accent.color).font(.inter(14, .semibold)))
                            .interText(14, .regular)
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("register.login")
                }
                .padding(EdgeInsets(top: 12, leading: 20, bottom: 34, trailing: 20))
                .background(Tokens.bar.color)
                .overlay(alignment: .top) { Rectangle().fill(Tokens.border.color).frame(height: 1) }
            }
        case .kosten:
            CostsScreen(summary: live?.costs?.summary ?? .empty, onAction: { onAction(.cost($0)) })
        case .ausgabe:
            ExpenseScreen(live: live?.costs, onAction: { onAction(.cost($0)) })
        case .eigenleistung:
            // The app shows the live form (AppShell); this is the prototype's sample.
            SelfPerformedScreen(
                trade: CostCopy.selfSampleTrade, selfPerformed: true, estimate: CostCopy.selfSampleEstimate, onSave: nil, onCancel: back)
        case .gewerkEigen:
            SelfTradeScreen(model: .sample, backLabel: String(localized: "Übersicht"), onBack: back)
        case .gewerkHinzufuegen:
            // The app shows the live form in a real project (AppShell); this is the prototype's sample.
            TradeNewScreen(onCancel: back)
        case .hausFragen:
            // The app shows the live questions in a real project (AppShell); this is the prototype's sample.
            HausFragenScreen(question: 1, answers: HausAnswers(basement: 1))
        case .zeitplanVorschau:
            ZeitplanVorschauScreen(plan: HausCopy.samplePlan)
        case .planSteht:
            // The app shows it at the end of the live flow (HausFragenFlow); this is the prototype's sample.
            PlanStehtScreen(next: HausCopy.sampleNext)
        case .budget:
            FundingScreen(
                summary: live?.costs?.summary ?? .empty, projectLabel: live?.costs?.projectLabel ?? "",
                onAction: { onAction(.cost($0)) })
        case .geldquelle:
            FundingSourceScreen(live: live?.costs?.funding, onAction: { onAction(.cost($0)) })
        case .abschlaege:
            if let costs = live?.costs {
                if let trade = costs.paymentsTrade {
                    PaymentsScreen(trade: trade, sources: costs.summary.sources, onAction: { onAction(.cost($0)) })
                }
            } else {
                PaymentsScreen(trade: .paymentsSample, sources: FundingRecord.demo)
            }
        case .rechnungPruefen:
            if let costs = live?.costs {
                if let invoice = costs.invoice { InvoiceScreen(live: invoice, onAction: { onAction(.cost($0)) }) }
            } else {
                InvoiceScreen(live: nil)
            }
        case .bezahltAus:
            if let costs = live?.costs {
                if let pay = costs.pay { PayScreen(live: pay, onAction: { onAction(.cost($0)) }) }
            } else {
                PayScreen(live: nil)
            }
        case .abschlag:
            PaymentScreen(live: live?.costs?.payment, onAction: { onAction(.cost($0)) })
        case .endpreis:
            if let model = live?.costs?.finalPrice {
                FinalPriceSheet(model: model, initial: model.prefill, editable: true, onAction: { onAction(.cost($0)) })
            } else {
                FinalPriceSheet(model: .sample, initial: CostCopy.finalSample, editable: false)
            }
        case .planAnpassen:
            // Live without a question (restored state): nothing to ask.
            if let dialog = live == nil ? Self.samplePlan : live?.replan {
                PlanDialog(dialog: dialog, onKeep: { onAction(.keepPlan) }, onMove: live == nil ? nil : { onAction(.movePlan) })
            }
        case .leerzustand:
            M10Frame(screen: screen) {
                VStack(spacing: 14) {
                    Icon(.house, size: 48, color: Tokens.aFg.color)
                        .frame(width: 96, height: 96)
                        .background(Tokens.aSoft.color, in: RoundedRectangle(cornerRadius: 28))
                    Text("Noch kein Bauvorhaben").interText(26, .bold, tracking: -0.4)
                    Text("Legen Sie Ihr Bauvorhaben an oder öffnen Sie den Link aus einer Einladung per E-Mail.")
                        .interText(16, .regular, lineHeight: .factor(1.45), lines: .greedy)
                        .foregroundStyle(Tokens.muted.color)
                        .multilineTextAlignment(.center)
                    // docs/ux-review-3.md UX3-12 (IosLeerzustand): „Beispiel ansehen“, 44 pt, −2 pt top margin, padding 0 16,
                    // r12, `surface`, 1 pt `border`, 16/600 `accent`, as wide as its text; opens the example mode (RootView).
                    Button { openExample?() } label: {
                        Text(ExampleCopy.open).interText(16, .semibold).foregroundStyle(Tokens.accent.color)
                            .padding(.horizontal, 16)
                            .frame(minHeight: 44)
                            .background(Tokens.surface.color, in: RoundedRectangle(cornerRadius: 12))
                            .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(Tokens.border.color, lineWidth: 1) }
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .padding(.top, -2)
                    .accessibilityLabel(ExampleCopy.open)
                    .accessibilityIdentifier("empty.example")
                }
                .frame(maxWidth: .infinity)
                .padding(EdgeInsets(top: 120, leading: 12, bottom: 0, trailing: 12))
            } bottom: {
                M10Bar(
                    label: String(localized: "Bauvorhaben anlegen"), secondary: String(localized: "Abmelden"),
                    action: { onAction(.open(.projektAnlegen)) }, secondaryAction: { onAction(.signOut) })
            }
        }
    }

    /// IosPlanAnpassen.dc.html: Estrich done on 15.12.2026, 4 weeks early.
    static let samplePlan = PlanShift.dialog(
        trade: String(localized: "Estrich"), end: PlanShift.day(2026, 12, 15), days: -28, followers: [String(localized: "Fliesen"), String(localized: "Maler"), String(localized: "Außenanlagen")])


    /// Screen 49 „Firma hinzufügen“.
    private var firmForm: some View {
        M10Frame(screen: .firmaHinzufuegen) {
            if live != nil {
                BackBar.modal(
                    cancel: String(localized: "Abbrechen"), title: String(localized: "Firma hinzufügen"), confirm: String(localized: "Sichern"), onCancel: back,
                    onConfirm: {
                        check(firmErrors) { onAction(.addFirm(name: name, email: email, phone: phone, contact: contact, trade: trade)) }
                    },
                    cancelIdentifier: "m10.cancel", confirmIdentifier: "trade.firm.save")
                M10Field(
                    label: String(localized: "Firma"), value: "", text: $name, identifier: "trade.firm.0", required: true,
                    error: shown("trade.firm.0", firmErrors), focus: $focused)
                M10Field(label: String(localized: "Ansprechpartner"), value: "", text: $contact, identifier: "trade.firm.1", focus: $focused)
                M10Field(
                    label: String(localized: "E-Mail"), value: "", text: $email, identifier: "trade.firm.2", error: shown("trade.firm.2", firmErrors),
                    focus: $focused)
                M10Field(label: String(localized: "Telefon"), value: "", text: $phone, identifier: "trade.firm.3")
            } else {
                modal(String(localized: "Abbrechen"), String(localized: "Firma hinzufügen"), String(localized: "Sichern"))
                M10Field(label: String(localized: "Firma"), value: String(localized: "Estrichbau Wagner GmbH"), required: true)
                M10Field(label: String(localized: "Ansprechpartner"), value: String(localized: "Thomas Wagner"))
                M10Field(label: String(localized: "E-Mail"), value: "angebote@wagner-estrich.example")
                M10Field(label: String(localized: "Telefon"), value: "+49 30 1234567")
            }
            if let trade = live?.trade {
                M10Field(label: String(localized: "Gewerk"), value: trade.name)
            } else {
                M10Segments(label: String(localized: "Gewerk"), options: M10Copy.firmTrades.map(\.0), selected: 0) { trade = $0 }
            }
            M10Note(text: String(localized: "Mit E-Mail-Adresse kann Baupilot Erinnerungen und Auftragsmitteilungen an die Firma senden."), icon: .mail)
        }
    }

    /// docs/ux-review-4.md UX4-A (VORLÄUFIG), screen 49 as „Hausanbieter“ (IosFirmaHinzufuegen `haus`): the fields of the
    /// firm, no Gewerk, the note that it applies to every trade over the Hausanbieter.
    private var houseProviderForm: some View {
        M10Frame(screen: .firmaHinzufuegen) {
            if let provider = live?.houseProvider {
                BackBar.modal(
                    cancel: String(localized: "Abbrechen"), title: String(localized: "Hausanbieter"), confirm: String(localized: "Sichern"), onCancel: back,
                    onConfirm: {
                        check(firmErrors) { onAction(.saveHouseProvider(name: name, email: email, phone: phone, contact: contact)) }
                    },
                    cancelIdentifier: "m10.cancel", confirmIdentifier: "trade.firm.save")
                M10Field(
                    label: String(localized: "Firma"), value: "", text: $name, identifier: "trade.firm.0", required: true,
                    error: shown("trade.firm.0", firmErrors), focus: $focused)
                M10Field(label: String(localized: "Ansprechpartner"), value: "", text: $contact, identifier: "trade.firm.1", focus: $focused)
                M10Field(
                    label: String(localized: "E-Mail"), value: "", text: $email, identifier: "trade.firm.2", error: shown("trade.firm.2", firmErrors),
                    focus: $focused)
                M10Field(label: String(localized: "Telefon"), value: "", text: $phone, identifier: "trade.firm.3")
                    .onAppear {
                        guard !providerSeeded else { return }
                        providerSeeded = true
                        name = provider.name
                        contact = provider.contact
                        email = provider.email
                        phone = provider.phone
                    }
            } else {
                modal(String(localized: "Abbrechen"), String(localized: "Hausanbieter"), String(localized: "Sichern"))
                M10Field(label: String(localized: "Firma"), value: String(localized: "Hausanbieter"), required: true)
                M10Field(label: String(localized: "Ansprechpartner"), value: "")
                M10Field(label: String(localized: "E-Mail"), value: "")
                M10Field(label: String(localized: "Telefon"), value: "")
            }
            M10Note(
                text: String(localized: "Gilt für alle Gewerke über den Hausanbieter. Tragen Sie den Namen Ihres Anbieters ein, er erscheint dann in diesen Gewerken."),
                icon: .mail)
        }
    }

    private func menuButton(
        _ label: String, _ color: ColorToken, _ target: M10Screen?, identifier: String = "delete", action: (() -> Void)? = nil
    ) -> some View {
        VStack(spacing: 0) {
            Rectangle().fill(Tokens.border.color).frame(height: 1)
            Button { if let target { onAction(.open(target)) } else { action?() } } label: {
                Text(label).interText(20, .regular).foregroundStyle(color.color).frame(maxWidth: .infinity, minHeight: 57)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("trade.menu.\(target?.rawValue ?? identifier)")
        }
    }
}

/// docs/gewerk-erledigt.md „Plan anpassen“ (IosPlanAnpassen.dc.html): an alert drawn in the app so it can be
/// snapshotted. Only its two buttons close it.
struct PlanDialog: View {
    let dialog: PlanShift.Dialog
    let onKeep: () -> Void
    let onMove: (() -> Void)?

    var body: some View {
        ZStack {
            Tokens.scrim.color.ignoresSafeArea()
            VStack(spacing: 0) {
                VStack(spacing: 4) {
                    Text(dialog.title).interText(17, .semibold, lineHeight: .factor(22.0 / 17), lines: .greedy)
                        .accessibilityAddTraits(.isHeader)
                    Text(dialog.body).interText(13, .regular, lineHeight: .factor(18.0 / 13), lines: .greedy)
                }
                .multilineTextAlignment(.center)
                .foregroundStyle(Tokens.text.color)
                .frame(maxWidth: .infinity)
                // Prototype padding 19/16/20; Inter draws 1 pt higher in SwiftUI than in Chrome here (golden vs design).
                .padding(EdgeInsets(top: 20, leading: 16, bottom: 19, trailing: 16))
                Rectangle().fill(Tokens.border.color).frame(height: 1)
                HStack(spacing: 0) {
                    button(dialog.keep, .regular, "trade.replan.keep", onKeep)
                    Rectangle().fill(Tokens.border.color).frame(width: 1)
                    button(dialog.move, .semibold, "trade.replan.move", onMove)
                }
                .fixedSize(horizontal: false, vertical: true)
            }
            .background(Tokens.surface.color)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .padding(.horizontal, 60)
            .accessibilityElement(children: .contain)
            .accessibilityLabel(dialog.title)
        }
        .ignoresSafeArea()
        .accessibilityIdentifier("trade.replan")
    }

    private func button(_ label: String, _ weight: InterWeight, _ identifier: String, _ action: (() -> Void)?) -> some View {
        Button { action?() } label: {
            Text(label).interText(17, weight).foregroundStyle(Tokens.accent.color)
                // The same baseline offset as the text above (4 px at 3x against the design).
                .offset(y: 4.0 / 3)
                .frame(maxWidth: .infinity, minHeight: 44)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(identifier)
    }
}

/// Texts of the M10 lists, verbatim from the prototypes.
enum M10Copy {
    /// „Firma hinzufügen“: the „Gewerk“ segments and their trade ids.
    static let firmTrades = [(String(localized: "Estrich"), "screed"), (String(localized: "Fliesen"), "tiles"), (String(localized: "Maler"), "painting")]
    /// UX-2: the one support address („Hilfe“ → „Kontakt“).
    static let supportEmail = "hilfe@mybaupilot.app"

    /// „Foto ändern“: any picked image as a JPEG of at most 1024 px on its longer side; `nil` when it is no image.
    static func avatarJPEG(_ data: Data) -> Data? {
        guard let image = UIImage(data: data) else { return nil }
        let scale = min(1, 1024 / max(image.size.width, image.size.height, 1))
        let size = CGSize(width: (image.size.width * scale).rounded(), height: (image.size.height * scale).rounded())
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        return UIGraphicsImageRenderer(size: size, format: format).image { _ in image.draw(in: CGRect(origin: .zero, size: size)) }
            .jpegData(compressionQuality: 0.85)
    }

    static let templates = [
        (String(localized: "Flügel schließt nicht dicht"), String(localized: "Fenster & Türen · Fensterflügel liegt nicht umlaufend an der Dichtung an; Zugluft spürbar.")),
        (String(localized: "Riss im Putz"), String(localized: "Rohbau · Haarriss > 0,2 mm im Innenputz, Länge ca. 40 cm, über Fenstersturz.")),
        (String(localized: "Hohlstelle Fliese"), String(localized: "Fliesen · Fliese klingt beim Abklopfen hohl; Haftung prüfen, ggf. neu verlegen.")),
        (String(localized: "Steckdose ohne Funktion"), String(localized: "Elektro · Steckdose führt keine Spannung; Anschluss und Sicherung prüfen.")),
        (String(localized: "Gefälle zu gering"), String(localized: "Sanitär · Gefälle der Grundleitung unter 1 % (DIN EN 12056); Nachbesserung erforderlich.")),
        (String(localized: "Farbunterschied an der Wand"), String(localized: "Maler · Ansatz im Streiflicht sichtbar; Fläche gleichmäßig nachstreichen.")),
    ]
    static let resolved = [
        (String(localized: "Kratzer am Fensterrahmen"), String(localized: "F3 · Kind · Fensterbau Weber"), String(localized: "behoben 14.12.")),
        (String(localized: "Silikonfuge offen"), String(localized: "Bad OG · Sanitär Becker"), String(localized: "behoben 11.12.")),
        (String(localized: "Abdeckung fehlt"), String(localized: "Küche · Elektro Schmitt"), String(localized: "behoben 09.12.")),
        (String(localized: "Putzabplatzung"), String(localized: "Treppenhaus · Rohbau Kraft"), String(localized: "behoben 02.12.")),
        (String(localized: "Dachfenster undicht"), String(localized: "Dach · Dachdeckerei Ost"), String(localized: "behoben 27.11.")),
        (String(localized: "Schwelle zu hoch"), String(localized: "Terrassentür · Fensterbau Weber"), String(localized: "behoben 20.11.")),
    ]
    static let guide = [
        (String(localized: "Sichtprüfung Rahmen und Glas"), String(localized: "Kratzer, Glasbruch, Etikett mit Ug-Wert. Quelle: DIN 18355")),
        (String(localized: "Beschläge und Drehstellung"), String(localized: "Flügel bleibt in jeder Stellung stehen, schließt leichtgängig.")),
        (String(localized: "Dichtung umlaufend"), String(localized: "Papierstreifen klemmt überall gleich fest. Quelle: VOB/C ATV DIN 18355")),
        (String(localized: "Anschluss innen und außen"), String(localized: "Fugen geschlossen, Anschlussband sichtbar überlappt (RAL-Montage).")),
        (String(localized: "Öffnungsbegrenzer und Griff"), String(localized: "Griff fest, Kippstellung rastet ein.")),
        (String(localized: "Foto und Ergebnis"), String(localized: "Ein Foto je Element; Mängel mit Frist erfassen.")),
    ]
    static let byTrade: [(String, String, [(String, String)])] = [
        (String(localized: "Estrich"), "3", [(String(localized: "Angebot Estrichbau Wagner"), String(localized: "Angebot · 10.12.")), (String(localized: "Angebot Fließestrich Hahn"), String(localized: "Angebot · 14.12."))]),
        (String(localized: "Fenster & Türen"), "4", [(String(localized: "2. Abschlagsrechnung"), String(localized: "Rechnung · 08.12. · offen")), (String(localized: "Werkvertrag Fensterbau Weber"), String(localized: "Vertrag · 03.09."))]),
        (String(localized: "Elektro"), "2", [(String(localized: "Werkvertrag Elektro Schmitt"), String(localized: "Vertrag · 01.12."))]),
    ]
}
