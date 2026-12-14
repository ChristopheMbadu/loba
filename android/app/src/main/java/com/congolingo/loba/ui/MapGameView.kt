package com.congolingo.loba.ui

import android.graphics.BitmapFactory
import androidx.activity.compose.BackHandler
import androidx.compose.foundation.border
import androidx.compose.foundation.gestures.detectHorizontalDragGestures
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.widthIn
import androidx.compose.material.icons.rounded.Book
import androidx.compose.material.icons.rounded.Check
import androidx.compose.material.icons.rounded.ChevronRight
import androidx.compose.material.icons.rounded.PlayArrow
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.stateDescription
import com.congolingo.loba.R
import com.congolingo.loba.core.appContext
import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.core.tween
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.slideInVertically
import androidx.compose.animation.slideOutVertically
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.gestures.awaitEachGesture
import androidx.compose.foundation.gestures.awaitFirstDown
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.gestures.drag
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.systemBarsPadding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicText
import androidx.compose.foundation.text.TextAutoSize
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.ChevronLeft
import androidx.compose.material.icons.rounded.Close
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ColorFilter
import androidx.compose.ui.graphics.ColorMatrix
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathFillType
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.clipPath
import androidx.compose.ui.graphics.drawscope.withTransform
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.layout.LayoutCoordinates
import androidx.compose.ui.layout.onGloballyPositioned
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.res.imageResource
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.drawText
import androidx.compose.ui.text.rememberTextMeasurer
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.text.withStyle
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.IntSize
import androidx.compose.ui.platform.LocalConfiguration
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.unit.toSize
import com.congolingo.loba.core.AppStore
import com.congolingo.loba.core.DRC
import com.congolingo.loba.core.Haptic
import com.congolingo.loba.core.L
import com.congolingo.loba.core.MapProgress
import com.congolingo.loba.core.MapRegion
import com.congolingo.loba.core.Province
import com.congolingo.loba.core.Rules
import com.congolingo.loba.core.Satellite
import com.congolingo.loba.core.Sfx
import com.congolingo.loba.core.UiLang
import kotlinx.coroutines.delay
import java.text.NumberFormat
import java.util.Locale
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt
import kotlin.math.sin
import kotlin.math.sqrt

private sealed class MapScreen {
    data object Hub : MapScreen()
    data object Passport : MapScreen()
    data class Puzzle(val level: String, val first: String? = null) : MapScreen()
    data class Quiz(val ids: List<String>) : MapScreen()
    data object Atlas : MapScreen()
    data object Book : MapScreen()
}

/** Mboka na biso ("our country"): the map of the DRC as a puzzle, a quiz, an atlas and a little book. */
@Composable
fun MapGameView(onClose: () -> Unit) {
    var screen by remember {
        // Debug builds only: `--es maplevel atlas|book|quiz|<level>` opens that screen directly.
        val start = when (val level = DebugFlags.maplevel) {
            null -> MapScreen.Hub
            "atlas" -> MapScreen.Atlas
            "book" -> MapScreen.Book
            "quiz" -> MapScreen.Quiz(DRC.shared.ids.shuffled().take(8))
            else -> MapScreen.Puzzle(level)
        }
        mutableStateOf<MapScreen>(start)
    }
    val go: (MapScreen) -> Unit = { next ->
        Sfx.play(Sfx.Cue.WHOOSH)
        screen = next
    }
    LaunchedEffect(Unit) { Sfx.prepareMap() }
    BackHandler(enabled = screen != MapScreen.Hub) { go(MapScreen.Hub) }
    GameMusic()

    // A tablet held sideways uses the whole width: the map on the left, the rest beside it.
    Column(Modifier.fillMaxSize().raffiaGround().systemBarsPadding().readable(if (mapSideBySide()) 1240.dp else 720.dp)) {
        Row(
            Modifier.fillMaxWidth().padding(horizontal = 16.dp, vertical = 8.dp),
            horizontalArrangement = Arrangement.spacedBy(12.dp), verticalAlignment = Alignment.CenterVertically,
        ) {
            val hub = screen == MapScreen.Hub
            Box(
                Modifier.size(42.dp).clip(RoundedCornerShape(13.dp)).background(Surface)
                    .semantics { role = Role.Button }
                    .tappable { if (hub) onClose() else go(MapScreen.Hub) },
                contentAlignment = Alignment.Center,
            ) {
                Icon(
                    if (hub) Icons.Rounded.Close else Icons.Rounded.ChevronLeft,
                    contentDescription = if (hub) L("Fermer", "Close") else L("Retour", "Back"),
                    tint = Ink, modifier = Modifier.size(24.dp),
                )
            }
            Column(Modifier.weight(1f)) {
                Text("Mboka na biso", style = displayFont(19), color = Ink,maxLines=2)
                Text(L("Carte de la RDC", "DR Congo map"), style = textFont(13, W.BOLD), color = Ink2)
            }
            MusicToggle()
            UiSwitch()
        }

        AnimatedContent(
            screen, Modifier.weight(1f).fillMaxWidth(),
            transitionSpec = { fadeIn(tween(250)) togetherWith fadeOut(tween(250)) }, label = "mapscreen",
        ) { shown ->
            when (shown) {
                MapScreen.Hub -> MapHub(go)
                MapScreen.Passport -> MapPassport(go)
                is MapScreen.Puzzle -> MapPuzzle(shown.level, shown.first, go)
                is MapScreen.Quiz -> MapQuiz(shown.ids, go)
                MapScreen.Atlas -> MapAtlas()
                MapScreen.Book -> MapBook()
            }
        }
    }
}

// MARK: - Sideways tablets

/** Wide and low: a tablet in landscape. The map then sits on the left at full height, with everything else beside it. */
@Composable
private fun mapSideBySide(): Boolean {
    val screen = LocalConfiguration.current
    return screen.screenWidthDp >= 840 && screen.screenWidthDp > screen.screenHeightDp
}

/** The map on the left, as large as the height allows, and a scrolling column on the right. */
@Composable
private fun MapSplit(map: @Composable (Modifier) -> Unit, scrolls: Boolean = true, side: @Composable ColumnScope.() -> Unit) {
    Row(Modifier.fillMaxSize().padding(horizontal = 16.dp).padding(bottom = 12.dp), horizontalArrangement = Arrangement.spacedBy(20.dp)) {
        Box(Modifier.weight(1.05f).fillMaxHeight(), contentAlignment = Alignment.TopCenter) { map(Modifier) }
        Column(
            Modifier.weight(1f).fillMaxHeight().then(if (scrolls) Modifier.verticalScroll(rememberScrollState()) else Modifier),
            verticalArrangement = Arrangement.spacedBy(12.dp), content = side,
        )
    }
}

// MARK: - The map

enum class MapTone { PLACED, SLOT, QUIET, HINT, RIGHT, WRONG, OPEN }

/** The whole country as one path, and everything around it (for the veil over the neighbours). */
private class Country(drc: DRC) {
    val land = Path().apply { for (id in drc.ids) addPath(drc.paths.getValue(id)) }
    val outside = Path().apply {
        fillType = PathFillType.EvenOdd
        addRect(drc.whole)
        for (id in drc.ids) addPath(drc.paths.getValue(id))
    }
}

private val labelHalo = listOf(-1f to 0f, 1f to 0f, 0f to -1f, 0f to 1f, -0.7f to -0.7f, 0.7f to 0.7f, -0.7f to 0.7f, 0.7f to -0.7f)

