package com.congolingo.loba.ui

import androidx.activity.compose.BackHandler
import androidx.compose.animation.animateColorAsState
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxScope
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.defaultMinSize
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.requiredSize
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.systemBarsPadding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.wrapContentWidth
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.text.BasicText
import androidx.compose.foundation.text.TextAutoSize
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.rounded.VolumeUp
import androidx.compose.material3.IconButton
import com.congolingo.loba.core.Voice
import com.congolingo.loba.core.Word
import androidx.compose.material.icons.rounded.Close
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ColorFilter
import androidx.compose.ui.graphics.ColorMatrix
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.congolingo.loba.core.AppStore
import com.congolingo.loba.core.Basics
import com.congolingo.loba.core.BasicsData
import com.congolingo.loba.core.Haptic
import com.congolingo.loba.core.L
import com.congolingo.loba.core.Sfx
import com.congolingo.loba.core.UiLang
import kotlinx.coroutines.delay
import kotlin.math.max

private enum class Phase { HUB, LEARN, PLAY, DONE }
private enum class Status { ANSWERING, RIGHT, WRONG }

/** Where the game is: the level, its questions, and what has been answered so far. */
private class BasicsPlay(val data: BasicsData, val key: String) {
    var stars by mutableStateOf(Basics.readStars(key))
    var phase by mutableStateOf(Phase.HUB)
    var level by mutableStateOf(Basics.levels[0])
    var asks by mutableStateOf(emptyList<Basics.Ask>())
    var index by mutableIntStateOf(0)
    var status by mutableStateOf(Status.ANSWERING)
    var picked by mutableStateOf<Int?>(null)
    /** Places in the tray, in the order the learner put them down. */
    var built by mutableStateOf(emptyList<Int>())
    var mistakes by mutableIntStateOf(0)
    var combo by mutableIntStateOf(0)
    /** One patch of cloth for each question: the colour answered, or null for a miss. */
    var cloth by mutableStateOf(emptyList<Color?>())

    fun start() {
        val round = Basics.round(level, data)
        if (round.isEmpty()) return
        asks = round
        index = 0; status = Status.ANSWERING; picked = null; built = emptyList(); mistakes = 0; combo = 0; cloth = emptyList()
        phase = Phase.PLAY
    }

    fun grade(right: Boolean, picked: Int? = null) {
        if (status != Status.ANSWERING) return
        if(right) {
            val term=when(val a=asks[index]) {
                is Basics.Ask.Count -> Basics.word(a.n,data.numbers)
                is Basics.Ask.Read -> Basics.word(a.n,data.numbers)
                is Basics.Ask.Build -> Basics.word(a.n,data.numbers)
                is Basics.Ask.Paint -> data.colors[a.color].term
                is Basics.Ask.Name -> data.colors[a.color].term
            }
            com.congolingo.loba.core.League.record("word",term)
        }
        this.picked = picked
        status = if (right) Status.RIGHT else Status.WRONG
        if (right) { combo += 1; Sfx.play(Sfx.Cue.CORRECT, combo); Haptic.success() } else { combo = 0; mistakes += 1; Sfx.play(Sfx.Cue.WRONG); Haptic.error() }
        val dyed = when (val ask = asks[index]) {
            is Basics.Ask.Paint -> ask.color
            is Basics.Ask.Name -> ask.color
            else -> return
        }
        cloth = cloth + (if (right) hexColor(data.colors[dyed].hex) else null)
    }

    fun check(ask: Basics.Ask.Build) = grade(built.map { ask.tray[it] } == Basics.parts(ask.n, data.numbers))

    fun next() {
        if (index + 1 < asks.size) {
            index += 1; status = Status.ANSWERING; picked = null; built = emptyList()
        } else {
            val won = Basics.stars(mistakes, asks.size)
            if(won>0)com.congolingo.loba.core.League.record("numbers")
            Basics.keep(won, level, key)
            stars = Basics.readStars(key)
            Sfx.play(if (won > 0) Sfx.Cue.COMPLETE else Sfx.Cue.WHOOSH)
            phase = Phase.DONE
        }
    }

