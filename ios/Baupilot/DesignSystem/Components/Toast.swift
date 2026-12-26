import SwiftUI

/// UX-4: a short success message at the bottom of the screen: 15/500 `bg` on `text` (like `InvertedButton`), radius 12,
/// padding 12 16. It does not take taps; `ToastHost` shows it for about 3 s and announces it to VoiceOver.
public struct Toast: View {
    let text: String

    public init(_ text: String) {
        self.text = text
    }

    public var body: some View {
        Text(text)
            .interText(15, .medium, lines: .multi)
            .foregroundStyle(Tokens.bg.color)
            .multilineTextAlignment(.center)
            .padding(EdgeInsets(top: 12, leading: 16, bottom: 12, trailing: 16))
            .background(Tokens.text.color, in: RoundedRectangle(cornerRadius: 12))
            .accessibilityIdentifier("toast")
    }
}

/// Shows `message` as a `Toast` above the bottom bars, announces it and clears it after `duration`.
public struct ToastHost: ViewModifier {
    @Binding var message: String?
    var duration: Duration = .seconds(3)

    public func body(content: Content) -> some View {
        content.overlay(alignment: .bottom) {
            if let message {
                Toast(message)
                    .padding(.horizontal, 20)
                    .padding(.bottom, 96)
                    .allowsHitTesting(false)
                    .transition(.opacity)
                    .task(id: message) {
                        AccessibilityNotification.Announcement(message).post()
                        // A newer message cancels this task; it must not clear that one.
                        guard (try? await Task.sleep(for: duration)) != nil else { return }
                        withAnimation { self.message = nil }
                    }
            }
        }
    }
}

public extension View {
    func toast(_ message: Binding<String?>) -> some View { modifier(ToastHost(message: message)) }
}
