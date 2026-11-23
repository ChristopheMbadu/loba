package com.congolingo.loba.ui

import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.spring
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.ColorFilter
import androidx.compose.ui.graphics.ColorMatrix
import androidx.compose.ui.graphics.TransformOrigin
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import com.congolingo.loba.core.Haptic
import com.congolingo.loba.core.Sfx
import kotlin.math.cos
import kotlin.math.sin
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch

enum class Mood { IDLE, HAPPY, CHEER, SAD, THINK, WAVE }

/**
 * Loba, the African grey parrot (native to the Congo basin) who speaks the words and asks the questions.
 * The drawings are the app's own artwork, played from `Sprites.kt`: it tilts its head to listen,
 * holds a wing out when it speaks, flaps when it cheers, and hops when tapped.
 */
@Composable
fun LobaView(mood: Mood = Mood.IDLE, size: Dp = 140.dp, tappable: Boolean = true, modifier: Modifier = Modifier) {
    val hop = remember { Animatable(0f) }
    val scope = rememberCoroutineScope()
    Box(
        modifier
            .size(size)
            .graphicsLayer {
                // Lifted by 16% of its height, then leaning 7° about the middle of its base.
                val angle = -7f * hop.value
                val lift = this.size.height * 0.16f * hop.value
                val rad = Math.toRadians(angle.toDouble())
                transformOrigin = TransformOrigin(0.5f, 1f)
                rotationZ = angle
                translationX = (lift * sin(rad)).toFloat()
                translationY = (-lift * cos(rad)).toFloat()
            }
            .clearAndSetSemantics {}
            .then(
                if (!tappable) Modifier else Modifier.pointerInput(Unit) {
                    detectTapGestures {
                        Sfx.play(Sfx.Cue.POP); Haptic.tap()
                        scope.launch {
                            // spring(duration: 0.2, bounce: 0.5) up, then spring(duration: 0.45, bounce: 0.65) back down
                            launch { hop.animateTo(1f, spring(dampingRatio = 0.5f, stiffness = 987f)) }
                            delay(200)
                            hop.animateTo(0f, spring(dampingRatio = 0.35f, stiffness = 195f))
                        }
                    }
                },
            )
            .padding(bottom = size * 0.03f),
        contentAlignment = Alignment.BottomCenter,
    ) {
        val art = size * 0.94f
        when (mood) {
            Mood.IDLE -> SpriteView(Clip.ParrotListening, art, pause = 2.6)
            Mood.THINK -> SpriteView(Clip.ParrotListening, art, pause = 0.5)
            Mood.WAVE -> SpriteView(Clip.ParrotSpeaking, art, pause = 1.4)
            Mood.HAPPY -> SpriteView(Clip.ParrotCelebrating, art, pause = 2.2)
            Mood.CHEER -> SpriteView(Clip.ParrotCelebrating, art)
            Mood.SAD -> SpriteView(Clip.ParrotListening, art, still = true, colorFilter = ColorFilter.colorMatrix(ColorMatrix().apply { setToSaturation(0.6f) }))
        }
    }
}