    /** One move of the level playing by itself, for checking the whole round without a finger: every answer right but the third. */
    fun autoplay() {
        if (status != Status.ANSWERING) return next()
        val miss = index == 2
        fun pick(value: Int, options: List<Int>) {
            val right = max(0, options.indexOf(value))
            grade(!miss, if (miss) (right + 1) % options.size else right)
        }
        when (val ask = asks[index]) {
            is Basics.Ask.Count -> pick(ask.n, ask.options)
            is Basics.Ask.Read -> pick(ask.n, ask.options)
            is Basics.Ask.Paint -> pick(ask.color, ask.options)
            is Basics.Ask.Name -> pick(ask.color, ask.options)
            is Basics.Ask.Build -> {
                val left = ask.tray.withIndex().toMutableList()
                val placed = Basics.parts(ask.n, data.numbers).mapNotNull { part ->
                    left.indexOfFirst { it.value == part }.takeIf { it >= 0 }?.let { left.removeAt(it).index }
                }
                built = if (miss) placed.reversed() else placed
                check(ask)
            }
        }
    }
}

/**
 * Mituya na langi: counting and colours. Each level shows its words first, then asks eight questions:
 * count the shapes, read the word, build a number from its parts, pick the right paint.
 * Stars are kept on this phone; no XP, hearts or synced progress change here.
 */
@Composable
fun BasicsGame(onClose: () -> Unit) {
    val lang = AppStore.state.lang
    val key = Basics.key()
    val play = remember(lang, key) { Basics.bundled(lang)?.let { BasicsPlay(it.withStudio(AppStore.units.flatMap { unit -> unit.words }), key) } }
    Box(Modifier.fillMaxSize().raffiaGround()) {
        if (play == null) {
            Column(
                Modifier.fillMaxSize().systemBarsPadding().readable(560.dp).padding(30.dp),
                verticalArrangement = Arrangement.spacedBy(14.dp, Alignment.CenterVertically), horizontalAlignment = Alignment.CenterHorizontally,
            ) {
                FriendView(Clip.ElephantResting, 150.dp)
                Text(L("Ce jeu arrive bientôt pour cette langue.", "This game is coming soon for this language."), style = textFont(17, W.BOLD), color = Ink2, textAlign = TextAlign.Center)
                ChunkyButton(L("Retour", "Back"), kind = Chunky.OUTLINE, onClick = onClose)
            }
            return@Box
        }
        // The back button leaves a level for the list of levels; from the list, it closes the game.
        BackHandler(enabled = play.phase != Phase.HUB) { play.phase = Phase.HUB }
        LaunchedEffect(play) {
            // `--es basics n3` opens that level's words, `n3.play` its questions, `n3.done` its end,
            // and `n3.auto` plays it through by itself, missing the third question.
            val ask = DebugFlags.basics ?: return@LaunchedEffect
            play.level = Basics.levels.firstOrNull { ask.startsWith(it.id) } ?: return@LaunchedEffect
            when {
                ask.endsWith(".play") -> play.start()
                ask.endsWith(".done") -> { play.start(); play.mistakes = 1; play.phase = Phase.DONE }
                ask.endsWith(".auto") -> {
                    play.start()
                    while (true) {
                        delay(1100)
                        if (play.phase != Phase.PLAY) break
                        play.autoplay()
                    }
                }
                else -> play.phase = Phase.LEARN
            }
        }
        when (play.phase) {
            Phase.HUB -> Hub(play, onClose)
            Phase.LEARN -> Learn(play)
            Phase.PLAY -> Play(play)
            Phase.DONE -> Done(play)
        }
    }
}

private fun title(level: Basics.Level): String =
    if (level.colours) L("Langi · Les couleurs", "Langi · Colours") else "${level.numbers.first()} – ${level.numbers.last()}"

