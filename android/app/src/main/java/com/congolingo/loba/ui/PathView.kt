package com.congolingo.loba.ui

import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.core.EaseInOut
import androidx.compose.animation.core.EaseOut
import androidx.compose.animation.core.RepeatMode
import androidx.compose.animation.core.StartOffset
import androidx.compose.animation.core.animateDpAsState
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.spring
import androidx.compose.animation.core.tween
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.scaleIn
import androidx.compose.animation.scaleOut
import androidx.compose.animation.slideInVertically
import androidx.compose.foundation.Image
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.res.painterResource
import com.congolingo.loba.R
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsPressedAsState
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.RowScope
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.defaultMinSize
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.wrapContentSize
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.rounded.MenuBook
import androidx.compose.material.icons.automirrored.rounded.VolumeUp
import androidx.compose.material.icons.rounded.Check
import androidx.compose.material.icons.rounded.Diamond
import androidx.compose.material.icons.rounded.FitnessCenter
import androidx.compose.material.icons.rounded.Lock
import androidx.compose.material.icons.rounded.Star
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.foundation.text.BasicText
import androidx.compose.foundation.text.TextAutoSize
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.State
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.saveable.rememberSaveableStateHolder
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.scale
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.layout.Layout
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Constraints
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.platform.LocalConfiguration
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.WindowInsetsSides
import androidx.compose.foundation.layout.only
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.width
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.zIndex
import com.congolingo.loba.core.AppStore
import com.congolingo.loba.core.Game
import com.congolingo.loba.core.Haptic
import com.congolingo.loba.core.L
import com.congolingo.loba.core.LessonUnit
import com.congolingo.loba.core.Rules
import com.congolingo.loba.core.Sfx
import com.congolingo.loba.core.Voice
import com.congolingo.loba.core.lessonsPerUnit
import kotlinx.coroutines.delay
import java.time.LocalDate
import java.util.Locale
import kotlin.math.cos
import kotlin.math.floor
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt
import kotlin.math.sin

@Composable
fun TabsView() {
    var tab by rememberSaveable { mutableStateOf(mapOf("practice" to 1, "quests" to 2, "shop" to 3, "profile" to 4)[DebugFlags.screen ?: ""] ?: 0) }
    val pages = rememberSaveableStateHolder()
    val s = AppStore.state
    val claimable = Rules.dailyQuests(s, AppStore.today).count { it.done && it.id.raw !in s.daily.claimed }
    val pick = { next: Int -> if (next != tab) { tab = next; Sfx.play(Sfx.Cue.TAP); Haptic.tap() } }
    // The tune plays on the home screens, and steps aside for a lesson, a story or anything else laid over them.
    GameMusic(active = LocalCoverHost.current?.stack?.isEmpty() ?: true)

    val page: @Composable () -> Unit = {
        // Each tab keeps its scroll position while another one is shown.
        pages.SaveableStateProvider(tab) {
            Column(Modifier.fillMaxSize().raffiaGround()) {
                StatsBar()
                when (tab) {
                    0 -> PathView()
                    1 -> PracticeView()
                    2 -> QuestsView()
                    3 -> ShopView()
                    else -> ProfileView()
                }
            }
        }
    }
    // Built by hand, not a material NavigationBar: the artwork keeps its own colours.
    val items: @Composable (Modifier, Boolean) -> Unit = { each, bar ->
        TabItem("navLearn", L("Apprendre", "Learn"), tab == 0, each, bar = bar) { pick(0) }
        TabItem("dumbbell", L("Pratique", "Practice"), tab == 1, each, bar = bar) { pick(1) }
        TabItem("target", L("Quêtes", "Quests"), tab == 2, each, claimable, bar) { pick(2) }
        TabItem("navShop", L("Boutique", "Shop"), tab == 3, each, bar = bar) { pick(3) }
        TabItem("navProfile", L("Profil", "Profile"), tab == 4, each, bar = bar) { pick(4) }
    }

    if (LocalConfiguration.current.screenWidthDp >= 600) {
        // Tablets: the tabs run down the left side, where a thumb holds the tablet.
        Row(Modifier.fillMaxSize().background(Paper).windowInsetsPadding(WindowInsets.safeDrawing.only(WindowInsetsSides.Top + WindowInsetsSides.Horizontal))) {
            Column(
                Modifier.width(96.dp).fillMaxHeight().background(Paper)
                    .drawBehind { drawRect(Line, Offset(size.width - 2.dp.toPx(), 0f), Size(2.dp.toPx(), size.height)) }
                    .navigationBarsPadding().padding(vertical = 12.dp),
                verticalArrangement = Arrangement.spacedBy(10.dp),
            ) { items(Modifier.fillMaxWidth().heightIn(min = 64.dp), false) }
            Box(Modifier.weight(1f).fillMaxHeight()) { page() }
        }
    } else {
        Column(Modifier.fillMaxSize().background(Paper).statusBarsPadding()) {
            Box(Modifier.weight(1f).fillMaxWidth()) { page() }
            // The bar at the bottom is paper too, edged in cocoa, with cocoa labels.
            Row(
                Modifier.fillMaxWidth().background(Paper)
                    .drawBehind { drawRect(Cocoa.copy(alpha = 0.35f), Offset.Zero, Size(size.width, 1.dp.toPx())) }
                    .navigationBarsPadding().padding(top = 4.dp, bottom = 2.dp),
            ) { items(Modifier.weight(1f), true) }
        }
    }
}

