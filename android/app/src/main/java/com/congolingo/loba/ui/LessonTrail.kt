package com.congolingo.loba.ui

import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.RepeatMode
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.spring
import androidx.compose.animation.core.tween
import androidx.compose.animation.Crossfade
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.Lock
import androidx.compose.material3.Icon
import androidx.compose.foundation.background
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.TransformOrigin
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.clipRect
import androidx.compose.ui.graphics.drawscope.rotate
import androidx.compose.ui.graphics.drawscope.scale
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import com.congolingo.loba.core.L
import kotlinx.coroutines.delay

// The lesson as a walk through the forest: an okapi follows a stitched trail to a chest, one step per answer,
// and a drum (ngoma, in Lingala and in Swahili) counts the answers given right in a row.

/** The thread colours that tell pairs and pieces apart, in a fixed order. */
private val threads = listOf(Sun, Coral, Sky, Leaf, Plum, Cocoa)
fun threadColor(i: Int): Color = threads[((i % threads.size) + threads.size) % threads.size]

/** The top of a lesson, instead of a progress bar. */
@Composable
fun LessonTrail(solved: Int, total: Int, combo: Int, stumbled: Boolean, last: Boolean, modifier: Modifier = Modifier) {
    val hot = combo >= 3
    val target = if (total == 0) 0f else (solved.toFloat() / total).coerceIn(0f, 1f)
    val progress by animateFloatAsState(target, spring(dampingRatio = 0.85f, stiffness = if (hot) 90f else 45f), label = "trail")
    var walking by remember { mutableStateOf(false) }
    // A lesson reopened part-way starts with the okapi already standing at its place.
    val first = remember { booleanArrayOf(true) }
    LaunchedEffect(solved) {
        if (first[0]) { first[0] = false; return@LaunchedEffect }
        walking = true
        delay(if (hot) 650 else 900)
        walking = false
    }
    val okapi = 62.dp
    val chest = 40.dp
    val description = L("Progression de la leçon : $solved sur $total", "Lesson progress: $solved of $total")
    BoxWithConstraints(modifier.height(64.dp).clearAndSetSemantics { contentDescription = description }) {
        val from = okapi * 0.42f
        val to = maxWidth - chest - okapi * 0.2f
        val x = from + (to - from) * progress
        Canvas(Modifier.fillMaxSize()) {
            val y = size.height - 8.dp.toPx()
            val start = from.toPx()
            val end = to.toPx()
            val at = x.toPx()
            // the forest behind the trail: a low line of bushes
            val step = 26.dp.toPx()
            val radii = floatArrayOf(15f, 22f, 12f, 19f, 25f, 14f)
            for (k in 0 until (size.width / step).toInt() + 2) {
                val r = radii[k % 6].dp.toPx()
                drawOval(Leaf.copy(alpha = if (k % 2 == 0) 0.16f else 0.1f), Offset(k * step - 6.dp.toPx() - r, y - r * 1.25f), Size(r * 2, r * 2.5f))
            }
            drawRect(Paper, Offset(0f, y), Size(size.width, 12.dp.toPx()))
            // the trail still to walk: a row of stitches
            drawLine(Cocoa.copy(alpha = 0.32f), Offset(2.dp.toPx(), y), Offset(size.width - chest.toPx() + 4.dp.toPx(), y), 3.5.dp.toPx(), StrokeCap.Round,
                PathEffect.dashPathEffect(floatArrayOf(7.dp.toPx(), 8.dp.toPx())))
            // the trail already walked
            drawLine(if (hot) Sun else Leaf, Offset(2.dp.toPx(), y), Offset(at, y), 7.dp.toPx(), StrokeCap.Round)
            // one diamond for every answer
            if (total in 1..24) for (i in 1 until total) {
                val cx = start + (end - start) * i / total
                val done = i <= solved
                val r = (if (done) 6.5f else 5f).dp.toPx()
                val d = Path().apply { moveTo(cx - r, y); lineTo(cx, y - r); lineTo(cx + r, y); lineTo(cx, y + r); close() }
                drawPath(d, if (done) (if (hot) SunShade else LeafShade) else Paper)
                drawPath(d, if (done) Color.White else Cocoa.copy(alpha = 0.45f), style = Stroke(1.5.dp.toPx()))
            }
        }
        GoldenChest(last, last, chest, Modifier.align(Alignment.BottomEnd))
        OkapiView(
            if (stumbled) OkapiMood.SAD else if (walking) (if (hot) OkapiMood.RUN else OkapiMood.WALK) else OkapiMood.IDLE, okapi,
            Modifier.align(Alignment.BottomStart).offset(x = x - okapi / 2, y = 1.dp),
        )
    }
}

