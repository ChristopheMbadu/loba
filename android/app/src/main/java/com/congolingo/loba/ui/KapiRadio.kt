package com.congolingo.loba.ui

import android.graphics.BitmapFactory
import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.rounded.VolumeUp
import androidx.compose.material.icons.rounded.*
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.*
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.rotate
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.compose.LocalLifecycleOwner
import androidx.lifecycle.compose.currentStateAsState
import com.congolingo.loba.core.*
import kotlinx.coroutines.delay

private val ink = Color(0xFF241540)
private val gold = Color(0xFFFFD260)
private val cream = Color(0xFFFFF7E7)
private val mint = Color(0xFF84F1CF)

@Composable
internal fun RiverSky() {
    val sky = remember {
        appContext.assets.open("radio/kinshasa.png").use { requireNotNull(BitmapFactory.decodeStream(it)).asImageBitmap() }
    }
    Image(sky,null,Modifier.fillMaxSize(),contentScale=ContentScale.Crop)
}

@Composable
private fun RadioRecord(playing: Boolean, modifier: Modifier) {
    val time = rememberAmbient(paused = !playing)
    Canvas(modifier) {
        val radius = size.minDimension / 2
        rotate((time.value * 120).toFloat()) {
            val deep = Color(0xFF130A28)
            val glint = Color(0xFF50416F)
            drawCircle(Brush.sweepGradient(listOf(deep,glint,deep,deep,glint,deep)))
            for (i in 1..7) drawCircle(Color.White.copy(alpha=.15f),radius*(1-i*.07f),style=Stroke(1.dp.toPx()*.6f))
            drawCircle(gold,radius*.46f)
            drawCircle(Color(0xFFE65452),radius*.38f)
            drawCircle(ink,radius*.1f)
            drawCircle(Color.White.copy(alpha=.26f),radius,style=Stroke(1.dp.toPx()))
        }
    }
}

@Composable
internal fun RadioBanner(mix: RadioMix, modifier: Modifier = Modifier, play: () -> Unit) {
    val shape = RoundedCornerShape(26.dp)
    Row(modifier.padding(bottom=4.dp).drawBehind {
        drawRoundRect(ink,topLeft=Offset(0f,4.dp.toPx()),cornerRadius=androidx.compose.ui.geometry.CornerRadius(26.dp.toPx()))
    }.background(gold,shape).border(2.dp,ink,shape).clip(shape).clickable(onClick=play).padding(horizontal=16.dp,vertical=12.dp),
        horizontalArrangement=Arrangement.spacedBy(12.dp),verticalAlignment=Alignment.CenterVertically) {
        RadioRecord(false,Modifier.size(48.dp))
        Column(Modifier.weight(1f)) {
            Text("Kapi Radio",color=ink,style=displayFont(23))
            Text(when {
                mix.finished -> L("Réécouter le mix","Replay today’s mix")
                mix.turn > 0 -> L("Reprendre le mix","Resume your mix")
                else -> L("3 mots du jour","Your 3 words today")
            },color=ink,style=textFont(14,W.HEAVY))
        }
        Icon(Icons.Rounded.PlayArrow,null,Modifier.size(42.dp).background(ink,CircleShape).padding(7.dp),tint=Color.White)
    }
}