private fun meaning(paint: BasicsData.Paint): String = if (AppStore.state.ui == UiLang.FR) paint.fr else paint.en

@Composable
private fun Close(onClick: () -> Unit) {
    Box(Modifier.size(44.dp).tappable(onClick = onClick), contentAlignment = Alignment.Center) {
        Icon(Icons.Rounded.Close, L("Fermer", "Close"), Modifier.size(24.dp), tint = Ink2)
    }
}

/** A star won, or a pale grey one still to win. */
@Composable
private fun Star(size: Dp, on: Boolean) {
    val id = drawableId("art-star")
    if (id == 0) { Spacer(Modifier.size(size)); return }
    Image(
        painterResource(id), null, Modifier.size(size), contentScale = ContentScale.Fit, alpha = if (on) 1f else 0.22f,
        colorFilter = if (on) null else ColorFilter.colorMatrix(ColorMatrix().apply { setToSaturation(0f) }),
    )
}

// MARK: the levels

@Composable
private fun Hub(play: BasicsPlay, onClose: () -> Unit) {
    var market by remember { mutableStateOf(false) }
    if (market) FullScreenCover(onDismiss = { market = false }) { WordWires(market = play.data) { market = false } }
    Column(Modifier.fillMaxSize().systemBarsPadding()) {
        Row(Modifier.fillMaxWidth().padding(horizontal = 10.dp)) { Close(onClose) }
        Column(
            Modifier.weight(1f).fillMaxWidth().verticalScroll(rememberScrollState()).readable(560.dp).padding(start = 18.dp, end = 18.dp, bottom = 30.dp),
            verticalArrangement = Arrangement.spacedBy(14.dp),
        ) {
            GameIntro(com.congolingo.loba.R.drawable.practice_numbers,L("Le marché de Kapi","Kapi’s Market"),L("Compte les fruits, trouve ton bus et paie en jetons. En lingala, à ton rythme.","Count fruit, catch a bus and pay in tokens. Try it in Lingala at your own pace."),TileTone.GOLD)
            ChunkyButton(L("Explorer le marché","Explore the market")) { market = true }
            Text(L("Leçons · Mituya na langi","Lessons · Mituya na langi"),style=textFont(15,W.BOLD),color=Ink2)
            Text(L("Mituya · Les nombres", "Mituya · Numbers"),style=displayFont(22),color=Ink)
            for (level in Basics.levels.filter { !it.colours }) LevelCard(play, level)
            Text(L("Langi · Les couleurs", "Langi · Colours"),Modifier.padding(top=6.dp),style=displayFont(22),color=Ink)
            for (level in Basics.levels.filter { it.colours }) LevelCard(play, level)
        }
    }
}

@Composable
private fun LevelCard(play: BasicsPlay, level: Basics.Level) {
    val data = play.data
    val open = Basics.open(level, play.stars)
    val won = play.stars[level.id] ?: 0
    val taste = if (level.colours) data.colors.take(3).joinToString(" · ") { it.term } else level.numbers.take(3).joinToString(" · ") { Basics.word(it, data.numbers) }
    val label = "${title(level)}, $won/3"
    Row(
        Modifier.fillMaxWidth().alpha(if (open) 1f else 0.6f).gameTile(if (won>0) TileTone.MINT else TileTone.IVORY)
            .tappable(enabled = open) { Sfx.play(Sfx.Cue.TAP); play.level = level; play.phase = Phase.LEARN }
            .clearAndSetSemantics { contentDescription = label }
            .padding(14.dp),
        horizontalArrangement = Arrangement.spacedBy(14.dp), verticalAlignment = Alignment.CenterVertically,
    ) {
        Box(Modifier.width(62.dp), contentAlignment = Alignment.Center) {
            if (level.colours) {
                // Three pots overlapping, a little wider than the badge they stand in for.
                Row(Modifier.wrapContentWidth(unbounded = true), horizontalArrangement = Arrangement.spacedBy((-10).dp)) {
                    for (paint in data.colors.take(3)) {
                        val fill = hexColor(paint.hex)
                        Canvas(Modifier.size(30.dp)) {
                            drawCircle(fill)
                            drawCircle(Cocoa.copy(alpha = 0.35f), style = Stroke(1.5.dp.toPx()))
                        }
                    }
                }
            } else {
                DiamondBadge("${level.numbers.first()}", if (open) Sky else Muted, filled = won > 0)
            }
        }
        Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(2.dp)) {
            Text(if (level.colours) L("Les six couleurs", "The six colours") else title(level), style = displayFont(19), color = Ink)
            Text(
                if (open) "$taste…" else L("Gagne une étoile au niveau précédent.", "Earn a star on the level before."),
                style = textFont(14), color = Muted, maxLines = 1, overflow = TextOverflow.Ellipsis,
            )
        }
        if (open) {
            Row(horizontalArrangement = Arrangement.spacedBy(1.dp)) { for (i in 0 until 3) Star(20.dp, on = i < won) }
        } else {
            Art("chestLocked", 30.dp)
        }
    }
}

