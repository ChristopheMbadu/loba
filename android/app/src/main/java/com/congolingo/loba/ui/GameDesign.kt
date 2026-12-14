package com.congolingo.loba.ui

import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.selection.selectableGroup
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import com.congolingo.loba.core.Haptic

internal val Dusk = hexColor("351863")
internal val NightEdge = hexColor("21103F")
internal val Grape = hexColor("512B92")
internal val Mango = hexColor("FFD55C")
internal val MangoEdge = hexColor("D77B21")
internal val CreamInk = hexColor("FFF6D9")

internal fun Modifier.gameTile(tone: TileTone, radius: Dp = 22.dp, depth: Dp = 4.dp): Modifier {
    val shape = RoundedCornerShape(radius)
    return padding(bottom = depth).drawBehind {
        drawRoundRect(tone.edge, topLeft = Offset(0f,depth.toPx()),size = size,cornerRadius = CornerRadius(radius.toPx()))
    }.background(tone.surface,shape).border(1.2.dp,tone.edge,shape)
}

@Composable
internal fun GameArt(id: Int, modifier: Modifier = Modifier) {
    Image(painterResource(id), null, modifier.aspectRatio(160f / 88f))
}

@Composable
internal fun GameHeading(title: String, detail: String = "") {
    Row(Modifier.fillMaxWidth(),verticalAlignment = Alignment.CenterVertically) {
        Text(title,Modifier.weight(1f).semantics { heading() },style = displayFont(32),color = Ink)
        if (detail.isNotEmpty()) Text(detail,style = textFont(14,W.HEAVY),color = Ink2)
    }
}

@Composable
internal fun GameScene(modifier: Modifier = Modifier, content: @Composable BoxScope.() -> Unit) {
    val shape = RoundedCornerShape(26.dp)
    Box(modifier.fillMaxWidth().gameTile(TileTone.DUSK,26.dp).clip(shape),contentAlignment = Alignment.CenterStart) {
        Box(Modifier.matchParentSize()) {
            RiverSky()
            Box(Modifier.fillMaxSize().background(Brush.horizontalGradient(
                listOf(NightEdge, Dusk.copy(alpha=.93f),Dusk.copy(alpha=.29f)))))
        }
        content()
    }
}

@Composable
internal fun RewardScene(title: String, detail: String, art: Int) {
    GameScene {
        Row(Modifier.fillMaxWidth().heightIn(min=124.dp),verticalAlignment = Alignment.CenterVertically) {
            Column(Modifier.weight(1f).padding(start=18.dp,top=18.dp,bottom=18.dp),
                verticalArrangement = Arrangement.spacedBy(5.dp)) {
                Text(title,style=displayFont(29),color=CreamInk)
                Text(detail,style=textFont(15,W.HEAVY),color=Color.White)
            }
            Box(Modifier.weight(1f),contentAlignment=Alignment.Center) { GameArt(art,Modifier.widthIn(max=210.dp)) }
        }
    }
}

@Composable
internal fun GameSwitch(names: List<String>, selected: Int, onPick: (Int) -> Unit) {
    Box(Modifier.fillMaxWidth()) {
        Box(Modifier.align(Alignment.BottomCenter).fillMaxWidth().height(2.dp).background(Line,CircleShape))
        Row(Modifier.selectableGroup().height(IntrinsicSize.Min)) {
            names.forEachIndexed { i, name ->
                val active = selected == i
                Box(Modifier.weight(1f).fillMaxHeight().heightIn(min=44.dp)
                    .selectable(active,role=Role.Tab) { if (!active) { Haptic.tap(); onPick(i) } },
                    contentAlignment = Alignment.Center) {
                    Text(name,Modifier.padding(vertical=10.dp),style=textFont(16,W.HEAVY),
                        color=if (active) Grape else Ink2,textAlign=TextAlign.Center)
                    if (active) Box(Modifier.align(Alignment.BottomCenter).fillMaxWidth().height(4.dp).background(Grape,CircleShape))
                }
            }
        }
    }
}

@Composable
internal fun GameIntro(art: Int, title: String, detail: String, tone: TileTone) {
    Row(Modifier.fillMaxWidth().gameTile(tone).padding(start=16.dp,end=6.dp,top=16.dp,bottom=16.dp),
        verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.spacedBy(6.dp)) {
        Column(Modifier.weight(1f),verticalArrangement=Arrangement.spacedBy(4.dp)) {
            Text(title,Modifier.semantics { heading() },style=displayFont(24),color=Ink)
            Text(detail,style=textFont(15,W.BOLD),color=Ink2)
        }
        GameArt(art,Modifier.width(106.dp))
    }
}
