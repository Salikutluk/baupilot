import SwiftUI

/// iOS-style action sheet over a 40 % scrim (IosFotoQuelle.dc.html:19-26): 8 pt from the sides, 34 pt above the bottom;
/// a r14 group (13 `muted` title, 57 pt rows of 20 `accent`, 1 pt separators) and an 8 pt gap to the r14 cancel button
/// (20/600). A tap on the scrim cancels.
public struct ActionSheet: View {
    public struct Item {
        let title: String
        let identifier: String
        let action: () -> Void

        public init(_ title: String, identifier: String, action: @escaping () -> Void) {
            self.title = title
            self.identifier = identifier
            self.action = action
        }
    }

    private let title: String
    private let items: [Item]
    private let cancel: String
    private let onCancel: () -> Void
    private let identifier: String?
    private let cancelIdentifier: String

    public init(
        title: String, items: [Item], cancel: String, onCancel: @escaping () -> Void, identifier: String? = nil,
        cancelIdentifier: String = "sheet.cancel"
    ) {
        self.title = title
        self.items = items
        self.cancel = cancel
        self.onCancel = onCancel
        self.identifier = identifier
        self.cancelIdentifier = cancelIdentifier
    }

    @ViewBuilder
    public var body: some View {
        if let identifier {
            sheet.accessibilityLabel(title).accessibilityIdentifier(identifier)
        } else {
            sheet
        }
    }

    private var sheet: some View {
        ZStack(alignment: .bottom) {
            Tokens.scrim.color
                .onTapGesture(perform: onCancel)
                .accessibilityHidden(true)
            VStack(spacing: 8) {
                VStack(spacing: 0) {
                    Text(title)
                        .interText(13, .regular)
                        .foregroundStyle(Tokens.muted.color)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .padding(.horizontal, 16)
                        .accessibilityAddTraits(.isHeader)
                    ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                        Rectangle().fill(Tokens.actionSheetSep.color).frame(height: 1)
                        row(item.title, weight: .regular, identifier: item.identifier, action: item.action)
                    }
                }
                .background(Tokens.actionSheet.color, in: RoundedRectangle(cornerRadius: 14))
                .clipShape(RoundedRectangle(cornerRadius: 14))
                row(cancel, weight: .semibold, identifier: cancelIdentifier, action: onCancel)
                    .background(Tokens.surface.color, in: RoundedRectangle(cornerRadius: 14))
            }
            .padding(.horizontal, 8)
            .padding(.bottom, 34)
        }
        .ignoresSafeArea()
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)

    }

    private func row(_ text: String, weight: InterWeight, identifier: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(text)
                .interText(20, weight)
                .foregroundStyle(Tokens.accent.color)
                .frame(maxWidth: .infinity, minHeight: 57)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(identifier)
    }
}