/** The country drawn in one canvas: satellite image, a veil over the neighbours, then each province in its tone. */
@Composable
fun MapCanvas(
    modifier: Modifier = Modifier,
    window: Rect = DRC.shared.whole,
    outlines: Boolean = true,
    satellite: Boolean = false,
    labels: Set<String> = emptySet(),
    onTap: ((String?) -> Unit)? = null,
    tone: (String) -> MapTone,
) {
    val drc = DRC.shared
    val country = remember(drc) { Country(drc) }
    val pulsing = drc.ids.any { tone(it) == MapTone.HINT }
    val clock = rememberAmbient(paused = !pulsing)
    val measurer = rememberTextMeasurer()
    val tapped = rememberUpdatedState(onTap)
    val night = hexColor("0d2a45")
    val relief = androidx.compose.ui.graphics.ImageBitmap.imageResource(R.drawable.mboka_relief)
    val lineInk = hexColor("875026")
    val halo = hexColor("14203a").copy(alpha = 0.8f)

    Canvas(
        modifier
            .aspectRatio(window.width / window.height)
            .clip(RoundedCornerShape(22.dp))
            .then(
                if (onTap == null) Modifier else Modifier.pointerInput(window) {
                    detectTapGestures { at ->
                        val scale = size.width / window.width
                        tapped.value?.invoke(drc.province(at = Offset(window.left + at.x / scale, window.top + at.y / scale)))
                    }
                },
            ),
    ) {
        val s = size.width / window.width
        val beat = if (pulsing) ((sin(clock.value * 6) + 1) / 2).toFloat() else 0f
        drawRect(night)
        // Map point p lands on (p − window.topLeft) × scale; widths inside are in map units, as on iOS.
        withTransform({ scale(s, s, pivot = Offset.Zero); translate(-window.left, -window.top) }) {
            val whole = drc.whole
            val picture = Satellite.image
            if (satellite && picture != null) {
                drawImage(picture, dstOffset = IntOffset.Zero, dstSize = IntSize(whole.width.roundToInt(), whole.height.roundToInt()))
                clipPath(country.outside) {
                    drawRect(Color.White.copy(alpha = 0.62f), whole.topLeft, whole.size)
                    drawPath(country.land, Color.White, style = Stroke(7f * window.width / 640f, join = StrokeJoin.Round))
                }
            } else {
                drawImage(relief, dstOffset = IntOffset.Zero, dstSize = IntSize(whole.width.roundToInt(),whole.height.roundToInt()),
                    filterQuality=androidx.compose.ui.graphics.FilterQuality.Medium)
            }
            val line = 2f * window.width / 640f
            for (id in drc.ids) {
                val path = drc.paths.getValue(id)
                when (tone(id)) {
                    MapTone.PLACED -> { drawPath(path, drc.color(id).copy(alpha = if(satellite) 0.60f else 0.91f)); drawPath(path, Color.White, style = Stroke(line)) }
                    MapTone.RIGHT -> { drawPath(path, Leaf); drawPath(path, Color.White, style = Stroke(line)) }
                    MapTone.WRONG -> { drawPath(path, Coral); drawPath(path, Color.White, style = Stroke(line)) }
                    MapTone.HINT -> { drawPath(path, Sun.copy(alpha = 0.5f + beat * 0.4f)); drawPath(path, Sun, style = Stroke(line * 2.4f)) }
                    MapTone.QUIET -> { drawPath(path, hexColor("64442f").copy(alpha = 0.42f)); drawPath(path, Color.White.copy(alpha = 0.7f), style = Stroke(line)) }
                    MapTone.OPEN -> drawPath(path,lineInk,style=Stroke(line))
                    MapTone.SLOT -> if (outlines) { drawPath(path, Color.White.copy(alpha = 0.14f)); drawPath(path, lineInk.copy(alpha = 0.9f), style = Stroke(line)) }
                }
            }
        }
        if (labels.isNotEmpty()) {
            val style = displayFont(15).copy(fontSize = max(11f, 15f * size.width.toDp().value / 640f).sp)
            val spread = 1.4.dp.toPx()
            for (id in labels) {
                val p = drc.province(id)
                val text = measurer.measure(p.name, style, softWrap = false, maxLines = 1)
                val at = Offset(
                    (p.centre.x - window.left) * s - text.size.width / 2f,
                    (p.centre.y - window.top) * s - text.size.height / 2f,
                )
                for ((dx, dy) in labelHalo) drawText(text, color = halo, topLeft = Offset(at.x + dx * spread, at.y + dy * spread))
                drawText(text, color = Color.White, topLeft = at)
            }
        }
    }
}

/** One province as a puzzle piece. */
@Composable
fun PieceShape(id: String, modifier: Modifier = Modifier, shadow: Boolean = false) {
    val drc = DRC.shared
    val box = drc.province(id).bounds
    val path = drc.paths.getValue(id)
    val color = drc.color(id)
    Canvas(modifier) {
        val s = min(size.width / box.width, size.height / box.height)
        val dx = (size.width - box.width * s) / 2
        val dy = (size.height - box.height * s) / 2
        // The piece in the hand casts a shadow (a flat one: Compose has no blurred shadow that follows a path).
        if (shadow) {
            val drop = 8.dp.toPx()
            withTransform({ translate(dx, dy + drop); scale(s, s, pivot = Offset.Zero); translate(-box.left, -box.top) }) {
                drawPath(path, Color.Black.copy(alpha = 0.22f))
            }
        }
        withTransform({ translate(dx, dy); scale(s, s, pivot = Offset.Zero); translate(-box.left, -box.top) }) {
            drawPath(path, color)
            drawPath(path, Color.White, style = Stroke(2.5.dp.toPx() / s, join = StrokeJoin.Round))
        }
    }
}

private val grey = ColorFilter.colorMatrix(ColorMatrix().apply { setToSaturation(0f) })

@Composable
private fun MapStars(n: Int, size: Dp = 20.dp) {
    val star = drawableId("art-star")
    Row(horizontalArrangement = Arrangement.spacedBy(2.dp)) {
        for (i in 0 until 3) {
            if (star == 0) Spacer(Modifier.size(size))
            else Image(
                painterResource(star), null, Modifier.size(size), contentScale = ContentScale.Fit,
                alpha = if (i < n) 1f else 0.28f, colorFilter = if (i < n) null else grey,
            )
        }
    }
}

/** Swift's `.capitalized`: every word starts with a capital, the rest is lower case. */
private fun capitalized(s: String): String =
    s.split(" ").joinToString(" ") { word -> word.lowercase().replaceFirstChar { it.titlecase() } }