/** The artwork is drawn at 30 points, as in the iOS tab bar. `bar`: in the bar at the bottom, where the labels are cocoa. */
@Composable
private fun TabItem(art: String, label: String, selected: Boolean, modifier: Modifier, badge: Int = 0, bar: Boolean = false, onClick: () -> Unit) {
    val ink = if (bar) (if (selected) Cocoa else Cocoa.copy(alpha = 0.55f)) else if (selected) Sky else Muted
    Column(
        modifier
            .selectable(selected, remember { MutableInteractionSource() }, indication = null, role = Role.Tab, onClick = onClick)
            .padding(vertical = 4.dp),
        horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(2.dp, Alignment.CenterVertically),
    ) {
        Box {
            Art(art, 30.dp)
            if (badge > 0) {
                Box(
                    Modifier.align(Alignment.TopEnd).offset(x = 9.dp, y = (-3).dp).defaultMinSize(18.dp, 18.dp)
                        .background(Coral, CircleShape).padding(horizontal = 5.dp),
                    contentAlignment = Alignment.Center,
                ) { Text("$badge", style = textFont(12, W.HEAVY), color = Color.White) }
            }
        }
        Text(label, style = textFont(11, W.BOLD), color = ink, maxLines = 1, overflow = TextOverflow.Ellipsis)
    }
}

// MARK: - The river path

private val unitColors: List<Pair<Color, Color>> =
    listOf(Sky to SkyShade, Leaf to LeafShade, Plum to PlumShade, Coral to CoralShade, hexColor("ff8a1f") to hexColor("d96c05"))

data class LessonTarget(val unit: LessonUnit, val index: Int) {
    val id: String get() = "${unit.id}-$index"
}