// MARK: the words, before the questions

@Composable
private fun Learn(play: BasicsPlay) {
    val data = play.data
    val level = play.level
    Column(Modifier.fillMaxSize().systemBarsPadding()) {
        Row(Modifier.fillMaxWidth().padding(horizontal = 10.dp), verticalAlignment = Alignment.CenterVertically) {
            Close { play.phase = Phase.HUB }
            Text(title(level), style = displayFont(22), color = Ink)
        }
        Column(
            Modifier.weight(1f).fillMaxWidth().verticalScroll(rememberScrollState()).readable(560.dp).padding(horizontal = 18.dp, vertical = 8.dp),
            verticalArrangement = Arrangement.spacedBy(10.dp),
        ) {
            val row = Modifier.fillMaxWidth().patch(Color.White, radius = 18.dp, lift = 3.dp).padding(horizontal = 16.dp, vertical = 10.dp)
            if (level.colours) {
                for (paint in data.colors) {
                    Row(row, horizontalArrangement = Arrangement.spacedBy(14.dp), verticalAlignment = Alignment.CenterVertically) {
                        Listen(paint.recording)
                        Pot(paint, 46.dp)
                        Text(paint.term, style = displayFont(22), color = Ink, modifier = Modifier.weight(1f))
                        Text(meaning(paint), style = textFont(16), color = Muted)
                    }
                }
            } else {
                // Explain the pattern before the longer list.
                val many = level.numbers.size > 10
                if (many) {
                    Text(
                        L("Dizaine, puis « ${data.numbers.and} », puis unité.", "Tens, then “${data.numbers.and}”, then the unit."),
                        style = textFont(16, W.BOLD), color = Ink2, textAlign = TextAlign.Center, modifier = Modifier.fillMaxWidth(),
                    )
                }
                var first by remember(level.id) { mutableIntStateOf(21) }
                if (many) {
                    for (group in (21..91 step 10).toList().chunked(3)) {
                        Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.spacedBy(6.dp)) {
                            for (start in group) {
                                ChunkyButton("$start–${if (start == 91) 100 else start+8}", Modifier.weight(1f),
                                    kind = if (start == first) Chunky.GREEN else Chunky.OUTLINE, small = true) { first = start }
                            }
                        }
                    }
                    Text(L("Le quiz mélange tous les groupes.","The quiz mixes all groups."),style=textFont(14),color=Ink2)
                }
                for (n in level.numbers.filter { !many || it in first..(first+9) }) {
                    Row(row, horizontalArrangement = Arrangement.spacedBy(14.dp), verticalAlignment = Alignment.CenterVertically) {
                        Text("$n", style = displayFont(26), color = SkyShade, modifier = Modifier.width(52.dp))
                        BasicText(
                            Basics.word(n, data.numbers), Modifier.weight(1f), style = displayFont(21).copy(color = Ink), maxLines = 1,
                            autoSize = TextAutoSize.StepBased(minFontSize = 14.5.sp, maxFontSize = 21.sp, stepSize = 0.5.sp),
                        )
                        Listen(data.numbers.entries[n])
                    }
                }
            }
        }
        ChunkyButton(L("C’est parti", "Let’s go"), Modifier.readable(560.dp).padding(horizontal = 18.dp, vertical = 12.dp), kind = Chunky.GREEN) { play.start() }
    }
}

