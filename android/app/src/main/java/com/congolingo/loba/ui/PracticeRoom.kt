package com.congolingo.loba.ui

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsPressedAsState
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.selection.selectableGroup
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.*
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.draw.rotate
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import com.congolingo.loba.core.Haptic
import com.congolingo.loba.core.L
import com.congolingo.loba.core.RadioMix
import kotlin.math.abs
import kotlin.math.sin

internal enum class TileTone(val surface: Color, val edge: Color) {
    MINT(Color(0xFFC6F2DB), Color(0xFF74C7A2)),
    BLUE(Color(0xFFCBEAFE), Color(0xFF85C2E9)),
    GOLD(Color(0xFFFFE4B4), Color(0xFFF1B062)),
    LILAC(Color(0xFFE5DAFF), Color(0xFFBAA0E8)),
    PEACH(Color(0xFFFFD9C9), Color(0xFFEA9C88)),
    IVORY(Color(0xFFFFFCF6), Line),
    DUSK(Dusk, NightEdge),
}

internal data class PracticeItem(
    val art: Int, val tone: TileTone, val title: String, val detail: String,
    val enabled: Boolean = true, val stars: Int = 0, val start: () -> Unit,
)

private enum class Shelf { GAMES, VOICE, WORDS }

@Composable
internal fun PracticeRoom(
    games: List<PracticeItem>, audio: List<PracticeItem>, words: List<PracticeItem>,
    canCall: Boolean, mix: RadioMix?, playRadio: () -> Unit,
) {
    var shelf by rememberSaveable { mutableStateOf(Shelf.GAMES) }
    val large = LocalDensity.current.fontScale > 1.25f
    // A lone listening drill belongs with the other word drills.
    val shelves = if (audio.size > 1) Shelf.entries else listOf(Shelf.GAMES, Shelf.WORDS)
    val current = if (shelf in shelves) shelf else Shelf.WORDS
    Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState()).readable(600.dp)
        .padding(start=18.dp, end=18.dp, top=14.dp, bottom=38.dp),
        verticalArrangement=Arrangement.spacedBy(15.dp)) {
        Row(Modifier.fillMaxWidth(), verticalAlignment=Alignment.CenterVertically) {
            Text(L("Pratique","Practice"), Modifier.weight(1f).semantics { heading() }, style=displayFont(32), color=Ink)
            Art("heart",18.dp)
            Spacer(Modifier.width(5.dp))
            Text(L("Aucun cœur perdu","No hearts lost"), Modifier.weight(0.9f,fill=false),
                style=textFont(14,W.HEAVY), color=Ink2, textAlign=TextAlign.End)
        }
        LeagueEntry()
        if (mix != null) PracticeFeature(mix,playRadio)
        Row(Modifier.fillMaxWidth().selectableGroup().drawBehind {
            drawLine(Line, Offset(0f,size.height), Offset(size.width,size.height), 2.dp.toPx())
        },verticalAlignment=Alignment.CenterVertically) {
            for (choice in shelves) {
                val selected = choice == current
                val title = when (choice) {
                    Shelf.GAMES -> L("Jeux","Games")
                    Shelf.VOICE -> if (canCall) L("Voix et écoute","Listen & speak") else L("Écoute","Listening")
                    Shelf.WORDS -> L("Mes mots","My words")
                }
                Box(Modifier.weight(if (choice == Shelf.VOICE) 1.31f else 1f)
                    .selectable(selected=selected,role=Role.Tab) {
                        if (!selected) { Haptic.tap(); shelf=choice }
                    }.heightIn(min=48.dp).drawBehind {
                        if (selected) drawRoundRect(Color(0xFF5930A0),Offset(0f,size.height-3.dp.toPx()),
                            Size(size.width,4.dp.toPx()),CornerRadius(2.dp.toPx()))
                    }.padding(vertical=7.dp), contentAlignment=Alignment.Center) {
                    Text(title, style=textFont(16,W.HEAVY), color=if (selected) Color(0xFF462584) else Ink2,
                        textAlign=TextAlign.Center)
                }
            }
        }
        val items = when (current) {
            Shelf.GAMES -> games
            Shelf.VOICE -> audio
            Shelf.WORDS -> if (audio.size > 1) words else words + audio
        }
        for (row in items.chunked(if (large || current==Shelf.WORDS) 1 else 2)) {
            if (row.size == 1) PracticeTile(row.first(), wide=true, detail=true, modifier=Modifier.fillMaxWidth())
            else Row(Modifier.fillMaxWidth().height(IntrinsicSize.Min),horizontalArrangement=Arrangement.spacedBy(14.dp)) {
                for (item in row) PracticeTile(item,wide=false,detail=current == Shelf.VOICE,
                    modifier=Modifier.weight(1f).fillMaxHeight())
            }
        }
    }
}

