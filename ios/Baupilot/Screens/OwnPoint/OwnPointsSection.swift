import SwiftUI

/// „Eigene Prüfpunkte“ (IosAbnSignatur.dc.html:53-73): a 13/600 `muted` heading, 6 pt above a r14 `surface` card with
/// one 52 pt row per point (22 pt result marker, 15/600 title over a 13 `muted` meta, 18 pt chevron, 1 pt `border`
/// below) and the 48 pt accent row „Prüfpunkt hinzufügen“. `onAdd` `nil` leaves out the add row (a signed trade).
struct OwnPointsSection: View {
    let rows: [OwnPointRow]
    let onOpen: (AppRoute) -> Void
    var onAdd: (() -> Void)?

    var body: some View {
        // CSS gap 6 under a 13 pt label: SwiftUI's label line is 1 pt taller than Chrome's, so 5 (EP-I13).
        VStack(alignment: .leading, spacing: 5) {
            Text(OwnPointCopy.section)
                .interText(13, .semibold)
                .foregroundStyle(Tokens.muted.color)
                .padding(.horizontal, 4)
                .accessibilityAddTraits(.isHeader)
            VStack(spacing: 0) {
                ForEach(Array(rows.enumerated()), id: \.offset) { index, row in
                    Button { onOpen(row.route) } label: { rowView(row) }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("ownPoints.row.\(index)")
                }
                if let onAdd {
                    Button(action: onAdd) {
                        HStack(spacing: 10) {
                            Icon(.plusRoundW22, size: 22, color: Tokens.accent.color)
                            Text(OwnPointCopy.add).interText(15, .semibold).foregroundStyle(Tokens.accent.color)
                            Spacer(minLength: 0)
                        }
                        .padding(.horizontal, 14)
                        .frame(minHeight: 48)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("ownPoints.add")
                }
            }
            .background(Tokens.surface.color, in: RoundedRectangle(cornerRadius: 14))
            .clipShape(RoundedRectangle(cornerRadius: 14))
        }
    }

    private func rowView(_ row: OwnPointRow) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                marker(ok: row.ok)
                VStack(alignment: .leading, spacing: 1) {
                    Text(row.title).interText(15, .semibold, lines: .block).foregroundStyle(Tokens.text.color)
                    Text(row.meta).interText(13, .regular).foregroundStyle(Tokens.muted.color)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Icon(.chevronRightW22, size: 18, color: Tokens.muted.color)
            }
            .padding(.horizontal, 14)
            .frame(minHeight: 52)
            Rectangle().fill(Tokens.border.abnSignatur.color).frame(height: 1)
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    /// ok: the green tick (IosAbnSignatur:58-60); a defect: the same marker in `err` with an exclamation mark (EP-I5).
    private func marker(ok: Bool) -> some View {
        Icon(ok ? .checkW35 : .exclamationW35, size: 12, color: Tokens.okInk.core.color)
            .frame(width: 22, height: 22)
            .background((ok ? Tokens.ok.core : Tokens.err.abnSignatur).color, in: Circle())
            .accessibilityHidden(true)
    }
}