@Composable
private fun Listen(word: Word?) {
    if (word?.audio != null) {
        IconButton(onClick = { Voice.say(word) }) {
            Icon(Icons.AutoMirrored.Rounded.VolumeUp, L("Écouter", "Listen") + " · " + word.term, tint = Sky)
        }
    }
}

// MARK: the questions

/** A pot of dye: the colour, ringed with a row of stitches. */
@Composable
private fun Pot(paint: BasicsData.Paint, size: Dp, modifier: Modifier = Modifier) {
    val fill = hexColor(paint.hex)
    Canvas(modifier.size(size + 10.dp)) {
        val r = size.toPx() / 2
        drawCircle(fill, r)
        drawCircle(Cocoa.copy(alpha = 0.25f), r, style = Stroke(1.5.dp.toPx()))
        drawCircle(
            Cocoa.copy(alpha = 0.45f), r + 4.dp.toPx(),
            style = Stroke(2.dp.toPx(), pathEffect = PathEffect.dashPathEffect(floatArrayOf(5.dp.toPx(), 4.dp.toPx()))),
        )
    }
}

@Composable
private fun Play(play: BasicsPlay) {
    val ask = play.asks[play.index]
    val status = play.status
    Column(Modifier.fillMaxSize().statusBarsPadding()) {
        Row(Modifier.readable(560.dp).padding(horizontal = 10.dp), horizontalArrangement = Arrangement.spacedBy(6.dp), verticalAlignment = Alignment.CenterVertically) {
            Close { play.phase = Phase.HUB }
            LessonTrail(
                solved = play.index + (if (status == Status.RIGHT) 1 else 0), total = play.asks.size, combo = play.combo,
                stumbled = status == Status.WRONG, last = play.index == play.asks.size - 1, modifier = Modifier.weight(1f),
            )
        }
        if (play.level.colours) {
            // The cloth being dyed: one patch for each answer.
            Row(
                Modifier.readable(560.dp).padding(start = 20.dp, end = 20.dp, top = 4.dp).clearAndSetSemantics {},
                horizontalArrangement = Arrangement.spacedBy(5.dp),
            ) {
                for (i in play.asks.indices) {
                    val fill by animateColorAsState(if (i < play.cloth.size) (play.cloth[i] ?: Sand) else Sand.copy(alpha = 0.6f), label = "dye")
                    Box(
                        Modifier.weight(1f).height(22.dp).drawBehind {
                            val w = 1.dp.toPx()
                            drawRoundRect(fill, cornerRadius = CornerRadius(6.dp.toPx()))
                            drawRoundRect(
                                Cocoa.copy(alpha = 0.3f), Offset(w / 2, w / 2), Size(size.width - w, size.height - w), CornerRadius(6.dp.toPx() - w / 2),
                                style = Stroke(w, pathEffect = PathEffect.dashPathEffect(floatArrayOf(3.dp.toPx(), 3.dp.toPx()))),
                            )
                        },
                    )
                }
            }
        }
        KubaBand(Modifier.padding(top = 6.dp).alpha(0.85f), color = Cocoa, background = Sand, height = 10.dp)
        // Each question starts at the top of its own page.
        key(play.index) {
            Column(
                Modifier.weight(1f).fillMaxWidth().verticalScroll(rememberScrollState()).readable(560.dp).padding(start = 20.dp, end = 20.dp, top = 16.dp, bottom = 12.dp),
                verticalArrangement = Arrangement.spacedBy(16.dp),
            ) { Question(play, ask) }
        }
        Footer(play, ask)
    }
}