@Composable
private fun Modifier.gameButton(radius: Dp, edge: Color, enabled: Boolean = true, press: () -> Unit): Modifier {
    val interaction = remember { MutableInteractionSource() }
    val down by interaction.collectIsPressedAsState()
    val shift = if (down && !Motion.still) 3.dp else 0.dp
    return this.alpha(if (enabled) 1f else 0.73f)
        .drawBehind { drawRoundRect(edge,Offset(0f,4.dp.toPx()),size,CornerRadius(radius.toPx())) }
        .offset(y=shift).clip(RoundedCornerShape(radius))
        .clickable(interactionSource=interaction,indication=null,enabled=enabled,role=Role.Button) {
            Haptic.tap()
            press()
        }
}

@Composable
private fun PracticeTile(item: PracticeItem, wide: Boolean, detail: Boolean, modifier: Modifier) {
    val radius = 22.dp
    Box(modifier.gameButton(radius,item.tone.edge,item.enabled,item.start).background(item.tone.surface)
        .border(1.5.dp,item.tone.edge.copy(alpha=0.8f),RoundedCornerShape(radius))) {
        if (wide) {
            Row(Modifier.fillMaxWidth().heightIn(min=108.dp).padding(start=6.dp,end=16.dp,top=16.dp,bottom=16.dp),
                verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.spacedBy(8.dp)) {
                Image(painterResource(item.art), null, Modifier.width(if (LocalDensity.current.fontScale > 1.25f) 70.dp else 100.dp).aspectRatio(160f/88f))
                Column(Modifier.weight(1f), verticalArrangement=Arrangement.spacedBy(4.dp)) {
                    Text(item.title,style=displayFont(19),color=Ink)
                    Text(item.detail,style=textFont(14,W.BOLD),color=Ink2)
                }
                Icon(if (item.enabled) Icons.Rounded.ChevronRight else Icons.Rounded.Lock,null,Modifier.size(22.dp),tint=Ink)
            }
        } else {
            Column(Modifier.fillMaxWidth().padding(start=7.dp,end=7.dp,top=9.dp,bottom=13.dp),
                horizontalAlignment=Alignment.CenterHorizontally,verticalArrangement=Arrangement.spacedBy(3.dp)) {
                Image(painterResource(item.art),null,Modifier.widthIn(max=if (detail) 128.dp else 177.dp)
                    .fillMaxWidth().aspectRatio(160f/88f))
                Text(item.title,style=displayFont(19),color=Ink,textAlign=TextAlign.Center)
                if (detail) Text(item.detail,style=textFont(14,W.BOLD),color=Ink2,textAlign=TextAlign.Center)
            }
            if (!item.enabled) Icon(Icons.Rounded.Lock,null,Modifier.align(Alignment.TopEnd).padding(10.dp).size(16.dp),tint=Ink2)
        }
        if (item.stars > 0) {
            Row(Modifier.align(Alignment.TopEnd).padding(5.dp).background(Paper,CircleShape)
                .padding(horizontal=6.dp,vertical=3.dp),verticalAlignment=Alignment.CenterVertically) {
                Art("star",15.dp)
                Text(" ${item.stars}",style=textFont(13,W.BLACK),color=Ink)
            }
        }
    }
}