@Composable
fun PathView() {
    var picked by remember { mutableStateOf<LessonTarget?>(null) }
    var playing by remember { mutableStateOf<LessonTarget?>(null) }
    var guide by remember { mutableStateOf<LessonUnit?>(null) }
    var noHearts by remember { mutableStateOf(false) }

    val units = AppStore.units
    val s = AppStore.state
    val current = Rules.currentUnitIndex(s, units)
    val list = rememberLazyListState()
    // The today card is the first row, so unit i is row i + 1.
    LaunchedEffect(Unit) { if (current > 0 && current < units.size) list.scrollToItem(current + 1) }

    Box(Modifier.fillMaxSize()) {
        HomeRiverBackground()
        LazyColumn(Modifier.fillMaxSize().readable(), state = list) {
            item(key = "loba-today") { TodayCard() }
            itemsIndexed(units, key = { _, unit -> unit.id }) { i, unit ->
                UnitSection(
                    unit = unit, number = i + 1, colors = unitColors[i % unitColors.size], unlocked = Rules.unitUnlocked(s, units, i),
                    isCurrent = i == current, flip = i % 2 != 0, guide = { guide = unit },
                ) { index -> picked = LessonTarget(unit, index) }
            }
            item(key = "loba-end") {
                Column(Modifier.fillMaxWidth(), horizontalAlignment = Alignment.CenterHorizontally) {
                    KubaBand(Modifier.padding(top = 8.dp))
                    Text(
                        L("D’autres unités arrivent bientôt.", "More units are on their way."), style = textFont(15), color = Muted,
                        textAlign = TextAlign.Center, modifier = Modifier.padding(24.dp),
                    )
                }
            }
        }
    }

    picked?.let { target ->
        Sheet(onDismiss = { picked = null }) {
            StartSheet(target) {
                picked = null
                if (AppStore.state.hearts > 0) playing = target else noHearts = true
            }
        }
    }
    guide?.let { unit -> Sheet(onDismiss = { guide = null }, expanded = false) { GuideSheet(unit) } }
    playing?.let { target ->
        FullScreenCover(onDismiss = { playing = null }) { LessonView(LessonMode.Lesson(target.unit, target.index), onClose = { playing = null }) }
    }
    if (noHearts) {
        val refill = Rules.canBuy(AppStore.state, Rules.ShopItem.REFILL, Game.now())
        AlertDialog(
            onDismissRequest = { noHearts = false },
            containerColor = Color.White,
            title = { Text(L("Plus de cœurs", "Out of hearts"), style = displayFont(22), color = Ink) },
            text = {
                Text(
                    L("Un cœur revient toutes les 30 minutes. La pratique, elle, n’en coûte jamais.", "A heart comes back every 30 minutes. Practice never costs any."),
                    style = textFont(16), color = Ink2,
                )
            },
            confirmButton = { TextButton(onClick = { noHearts = false }) { Text("OK", style = textFont(16, W.HEAVY), color = Sky) } },
            dismissButton = if (refill) {
                {
                    TextButton(onClick = { AppStore.buy(Rules.ShopItem.REFILL); Sfx.play(Sfx.Cue.HEART); noHearts = false }) {
                        Text(L("Recharger (50 gemmes)", "Refill (50 gems)"), style = textFont(16, W.BOLD), color = Sky)
                    }
                }
            } else null,
        )
    }
}

private val pathSpacing = 104.dp
private val pathTop = 104.dp

/** `.position(x:y:)` on iOS: the content's centre is put at this point of the river area. */
@Composable
private fun At(x: Dp, y: Dp, content: @Composable () -> Unit) {
    Layout(content, Modifier.fillMaxSize()) { measurables, constraints ->
        val placeables = measurables.map { it.measure(Constraints()) }
        layout(constraints.maxWidth, constraints.maxHeight) {
            for (p in placeables) p.place(x.roundToPx() - p.width / 2, y.roundToPx() - p.height / 2)
        }
    }
}