@Composable
private fun Heading(text: String) {
    Text(text, style = displayFont(25), color = Ink)
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun Question(play: BasicsPlay, ask: Basics.Ask) {
    val data = play.data
    val answering = play.status == Status.ANSWERING
    when (ask) {
        is Basics.Ask.Count -> {
            Heading(L("Combien y en a-t-il ?", "How many are there?"))
            val count = "${ask.n}"
            Column(
                Modifier.fillMaxWidth().patch(Sand, radius = 20.dp, lift = 3.dp).padding(14.dp).clearAndSetSemantics { contentDescription = count },
                verticalArrangement = Arrangement.spacedBy(8.dp),
            ) {
                for (row in (0 until ask.n).chunked(5)) {
                    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        for (i in row) Box(Modifier.weight(1f), contentAlignment = Alignment.Center) { KubaMotif(i % 6, threadColor(i), 44.dp) }
                        repeat(5 - row.size) { Spacer(Modifier.weight(1f)) }
                    }
                }
            }
            Words(play, ask.options.map { Basics.word(it, data.numbers) }, max(0, ask.options.indexOf(ask.n)))
        }
        is Basics.Ask.Read -> {
            Heading(L("Quel nombre est-ce ?", "Which number is this?"))
            Said(Basics.word(ask.n, data.numbers))
            Pairs(play, ask.options, max(0, ask.options.indexOf(ask.n)), label = { null }) { value ->
                Text("$value", style = displayFont(34), color = Ink, modifier = Modifier.padding(vertical = 14.dp))
            }
        }
        is Basics.Ask.Build -> {
            Heading(L("Écris ce nombre", "Build this number"))
            Text("${ask.n}", style = displayFont(64), color = SkyShade, textAlign = TextAlign.Center, modifier = Modifier.fillMaxWidth())
            // What has been put down so far.
            FlowRow(
                Modifier.fillMaxWidth().patch(Sand, radius = 18.dp, lift = 3.dp).padding(10.dp).heightIn(min = 52.dp),
                horizontalArrangement = Arrangement.spacedBy(8.dp), verticalArrangement = Arrangement.spacedBy(8.dp),
            ) {
                for (i in play.built) key(i) {
                    WordTile(ask.tray[i], Modifier.tappable(enabled = answering) { play.built = play.built - i; Sfx.play(Sfx.Cue.TAP) })
                }
            }
            FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                ask.tray.forEachIndexed { i, word ->
                    val used = i in play.built
                    WordTile(
                        word,
                        Modifier.alpha(if (used) 0.25f else 1f).tappable(enabled = answering && !used) { play.built = play.built + i; Sfx.play(Sfx.Cue.TILE, play.built.size) },
                    )
                }
            }
        }
        is Basics.Ask.Paint -> {
            Heading(L("Trouve cette couleur", "Find this colour"))
            Said(data.colors[ask.color].term)
            Pairs(play, ask.options, max(0, ask.options.indexOf(ask.color)), label = { meaning(data.colors[it]) }) { value ->
                Pot(data.colors[value], 62.dp, Modifier.padding(vertical = 8.dp))
            }
        }
        is Basics.Ask.Name -> {
            Heading(L("Quelle couleur est-ce ?", "Which colour is this?"))
            val name = meaning(data.colors[ask.color])
            Box(Modifier.fillMaxWidth(), contentAlignment = Alignment.Center) { Pot(data.colors[ask.color], 96.dp, Modifier.semantics { contentDescription = name }) }
            Words(play, ask.options.map { data.colors[it].term }, max(0, ask.options.indexOf(ask.color)))
        }
    }
}