@Composable
private fun FactCard(p: Province, full: Boolean = false) {
    val ui = AppStore.state.ui
    val tint = DRC.shared.color(p.id)
    Column(Modifier.fillMaxWidth().card(selected = true, tint = tint).padding(14.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
        Row(horizontalArrangement = Arrangement.spacedBy(12.dp), verticalAlignment = Alignment.CenterVertically) {
            Image(painterResource(stops[DRC.shared.region(p.id).id]?.art ?: R.drawable.practice_map),null,Modifier.size(66.dp,60.dp))
            Column(verticalArrangement = Arrangement.spacedBy(1.dp)) {
                Text(p.name, style = displayFont(23), color = Ink)
                Row(horizontalArrangement = Arrangement.spacedBy(6.dp), verticalAlignment = Alignment.CenterVertically) {
                    Text(L("Chef-lieu", "Capital").uppercase(), style = textFont(12, W.HEAVY), color = Muted)
                    Text(p.capital, style = textFont(16, W.HEAVY), color = Ink)
                }
            }
        }
        Text(p.fact(ui), style = textFont(16, W.BOLD), color = Ink)
        FactRow(L("Une langue locale", "A local language"), capitalized(p.language))
        if (full) {
            FactRow(L("Peuples", "Peoples"), p.peoples.joinToString(", "))
            FactRow(L("Superficie", "Area"), "${NumberFormat.getIntegerInstance(Locale.forLanguageTag(ui.raw)).format(p.area)} km²")
            FactRow(L("Ancienne province", "Former province"), p.former)
            FactRow(L("Voisins", "Neighbours"), if (p.borders.isEmpty()) L("aucun", "none") else p.borders.joinToString(", "))
        }
    }
}

@Composable
private fun FactRow(label: String, value: String) {
    Row(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalAlignment = Alignment.Top) {
        Text(label, style = textFont(13, W.HEAVY), color = Muted, modifier = Modifier.width(124.dp))
        Text(value, style = textFont(14, W.BOLD), color = Ink, modifier = Modifier.weight(1f))
    }
}

// MARK: - Mboka na biso

// Pins on the illustrated board. Puzzle scoring always uses the north-up DRC paths.
private data class MapStop(val art: Int, val x: Int, val y: Int, val fr: String, val en: String)
private val modelCenters = mapOf(
    "ouest" to Offset(148f,217f), "equateur" to Offset(242f,104f),
    "nord-est" to Offset(476f,73f), "est" to Offset(523f,209f),
    "centre" to Offset(341f,256f), "sud-est" to Offset(456f,385f)
)
private val stops = mapOf(
    "ouest" to MapStop(R.drawable.mboka_ouest,202,296,"De Kinshasa à l’Atlantique","Kinshasa to the Atlantic"),
    "equateur" to MapStop(R.drawable.mboka_equateur,281,157,"En pirogue sur le fleuve","By canoe on the Congo"),
    "nord-est" to MapStop(R.drawable.mboka_nord_est,411,111,"Les okapis de l’Ituri","Okapis of Ituri"),
    "est" to MapStop(R.drawable.mboka_est,471,239,"Les volcans du Kivu","Volcanoes of Kivu"),
    "centre" to MapStop(R.drawable.mboka_centre,317,318,"Les tissus du Kasaï","Raffia art of Kasaï"),
    "sud-est" to MapStop(R.drawable.mboka_sud_est,412,440,"Les chutes de la Lofoï","Lofoi Falls"),
)
private fun MapRegion.caption() = stops[id]?.let { L(it.fr,it.en) } ?: L("Carte du Congo","Congo map")

@Composable
private fun RiverTraffic() {
    val clock = rememberAmbient()
    val ferry = androidx.compose.ui.graphics.ImageBitmap.imageResource(R.drawable.mboka_ferry)
    val sparkles = remember { listOf(Offset(154f,440f),Offset(330f,489f),Offset(110f,109f),Offset(613f,318f),Offset(392f,32f)) }
    Canvas(Modifier.fillMaxSize()) {
        val t=clock.value.toFloat()
        withTransform({ scale(size.width/640f,size.height/540f,pivot=Offset.Zero) }) {
            val x=245+48*sin(t*.44f)
            val y=489+2.4f*sin(t*2.6f)
            for (i in 0..3) {
                val phase=t*3+i*1.57f
                val w=94+18*kotlin.math.cos(phase)
                drawOval(Color.White.copy(alpha=.38f+.25f*sin(phase)),Offset(x-w*.5f-8,y+14+i*4),androidx.compose.ui.geometry.Size(w,2.6f))
            }
            withTransform({ translate(x,y);rotate(2.35f*sin(t*2.6f+.9f),Offset.Zero) }) {
                drawImage(ferry,dstOffset=IntOffset(-50,-36),dstSize=IntSize(100,59),filterQuality=androidx.compose.ui.graphics.FilterQuality.Medium)
            }
            for ((i,p) in sparkles.withIndex()) {
                val v=max(0f,kotlin.math.cos(t*2.3f+i*2.5f))
                val r=1.4f+6.2f*v*v*v
                for (d in listOf(Offset(r,0f),Offset(0f,r*1.4f))) {
                    drawLine(Color.White.copy(alpha=.78f),p-d,p+d,2.6f,androidx.compose.ui.graphics.StrokeCap.Round)
                }
            }
        }
    }
}

@Composable
private fun JourneyBoard(index: Int, stars: Map<String,Int>, select: (Int) -> Unit) {
    val drc = DRC.shared
    val choose by rememberUpdatedState(select)
    val actor = remember { appContext.assets.open("wires-kapi.png").use { BitmapFactory.decodeStream(it).asImageBitmap() } }
    BoxWithConstraints(Modifier.fillMaxWidth().aspectRatio(640f/540f).clip(RoundedCornerShape(24.dp))) {
        val w = maxWidth
        val h = maxHeight
        Image(painterResource(R.drawable.mboka_board),null,Modifier.fillMaxSize().pointerInput(Unit) {
            detectTapGestures { pt ->
                val point = Offset(pt.x*640/size.width,pt.y*540/size.height)
                val near = modelCenters.entries.firstOrNull { (point-it.value).getDistance()<47f }
                val index = drc.regions.indexOfFirst { it.id==near?.key }
                if (index >= 0) { choose(index); return@detectTapGestures }
                val at = Offset(point.x,(point.y-12)/0.76f)
                drc.province(at)?.let { id ->
                    val i = drc.regions.indexOfFirst { id in it.provinces }
                    if (i >= 0) choose(i)
                }
            }
        },contentScale=ContentScale.FillBounds)
        RiverTraffic()
        Image(actor,null,Modifier.offset(x=w*.013f,y=h*.935f-w*.12f*actor.height/actor.width).width(w*.24f).aspectRatio(actor.width.toFloat()/actor.height))
        val clock = rememberAmbient()
        for ((i, region) in drc.regions.withIndex()) {
            val point = stops[region.id] ?: continue
            val active = index == i
            val done = region.id in stars
            val d = if(active) 38.dp else 30.dp
            val label = region.name(AppStore.state.ui)
            val score = "${stars[region.id] ?: 0} / 3 " + L("étoiles","stars")
            Box(Modifier.offset(w*point.x/640-23.dp,h*point.y/540-23.dp).size(46.dp)
                .semantics { contentDescription=label; stateDescription=score; selected=active; role=Role.Button }
                .tappable { choose(i) },contentAlignment=Alignment.Center) {
                if (active) Canvas(Modifier.fillMaxSize()) {
                    val t=if (Motion.still) 0.35f else (.5+.5*sin(clock.value*2.4)).toFloat()
                    drawCircle(Color.White.copy(alpha=.8f-.6f*t),radius=size.width*(.42f+.16f*t),style=Stroke(2.dp.toPx()))
                }
                Box(Modifier.offset(y=3.dp).size(d).background(NightEdge.copy(alpha=.8f),CircleShape))
                Box(Modifier.size(d).background(if(active) Mango else if(done) LeafShade else Dusk,CircleShape)
                    .border(2.5.dp,Color.White,CircleShape),contentAlignment=Alignment.Center) {
                    val color=if(active) NightEdge else Color.White
                    if(done) Icon(Icons.Rounded.Check,null,Modifier.size(19.dp),tint=color)
                    else Text((i+1).toString(),style=displayFont(if(active) 22 else 17),color=color)
                }
            }
        }
    }
}

@Composable
private fun TurnRegion(forward: Boolean, action: () -> Unit) {
    Box(Modifier.size(44.dp).background(Grape,CircleShape).semantics { role=Role.Button }.tappable(onClick=action),
        contentAlignment=Alignment.Center) {
        Icon(if(forward) Icons.Rounded.ChevronRight else Icons.Rounded.ChevronLeft,
            if(forward) L("Région suivante","Next region") else L("Région précédente","Previous region"),tint=Color.White)
    }
}

@Composable
private fun MapShortcut(title: String, art: Int, tone: TileTone, modifier: Modifier, action: () -> Unit) {
    Column(modifier.gameTile(tone,18.dp).semantics(mergeDescendants=true) { role=Role.Button }.tappable(onClick=action)
        .padding(vertical=9.dp),horizontalAlignment=Alignment.CenterHorizontally) {
        GameArt(art,Modifier.width(84.dp))
        Text(title,style=displayFont(16),color=Ink,textAlign=TextAlign.Center)
    }
}

@Composable
private fun MapHub(go: (MapScreen) -> Unit) {
    var heritage by remember { mutableStateOf(false) }
    if (heritage) FullScreenCover(onDismiss = { heritage = false }) { WordWires(heritage = true) { heritage = false } }
    val drc=DRC.shared
    val ui=AppStore.state.ui
    val stars=remember { MapProgress.stars }
    val stamps=remember { drc.ids.filter(MapProgress.stamps.toSet()::contains) }
    var index by rememberSaveable { mutableIntStateOf(drc.regions.indexOfFirst { it.id !in stars }.coerceAtLeast(0)) }
    val expertOpen = "hard" in stars || drc.regions.all { it.id in stars }
    val region=drc.regions[index]
    val select: (Int)->Unit = { n ->
        index=(n+drc.regions.size)%drc.regions.size
        Sfx.play(Sfx.Cue.MBOKA,index); Haptic.tap()
    }
    val wide=mapSideBySide()
    val rest: @Composable ColumnScope.() -> Unit = {
        if (!wide) JourneyBoard(index,stars,select)
        Column(Modifier.fillMaxWidth().gameTile(TileTone.DUSK,23.dp).clip(RoundedCornerShape(23.dp))) {
            Row(Modifier.fillMaxWidth().pointerInput(index) {
                var distance = 0f
                detectHorizontalDragGestures(onDragStart={ distance=0f },onDragEnd={
                    if (kotlin.math.abs(distance)>24.dp.toPx()) select(index+if(distance<0) 1 else -1)
                }) { _,dx -> distance+=dx }
            }.padding(horizontal=10.dp,vertical=12.dp),verticalAlignment=Alignment.CenterVertically) {
                TurnRegion(false) { select(index-1) }
                Column(Modifier.weight(1f),horizontalAlignment=Alignment.CenterHorizontally) {
                    Row(verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.spacedBy(5.dp)) {
                        Text("${index+1} / ${drc.regions.size}  ·  ${region.provinces.size} provinces",style=textFont(13,W.HEAVY),color=Mango)
                        stars[region.id]?.let { MapStars(it,14.dp) }
                    }
                    Text(region.name(ui),style=displayFont(25),color=Color.White,textAlign=TextAlign.Center)
                    Text(region.caption(),style=textFont(15,W.BOLD),color=CreamInk,textAlign=TextAlign.Center)
                }
                TurnRegion(true) { select(index+1) }
            }
            ChunkyButton(if (region.id in stars) L("Rejouer","Play again") else L("Jouer","Play"),
                Modifier.fillMaxWidth().padding(horizontal=15.dp).padding(bottom=14.dp),small=true,
                leading={ Icon(Icons.Rounded.PlayArrow,null,Modifier.size(19.dp),tint=NightEdge) }
            ) { go(MapScreen.Puzzle(region.id)) }
            KubaBand(color=Mango,background=Grape,height=10.dp)
        }
        Row(Modifier.fillMaxWidth().gameTile(TileTone.IVORY).semantics(mergeDescendants=true) { role=Role.Button }
            .tappable { go(MapScreen.Passport) }.padding(14.dp),horizontalArrangement=Arrangement.spacedBy(10.dp),
            verticalAlignment=Alignment.CenterVertically) {
            Icon(Icons.Rounded.Book,null,Modifier.size(28.dp),tint=Grape)
            Column(Modifier.weight(1f),verticalArrangement=Arrangement.spacedBy(6.dp)) {
                Row(verticalAlignment=Alignment.CenterVertically) {
                    Text(L("Mon passeport","My passport"),Modifier.weight(1f),style=displayFont(19),color=Ink)
                    Text("${stamps.size} / ${drc.ids.size}",style=textFont(15,W.HEAVY),color=Ink)
                }
                Meter(stamps.size.toDouble()/drc.ids.size,color=Leaf,height=8.dp)
            }
            Icon(Icons.Rounded.ChevronRight,null,tint=Ink)
        }
        Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.spacedBy(9.dp)) {
            MapShortcut("Quiz",R.drawable.practice_hunt,TileTone.GOLD,Modifier.weight(1f)) {
                go(MapScreen.Quiz((if(stamps.size>=4) stamps else drc.ids).shuffled().take(8)))
            }
            MapShortcut("Atlas",R.drawable.practice_map,TileTone.MINT,Modifier.weight(1f)) { go(MapScreen.Atlas) }
            MapShortcut(L("Cultures","Culture"),R.drawable.practice_books,TileTone.LILAC,Modifier.weight(1f)) { go(MapScreen.Book) }
        }
        MapShortcut(L("Histoire et cultures", "History & culture"),R.drawable.practice_books,TileTone.LILAC,Modifier.fillMaxWidth()) { heritage = true }
        Text(L("Défis nationaux", "National challenges"), style = displayFont(22), color = Ink, modifier = Modifier.padding(top = 8.dp))
        HubCard(
            tint = Coral, eyebrow = "26 provinces", title = L("Mode difficile", "Hard mode"),
            text = if (stars["hard"] == null) L("26 provinces sans indices écrits.", "26 provinces without written hints.") else null,
            stars = stars["hard"], action = { go(MapScreen.Puzzle("hard")) },
        ) { Art("flame",36.dp) }
        HubCard(
            tint = Sun, eyebrow = "26 provinces", title = L("Le grand défi", "The big challenge"),
            text = if (expertOpen) (if (stars["all"] == null) L("Les 26 provinces, sans les contours.", "All 26 provinces, without the outlines.") else null)
            else L("Termine le mode difficile ou les 6 régions pour l’ouvrir.", "Finish hard mode or the 6 regions to open it."),
            stars = if (expertOpen) stars["all"] else null, enabled = expertOpen, action = { go(MapScreen.Puzzle("all")) },
        ) { if (expertOpen) Art("trophy",36.dp) else Art("chestLocked",36.dp) }

        Text("© OpenStreetMap",style=textFont(11),color=Ink2,textAlign=TextAlign.Center,modifier=Modifier.fillMaxWidth())
    }
    if (wide) MapSplit({ JourneyBoard(index,stars,select) },side=rest)
    else Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(horizontal=15.dp).padding(bottom=22.dp),
        verticalArrangement=Arrangement.spacedBy(12.dp),content=rest)
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun MapPassport(go:(MapScreen)->Unit) {
    val drc=DRC.shared
    val collected=remember { MapProgress.stamps.intersect(drc.ids.toSet()) }
    var inspected by rememberSaveable { mutableStateOf<String?>(null) }
    Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(horizontal=16.dp).padding(bottom=22.dp),
        verticalArrangement=Arrangement.spacedBy(16.dp)) {
        GameHeading(L("Passeport","Passport"),"${collected.size} / ${drc.ids.size}")
        Text(L("Touche un timbre pour le revoir ou une case vide pour la compléter.",
            "Tap a stamp to revisit it, or choose a missing one to play for it."),style=textFont(15,W.BOLD),color=Ink2)
        for(r in drc.regions) {
            Column(Modifier.fillMaxWidth().gameTile(TileTone.IVORY).padding(12.dp),verticalArrangement=Arrangement.spacedBy(10.dp)) {
                Row(verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.spacedBy(10.dp)) {
                    Image(painterResource(stops[r.id]?.art ?: R.drawable.practice_map),null,Modifier.size(64.dp,58.dp))
                    Column(Modifier.weight(1f)) {
                        Text(r.name(AppStore.state.ui),style=displayFont(21),color=Ink)
                        Text(r.caption(),style=textFont(14,W.BOLD),color=Ink2)
                    }
                    Text("${r.provinces.count { it in collected }}/${r.provinces.size}",style=textFont(14,W.HEAVY),color=Ink)
                }
                FlowRow(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.spacedBy(8.dp),
                    verticalArrangement=Arrangement.spacedBy(10.dp)) {
                    for(id in r.provinces) {
                        val earned=id in collected
                        val shape=RoundedCornerShape(13.dp)
                        val description=if(earned) L("Relire","Read again") else L("Jouer","Play")
                        Box(Modifier.width(96.dp).background(if(earned) r.tint.copy(alpha=.14f) else Paper,shape)
                            .border(1.5.dp,if(earned) r.tint else LineShade,shape)
                            .semantics(mergeDescendants=true) { role=Role.Button;stateDescription=description }
                            .tappable {
                                if(earned) { Sfx.play(Sfx.Cue.PAGE);Haptic.tap();inspected=id }
                                else go(MapScreen.Puzzle(r.id,id))
                            }.padding(vertical=9.dp)) {
                            Column(Modifier.fillMaxWidth(),horizontalAlignment=Alignment.CenterHorizontally,verticalArrangement=Arrangement.spacedBy(5.dp)) {
                                PieceShape(id,Modifier.size(50.dp,40.dp).alpha(if(earned) 1f else .28f))
                                Text(drc.province(id).name,Modifier.heightIn(min=32.dp),style=textFont(14,W.HEAVY),color=Ink,textAlign=TextAlign.Center)
                            }
                            if(earned) Icon(Icons.Rounded.Check,null,Modifier.align(Alignment.TopEnd).size(18.dp),tint=LeafShade)
                        }
                    }
                }
            }
        }
    }
    inspected?.let { id ->
        Sheet(onDismiss={ inspected=null },container=Paper) {
            Column(Modifier.verticalScroll(rememberScrollState()).padding(20.dp),verticalArrangement=Arrangement.spacedBy(16.dp)) {
                FactCard(drc.province(id),full=true)
                ChunkyButton(L("Fermer","Close")) { inspected=null }
            }
        }
    }
}