// Android features the daily radio set. Never show a shortcut to a game that isn't installed.
@Composable
private fun PracticeFeature(mix: RadioMix, play: () -> Unit) {
    val deep = Color(0xFF291552)
    val line = when {
        mix.finished -> L("Réécouter le mix","Replay today’s mix")
        mix.turn > 0 -> L("Reprendre le mix","Resume your mix")
        else -> L("Les 3 mots du jour","Today’s 3 words")
    }
    Box(Modifier.fillMaxWidth().heightIn(min=168.dp).gameButton(26.dp,deep,press=play)
        .border(1.5.dp,deep,RoundedCornerShape(26.dp)),contentAlignment=Alignment.CenterStart) {
        BoxWithConstraints(Modifier.matchParentSize()) {
            RiverSky()
            Box(Modifier.fillMaxSize().background(Brush.horizontalGradient(0.01f to deep,
                0.34f to Color(0xF235176D),0.74f to Color.Transparent)))
            val portrait = minOf(maxWidth * 0.5f,maxHeight * 0.99f)
            val height = portrait * 1.5f
            val y = maxOf(maxHeight*0.075f,maxHeight - portrait*1.25f) + (height-maxHeight)/2
            Box(Modifier.align(Alignment.CenterEnd).fillMaxWidth(0.5f).fillMaxHeight(),contentAlignment=Alignment.Center) {
                LivePortrait(Modifier.requiredSize(portrait,height).offset(y=y))
            }
            Icon(Icons.Rounded.MusicNote,null,Modifier.offset(maxWidth*0.49f,maxHeight*0.42f)
                .rotate(-17f).size(22.dp),tint=Color(0xFFFFDB5B))
            val clock = rememberAmbient()
            Canvas(Modifier.align(Alignment.BottomEnd).fillMaxWidth(.55f).height(37.dp)
                .offset(x=8.dp,y=8.dp).rotate(-3f)) {
                val r=CornerRadius(10.dp.toPx())
                drawRoundRect(Brush.verticalGradient(listOf(Color(0xFFB17CF5),Color(0xFF623596),deep)),cornerRadius=r)
                for (fraction in listOf(.2f,.8f)) {
                    val cx=size.width*fraction
                    for ((width,tint) in listOf(.35f to Color(0xFFFFCF59), .32f to deep, .13f to Color(0xFFFF7065))) {
                        val disc=Size(size.width*width, size.height*width*1.55f)
                        drawOval(tint,Offset(cx-disc.width/2,size.height*.42f-disc.height/2),disc)
                    }
                }
                val time=clock.value*5.86
                for (i in -3..3) {
                    val bar=4.dp.toPx()+10.dp.toPx()*abs(sin(time+i*.79)).toFloat()
                    drawRoundRect(if (i%2==0) Color(0xFFFFE275) else Color(0xFF6DFBD4),
                        Offset(size.width*.5f+5.dp.toPx()*i,size.height*.63f-bar),
                        Size(3.dp.toPx(),bar),CornerRadius(2.dp.toPx()))
                }
            }
        }
        Column(Modifier.fillMaxWidth(0.5f).padding(start=18.dp,top=18.dp,bottom=18.dp),
            verticalArrangement=Arrangement.spacedBy(5.dp)) {
            Text("Kapi Radio",style=displayFont(28),color=Color(0xFFFFF6D9))
            Text(line,style=textFont(15,W.BOLD),color=Color.White)
            Spacer(Modifier.height(4.dp))
            Row(Modifier.background(Color(0xFFFFD55C),CircleShape).heightIn(min=40.dp).padding(horizontal=18.dp),
                horizontalArrangement=Arrangement.spacedBy(6.dp),verticalAlignment=Alignment.CenterVertically) {
                Icon(Icons.Rounded.PlayArrow,null,Modifier.size(20.dp),tint=deep)
                Text(L("Jouer","Play"),style=displayFont(18),color=deep)
            }
        }
    }
}