/** The word being asked about, said by Loba. */
@Composable
private fun Said(word: String) {
    Row(horizontalArrangement = Arrangement.spacedBy(2.dp), verticalAlignment = Alignment.CenterVertically) {
        KapiView(height = 84.dp)
        Bubble(Modifier.weight(1f, fill = false)) { Text(word, style = textFont(22, W.HEAVY), color = Ink) }
    }
}

@Composable
private fun WordTile(word: String, modifier: Modifier = Modifier) {
    Text(word, style = textFont(18, W.HEAVY), color = Ink, modifier = modifier.card().padding(horizontal = 14.dp, vertical = 10.dp))
}

@Composable
private fun Words(play: BasicsPlay, options: List<String>, answer: Int) {
    Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
        options.forEachIndexed { i, word ->
            Choice(play, i, answer, Modifier.fillMaxWidth()) {
                Row(
                    Modifier.fillMaxWidth().padding(horizontal = 14.dp, vertical = 12.dp),
                    horizontalArrangement = Arrangement.spacedBy(12.dp), verticalAlignment = Alignment.CenterVertically,
                ) {
                    DiamondBadge("${i + 1}", if (play.picked == i) Sky else Cocoa, filled = play.picked == i)
                    Text(word, style = textFont(18, W.BOLD), color = Ink, modifier = Modifier.weight(1f))
                }
            }
        }
    }
}

/** The answers two to a row: figures, or pots of dye. `label` is what a screen reader says for a picture. */
@Composable
private fun Pairs(play: BasicsPlay, options: List<Int>, answer: Int, label: (Int) -> String?, content: @Composable (Int) -> Unit) {
    Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
        for (row in options.indices.chunked(2)) {
            Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                for (i in row) Choice(play, i, answer, Modifier.weight(1f), label(options[i])) { content(options[i]) }
                if (row.size == 1) Spacer(Modifier.weight(1f))
            }
        }
    }
}

/** One of the answers to tap. It is marked as soon as it is touched: green if right, red if not, and the right one shown. */
@Composable
private fun Choice(play: BasicsPlay, i: Int, answer: Int, modifier: Modifier = Modifier, label: String? = null, content: @Composable BoxScope.() -> Unit) {
    val shown = play.status != Status.ANSWERING
    val right = shown && i == answer
    val wrong = shown && play.picked == i && i != answer
    Box(
        modifier.alpha(if (shown && !right && !wrong) 0.55f else 1f)
            .card(selected = right || wrong, tint = if (right) Leaf else Coral)
            .tappable(enabled = !shown) { play.grade(i == answer, picked = i) }
            .then(if (label == null) Modifier else Modifier.semantics { contentDescription = label }),
        contentAlignment = Alignment.Center, content = content,
    )
}

private fun solution(ask: Basics.Ask, data: BasicsData): String = when (ask) {
    is Basics.Ask.Count -> Basics.word(ask.n, data.numbers)
    is Basics.Ask.Build -> Basics.word(ask.n, data.numbers)
    is Basics.Ask.Read -> "${ask.n}"
    is Basics.Ask.Paint -> meaning(data.colors[ask.color])
    is Basics.Ask.Name -> data.colors[ask.color].term
}

