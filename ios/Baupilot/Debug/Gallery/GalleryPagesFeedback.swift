#if DEBUG
import SwiftUI

/// UX-4 / UX-12: the success toast and a stepper whose number takes typed input (drawn like before). The date sheet
/// (UX-5) is left out: the system `DatePicker` and wheel `Picker` do not render in an offscreen snapshot.
struct GalleryFeedbackPage: View {
    var body: some View {
        GalleryGroup("Toast · 15/500 bg on text, r12, padding 12 16") {
            Toast("Termine gesichert.")
        }
        GalleryGroup("Toast · two lines") {
            Toast("Die Auftragsmitteilung an die Firma wird gesendet.")
        }
        GalleryGroup("ValueStepper · tap the number to type") {
            ValueStepper(
                label: "Spalt", value: "4 mm", valueMinWidth: 64, valueSize: 17, onDecrement: {}, onIncrement: {},
                entry: StepperEntry(text: "4", decimal: false) { _ in })
        }
    }
}
#endif