@Composable
private fun HubCard(
    tint: Color,
    title: String,
    action: () -> Unit,
    selected: Boolean = false,
    eyebrow: String? = null,
    text: String? = null,
    stars: Int? = null,
    enabled: Boolean = true,
    art: @Composable () -> Unit,
) {
    Row(
        Modifier.fillMaxWidth().alpha(if (enabled) 1f else 0.6f).card(selected = selected, tint = tint)
            .semantics(mergeDescendants = true) { role = Role.Button }
            .tappable(enabled = enabled, onClick = action).padding(12.dp),
        horizontalArrangement = Arrangement.spacedBy(14.dp), verticalAlignment = Alignment.CenterVertically,
    ) {
        Box(Modifier.size(66.dp).background(tint.copy(alpha = 0.16f), RoundedCornerShape(18.dp)), contentAlignment = Alignment.Center) { art() }
        Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(3.dp)) {
            if (eyebrow != null) Text(eyebrow.uppercase(), style = textFont(12, W.HEAVY), color = Muted, letterSpacing = 1.sp)
            Text(title, style = displayFont(19), color = Ink)
            if (text != null) Text(text, style = textFont(14), color = Ink2)
            if (stars != null) MapStars(stars)
        }
    }
}

@Composable
private fun MapCredits() {
    Text(
        (if (Satellite.image == null) "" else "${L("Image satellite", "Satellite image")} © Mapbox © Maxar · ") + "© OpenStreetMap",
        style = textFont(11), color = Muted, textAlign = TextAlign.Center, modifier = Modifier.fillMaxWidth(),
    )
}

