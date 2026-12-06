package de.baupilot.designsystem.components

import android.graphics.BitmapFactory
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.TextUnit
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import de.baupilot.designsystem.BaupilotText
import de.baupilot.designsystem.ColorToken
import java.io.File

/** Size of a [BaupilotAvatar]: diameter and initials size, both at weight 500. */
enum class AvatarSize(val diameter: Dp, val textSize: TextUnit) {
    S40(40.dp, 16.sp),
    S56(56.dp, 20.sp),

    /** M10 Profil bearbeiten (AndProfilBearbeiten.dc.html). */
    S96(96.dp, 32.sp),
}

/**
 * Round avatar with centred initials: [container] fills the circle, the text uses [content]. M10 „Foto ändern“: a
 * [photo] fills the circle instead of the initials (cropped to the centre); the prototype draws no photo.
 */
@Composable
fun BaupilotAvatar(
    initials: String,
    size: AvatarSize,
    container: ColorToken,
    content: ColorToken,
    modifier: Modifier = Modifier,
    photo: ImageBitmap? = null,
) {
    Box(
        modifier = modifier.size(size.diameter).clip(CircleShape).background(container.color(), CircleShape),
        contentAlignment = Alignment.Center,
    ) {
        if (photo != null) {
            Image(photo, contentDescription = null, contentScale = ContentScale.Crop, modifier = Modifier.matchParentSize().testTag("avatar.photo"))
        } else {
            BaupilotText(text = initials, size = size.textSize, weight = 500, color = content)
        }
    }
}

/** Decodes a profile photo once per [stamp]; null when there is none or it cannot be read. */
@Composable
fun rememberPhoto(file: File?, stamp: Long): ImageBitmap? = remember(file, stamp) {
    file?.let { BitmapFactory.decodeFile(it.path)?.asImageBitmap() }
}