@Composable
private fun UnitSection(
    unit: LessonUnit, number: Int, colors: Pair<Color, Color>, unlocked: Boolean, isCurrent: Boolean, flip: Boolean,
    guide: () -> Unit, pick: (Int) -> Unit,
) {
    val done = Rules.unitProgress(AppStore.state, unit)
    val ui = AppStore.state.ui
    // Sideways drift of stone i from the middle, in dp.
    fun x(i: Int): Float = sin(i * 1.05 + 0.4).toFloat() * 62f * (if (flip) -1 else 1)
    fun y(i: Int): Dp = pathTop + pathSpacing * i

    Column(Modifier.fillMaxWidth()) {
        // The unit's name on plain paper: its colour is kept for the tab, the label and the stones below.
        val shape = RoundedCornerShape(18.dp)
        val tab = if (unlocked) colors.first else LineShade
        val ink = if (unlocked) colors.second else Muted
        Row(
            Modifier.zIndex(1f).padding(start = 16.dp, end = 16.dp, top = 18.dp).fillMaxWidth()
                .clip(shape).background(Color.White)
                .drawBehind { drawRect(tab, size = Size(7.dp.toPx(), size.height)) }
                .border(2.dp, Line, shape)
                .padding(start = 20.dp, end = 12.dp, top = 10.dp, bottom = 10.dp),
            horizontalArrangement = Arrangement.spacedBy(12.dp), verticalAlignment = Alignment.CenterVertically,
        ) {
            Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(3.dp)) {
                Text(
                    "${L("Unité", "Unit")} $number · ${unit.words.size} ${L("mots", "words")}".uppercase(),
                    style = textFont(12, W.HEAVY), letterSpacing = 1.2.sp, color = ink,
                )
                Text(unit.name(ui), style = displayFont(21), color = if (unlocked) Ink else Muted, maxLines = 2, overflow = TextOverflow.Ellipsis)
            }
            if (unlocked) {
                val progress = "$done/$lessonsPerUnit"
                Row(Modifier.clearAndSetSemantics { contentDescription = progress }, horizontalArrangement = Arrangement.spacedBy(4.dp)) {
                    for (i in 0 until lessonsPerUnit) Box(Modifier.size(8.dp).background(if (i < done) Sun else Line, CircleShape))
                }
            }
            if (unit.tip.isNotEmpty()) {
                Row(
                    Modifier.defaultMinSize(minHeight = 44.dp).clip(RoundedCornerShape(12.dp))
                        .background((if (unlocked) colors.first else Muted).copy(alpha = 0.12f))
                        .tappable { Sfx.play(Sfx.Cue.TAP); guide() }.padding(horizontal = 12.dp),
                    horizontalArrangement = Arrangement.spacedBy(6.dp), verticalAlignment = Alignment.CenterVertically,
                ) {
                    Icon(Icons.AutoMirrored.Rounded.MenuBook, null, Modifier.size(18.dp), tint = ink)
                    Text(L("Guide", "Guide"), style = textFont(14, W.HEAVY), color = ink)
                }
            }
        }

        BoxWithConstraints(Modifier.fillMaxWidth().height(pathTop + pathSpacing * lessonsPerUnit + 70.dp)) {
            val width = maxWidth
            Riverbed(unlocked, flip)
            for (i in 0 until lessonsPerUnit) {
                val state = if (!unlocked) NodeState.LOCKED else if (i < done) NodeState.DONE else if (i == done) NodeState.CURRENT else NodeState.LOCKED
                At(width / 2 + x(i).dp, y(i)) { NodeView(state, i, colors) { pick(i) } }
            }
            At(width / 2 + x(lessonsPerUnit).dp, y(lessonsPerUnit)) { ChestView(unit) }
            if (isCurrent) {
                // Kapi waits on the bank beside the stone the learner is on, facing it. Nobody else is on the path.
                val at = min(done, lessonsPerUnit - 1)
                val kapiLeft = x(at) > 0
                At(if (kapiLeft) 66.dp else width - 66.dp, y(at) + 6.dp) {
                    OkapiView(OkapiMood.IDLE, 100.dp, Modifier.graphicsLayer { scaleX = if (kapiLeft) 1f else -1f })
                }
            } else if (unlocked) {
                At(if (x(1) > 0) 64.dp else width - 64.dp, y(1) + 20.dp) { Text(unit.icon, fontSize = 42.sp, color = Ink, modifier = Modifier.alpha(0.7f)) }
            }
        }
    }
}

@Composable
fun HomeRiverBackground() {
    Image(
        painter = painterResource(R.drawable.home_river),
        contentDescription = null,
        modifier = Modifier.fillMaxSize(),
        contentScale = ContentScale.Crop,
    )
}

