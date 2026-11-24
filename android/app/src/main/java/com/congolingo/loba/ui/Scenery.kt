package com.congolingo.loba.ui

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.min
import kotlin.math.cos
import kotlin.math.floor
import kotlin.math.max
import kotlin.math.sin

/**
 * The land the app is set in: the sky over the Congo basin, a volcano of the Virunga far off,
 * the forest with its palms, and the river. iOS draws the same picture in `Scenery.swift`.
 *
 * @param water how much of the height the river takes, from the bottom. Zero leaves the forest floor.
 */
@Composable
fun Scenery(modifier: Modifier = Modifier, water: Float = 0.2f, sun: Boolean = true) {
    BoxWithConstraints(modifier.clearAndSetSemantics {}) {
        val w = maxWidth
        val h = maxHeight
        val disc = min(w, h) * 0.2f
        Box(Modifier.fillMaxSize().background(Brush.verticalGradient(0f to hexColor("bfe3fb"), 0.4f to hexColor("e1f1fd"), 0.8f to hexColor("fff0cc"), 1f to hexColor("fff0cc"))))
        if (sun) {
            Box(Modifier.offset(x = w * 0.77f - disc * 0.95f, y = h * 0.24f - disc * 0.95f).size(disc * 1.9f), contentAlignment = Alignment.Center) {
                SunRays(Modifier.fillMaxSize())
                Box(Modifier.size(disc).shadow(18.dp, CircleShape, ambientColor = Sun, spotColor = Sun).background(Sun, CircleShape))
            }
        }
        DaySky(Modifier.fillMaxSize())
        Canvas(Modifier.fillMaxSize()) { with(Land) { draw(size.height * (1 - water)) } }
        if (water > 0f) {
            Box(Modifier.align(Alignment.BottomCenter).fillMaxWidth().height(h * water)) {
                River(Modifier.fillMaxSize())
                Box(Modifier.fillMaxWidth().height(5.dp).background(Sand))
            }
        }
    }
}

private object Land {
    private val far = hexColor("a9dcc4"); private val mid = hexColor("63cc94"); private val near = hexColor("2bb673"); private val front = hexColor("1f9259")
    private val frond = hexColor("18784a"); private val trunk = hexColor("7a4a2a")

    /** The same "random" number every time, so the forest does not move between frames. */
    private fun chance(i: Int): Float {
        val v = sin(i * 12.9898) * 43758.5453
        return (v - floor(v)).toFloat()
    }

