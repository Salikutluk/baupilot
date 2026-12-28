package de.baupilot.app

import de.baupilot.R
import de.baupilot.text
import org.junit.Assert.assertEquals
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner

/** Pins the only non-prototype text of M7 (D11): the two state words of the signature pad (strings.xml since P9). */
@RunWith(RobolectricTestRunner::class)
class ScreenCopyTest {
    @Test
    fun signaturePadStateWords() {
        assertEquals("leer", text(R.string.signature_state_empty))
        assertEquals("unterschrieben", text(R.string.signature_state_signed))
    }
}
