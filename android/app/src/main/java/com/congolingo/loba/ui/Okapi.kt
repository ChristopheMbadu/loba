package com.congolingo.loba.ui

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.ColorFilter
import androidx.compose.ui.graphics.ColorMatrix
import androidx.compose.ui.graphics.TransformOrigin
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp

enum class OkapiMood { IDLE, WALK, RUN, CHEER, SAD }

private val faded = ColorFilter.colorMatrix(ColorMatrix().apply { setToSaturation(0.6f) })

/**
 * The okapi, Kapi: the learner's companion on the lesson trail. It lives only in the Ituri forest of the DR Congo.
 * It bounds along the trail, faster on a streak, leaps when it cheers, laughs now and then while it waits,
 * and hangs its head after a miss. The drawings are the app's own artwork, played from `Sprites.kt`.
 */
@Composable
fun OkapiView(mood: OkapiMood = OkapiMood.IDLE, size: Dp = 120.dp, modifier: Modifier = Modifier) {
    // The feet stand where the earlier drawing's did, so nothing around the okapi had to move.
    Box(modifier.size(size).clearAndSetSemantics {}.padding(bottom = size * 0.064f), contentAlignment = Alignment.BottomCenter) {
        val art = size * 0.9f
        when (mood) {
            OkapiMood.IDLE -> SpriteView(Clip.OkapiLaugh, art, pause = 3.6)
            OkapiMood.WALK -> SpriteView(Clip.OkapiJump, art)
            OkapiMood.RUN -> SpriteView(Clip.OkapiJump, art, speed = 1.5)
            OkapiMood.CHEER -> SpriteView(Clip.OkapiJump, art, speed = 1.15)
            OkapiMood.SAD -> SpriteView(
                Clip.OkapiLaugh, art, Modifier.graphicsLayer { transformOrigin = TransformOrigin(0.5f, 1f); rotationZ = 7f },
                still = true, colorFilter = faded,
            )
        }
    }
}
