package de.baupilot.screens.projects

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.withStyle
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import de.baupilot.designsystem.BaupilotText
import de.baupilot.designsystem.Tokens
import de.baupilot.designsystem.components.BarPadding
import de.baupilot.designsystem.components.BaupilotCheckbox
import de.baupilot.designsystem.components.BaupilotTopAppBar
import de.baupilot.designsystem.components.ButtonSize
import de.baupilot.designsystem.components.FilledButton
import de.baupilot.designsystem.components.FilledContainer
import de.baupilot.designsystem.components.Nav
import de.baupilot.designsystem.components.TextButton
import de.baupilot.designsystem.components.rememberFieldChecks
import de.baupilot.screens.FieldRules
import de.baupilot.screens.ScreenCopy.Registrieren as Copy

/**
 * „Konto erstellen“ (AndRegistrieren.dc.html, screen 51): close bar, intro, the four outlined fields (password with
 * its hint), the privacy checkbox and the bottom bar with „Konto erstellen“ and „Schon ein Konto? Anmelden“.
 * „Konto erstellen“ acts only with the box ticked; „Datenschutzerklärung“ is a placeholder link until a privacy URL
 * exists (user decision of 06.12.2026).
 */
@Composable
fun RegisterScreen(
    onClose: () -> Unit = {},
    onRegister: ((first: String, last: String, email: String, password: String) -> Unit)? = null,
    sample: Boolean = true,
    /** docs/ux-review-2-erster-start.md ES-5: „Beispiel ansehen“ under the privacy consent (always shown). */
    onExample: (() -> Unit)? = null,
) {
    var first by rememberSaveable { mutableStateOf(if (sample) Copy.FIRST_VALUE else "") }
    var last by rememberSaveable { mutableStateOf(if (sample) Copy.LAST_VALUE else "") }
    var email by rememberSaveable { mutableStateOf(if (sample) Copy.EMAIL_VALUE else "") }
    var password by rememberSaveable { mutableStateOf(if (sample) Copy.PASSWORD_VALUE else "") }
    var agreed by rememberSaveable { mutableStateOf(sample) }
    val checks = rememberFieldChecks(4)
    // FB-18: the existing checks at the fields; one of the two names is enough (shown under „Vorname“).
    fun errors() = listOf(
        FieldRules.NAME.takeIf { first.isBlank() && last.isBlank() }, null,
        FieldRules.email(email), FieldRules.password(password),
    )
    Frame("screen.register") {
        BaupilotTopAppBar(title = Copy.TITLE, padding = BarPadding.Modal, navigation = Nav.Close(onClick = onClose))
        Body(Modifier.weight(1f)) {
            BaupilotText(text = Copy.INTRO, size = 14.sp, color = Tokens.muted, lineHeight = 20.sp)
            val errors = errors()
            Field(Copy.FIRST_NAME, first, { first = it }, "register.first", error = checks.shown(0, errors[0]), check = checks.field(0))
            Field(Copy.LAST_NAME, last, { last = it }, "register.last", check = checks.field(1))
            Field(Copy.EMAIL, email, { email = it }, "register.email", required = true, error = checks.shown(2, errors[2]), check = checks.field(2))
            Column {
                val passwordError = checks.shown(3, errors[3])
                Field(
                    Copy.PASSWORD, password, { password = it }, "register.password", isPassword = true,
                    required = true, error = passwordError, check = checks.field(3),
                )
                // The error is the rule as a sentence; it takes the hint's place.
                if (passwordError == null) {
                    BaupilotText(
                        text = Copy.PASSWORD_HINT, size = 12.sp, color = Tokens.muted,
                        modifier = Modifier.padding(start = 16.dp, top = 4.dp),
                    )
                }
            }
            // `margin-left: -12px`: the 48 touch box starts left of the fields so the 18 box lines up with them + 3.
            Row(
                Modifier.fillMaxWidth().heightIn(min = 48.dp).offset(x = (-12).dp),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(4.dp),
            ) {
                BaupilotCheckbox(agreed, Copy.PRIVACY_LINK, { agreed = it }, Modifier.testTag("register.privacy"))
                BaupilotText(
                    text = buildAnnotatedString {
                        append(Copy.PRIVACY_BEFORE)
                        withStyle(SpanStyle(color = Tokens.primary.color(), fontWeight = FontWeight.Medium)) { append(Copy.PRIVACY_LINK) }
                        append(Copy.PRIVACY_AFTER)
                    },
                    size = 14.sp, color = Tokens.text, lineHeight = 20.sp,
                )
            }
            // ES-5 (AndRegistrieren.dc.html:50): centred text button, 48, padding 0 12, 14 / 500.
            TextButton(
                de.baupilot.screens.ScreenCopy.FirstRun.EXAMPLE, Modifier.align(Alignment.CenterHorizontally).testTag("register.example"),
                onClick = onExample,
            )
        }
        Column(
            Modifier.fillMaxWidth().background(Tokens.surfaceContainer.color()).padding(start = 16.dp, end = 16.dp, top = 12.dp, bottom = 24.dp),
            verticalArrangement = Arrangement.spacedBy(4.dp),
        ) {
            FilledButton(
                Copy.SUBMIT, ButtonSize.Regular, FilledContainer.Primary, Modifier.fillMaxWidth().testTag("register.submit"),
                onClick = onRegister?.takeIf { agreed }?.let { register ->
                    {
                        if (checks.submit(errors())) register(first, last, email, password)
                    }
                },
            )
            TextButton(Copy.HAVE_ACCOUNT, onClick = onClose, modifier = Modifier.fillMaxWidth().testTag("register.login"))
        }
    }
}
