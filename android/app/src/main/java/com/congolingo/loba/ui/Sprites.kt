package com.congolingo.loba.ui

import android.graphics.BitmapFactory
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.size
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.ColorFilter
import androidx.compose.ui.graphics.FilterQuality
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.IntSize
import androidx.compose.ui.unit.dp
import com.congolingo.loba.core.Haptic
import com.congolingo.loba.core.appContext
import com.congolingo.loba.core.Sfx
import kotlin.math.PI
import kotlin.math.roundToInt
import kotlin.math.sin

/**
 * One of the animations drawn for the app: its frames in a grid, four across, in a WebP in `assets/mascots`.
 * `tools/build-mascot-sprites.py` makes the sheets from the artwork and prints these tables.
 * iOS carries the same ones in `Sprites.swift`.
 */
data class Clip(
    val sheet: String,
    /** How long each step of [order] is held, in milliseconds. */
    val ms: List<Int>,
    val cells: Int = 8,
    val order: List<Int> = (0 until 8).toList(),
    /** The cell to rest on when motion is off. */
    val rest: Int = 0,
) {
    val length: Double get() = ms.sum() / 1000.0

    /** The cell to show [time] seconds in. With a [pause], the character stands on the first cell between rounds. */
    fun cell(time: Double, pause: Double = 0.0): Int {
        var left = (time % (length + pause)) * 1000
        for ((step, held) in ms.withIndex()) {
            if (left < held) return order[step]
            left -= held
        }
        return order[0]
    }

    companion object {
        val OkapiJump = Clip("okapi-jump", listOf(260, 120, 90, 100, 150, 100, 100, 100, 300), cells = 9, order = (0 until 9).toList())
        val OkapiLaugh = Clip("okapi-laugh", listOf(450, 130, 130, 110, 110, 110, 110, 110, 110, 130, 160, 130, 500), cells = 9, order = listOf(0, 1, 2, 3, 4, 5, 4, 3, 4, 5, 6, 7, 8))
        val BonoboWelcome = Clip("bonobo-welcome", listOf(200, 110, 120, 120, 120, 120, 110, 200))
        val BonoboCorrect = Clip("bonobo-correct", listOf(200, 100, 120, 100, 120, 100, 160, 220), rest = 3)
        val BonoboTryAgain = Clip("bonobo-try-again", listOf(250, 130, 180, 130, 150, 130, 180, 250))
        val ParrotListening = Clip("parrot-listening", listOf(220, 140, 200, 100, 180, 140, 180, 240))
        val ParrotSpeaking = Clip("parrot-speaking", listOf(130, 90, 110, 80, 100, 110, 90, 150))
        val ParrotCelebrating = Clip("parrot-celebrating", listOf(200, 100, 100, 130, 100, 100, 160, 220), rest = 3)
        val PangolinThinking = Clip("pangolin-thinking", listOf(240, 180, 160, 240, 200, 100, 160, 240))
        val PangolinHint = Clip("pangolin-hint", listOf(240, 140, 140, 180, 160, 140, 180, 240), rest = 4)
        val ElephantCompleted = Clip("elephant-completed", listOf(220, 130, 160, 180, 180, 130, 150, 230), rest = 3)
        val ElephantResting = Clip("elephant-resting", listOf(240, 180, 180, 240, 180, 180, 180, 240))
    }
}

/** The pictures, read once and kept. Used while composing and drawing only, so from the main thread only. */
object Sprites {
    private val pictures = HashMap<String, ImageBitmap?>()

    fun picture(name: String): ImageBitmap? {
        if (pictures.containsKey(name)) return pictures[name]
        val read = runCatching { appContext.assets.open("mascots/$name.webp").use { BitmapFactory.decodeStream(it) }?.asImageBitmap() }.getOrNull()
        pictures[name] = read
        return read
    }
}

/** Plays a clip, filling a square. [pause] is the seconds to stand still between rounds; [still] holds the first cell. */
@Composable
fun SpriteView(
    clip: Clip, size: Dp = 120.dp, modifier: Modifier = Modifier,
    pause: Double = 0.0, speed: Double = 1.0, still: Boolean = false, colorFilter: ColorFilter? = null,
) {
    val clock = rememberAmbient(paused = still)
    val sheet = remember(clip.sheet) { Sprites.picture(clip.sheet) }
    // a new clip starts from its first cell
    val born = remember(clip) { clock.value }
    Canvas(modifier.size(size).clearAndSetSemantics {}) {
        val image = sheet ?: return@Canvas
        val cell = if (still) 0 else if (Motion.still) clip.rest else clip.cell((clock.value - born) * speed, pause)
        val side = image.width / 4
        drawImage(
            image, srcOffset = IntOffset((cell % 4) * side, (cell / 4) * side), srcSize = IntSize(side, side),
            dstSize = IntSize(this.size.width.roundToInt(), this.size.height.roundToInt()),
            colorFilter = colorFilter, filterQuality = FilterQuality.High,
        )
    }
}

/**
 * One of the forest friends, standing on the bottom edge of its square: the bonobo cheers answers on,
 * the pangolin thinks and gives hints, the elephant marks what is finished.
 */
@Composable
fun FriendView(clip: Clip, size: Dp = 120.dp, modifier: Modifier = Modifier, pause: Double = 0.0) {
    Box(modifier.size(size), contentAlignment = Alignment.BottomCenter) { SpriteView(clip, size * 0.96f, pause = pause) }
}

enum class KapiMood { HELLO, CHEER }

/** The pose and how high off the ground, as a share of the height. */
private fun kapiPose(mood: KapiMood, t: Double, leapt: Double?): Pair<String, Float> {
    if (Motion.still) return "wave" to 0f
    fun leap(at: Double): Pair<String, Float>? = when {
        at < 0.22 -> "crouch" to 0f
        at < 0.64 -> "jump" to (sin((at - 0.22) / 0.42 * PI) * 0.16).toFloat()
        at < 0.9 -> "land" to 0f
        else -> null
    }
    if (leapt != null) leap(t - leapt)?.let { return it }
    if (mood == KapiMood.CHEER) leap(t % 2.6)?.let { return it }
    val beat = t % 4.6
    return (if (beat > 3.8 && beat < 4.2) "blink" else "wave") to 0f
}

/**
 * Kapi standing up to greet: the okapi as it appears on the launch screen. It waves, winks now and then,
 * and leaps when it cheers or is tapped.
 */
@Composable
fun KapiView(mood: KapiMood = KapiMood.HELLO, height: Dp = 160.dp, modifier: Modifier = Modifier, tappable: Boolean = true) {
    val clock = rememberAmbient()
    var leapt by remember { mutableStateOf<Double?>(null) }
    Canvas(
        modifier.size(height * 403 / 624, height).clearAndSetSemantics {}.then(
            if (!tappable) Modifier else Modifier.pointerInput(Unit) {
                detectTapGestures { Sfx.play(Sfx.Cue.POP); Haptic.tap(); leapt = clock.value }
            },
        ),
    ) {
        val (name, lift) = kapiPose(mood, clock.value, leapt)
        val art = Sprites.picture("kapi-$name") ?: return@Canvas
        drawImage(
            art, dstOffset = IntOffset(0, (-lift * size.height).roundToInt()),
            dstSize = IntSize(size.width.roundToInt(), size.height.roundToInt()), filterQuality = FilterQuality.High,
        )
    }
}