// MARK: - Puzzle: drag each province to its place

private class PuzzleGame(val level: String, first: String?) {
    val drc = DRC.shared
    val region: MapRegion? = drc.regions.firstOrNull { it.id == level }
    val ids: List<String> = region?.provinces ?: drc.ids
    val window: Rect = if (region == null) drc.whole else drc.frame(ids)
    val hard = level == "hard"

    private fun startingOrder(first: String?): List<String> {
        if(region == null) return ids.shuffled()
        val stamps=MapProgress.stamps.toSet()
        val (fresh,known)=ids.filter { it != first }.shuffled().partition { it !in stamps }
        return listOfNotNull(first?.takeIf { it in ids })+fresh+known
    }
    var newStamp by mutableStateOf(false)
    var queue by mutableStateOf(startingOrder(first))
    var placed by mutableStateOf(listOf<String>())
    var misses by mutableStateOf(mapOf<String, Int>())
    var note by mutableStateOf<String?>(null)
    var reveal by mutableStateOf<String?>(null)
    var wrong by mutableStateOf<String?>(null)
    var wrongCount by mutableIntStateOf(0)
    /** Where the finger is while dragging, in the puzzle's own coordinates. */
    var finger by mutableStateOf<Offset?>(null)
    var mapWidth by mutableIntStateOf(0)
    var xp by mutableStateOf<Int?>(null)

    // Where things are on screen: iOS reads the map's frame through a PreferenceKey in a named coordinate space.
    // Positions are worked out between these when needed, so they stay right while the screen slides in.
    var box: LayoutCoordinates? = null
    var map: LayoutCoordinates? = null
    var tray: LayoutCoordinates? = null

    val totalMisses: Int get() = misses.values.sum()
    val stars: Int get() = if (totalMisses <= 1) 3 else if (totalMisses <= ids.size) 2 else 1

    /** A point of the tray piece, in the puzzle's coordinates. */
    fun fromTray(local: Offset): Offset? {
        val box = box?.takeIf { it.isAttached } ?: return null
        val tray = tray?.takeIf { it.isAttached } ?: return null
        return box.localPositionOf(tray, local)
    }