    fun DrawScope.draw(ground: Float) {
        val w = size.width
        val h = size.height

        // the far range, with one volcano smoking gently
        val range = Path().apply {
            moveTo(0f, ground); lineTo(0f, ground - h * 0.2f)
            quadraticTo(w * 0.06f, ground - h * 0.27f, w * 0.12f, ground - h * 0.24f)
            quadraticTo(w * 0.2f, ground - h * 0.27f, w * 0.27f, ground - h * 0.43f)
            lineTo(w * 0.35f, ground - h * 0.43f)
            quadraticTo(w * 0.42f, ground - h * 0.27f, w * 0.52f, ground - h * 0.23f)
            quadraticTo(w * 0.63f, ground - h * 0.34f, w * 0.74f, ground - h * 0.27f)
            quadraticTo(w * 0.88f, ground - h * 0.18f, w, ground - h * 0.21f)
            lineTo(w, ground); close()
        }
        drawPath(range, far)
        listOf(Triple(0.31f, 0.47f, 0.022f), Triple(0.335f, 0.52f, 0.03f), Triple(0.37f, 0.57f, 0.038f)).forEachIndexed { k, puff ->
            drawCircle(Color.White.copy(alpha = 0.75f - k * 0.18f), w * puff.third, Offset(w * puff.first, ground - h * puff.second))
        }

        // two rows of forest canopy
        fun canopy(lift: Float, color: Color, seed: Int, scale: Float) {
            var x = -w * 0.04f
            var i = seed
            val row = Path()
            while (x < w * 1.06f) {
                val r = w * (0.045f + chance(i) * 0.05f) * scale
                row.addOval(Rect(x - r, ground - h * lift - r, x + r, ground - h * lift + r))
                x += r * 1.25f
                i += 1
            }
            drawPath(row, color)
            drawRect(color, Offset(0f, ground - h * lift), Size(w, h * lift + 1))
        }
        canopy(0.13f, mid, 3, 1.15f)

        // palms standing above the near trees
        listOf(0.09f, 0.56f, 0.93f).forEachIndexed { k, at ->
            val baseX = w * at
            val baseY = ground - h * 0.05f
            val lean = w * (if (k == 1) 0.03f else -0.02f)
            val tall = h * (0.2f + chance(k + 40) * 0.07f)
            val topX = baseX + lean
            val topY = baseY - tall
            val stem = Path().apply { moveTo(baseX, baseY); quadraticTo(baseX - lean * 0.6f, baseY - tall * 0.5f, topX, topY) }
            drawPath(stem, trunk, style = Stroke(max(4.dp.toPx(), w * 0.012f), cap = StrokeCap.Round))
            val reach = max(22.dp.toPx(), w * 0.085f)
            for (degrees in doubleArrayOf(-168.0, -138.0, -108.0, -72.0, -42.0, -12.0)) {
                val a = Math.toRadians(degrees)
                val cx = cos(a).toFloat()
                val sy = sin(a).toFloat()
                val leaf = Path().apply {
                    moveTo(topX, topY)
                    quadraticTo(topX + cx * reach * 0.62f, topY + sy * reach * 0.9f - reach * 0.12f, topX + cx * reach, topY + sy * reach * 0.62f + reach * 0.32f)
                }
                drawPath(leaf, frond, style = Stroke(max(4.dp.toPx(), w * 0.014f), cap = StrokeCap.Round))
            }
        }

        canopy(0.065f, near, 17, 1f)
        canopy(0.018f, front, 31, 0.62f)
    }
}

/**
 * Cloth sewn on: a fill, a row of stitches just inside the edge, and a hard shadow under it (`lift`),
 * as if the patch stood proud of the cloth beneath. Put it before the content's own padding.
 */
fun Modifier.patch(fill: Color = Color.White, radius: Dp = 22.dp, thread: Color = Cocoa, lift: Dp = 5.dp): Modifier = this
    .padding(bottom = lift)
    .drawBehind {
        val r = CornerRadius(radius.toPx())
        if (lift > 0.dp) drawRoundRect(Cocoa.copy(alpha = 0.22f), Offset(0f, lift.toPx()), size, r)
        drawRoundRect(fill, cornerRadius = r)
        val inset = 5.dp.toPx()
        drawRoundRect(
            thread.copy(alpha = 0.32f), Offset(inset, inset), Size(size.width - inset * 2, size.height - inset * 2),
            CornerRadius(max(2.dp.toPx(), radius.toPx() - inset)),
            style = Stroke(1.5.dp.toPx(), pathEffect = PathEffect.dashPathEffect(floatArrayOf(5.dp.toPx(), 4.dp.toPx()))),
        )
    }

/** The faint weave of raffia, under whole screens. Use as `Modifier.raffiaGround()` on the screen's root. */
fun Modifier.raffiaGround(): Modifier = this.drawBehind {
    drawRect(Paper)
    val step = 7.dp.toPx()
    val rows = Cocoa.copy(alpha = 0.028f)
    val columns = Cocoa.copy(alpha = 0.018f)
    var y = 0f
    while (y <= size.height) { drawLine(rows, Offset(0f, y), Offset(size.width, y), 1.dp.toPx()); y += step }
    var x = 0f
    while (x <= size.width) { drawLine(columns, Offset(x, 0f), Offset(x, size.height), 1.dp.toPx()); x += step }
}

/** A heading with a woven diamond in front of it. */
@Composable
fun ClothTitle(text: String, modifier: Modifier = Modifier, size: Int = 30) {
    Row(modifier.semantics(mergeDescendants = true) { heading() }, horizontalArrangement = Arrangement.spacedBy(10.dp), verticalAlignment = Alignment.CenterVertically) {
        KubaMotif(0, Cocoa, (size * 0.9f).dp)
        Text(text, style = displayFont(size), color = Ink)
    }
}