/** The Congo river, running under the lesson stones. */
@Composable
private fun Riverbed(unlocked: Boolean, flip: Boolean) {
    val density = LocalDensity.current.density
    val clock = rememberAmbient(paused = !unlocked)
    // Built once per width, shared by the two canvases.
    val built = remember(flip, density) { arrayOfNulls<Pair<Float, Path>>(1) }
    fun path(width: Float): Path {
        built[0]?.let { if (it.first == width) return it.second }
        fun x(i: Int): Float = sin(i * 1.05 + 0.4).toFloat() * 62f * (if (flip) -1 else 1) * density
        fun point(i: Int) = Offset(width / 2 + x(i), (pathTop.value + i * pathSpacing.value) * density)
        val pts = listOf(Offset(width / 2 + x(0) * 0.4f, -30 * density)) + (0..lessonsPerUnit).map { point(it) } +
            Offset(width / 2, (pathTop.value + lessonsPerUnit * pathSpacing.value + 110) * density)
        val p = Path()
        p.moveTo(pts[0].x, pts[0].y)
        for (i in 1 until pts.size) {
            val a = pts[i - 1]
            val b = pts[i]
            val midY = (a.y + b.y) / 2
            p.cubicTo(a.x, midY, b.x, midY, b.x, b.y)
        }
        built[0] = width to p
        return p
    }
    Canvas(Modifier.fillMaxSize()) {
        val p = path(size.width)
        drawPath(p, Sand.copy(alpha = 0.7f), style = Stroke(76.dp.toPx(), cap = StrokeCap.Butt, join = StrokeJoin.Round))
        drawPath(p, if (unlocked) hexColor("dceefb") else hexColor("ecebf0"), style = Stroke(64.dp.toPx(), cap = StrokeCap.Butt, join = StrokeJoin.Round))
    }
    // The current: one line of dashes drifting downstream. More than that made the page restless.
    // Its own canvas, so only the dashes are redrawn on each tick.
    Canvas(Modifier.fillMaxSize()) {
        val p = path(size.width)
        val t = clock.value
        fun dashes(on: Float, off: Float, speed: Double): PathEffect {
            val period = (on + off).toDouble()
            val phase = ((-t * speed) % period + period) % period
            return PathEffect.dashPathEffect(floatArrayOf(on.dp.toPx(), off.dp.toPx()), phase.toFloat().dp.toPx())
        }
        drawPath(p, Color.White.copy(alpha = 0.8f), style = Stroke(3.dp.toPx(), cap = StrokeCap.Round, pathEffect = dashes(10f, 34f, 20.0)))
    }
}

private enum class NodeState { DONE, CURRENT, LOCKED }