    fun drop(p: Province, point: Offset, lift: Float) {
        finger = null
        val box = box?.takeIf { it.isAttached } ?: return
        val map = map?.takeIf { it.isAttached } ?: return
        val mapFrame = Rect(box.localPositionOf(map, Offset.Zero), map.size.toSize())
        val spot = Offset(point.x, point.y - lift)
        // Letting go outside the map is not a mistake.
        if (!mapFrame.contains(spot) || mapFrame.width <= 0) return
        val scale = mapFrame.width / window.width
        val at = Offset(window.left + (spot.x - mapFrame.left) / scale, window.top + (spot.y - mapFrame.top) / scale)
        // Small provinces get a generous landing zone: the centre only has to come close.
        val near = hypot(at.x - p.centre.x, at.y - p.centre.y) < max(13.0, sqrt(p.shapeArea) * 0.34)
        attempt(p.id, if (near) p.id else drc.province(at = at))
    }

    fun attempt(id: String, target: String?) {
        if (target == id) {
            newStamp = id !in MapProgress.stamps
            if (newStamp) Sfx.play(Sfx.Cue.MBOKA_STAMP) else Sfx.play(Sfx.Cue.CORRECT, placed.size + 1)
            Haptic.success()
            MapProgress.stamp(id)
            note = null; wrong = null
            placed = placed + id
            queue = queue.filter { it != id }
            reveal = id
            return
        }
        // A miss is a clue, not a failure: name the place they chose.
        Sfx.play(Sfx.Cue.TICK); Haptic.thud()
        misses = misses + (id to (misses[id] ?: 0) + 1)
        val again = L("Essaie encore !", "Try again!")
        note = if (target != null) "${L("Ici, c’est", "That is")} ${drc.province(target).name}. $again" else "${L("Pas tout à fait.", "Not quite.")} $again"
        wrong = target
        wrongCount += 1
    }

    fun finish() {
        if (xp != null) return
        MapProgress.record(level, stars)
        xp = AppStore.complete(Rules.SessionResult(kind = Rules.SessionKind.PRACTICE, unitId = null, lessonIndex = null, mistakes = totalMisses, bestCombo = ids.size),"map").xp
        Sfx.play(Sfx.Cue.COMPLETE); Haptic.success()
    }
}

@Composable
private fun MapPuzzle(level: String, first: String?, go: (MapScreen) -> Unit) {
    val game = remember(level, first) { PuzzleGame(level, first) }
    val drc = game.drc
    val region = game.region
    val ids = game.ids
    val ui = AppStore.state.ui
    val density = LocalDensity.current
    /** Above the finger, so it doesn't hide the piece. */
    val lift = with(density) { 54.dp.toPx() }
    val current = game.queue.firstOrNull()
    val reveal = game.reveal
    // Hard mode gives no written hint, and the place only glows after three misses.
    val hinted = current != null && (game.misses[current] ?: 0) >= (if (region == null) 3 else 2)
    val finished = game.xp != null && reveal == null

    // The wrong place stays red for a moment.
    LaunchedEffect(game.wrongCount) {
        if (game.wrongCount == 0) return@LaunchedEffect
        delay(900)
        game.wrong = null
    }
    // `--es autoplay yes` places every province, `hold` stops on the first fact card, `wrong` misses once: for screenshots.
    LaunchedEffect(game) {
        val style = DebugFlags.autoplay ?: return@LaunchedEffect
        if (game.placed.isNotEmpty()) return@LaunchedEffect
        delay(1500)
        if (style == "wrong") {
            val first = game.queue.firstOrNull()
            val other = ids.firstOrNull { it != first }
            if (first != null && other != null) game.attempt(first, other)
            return@LaunchedEffect
        }
        while (true) {
            val next = game.queue.firstOrNull() ?: break
            game.attempt(next, next)
            if (style == "hold") return@LaunchedEffect
            delay(250)
            game.reveal = null
        }
        game.finish()
    }

    Box(Modifier.fillMaxSize().onGloballyPositioned { game.box = it }) {
        val wide = mapSideBySide()
        val progress: @Composable () -> Unit = {
                Row(horizontalArrangement = Arrangement.spacedBy(10.dp), verticalAlignment = Alignment.CenterVertically) {
                    Text(
                        region?.name?.invoke(ui) ?: if (game.hard) L("Mode difficile", "Hard mode") else L("Le grand défi", "The big challenge"),
                        style = textFont(14, W.HEAVY), color = Color.White,
                        modifier = Modifier.background(region?.tint ?: Coral, CircleShape).padding(horizontal = 12.dp, vertical = 5.dp),
                    )
                    Meter(game.placed.size.toDouble() / max(1, ids.size).toDouble(), Modifier.weight(1f), color = Leaf, height = 12.dp)
                    Text("${game.placed.size}/${ids.size}", style = displayFont(18), color = LeafShade)
                }
        }
        val map: @Composable (Modifier) -> Unit = { m ->
                MapCanvas(
                    modifier = m.onGloballyPositioned { game.map = it; game.mapWidth = it.size.width },
                    window = game.window, outlines = region != null || game.hard,
                    labels = game.placed.filter { region != null || it == reveal }.toSet(),
                    onTap = { id ->
                        // Tapping the place works as well as dragging: easier for small hands.
                        val piece = game.queue.firstOrNull()
                        if (piece != null && game.reveal == null && id != null && id !in game.placed) game.attempt(piece, id)
                    },
                    tone = { id ->
                        if (id in game.placed) MapTone.PLACED else if (id == game.wrong) MapTone.WRONG
                        else if (id == current && hinted) MapTone.HINT else if (id in ids) MapTone.SLOT else MapTone.QUIET
                    },
                )
        }
        val tray: @Composable () -> Unit = {
                AnimatedContent(
                    if (reveal != null) "fact:$reveal" else current?.let { "tray:$it" },
                    Modifier.fillMaxWidth(),
                    transitionSpec = { (slideInVertically(tween(300)) { it } + fadeIn(tween(300))) togetherWith (slideOutVertically(tween(200)) { it } + fadeOut(tween(200))) },
                    label = "tray",
                ) { shown ->
                    if (shown == null) Spacer(Modifier.fillMaxWidth())
                    else if (shown.startsWith("fact:")) {
                        Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                            Text(if(game.newStamp) L("Nouveau timbre !","New passport stamp!") else L("Bien joué !","Well done!"),style=displayFont(19),color=Grape)
                            FactCard(drc.province(shown.removePrefix("fact:")))
                            ChunkyButton(L("Continuer", "Continue"), kind = Chunky.GREEN) {
                                game.reveal = null
                                if (game.placed.size == ids.size) game.finish()
                            }
                        }
                    } else PuzzleTray(game, drc.province(shown.removePrefix("tray:")), ui, lift)
                }
        }
        if (finished) Box(Modifier.fillMaxSize().padding(horizontal = 14.dp)) { PuzzleDone(game, ui, go) }
        else if (wide) MapSplit(map) { progress(); tray() }
        else Column(Modifier.fillMaxSize().padding(horizontal = 14.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
            progress()
            val maxMap = (LocalConfiguration.current.screenHeightDp * 0.43f).dp
            Box(Modifier.fillMaxWidth(),contentAlignment=Alignment.Center) { map(Modifier.widthIn(max=maxMap)) }
            if (game.reveal != null) Column(Modifier.weight(1f).verticalScroll(rememberScrollState()).padding(bottom=18.dp)) {
                tray()
            } else tray()
        }

        // The piece in the hand, drawn at the map's own scale.
        val finger = game.finger
        if (finger != null && current != null && game.mapWidth > 0 && !finished) {
            val p = drc.province(current)
            val scale = game.mapWidth / game.window.width
            val w = p.bounds.width * scale
            val h = p.bounds.height * scale
            val x = finger.x - (p.centre.x - p.bounds.center.x) * scale
            val y = finger.y - lift - (p.centre.y - p.bounds.center.y) * scale
            PieceShape(
                current,
                Modifier.offset { IntOffset((x - w / 2).roundToInt(), (y - h / 2).roundToInt()) }
                    .size(with(density) { w.toDp() }, with(density) { h.toDp() }).alpha(0.94f),
                shadow = true,
            )
        }
    }
}