@Composable
private fun Footer(play: BasicsPlay, ask: Basics.Ask) {
    val status = play.status
    val wrong = status == Status.WRONG
    val background by animateColorAsState(
        when (status) { Status.WRONG -> CoralTint; Status.RIGHT -> LeafTint; Status.ANSWERING -> Paper.copy(alpha = 0f) }, label = "footer",
    )
    // The colour runs under the navigation bar; the buttons stay above it.
    Column(
        Modifier.fillMaxWidth().background(background).navigationBarsPadding().readable(560.dp).padding(horizontal = 20.dp, vertical = 12.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp),
    ) {
        if (status != Status.ANSWERING) {
            val ink = if (wrong) CoralShade else LeafShade
            Row(horizontalArrangement = Arrangement.spacedBy(12.dp), verticalAlignment = Alignment.Top) {
                FriendView(if (wrong) Clip.BonoboTryAgain else Clip.BonoboCorrect, 72.dp)
                Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(3.dp)) {
                    Text(if (wrong) L("Pas tout à fait", "Not quite") else "Malamu mingi !", style = displayFont(21), color = ink)
                    if (wrong) Text("${L("Réponse", "Answer")} : ${solution(ask, play.data)}", style = textFont(16, W.BOLD), color = ink)
                }
            }
            Listen(when (ask) {
                is Basics.Ask.Count -> play.data.numbers.entries[ask.n]
                is Basics.Ask.Read -> play.data.numbers.entries[ask.n]
                is Basics.Ask.Build -> play.data.numbers.entries[ask.n]
                is Basics.Ask.Paint -> play.data.colors[ask.color].recording
                is Basics.Ask.Name -> play.data.colors[ask.color].recording
            })
            ChunkyButton(L("Continuer", "Continue"), kind = if (wrong) Chunky.DANGER else Chunky.GREEN) { play.next() }
        } else if (ask is Basics.Ask.Build) {
            ChunkyButton(L("Vérifier", "Check"), kind = Chunky.GREEN, enabled = play.built.isNotEmpty()) { play.check(ask) }
        }
    }
}

// MARK: the end of a level

@Composable
private fun Done(play: BasicsPlay) {
    val total = play.asks.size
    val won = Basics.stars(play.mistakes, max(1, total))
    // The level after this one, among the numbers only.
    val following = Basics.levels.getOrNull(Basics.levels.indexOf(play.level) + 1)?.takeIf { !play.level.colours && !it.colours }
    Column(
        Modifier.fillMaxSize().systemBarsPadding().readable(560.dp),
        verticalArrangement = Arrangement.spacedBy(16.dp), horizontalAlignment = Alignment.CenterHorizontally,
    ) {
        Spacer(Modifier.weight(1f))
        Box(Modifier.fillMaxWidth().height(190.dp), contentAlignment = Alignment.Center) {
            if (won > 0) SunRays(Modifier.requiredSize(280.dp).alpha(0.55f))
            FriendView(if (won > 0) Clip.ElephantCompleted else Clip.BonoboTryAgain, 170.dp)
        }
        val score = "$won/3"
        Row(Modifier.clearAndSetSemantics { contentDescription = score }, horizontalArrangement = Arrangement.spacedBy(6.dp)) {
            for (i in 0 until 3) Star(46.dp, on = i < won)
        }
        Text(if (won > 0) "Malamu mingi !" else L("Encore un essai ?", "One more try?"), style = displayFont(32), color = Ink, textAlign = TextAlign.Center)
        Text(
            L("${total - play.mistakes} bonnes réponses sur $total", "${total - play.mistakes} right out of $total"),
            style = textFont(17, W.BOLD), color = Ink2, textAlign = TextAlign.Center,
        )
        KubaBand(Modifier.padding(horizontal = 20.dp), color = Cocoa, background = Sand, height = 12.dp)
        Spacer(Modifier.weight(1f))
        Column(
            Modifier.padding(start = 20.dp, end = 20.dp, bottom = 14.dp),
            verticalArrangement = Arrangement.spacedBy(10.dp), horizontalAlignment = Alignment.CenterHorizontally,
        ) {
            if (won > 0 && following != null) {
                ChunkyButton(L("Niveau suivant", "Next level"), kind = Chunky.GREEN) { play.level = following; play.phase = Phase.LEARN }
                ChunkyButton(L("Rejouer", "Play again"), kind = Chunky.OUTLINE) { play.start() }
            } else {
                ChunkyButton(L("Rejouer", "Play again"), kind = Chunky.GREEN) { play.start() }
            }
            Box(Modifier.defaultMinSize(minHeight = 44.dp).tappable { play.phase = Phase.HUB }.padding(horizontal = 12.dp), contentAlignment = Alignment.Center) {
                Text(L("Tous les niveaux", "All levels"), style = textFont(16, W.HEAVY), color = Sky)
            }
        }
    }
}