@Composable
private fun NodeView(state: NodeState, index: Int, colors: Pair<Color, Color>, action: () -> Unit) {
    val face = when (state) { NodeState.LOCKED -> Line; NodeState.DONE -> Sun; NodeState.CURRENT -> colors.first }
    val edge = when (state) { NodeState.LOCKED -> LineShade; NodeState.DONE -> SunShade; NodeState.CURRENT -> colors.second }
    val interaction = remember { MutableInteractionSource() }
    val pressed by interaction.collectIsPressedAsState()
    val drop by animateDpAsState(if (pressed) 5.dp else 0.dp, spring(stiffness = 1500f), label = "press")

    // Ripples (0 → 1, the second half a period later) and the bobbing "Start" label.
    val still = remember { mutableFloatStateOf(0f) }
    val rest = remember { mutableFloatStateOf(-38f) }
    var ripples: List<State<Float>> = listOf(still, still)
    var bob: State<Float> = rest
    if (state == NodeState.CURRENT && !Motion.still) {
        val pulse = rememberInfiniteTransition(label = "pulse")
        ripples = listOf(
            pulse.animateFloat(0f, 1f, infiniteRepeatable(tween(1800, easing = EaseOut), RepeatMode.Restart), label = "ripple0"),
            pulse.animateFloat(0f, 1f, infiniteRepeatable(tween(1800, easing = EaseOut), RepeatMode.Restart, StartOffset(900)), label = "ripple1"),
        )
        bob = pulse.animateFloat(-38f, -44f, infiniteRepeatable(tween(800, easing = EaseInOut), RepeatMode.Reverse), label = "bob")
    }

    val icon = when (state) {
        NodeState.LOCKED -> Icons.Rounded.Lock
        NodeState.DONE -> Icons.Rounded.Check
        NodeState.CURRENT -> listOf(Icons.Rounded.Star, Icons.AutoMirrored.Rounded.MenuBook, Icons.AutoMirrored.Rounded.VolumeUp, Icons.Rounded.FitnessCenter)[index % 4]
    }
    Box(Modifier.size(78.dp, 70.dp)) {
        Box(
            Modifier.matchParentSize().offset { IntOffset(0, drop.roundToPx()) }
                .drawBehind {
                    if (state == NodeState.CURRENT) {
                        // Ripples spreading from the stone the learner is on.
                        for (r in ripples) {
                            val t = r.value
                            val scale = 1f + 0.75f * t
                            val oval = Size(size.width * scale, size.height * scale)
                            drawOval(
                                colors.first.copy(alpha = 0.55f * (1f - t)), Offset((size.width - oval.width) / 2, (size.height - oval.height) / 2 + 4.dp.toPx()),
                                oval, style = Stroke(4.dp.toPx() * scale),
                            )
                        }
                    }
                    drawOval(edge, Offset(0f, 8.dp.toPx()), size)
                    drawOval(face, Offset.Zero, size)
                    val shine = Size(30.dp.toPx(), 16.dp.toPx())
                    drawOval(Color.White.copy(alpha = 0.28f), Offset(center.x - 12.dp.toPx() - shine.width / 2, center.y - 18.dp.toPx() - shine.height / 2), shine)
                }
                .clickable(interaction, indication = null, enabled = state != NodeState.LOCKED, role = Role.Button) {
                    Sfx.play(Sfx.Cue.TAP); Haptic.tap(); action()
                },
            contentAlignment = Alignment.Center,
        ) {
            Icon(icon, "${L("Leçon", "Lesson")} ${index + 1}", Modifier.size(30.dp), tint = if (state == NodeState.LOCKED) Muted else Color.White)
        }
        if (state == NodeState.CURRENT) {
            val shape = RoundedCornerShape(11.dp)
            Text(
                L("Commencer", "Start").uppercase(), style = textFont(13, W.HEAVY), color = colors.first, maxLines = 1, softWrap = false,
                modifier = Modifier.align(Alignment.TopCenter).wrapContentSize(Alignment.TopCenter, unbounded = true)
                    .offset { IntOffset(0, (bob.value * density).roundToInt()) }
                    .drawBehind { drawRoundRect(Color.Black.copy(alpha = 0.12f), Offset(0f, 3.dp.toPx()), size, CornerRadius(11.dp.toPx())) }
                    .background(Color.White, shape).border(2.dp, Line, shape)
                    .padding(horizontal = 12.dp, vertical = 7.dp),
            )
        }
    }
}

@Composable
private fun ChestView(unit: LessonUnit) {
    val ready = Rules.unitDone(AppStore.state, unit)
    val opened = unit.id in AppStore.state.chests
    var burst by remember { mutableStateOf(false) }
    LaunchedEffect(burst) { if (burst) { delay(2400); burst = false } }
    val interaction = remember { MutableInteractionSource() }
    val pressed by interaction.collectIsPressedAsState()
    val drop by animateDpAsState(if (pressed) 5.dp else 0.dp, spring(stiffness = 1500f), label = "press")
    // A chest waiting to be opened rocks gently.
    val waiting = ready && !opened
    val still = remember { mutableFloatStateOf(4f) }
    var tilt: State<Float> = still
    if (waiting && !Motion.still) {
        tilt = rememberInfiniteTransition(label = "chest").animateFloat(0f, 4f, infiniteRepeatable(tween(500, easing = EaseInOut), RepeatMode.Reverse), label = "tilt")
    }
    val label = L("Coffre", "Chest")
    Box(Modifier.size(78.dp)) {
        GoldenChest(
            opened, burst, 78.dp,
            Modifier.offset { IntOffset(0, drop.roundToPx()) }
                .graphicsLayer { rotationZ = if (waiting) tilt.value else 0f }
                .semantics { contentDescription = label }
                .clickable(interaction, indication = null, enabled = waiting, role = Role.Button) {
                    AppStore.openChest(unit)
                    Sfx.play(Sfx.Cue.CHEST); Haptic.success()
                    burst = true
                }, locked = !opened && !ready,
        )
        AnimatedVisibility(
            burst, Modifier.align(Alignment.TopCenter).wrapContentSize(Alignment.TopCenter, unbounded = true).offset(y = (-44).dp),
            enter = scaleIn(spring(dampingRatio = 0.5f, stiffness = 300f)) + slideInVertically { it } + fadeIn(),
            exit = scaleOut() + fadeOut(),
        ) {
            Row(
                Modifier.padding(6.dp).shadow(4.dp, CircleShape).background(Color.White, CircleShape).padding(8.dp),
                horizontalArrangement = Arrangement.spacedBy(6.dp), verticalAlignment = Alignment.CenterVertically,
            ) {
                Icon(Icons.Rounded.Diamond, null, Modifier.size(18.dp), tint = Sky)
                Text("+${Game.chestReward}", style = textFont(18, W.HEAVY), color = Sky, maxLines = 1, softWrap = false)
            }
        }
    }
}