@Composable
private fun PuzzleTray(game: PuzzleGame, p: Province, ui: UiLang, lift: Float) {
    val note = game.note
    Row(
        Modifier.fillMaxWidth().card().padding(12.dp),
        horizontalArrangement = Arrangement.spacedBy(14.dp), verticalAlignment = Alignment.CenterVertically,
    ) {
        Box(
            Modifier.size(118.dp)
                .onGloballyPositioned { game.tray = it }
                .pointerInput(p.id) {
                    // A drag that starts at once, as `DragGesture(minimumDistance: 0)` does.
                    awaitEachGesture {
                        val down = awaitFirstDown()
                        var last = game.fromTray(down.position) ?: return@awaitEachGesture
                        Sfx.play(Sfx.Cue.POP); Haptic.tap(); game.note = null
                        game.finger = last
                        val ended = drag(down.id) { change ->
                            game.fromTray(change.position)?.let { last = it; game.finger = it }
                            change.consume()
                        }
                        if (ended) game.drop(p, last, lift) else game.finger = null
                    }
                }
                .alpha(if (game.finger == null) 1f else 0.3f)
                .background(Surface, RoundedCornerShape(20.dp)),
        ) { PieceShape(p.id, Modifier.fillMaxSize().padding(12.dp)) }
        Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(3.dp)) {
            Text(L("Glisse", "Drag").uppercase(), style = textFont(12, W.HEAVY), color = Muted, letterSpacing = 1.sp)
            BasicText(
                text = p.name, style = displayFont(25).copy(color = Ink), maxLines = 1, softWrap = false, overflow = TextOverflow.Ellipsis,
                autoSize = TextAutoSize.StepBased(minFontSize = 17.5.sp, maxFontSize = 25.sp, stepSize = 0.5.sp),
            )
            Text(L("sur la carte · ou touche sa place", "onto the map · or tap its place").uppercase(), style = textFont(12, W.HEAVY), color = Muted)
            Text(
                note ?: if (game.region != null) p.hint(ui) else L("À toi de trouver sa place.", "Work out where it goes."),
                style = textFont(15, W.BOLD), color = if (note == null) Ink2 else CoralShade, modifier = Modifier.padding(top = 4.dp),
            )
            if (game.queue.size > 1) {
                Text(
                    "${L("Plus tard", "Later")} ›", style = textFont(14, W.HEAVY), color = Sky,
                    modifier = Modifier.padding(top = 4.dp).semantics { role = Role.Button }.tappable {
                        Sfx.play(Sfx.Cue.TAP); game.note = null
                        val q = game.queue
                        if (q.size > 1) game.queue = q.drop(1) + q.first()
                    }.heightIn(min = 30.dp),
                )
            }
        }
    }
}

@Composable
private fun PuzzleDone(game: PuzzleGame, ui: UiLang, go: (MapScreen) -> Unit) {
    val drc = game.drc
    val ids = game.ids
    val region = game.region
    val nextRegion = region?.let { r -> drc.regions.indexOfFirst { it.id == r.id }.let { if (it >= 0 && it + 1 < drc.regions.size) drc.regions[it + 1] else null } }
    val wide = mapSideBySide()
    val map: @Composable (Modifier) -> Unit = { m ->
            MapCanvas(
                modifier = m, window = game.window, labels = if (ids.size <= 6) ids.toSet() else emptySet(),
                tone = { if (it in ids) MapTone.PLACED else MapTone.QUIET },
            )
    }
    val rest: @Composable ColumnScope.() -> Unit = {
            if (!wide) map(Modifier.heightIn(max = 300.dp))
            Row(Modifier.align(Alignment.CenterHorizontally), verticalAlignment = Alignment.CenterVertically) {
                FriendView(Clip.BonoboCorrect, 100.dp)
                MapStars(game.stars, 44.dp)
            }
            Text(
                if (region != null) L("Région terminée !", "Region complete!") else L("Tu connais tout le Congo !", "You know all of Congo!"),
                style = displayFont(28), color = Ink, textAlign = TextAlign.Center, modifier = Modifier.align(Alignment.CenterHorizontally),
            )
            Text(
                "+${game.xp ?: 0} XP", style = displayFont(20), color = SunShade,
                modifier = Modifier.align(Alignment.CenterHorizontally).background(SunTint, CircleShape).padding(horizontal = 18.dp, vertical = 6.dp),
            )
            ChunkyButton(L("Petit quiz sur ces provinces", "Quick quiz on these provinces"), kind = Chunky.SUN) { go(MapScreen.Quiz(ids.shuffled().take(6))) }
            if (nextRegion != null) {
                ChunkyButton("${L("Région suivante", "Next region")} · ${nextRegion.name(ui)}", kind = Chunky.GREEN) { go(MapScreen.Puzzle(nextRegion.id)) }
            }
            ChunkyButton(L("Retour à la carte", "Back to the map"), kind = Chunky.OUTLINE) { go(MapScreen.Hub) }
    }
    Box(Modifier.fillMaxSize()) {
        if (wide) MapSplit(map, side = rest)
        else Column(
            Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(bottom = 16.dp),
            verticalArrangement = Arrangement.spacedBy(12.dp), content = rest,
        )
        Confetti(Modifier.matchParentSize())
    }
}

// MARK: - Quiz: recall without the piece in hand

private data class Question(val find: Boolean, val id: String, val choices: List<String>)