@Composable
internal fun KapiRadio(initial: RadioMix, owner: String, close: () -> Unit) {
    val mix = remember { initial }
    // Keep the visible question fixed until the learner continues. The draft already
    // contains the response if Android terminates the activity during feedback.
    var position by remember { mutableIntStateOf(mix.turn) }
    val target = remember(position) { mix.target }
    val options = remember(position) { mix.order }
    var choice by remember(position) { mutableStateOf<Int?>(null) }
    var playing by remember { mutableStateOf(false) }
    var failed by remember { mutableStateOf(false) }
    var serial by remember { mutableIntStateOf(0) }
    val active = LocalLifecycleOwner.current.lifecycle.currentStateAsState().value.isAtLeast(Lifecycle.State.RESUMED)
    val reverse = position >= 3
    fun stop() { serial++; playing=false; Voice.stop() }
    fun audible(w: Word) = mix.clip(w) != null || w.audio != null
    fun speak(w: Word, auto: Boolean = false) {
        stop()
        if (auto && (!AppStore.state.voice || Music.mutedAll)) return
        val id = serial
        failed = false
        playing = true
        Voice.say(w, automatic=auto,localClip=mix.clip(w)) { success ->
            if (id == serial) { playing=false; failed = !success }
        }
    }
    LaunchedEffect(AppStore.radioKey) { if (owner != AppStore.radioKey) close() }
    LaunchedEffect(active) { if (!active) stop() }
    LaunchedEffect(position, choice, active) {
        if (target != null && reverse && choice != null && active && audible(mix.words[target])) {
            delay(380)
            if (!playing) speak(mix.words[target],true)
        }
    }
    LaunchedEffect(position,active) {
        delay(280)
        if (target != null && !reverse && choice == null && !playing && active && audible(mix.words[target]))
            speak(mix.words[target],true)
    }
    DisposableEffect(Unit) { onDispose { stop() } }
    Box(Modifier.fillMaxSize().background(ink)) {
        RiverSky()
        Box(Modifier.fillMaxSize().background(Brush.verticalGradient(listOf(Color.Black.copy(alpha=.16f),Color(0x40251059),Color(0xFF190935)))))
        Column(Modifier.fillMaxSize().systemBarsPadding().readable(540.dp).padding(horizontal=20.dp).padding(bottom=12.dp),
            horizontalAlignment=Alignment.CenterHorizontally,verticalArrangement=Arrangement.spacedBy(8.dp)) {
            Row(Modifier.fillMaxWidth(),verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.SpaceBetween) {
                Icon(Icons.Rounded.Close,L("Fermer","Close"),Modifier.size(46.dp).background(Color.White.copy(alpha=.14f),CircleShape)
                    .clip(CircleShape).clickable(onClick=close).padding(12.dp),tint=Color.White)
                Text("Kapi Radio",style=displayFont(25),color=Color.White)
                Icon(Icons.Rounded.GraphicEq,null,Modifier.width(46.dp).height(26.dp),tint=gold)
            }
            key(position) {
                Column(Modifier.weight(1f).fillMaxWidth().verticalScroll(rememberScrollState()).padding(vertical=10.dp),
                    horizontalAlignment=Alignment.CenterHorizontally,verticalArrangement=Arrangement.spacedBy(16.dp)) {
                    if (target != null) {
                        val word = mix.words[target]
                        Text(if (reverse) L("RAPPEL","REMIX")+"  /  0${position-2}" else L("PISTE","TRACK")+"  0${position+1}  /  03",
                            color=mint,style=textFont(13,W.HEAVY),letterSpacing=1.8.sp)
                        Row(Modifier.width(136.dp),horizontalArrangement=Arrangement.spacedBy(6.dp)) {
                            repeat(3) { i -> Box(Modifier.weight(1f).height(5.dp).background(
                                if (i < position) mint else if (i == target) gold else Color.White.copy(alpha=.23f),CircleShape)) }
                        }
                        val hear = audible(word) && (!reverse || choice != null)
                        Box(Modifier.size(134.dp).clip(CircleShape).clickable(enabled=hear) { speak(word) },contentAlignment=Alignment.Center) {
                            RadioRecord(playing,Modifier.fillMaxSize())
                            if (hear) Icon(if (playing) Icons.Rounded.GraphicEq else Icons.AutoMirrored.Rounded.VolumeUp,L("Réécouter","Play again"),
                                Modifier.size(48.dp).background(gold,CircleShape).padding(11.dp),tint=ink)
                        }
                        Text(if (reverse) word.meaning(mix.ui) else word.term,style=displayFont(36),color=Color.White,textAlign=TextAlign.Center)
                        if (failed) Text(L("Audio indisponible. Continue avec le texte.","Audio unavailable. You can still read along."),style=textFont(15),color=Color.White)
                        Column(Modifier.fillMaxWidth().background(cream,RoundedCornerShape(28.dp)).padding(17.dp),
                            horizontalAlignment=Alignment.CenterHorizontally,verticalArrangement=Arrangement.spacedBy(10.dp)) {
                            Text(if (reverse) L("Comment le dire ?","How do you say it?") else L("Qu’est-ce que ça veut dire ?","What does it mean?"),
                                color=ink,style=textFont(18,W.HEAVY),textAlign=TextAlign.Center)
                            options.forEach { i ->
                                val correct = choice != null && i == target
                                val wrong = choice == i && i != target
                                val shape = RoundedCornerShape(18.dp)
                                Row(Modifier.fillMaxWidth().heightIn(min=56.dp).background(if (correct) mint else if (wrong) Color(0xFFFFC4BB) else Color.White,shape)
                                    .border(1.6.dp,ink.copy(alpha=.18f),shape).clip(shape).clickable(enabled=choice==null) {
                                        if (choice == null && mix.turn == position && mix.answer(i)) {
                                            stop()
                                            AppStore.keepRadio(mix,owner)
                                            choice = i
                                            if (i == target) { Haptic.success(); Sfx.play(Sfx.Cue.CORRECT, position + 1) }
                                            else { Haptic.error(); Sfx.play(Sfx.Cue.WRONG) }
                                        }
                                    }.padding(15.dp),verticalAlignment=Alignment.CenterVertically) {
                                    Text(if (reverse) mix.words[i].term else mix.words[i].meaning(mix.ui),
                                        Modifier.weight(1f),style=textFont(18,W.HEAVY),color=ink)
                                    Icon(when { correct -> Icons.Rounded.CheckCircle; wrong -> Icons.Rounded.Cancel
                                        else -> Icons.Rounded.RadioButtonUnchecked },when { correct -> L("Correct","Correct"); wrong -> L("Incorrect","Incorrect"); else -> null },tint=ink)
                                }
                            }
                            if (choice != null) Text(when {
                                choice == target -> if (reverse) L("Retrouvé !","You got it back!") else L("Bien joué !","You got it!")
                                reverse -> L("À revoir ensemble.","Keep this one for review.")
                                else -> L("Ce mot reviendra à l’envers.","This word will come back in reverse.")
                            },color=ink,style=textFont(15,W.HEAVY),textAlign=TextAlign.Center)
                        }
                    } else {
                        RadioRecord(playing,Modifier.size(126.dp))
                        Text(L("Mix terminé !","Mix complete!"),style=displayFont(34),color=Color.White)
                        Text(L("${mix.firstPass}/3 du premier coup","${mix.firstPass}/3 on the first try") +
                            (if (mix.rescued > 0) L(" · ${mix.rescued} rattrapé(s)"," · ${mix.rescued} recovered") else ""),
                            style=textFont(17,W.HEAVY),color=Color.White)
                        mix.earned?.let { Text(L("Aujourd’hui +$it XP","Today +$it XP"),color=gold,style=displayFont(23)) }
                        mix.words.forEach { w ->
                            Row(Modifier.fillMaxWidth().background(cream,RoundedCornerShape(20.dp)).clickable(enabled=audible(w)) { speak(w) }.padding(16.dp),
                                verticalAlignment=Alignment.CenterVertically) {
                                Column(Modifier.weight(1f)) {
                                    Text(w.term,style=displayFont(22),color=ink)
                                    Text(w.meaning(mix.ui),style=textFont(16),color=ink)
                                }
                                if (audible(w)) Icon(Icons.AutoMirrored.Rounded.VolumeUp,null,tint=ink)
                            }
                        }
                    }
                }
            }
            if (target == null) ChunkyButton(L("Terminer","Done"),onClick=close)
            else if (choice != null) ChunkyButton(if (mix.finished) L("Mes résultats","See results") else L("Continuer","Continue")) {
                stop(); failed=false; position=mix.turn
            }
        }
    }
}