@Composable
private fun StartSheet(target: LessonTarget, start: () -> Unit) {
    val replay = target.index < Rules.unitProgress(AppStore.state, target.unit)
    val steps = listOf(
        L("Découvre les premiers mots", "Meet the first words"), L("Découvre la suite", "Meet the rest"),
        L("Mélange et premières phrases", "Mix and first sentences"), L("Écris et construis", "Type and build"),
    )
    Column(Modifier.fillMaxWidth().padding(24.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
        Text(target.unit.name(AppStore.state.ui), style = displayFont(24), color = Ink)
        Text(
            "${L("Leçon", "Lesson")} ${target.index + 1} ${L("sur", "of")} $lessonsPerUnit · " + steps[target.index % 4],
            style = textFont(16), color = Ink2,
        )
        // The iOS sheet is 250 points tall: this keeps the button clear of the text.
        Spacer(Modifier.height(24.dp))
        ChunkyButton(if (replay) L("Refaire · +10 XP", "Replay · +10 XP") else L("Commencer · +10 XP", "Start · +10 XP"), kind = Chunky.GREEN, onClick = start)
    }
}

@Composable
private fun GuideSheet(unit: LessonUnit) {
    val ui = AppStore.state.ui
    val forest = Color(0xff0d4128)
    val outline = Color(0xff422519)
    val total = unit.words.count { it.audio != null }
    var playing by remember(unit.id) { mutableStateOf<Int?>(null) }
    var heard by remember(unit.id) { mutableStateOf(emptySet<Int>()) }
    androidx.compose.runtime.DisposableEffect(unit.id) { onDispose { Voice.stop() } }
    Column(Modifier.fillMaxWidth().background(Paper).verticalScroll(rememberScrollState()), verticalArrangement = Arrangement.spacedBy(14.dp)) {
        Column(Modifier.fillMaxWidth().background(Color(0xffffc324)).padding(16.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                androidx.compose.foundation.Image(androidx.compose.ui.res.painterResource(drawableId("guide-dj")), null, Modifier.width(116.dp).height(104.dp))
                Column(Modifier.weight(1f).padding(start = 8.dp)) {
                    Text(unit.name(ui), style = displayFont(29), color = forest)
                    Text(L("Touche une case pour écouter.", "Tap a pad to hear the word."), style = textFont(15, W.BOLD), color = forest)
                }
            }
            Row(Modifier.fillMaxWidth().background(forest, CircleShape).padding(12.dp), verticalAlignment = Alignment.CenterVertically) {
                if (total in 1..12) repeat(total) { i ->
                    Box(Modifier.padding(end = 4.dp).size(8.dp).background(if (i < heard.size) Coral else Paper, CircleShape))
                }
                Spacer(Modifier.weight(1f))
                Text(L("${heard.size} sur $total écoutés", "${heard.size} of $total heard"), style = textFont(15, W.BOLD), color = Color.White)
            }
        }
        unit.words.indices.chunked(2).forEach { indices ->
            Row(Modifier.fillMaxWidth().padding(horizontal = 14.dp), horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                indices.forEach { i ->
                    val word = unit.words[i]
                    val active = playing == i
                    val ink = if (active) Color.White else forest
                    val shape = RoundedCornerShape(18.dp)
                    Column(Modifier.weight(1f).background(outline, shape).padding(bottom = if (active) 1.dp else 4.dp)
                        .background(if (active) Color(0xff087555) else Paper, shape).border(2.dp, outline, shape)
                        .clickable(enabled = word.audio != null, role = Role.Button) {
                            Voice.stop()
                            playing = i
                            Voice.say(word) { completed ->
                                playing = null
                                if (completed && i !in heard) {
                                    heard = heard + i
                                    if (heard.size == total) Sfx.play(Sfx.Cue.DRUM)
                                }
                            }
                        }.heightIn(min = 108.dp).padding(12.dp)) {
                        Text(if (active) "▂▆▄" else if (i in heard) "✓" else if (word.audio == null) "—" else "♪", Modifier.align(Alignment.End), color = ink)
                        Text(word.term, style = displayFont(22), color = ink)
                        Text(word.meaning(ui), style = textFont(15), color = ink)
                    }
                }
                if (indices.size == 1) Spacer(Modifier.weight(1f))
            }
        }
        KubaBand(color = forest, height = 10.dp)
        if (unit.tip.isNotBlank()) Text(unit.tip, Modifier.padding(horizontal = 16.dp, vertical = 6.dp), style = textFont(15), color = Cocoa)
    }
}

/** Today at a glance: the daily goal filling up, and the week's streak. */
@Composable
private fun TodayCard() {
    val s = AppStore.state
    val xp = if (s.daily.day == AppStore.today) s.daily.xp else 0
    val done = xp >= s.goal
    // One quiet row: the goal on the left, the week on the right. The river below is the picture on this page.
    Row(
        Modifier.padding(start = 16.dp, end = 16.dp, top = 14.dp, bottom = 2.dp).fillMaxWidth().card().padding(horizontal = 14.dp, vertical = 12.dp),
        horizontalArrangement = Arrangement.spacedBy(12.dp), verticalAlignment = Alignment.CenterVertically,
    ) {
        GoalRing(xp.toDouble() / max(1, s.goal).toDouble(), 46.dp, track = Line)
        Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(1.dp)) {
            BasicText(
                if (done) L("Objectif atteint !", "Goal reached!") else L("Objectif du jour", "Today’s goal"), style = displayFont(17).copy(color = Ink), maxLines = 1,
                autoSize = TextAutoSize.StepBased(minFontSize = 13.5.sp, maxFontSize = 17.sp, stepSize = 0.5.sp),
            )
            Text("${min(xp, s.goal)} / ${s.goal} XP", style = textFont(14, W.BOLD), color = Muted)
        }
        WeekDots()
    }
}

