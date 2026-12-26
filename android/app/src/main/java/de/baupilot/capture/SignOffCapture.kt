package de.baupilot.capture

import de.baupilot.inspection.SignatureStrokes

/**
 * The owner's captured sign-off: who signed and what they drew. MA-16a: in a real project the craftsman can sign on
 * the same device ([craftsmanName], [craftsman]); stored as a second `signatures` row with role `craftsman`.
 */
data class SignOffCapture(
    val inspectionId: String,
    val signerName: String,
    val strokes: SignatureStrokes,
    val craftsmanName: String = "",
    val craftsman: SignatureStrokes? = null,
) {
    /** The craftsman's own view of the capture, for the shared stroke encoders. */
    fun craftsmanCapture(): SignOffCapture? =
        craftsman?.takeUnless { it.isEmpty }?.let { SignOffCapture(inspectionId, craftsmanName, it) }
}
