package de.baupilot.screens.profile

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import de.baupilot.app.ProfileModel
import de.baupilot.designsystem.BaupilotText
import de.baupilot.designsystem.Tokens
import de.baupilot.designsystem.components.Action
import de.baupilot.designsystem.components.AvatarSize
import de.baupilot.designsystem.components.BarPadding
import de.baupilot.designsystem.components.BaupilotAvatar
import de.baupilot.designsystem.components.rememberPhoto
import de.baupilot.designsystem.components.BaupilotOutlinedTextField
import de.baupilot.designsystem.components.BaupilotTopAppBar
import de.baupilot.designsystem.components.Nav
import de.baupilot.screens.ScreenCopy

/**
 * M10 N4 „Profil bearbeiten“ (AndProfilBearbeiten.dc.html): close bar with „Sichern“, the 96 avatar with „Foto ändern“,
 * the outlined fields (first and last name split from the profile name) and the read-only e-mail with its note.
 * „Sichern“ stores name and phone (M10A-D25); „Foto ändern“ picks the profile photo (M10A-D40).
 */
@Composable
fun ProfileEditScreen(
    model: ProfileModel,
    onClose: () -> Unit = {},
    onAccount: (() -> Unit)? = null,
    onSave: ((firstName: String, lastName: String, phone: String) -> Unit)? = null,
    onPhoto: (() -> Unit)? = null,
) {
    val parts = model.name.split(' ', limit = 2)
    var first by rememberSaveable { mutableStateOf(parts.first()) }
    var last by rememberSaveable { mutableStateOf(parts.getOrElse(1) { "" }) }
    var phone by rememberSaveable { mutableStateOf(model.phone) }
    Box(Modifier.fillMaxSize().background(Tokens.bg.color()).testTag("screen.profile.edit")) {
        Column(Modifier.fillMaxSize()) {
            BaupilotTopAppBar(
                title = ScreenCopy.ProfilBearbeiten.TITLE,
                padding = BarPadding.Modal,
                navigation = Nav.Close(onClick = onClose),
                actions = listOf(
                    Action.Text(
                        ScreenCopy.ProfilBearbeiten.SAVE, testTag = "profile.edit.save",
                        onClick = onSave?.let { save -> { save(first, last, phone) } },
                    ),
                ),
            )
            Column(
                Modifier.fillMaxWidth().verticalScroll(rememberScrollState()).padding(start = 16.dp, end = 16.dp, top = 8.dp),
                verticalArrangement = Arrangement.spacedBy(16.dp),
            ) {
                // M10 „Foto ändern“: the avatar with its text is one touch target (144 high), the layout stays the prototype's.
                Column(
                    Modifier.fillMaxWidth().padding(vertical = 8.dp)
                        .then(if (onPhoto != null) Modifier.clickable(onClick = onPhoto) else Modifier)
                        .testTag("profile.edit.photo"),
                    horizontalAlignment = Alignment.CenterHorizontally,
                    verticalArrangement = Arrangement.spacedBy(8.dp),
                ) {
                    BaupilotAvatar(
                        model.initials, AvatarSize.S96, Tokens.primaryContainer, Tokens.onPrimaryContainer,
                        photo = rememberPhoto(model.photo, model.photoStamp),
                    )
                    Box(Modifier.height(40.dp).padding(horizontal = 12.dp), contentAlignment = Alignment.Center) {
                        BaupilotText(text = ScreenCopy.ProfilBearbeiten.PHOTO, size = 14.sp, weight = 500, color = Tokens.primary)
                    }
                }
                Field(ScreenCopy.ProfilBearbeiten.FIRST_NAME, first, { first = it }, "profile.edit.first")
                Field(ScreenCopy.ProfilBearbeiten.LAST_NAME, last, { last = it }, "profile.edit.last")
                Field(ScreenCopy.ProfilBearbeiten.PHONE, phone, { phone = it }, "profile.edit.phone")
                Field(ScreenCopy.ProfilBearbeiten.EMAIL, model.email, {}, "profile.edit.email", readOnly = true)
                // M10 N4: the note leads to Konto (the e-mail is changed there). A 48 high touch box, shifted up by its
                // extra 16 above the text, keeps the text where the prototype draws it (margin-top -12).
                Box(
                    Modifier.fillMaxWidth().offset(y = (-28).dp).heightIn(min = 48.dp)
                        .then(if (onAccount != null) Modifier.clickable(onClick = onAccount) else Modifier)
                        .testTag("profile.edit.account"),
                    contentAlignment = Alignment.CenterStart,
                ) {
                    BaupilotText(
                        text = ScreenCopy.ProfilBearbeiten.NOTE,
                        size = 12.sp,
                        color = Tokens.muted,
                        modifier = Modifier.padding(horizontal = 16.dp),
                    )
                }
            }
        }
    }
}

@Composable
private fun Field(label: String, value: String, onChange: (String) -> Unit, tag: String, readOnly: Boolean = false) {
    // The prototype wraps each field in `margin-top: 8px` inside the gap of 16.
    BaupilotOutlinedTextField(
        label = label,
        value = value,
        onValueChange = onChange,
        placeholder = "",
        modifier = Modifier.fillMaxWidth().padding(top = 8.dp),
        readOnly = readOnly,
        textColor = if (readOnly) Tokens.muted else Tokens.text,
        fieldModifier = Modifier.testTag(tag),
    )
}