/** The last seven days as small dots: filled on the days with a lesson, ringed for today. */
@Composable
private fun WeekDots() {
    val state = AppStore.state
    val today = LocalDate.now()
    val locale = Locale.forLanguageTag(state.ui.raw)
    val active = (0 until 7).count { state.activeDays.contains(Game.dayKey(today.minusDays(it.toLong()))) }
    val label = L("$active jours actifs sur 7", "$active active days out of 7")
    Row(Modifier.clearAndSetSemantics { contentDescription = label }, horizontalArrangement = Arrangement.spacedBy(7.dp)) {
        for (back in 6 downTo 0) {
            val day = today.minusDays(back.toLong())
            val lit = state.activeDays.contains(Game.dayKey(day))
            Column(verticalArrangement = Arrangement.spacedBy(5.dp), horizontalAlignment = Alignment.CenterHorizontally) {
                Text(
                    day.dayOfWeek.getDisplayName(java.time.format.TextStyle.NARROW, locale).uppercase(locale),
                    style = textFont(11, W.HEAVY), color = if (back == 0) SunShade else Muted,
                )
                Box(
                    Modifier.size(12.dp).background(if (lit) Sun else Line, CircleShape)
                        .border(2.dp, if (back == 0 && !lit) Sun else Color.Transparent, CircleShape),
                )
            }
        }
    }
}