/** A ngoma: the tall drum, laced with cord. It jumps when `beat` changes. */
@Composable
fun NgomaDrum(size: Dp = 26.dp, beat: Int = 0, modifier: Modifier = Modifier) {
    val jump = remember { Animatable(1f) }
    val first = remember { booleanArrayOf(true) }
    LaunchedEffect(beat) {
        if (first[0]) { first[0] = false; return@LaunchedEffect }
        jump.animateTo(1.35f, tween(110))
        jump.animateTo(1f, spring(dampingRatio = 0.4f, stiffness = 400f))
    }
    Canvas(modifier.size(size).graphicsLayer { transformOrigin = TransformOrigin(0.5f, 1f); scaleX = jump.value; scaleY = jump.value }.clearAndSetSemantics {}) {
        scale(this.size.width / 40f, this.size.height / 40f, Offset.Zero) {
            drawPath(Path().apply { moveTo(6f, 9f); lineTo(34f, 9f); lineTo(28f, 36f); lineTo(12f, 36f); close() }, Cocoa)
            val cords = Path().apply { moveTo(8f, 11f); lineTo(10f, 27f); lineTo(20f, 11f); lineTo(22f, 27f); lineTo(32f, 11f) }
            drawPath(cords, Sun, style = Stroke(2f, cap = StrokeCap.Round, join = StrokeJoin.Round))
            drawRoundRect(Coral, Offset(11f, 28f), Size(18f, 4f), CornerRadius(2f))
            drawOval(Sand, Offset(4f, 3f), Size(32f, 12f))
            drawOval(Cocoa, Offset(4f, 3f), Size(32f, 12f), style = Stroke(2.5f))
        }
    }
}

private fun Modifier.stitched(color: Color, radius: Dp, inset: Dp = 0.dp): Modifier = drawBehind {
    val i = inset.toPx()
    drawRoundRect(color, Offset(i, i), Size(size.width - i * 2, size.height - i * 2), CornerRadius(radius.toPx()),
        style = Stroke(1.5.dp.toPx(), pathEffect = PathEffect.dashPathEffect(floatArrayOf(5.dp.toPx(), 4.dp.toPx()))))
}

/** The drum and the number of answers right in a row, under the trail. */
@Composable
fun NgomaChip(combo: Int, modifier: Modifier = Modifier) {
    val hot = combo >= 3
    val description = L("$combo bonnes réponses d’affilée", "$combo right in a row")
    Row(
        modifier.clearAndSetSemantics { contentDescription = description }
            .drawBehind { drawRoundRect(if (hot) SunTint else Sand, cornerRadius = CornerRadius(size.height / 2)) }
            .stitched(Cocoa.copy(alpha = 0.25f), 14.dp)
            .padding(start = 7.dp, end = 10.dp, top = 3.dp, bottom = 3.dp),
        horizontalArrangement = Arrangement.spacedBy(5.dp), verticalAlignment = Alignment.CenterVertically,
    ) {
        NgomaDrum(22.dp, combo)
        Text("×$combo", style = displayFont(17), color = if (hot) SunShade else Cocoa)
    }
}

/** Thrown across the screen when the drum reaches 3, 5, 8… in a row. */
@Composable
fun NgomaBanner(combo: Int, modifier: Modifier = Modifier) {
    val description = L("Ngoma ! $combo bonnes réponses d’affilée", "Ngoma! $combo right in a row")
    Row(
        modifier.graphicsLayer { rotationZ = -3f }.clearAndSetSemantics { contentDescription = description }
            .drawBehind {
                val r = CornerRadius(20.dp.toPx())
                drawRoundRect(SunShade, Offset(0f, 5.dp.toPx()), size, r)
                drawRoundRect(Sun, cornerRadius = r)
            }
            .stitched(Cocoa.copy(alpha = 0.55f), 15.dp, 5.dp)
            .padding(horizontal = 20.dp, vertical = 12.dp),
        horizontalArrangement = Arrangement.spacedBy(12.dp), verticalAlignment = Alignment.CenterVertically,
    ) {
        NgomaDrum(46.dp, combo)
        Column {
            Text("Ngoma !", style = displayFont(26), color = Cocoa)
            Text(L("$combo d’affilée", "$combo in a row"), style = textFont(15, W.HEAVY), color = Cocoa.copy(alpha = 0.75f))
        }
    }
}