@Composable
private fun MapQuiz(ids: List<String>, go: (MapScreen) -> Unit) {
    val drc = DRC.shared
    val ui = AppStore.state.ui
    var queue by remember {
        mutableStateOf(ids.mapIndexed { i, id ->
            val others = drc.ids.filter { it != id && drc.province(it).capital != drc.province(id).capital }.shuffled().take(3)
            Question(find = i % 2 == 0, id = id, choices = (listOf(id) + others).shuffled())
        })
    }
    val total = remember { queue.size }
    var answer by remember { mutableStateOf<String?>(null) }
    var score by remember { mutableIntStateOf(0) }
    var asked by remember { mutableIntStateOf(0) }
    var retried by remember { mutableStateOf(setOf<String>()) }

    fun pick(id: String, q: Question) {
        if (answer != null) return
        val right = id == q.id
        if (right) { Sfx.play(Sfx.Cue.CORRECT, score + 1); Haptic.success() } else { Sfx.play(Sfx.Cue.TICK); Haptic.thud() }
        answer = id
        if (right && q.id !in retried) score += 1
    }

    fun next(q: Question) {
        val missed = answer != q.id
        if (q.id !in retried) asked += 1
        // A missed question comes back once at the end: a second try is where it sticks.
        var rest = queue.drop(1)
        if (missed && q.id !in retried) rest = rest + q
        queue = rest
        answer = null
        if (missed) retried = retried + q.id
        if (rest.isEmpty()) Sfx.play(Sfx.Cue.COMPLETE)
    }

    val wide = mapSideBySide()
    Column(
        Modifier.fillMaxSize().readable(if (wide && queue.isNotEmpty()) 1240.dp else 720.dp).padding(horizontal = 14.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp), horizontalAlignment = Alignment.CenterHorizontally,
    ) {
        val q = queue.firstOrNull()
        val picked = answer
        if (q != null) {
            val p = drc.province(q.id)
            val progress: @Composable () -> Unit = {
            Row(horizontalArrangement = Arrangement.spacedBy(10.dp), verticalAlignment = Alignment.CenterVertically) {
                Text(
                    L("Quiz éclair", "Quick quiz"), style = textFont(14, W.HEAVY), color = Color.White,
                    modifier = Modifier.background(Plum, CircleShape).padding(horizontal = 12.dp, vertical = 5.dp),
                )
                Meter(asked.toDouble() / max(1, total).toDouble(), Modifier.weight(1f), color = Leaf, height = 12.dp)
                Text("${min(asked + 1, total)}/$total", style = displayFont(18), color = LeafShade)
            }
            }
            val map: @Composable (Modifier) -> Unit = { m ->
            MapCanvas(
                m, labels = if (picked == null) emptySet() else setOf(q.id),
                onTap = if (q.find && picked == null) { id -> if (id != null) pick(id, q) } else null,
                tone = { id ->
                    if (picked != null) (if (id == q.id) MapTone.RIGHT else if (id == picked) MapTone.WRONG else MapTone.OPEN)
                    else if (!q.find && id == q.id) MapTone.HINT else MapTone.OPEN
                },
            )
            }
            val ask: @Composable ColumnScope.() -> Unit = {
                Text(
                    buildAnnotatedString {
                        if (q.find) {
                            append("${L("Touche", "Tap")} ")
                            withStyle(SpanStyle(color = SkyShade)) { append(p.name) }
                        } else {
                            withStyle(SpanStyle(color = SkyShade)) { append(p.name) }
                            append(L(" : quel est son chef-lieu ?", ": what is its capital?"))
                        }
                    },
                    style = displayFont(23), color = Ink,
                )
                if (!q.find) {
                    Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                        for (pair in q.choices.chunked(2)) {
                            Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                                for (id in pair) {
                                    val state: Color? = if (picked == null) null else if (id == q.id) Leaf else if (id == picked) Coral else null
                                    Box(
                                        Modifier.weight(1f).card(selected = state != null, tint = state ?: Sky)
                                            .semantics { role = Role.Button }
                                            .tappable(enabled = picked == null) { pick(id, q) }
                                            .padding(10.dp).heightIn(min = 34.dp),
                                        contentAlignment = Alignment.Center,
                                    ) {
                                        Text(drc.province(id).capital, style = textFont(17, W.HEAVY), color = Ink, textAlign = TextAlign.Center)
                                    }
                                }
                                if (pair.size == 1) Spacer(Modifier.weight(1f))
                            }
                        }
                    }
                }
                if (picked != null) {
                    val right = picked == q.id
                    Column(
                        Modifier.fillMaxWidth().background(if (right) LeafTint else CoralTint, RoundedCornerShape(18.dp)).padding(14.dp),
                        verticalArrangement = Arrangement.spacedBy(10.dp),
                    ) {
                        val verdict = if (right) L("Exact !", "Correct!") else if (q.find) L("C’était ici.", "It was here.") else "${L("C’était", "It was")} ${p.capital}."
                        Text("$verdict ${p.emoji} ${p.fact(ui)}", style = textFont(15, W.BOLD), color = Ink)
                        ChunkyButton(L("Continuer", "Continue"), kind = Chunky.GREEN) { next(q) }
                    }
                }
            }
            if (wide) Row(Modifier.weight(1f).fillMaxWidth().padding(bottom = 12.dp), horizontalArrangement = Arrangement.spacedBy(20.dp)) {
                Box(Modifier.weight(1.05f).fillMaxHeight(), contentAlignment = Alignment.TopCenter) { map(Modifier) }
                Column(Modifier.weight(1f).fillMaxHeight().verticalScroll(rememberScrollState()), verticalArrangement = Arrangement.spacedBy(12.dp)) {
                    progress()
                    ask()
                }
            } else {
                progress()
                map(Modifier)
                Column(Modifier.weight(1f).fillMaxWidth().verticalScroll(rememberScrollState()), verticalArrangement = Arrangement.spacedBy(12.dp), content = ask)
            }
        } else if (total > 0) {
            Spacer(Modifier.weight(1f))
            FriendView(if (score * 2 >= total) Clip.ElephantCompleted else Clip.BonoboTryAgain, 156.dp)
            Text(L("Ton score", "Your score"), style = displayFont(28), color = Ink)
            Text(
                buildAnnotatedString {
                    withStyle(SpanStyle(color = LeafShade, fontSize = 64.sp)) { append("$score") }
                    withStyle(SpanStyle(color = Muted, fontSize = 28.sp)) { append(" / $total") }
                },
                style = displayFont(64), color = Muted,
            )
            Spacer(Modifier.weight(1f))
            ChunkyButton(L("Rejouer", "Play again"), kind = Chunky.GREEN) { go(MapScreen.Quiz(drc.ids.shuffled().take(8))) }
            ChunkyButton(L("Retour à la carte", "Back to the map"), Modifier.padding(bottom = 12.dp), kind = Chunky.OUTLINE) { go(MapScreen.Hub) }
        }
    }
}

// MARK: - Atlas and book

@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun MapAtlas() {
    LaunchedEffect(Unit) { Satellite.load() }
    val drc = DRC.shared
    val ui = AppStore.state.ui
    var id by remember { mutableStateOf<String?>(null) }
    val chosen = id
    val wide = mapSideBySide()
    val map: @Composable (Modifier) -> Unit = { m ->
        MapCanvas(
            m, satellite = true, labels = if (chosen == null) emptySet() else setOf(chosen),
            onTap = { tapped ->
                if (tapped != null) {
                    Sfx.play(Sfx.Cue.TILE, max(0, drc.ids.indexOf(tapped))); Haptic.tap()
                    id = tapped
                }
            },
            tone = { if (it == chosen) MapTone.RIGHT else MapTone.PLACED },
        )
    }
    val rest: @Composable ColumnScope.() -> Unit = {
        if (!wide) map(Modifier)
        if (chosen != null) FactCard(drc.province(chosen), full = true) else {
            Row(horizontalArrangement = Arrangement.spacedBy(4.dp), verticalAlignment = Alignment.CenterVertically) {
                FriendView(Clip.PangolinThinking, 88.dp, pause = 0.6)
                Bubble(Modifier.weight(1f, fill = false)) { Text(L("Touche une province.", "Tap a province."), style = textFont(15, W.BOLD), color = Ink2) }
            }
        }
        FlowRow(horizontalArrangement = Arrangement.spacedBy(6.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
            for (r in drc.regions) {
                Text(
                    r.name(ui), style = textFont(13, W.HEAVY), color = Color.White,
                    modifier = Modifier.background(r.tint, CircleShape).padding(horizontal = 10.dp, vertical = 4.dp),
                )
            }
        }
        MapCredits()
    }
    if (wide) MapSplit(map, side = rest)
    else Column(
        Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(horizontal = 14.dp).padding(bottom = 20.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp), content = rest,
    )
}

@Composable
private fun MapBook() { CongoMagazine() }