/** A small square of Kuba cloth. Each pattern is one a weaver could cut into raffia pile: nothing but straight lines. */
@Composable
fun KubaMotif(index: Int, color: Color = Cocoa, size: Dp = 28.dp, modifier: Modifier = Modifier) {
    Canvas(modifier.size(size).clearAndSetSemantics {}) {
        val s = this.size.width
        val w = s * 0.1f
        drawRoundRect(color.copy(alpha = 0.16f), cornerRadius = CornerRadius(s * 0.22f))
        fun diamond(r: Float) = Path().apply { moveTo(s / 2 - r, s / 2); lineTo(s / 2, s / 2 - r); lineTo(s / 2 + r, s / 2); lineTo(s / 2, s / 2 + r); close() }
        when (((index % 6) + 6) % 6) {
            0 -> { // a diamond inside a diamond
                drawPath(diamond(s * 0.4f), color, style = Stroke(w))
                drawPath(diamond(s * 0.17f), color)
            }
            1 -> for (k in 0 until 3) { // lightning: three chevrons
                val y = s * (0.22f + 0.25f * k)
                val p = Path().apply { moveTo(s * 0.12f, y + s * 0.1f); lineTo(s * 0.37f, y - s * 0.08f); lineTo(s * 0.63f, y + s * 0.1f); lineTo(s * 0.88f, y - s * 0.08f) }
                drawPath(p, color, style = Stroke(w, join = StrokeJoin.Miter))
            }
            2 -> { // a draughtboard
                val t = s * 0.76f / 3
                for (row in 0 until 3) for (col in 0 until 3) if ((row + col) % 2 == 0) drawRect(color, Offset(s * 0.12f + col * t, s * 0.12f + row * t), Size(t, t))
            }
            3 -> { // a cross between four squares
                drawRect(color, Offset(s * 0.42f, s * 0.12f), Size(s * 0.16f, s * 0.76f))
                drawRect(color, Offset(s * 0.12f, s * 0.42f), Size(s * 0.76f, s * 0.16f))
                for ((x, y) in listOf(0.14f to 0.14f, 0.7f to 0.14f, 0.14f to 0.7f, 0.7f to 0.7f)) drawRect(color, Offset(s * x, s * y), Size(s * 0.16f, s * 0.16f))
            }
            4 -> clipRect(s * 0.12f, s * 0.12f, s * 0.88f, s * 0.88f) { // slanting bands
                for (k in -2 until 5) { val x = s * 0.26f * k; drawLine(color, Offset(x, s), Offset(x + s, 0f), w) }
            }
            else -> { // squares inside squares
                for (inset in floatArrayOf(0.14f, 0.32f)) drawRect(color, Offset(s * inset, s * inset), Size(s * (1 - 2 * inset), s * (1 - 2 * inset)), style = Stroke(w))
                drawRect(color, Offset(s * 0.44f, s * 0.44f), Size(s * 0.12f, s * 0.12f))
            }
        }
    }
}

/** The number or letter of a choice, set in a diamond. */
@Composable
fun DiamondBadge(text: String, color: Color = Cocoa, filled: Boolean = false, modifier: Modifier = Modifier) {
    Box(
        modifier.size(32.dp).drawBehind {
            val side = 24.dp.toPx()
            val box = Rect(center.x - side / 2, center.y - side / 2, center.x + side / 2, center.y + side / 2)
            rotate(45f) {
                drawRoundRect(if (filled) color else Paper, box.topLeft, box.size, CornerRadius(6.dp.toPx()))
                drawRoundRect(color.copy(alpha = if (filled) 1f else 0.55f), box.topLeft, box.size, CornerRadius(6.dp.toPx()), style = Stroke(2.dp.toPx()))
            }
        },
        contentAlignment = Alignment.Center,
    ) { Text(text, style = textFont(14, W.HEAVY), color = if (filled) Color.White else color) }
}

@Composable
fun GoldenChest(open: Boolean, animateOpening: Boolean, size: Dp, modifier: Modifier = Modifier, locked: Boolean = false) {
    val moving = open && animateOpening && !Motion.still
    var phase by remember(moving) { mutableStateOf(0) }
    LaunchedEffect(moving) {
        if (moving) {
            delay(180)
            phase = 1
            delay(300)
            phase = 2
        }
    }
    val frame = if (!open) 0 else if (moving) phase else 2
    Box(modifier.size(size)) {
        Crossfade(frame, animationSpec = tween(if (moving) 230 else 0), label = "Opening chest") { step ->
            Art(listOf("chest", "chestUnlock", "chestOpen")[step], size)
        }
        if (locked) Icon(Icons.Rounded.Lock, null, Modifier.align(Alignment.BottomEnd)
            .background(Cocoa, CircleShape).padding(4.dp).size(size * 0.18f), tint = Color.White)
    }
}
