package com.congolingo.loba.ui

import android.graphics.BitmapFactory
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.os.SystemClock
import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.*
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.compose.LocalLifecycleOwner
import androidx.lifecycle.compose.currentStateAsState
import com.congolingo.loba.R
import com.congolingo.loba.core.*
import kotlinx.coroutines.*

@Composable
internal fun KapiMotion(clip: KapiClip, modifier: Modifier = Modifier) {
    val active = LocalLifecycleOwner.current.lifecycle.currentStateAsState().value.isAtLeast(Lifecycle.State.RESUMED)
    val audible = clip == KapiClip.ELONGA && AppStore.state.sound && !Music.mutedAll
    val still = Motion.still
    var position by rememberSaveable(clip) { mutableIntStateOf(0) }
    val current = remember(clip) { mutableStateOf<ImageBitmap?>(null) }
    LaunchedEffect(clip, active, audible, still) {
        if (!active) return@LaunchedEffect
        val reel = withContext(Dispatchers.IO) {
            runCatching {
                val bytes = appContext.assets.open("kapi-splash/${clip.filename}.frames").use { it.readBytes() }
                KapiReel(bytes, clip)
            }.getOrNull()
        }
        suspend fun decode(i: Int) = withContext(Dispatchers.Default) {
            if (reel == null) {
                val fallback = if (clip == KapiClip.MBOTE) "wave" else "jump"
                appContext.assets.open("kapi-splash/kapi-splash-$fallback.png").use { BitmapFactory.decodeStream(it) }?.asImageBitmap()
            } else BitmapFactory.decodeByteArray(reel.bytes, reel.offset(i), reel.length(i))?.asImageBitmap()
        }
        if (still || reel == null || position >= clip.totalFrames) {
            current.value = decode(if (still) clip.poster else (position - 1).coerceAtLeast(0) % clip.frames)
            return@LaunchedEffect
        }
        val base = position
        var index = base
        var origin = 0L
        val audio = if (audible) MediaPlayer() else null
        try {
            val ready = if (audio == null) false else withContext(Dispatchers.IO) {
                runCatching {
                    audio.setAudioAttributes(AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_GAME)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION).build())
                    appContext.resources.openRawResourceFd(R.raw.kapi_elonga).use {
                        audio.setDataSource(it.fileDescriptor, it.startOffset, it.length)
                    }
                    audio.prepare()
                    if (base > 0) audio.seekTo(base * 1000 / 30)
                }.isSuccess
            }
            // Decode off the UI thread. Skip overdue samples rather than slowing down the music.
            while (index < clip.totalFrames && isActive) {
                val next = decode(index % clip.frames) ?: break
                if (index == base) {
                    origin = SystemClock.uptimeMillis()
                    if (ready && audio != null) {
                        Music.celebrating(true)
                        runCatching { audio.start() }
                    }
                } else {
                    delay(origin + (index - base) * 1000L / 30 - SystemClock.uptimeMillis())
                }
                current.value = next
                position = index + 1
                index = maxOf(position, base + ((SystemClock.uptimeMillis() - origin) * 30 / 1000).toInt())
            }
            position = clip.totalFrames
            delay(origin + (clip.totalFrames - base) * 1000L / 30 - SystemClock.uptimeMillis())
        } finally {
            audio?.release()
            if (audio != null) Music.celebrating(false)
        }
    }
    Box(modifier.aspectRatio(2f / 3), contentAlignment = Alignment.Center) {
        current.value?.let { Image(it, null, Modifier.fillMaxSize(), filterQuality = FilterQuality.Medium) }
    }
}

@Composable
internal fun ElongaResult(achievement: Rules.Celebration, reward: Rules.Reward, accuracy: Int, combo: Int, done: () -> Unit) {
    val title = when (achievement) {
        Rules.Celebration.UNIT -> L("Unité terminée !", "Unit complete!")
        Rules.Celebration.WEEK -> L("Objectif de la semaine atteint !", "Weekly milestone!")
        Rules.Celebration.PERFECT -> L("Sans faute !", "Perfect lesson!")
    }
    LaunchedEffect(Unit) { Haptic.success() }
    Box(Modifier.fillMaxSize().background(Color(0xFF210C55))) {
        RiverSky()
        Box(Modifier.fillMaxSize().background(Brush.verticalGradient(listOf(Color.Black.copy(.42f), Color.Transparent, Color(0xDE210C55)))))
        Column(Modifier.fillMaxSize().systemBarsPadding().readable(520.dp), horizontalAlignment = Alignment.CenterHorizontally) {
            BoxWithConstraints(Modifier.weight(1f).fillMaxWidth()) {
                val h = minOf(maxWidth * 1.28f, maxHeight - (if (reward.streakExtended) 266.dp else 225.dp), 484.dp).coerceAtLeast(208.dp)
                Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState()).heightIn(min = maxHeight).padding(20.dp, 10.dp),
                    horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(8.dp, Alignment.CenterVertically)) {
                    Text("Elonga !", style = displayFont(48), color = Color(0xFFFFDC69), textAlign = TextAlign.Center)
                    Text(title, style = displayFont(24), color = Color.White, textAlign = TextAlign.Center)
                    Box(Modifier.height(h).aspectRatio(2f / 3), contentAlignment = Alignment.BottomCenter) {
                        Canvas(Modifier.padding(bottom = h * .045f).width(h * .42f).height(h * .036f)) {
                            drawOval(Color.Black.copy(.26f))
                        }
                        KapiMotion(KapiClip.ELONGA, Modifier.fillMaxSize())
                    }
                    Column(Modifier.fillMaxWidth().background(Color(0xFFFFFAF1), RoundedCornerShape(26.dp)).padding(8.dp, 15.dp),
                        horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(12.dp)) {
                        Row(Modifier.fillMaxWidth()) {
                            ElongaScore("bolt", "+${reward.xp}", "XP")
                            ElongaScore("target", "$accuracy%", L("Précision", "Accuracy"))
                            if (reward.gems > 0) ElongaScore("gem", "+${reward.gems}", L("Gemmes", "Gems"))
                            else ElongaScore("drum", "×$combo", "Ngoma")
                        }
                        if (reward.streakExtended) {
                            val days = Rules.visibleStreak(AppStore.state, AppStore.today)
                            Row(Modifier.background(Color(0xFFFFE29A), CircleShape).padding(16.dp, 6.dp),
                                verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                                Art("flame", 20.dp)
                                Text(L(if (days == 1) "Série de 1 jour" else "Série de $days jours", "$days-day streak"),
                                    style = textFont(17, W.HEAVY), color = Color(0xFF271946))
                            }
                        }
                    }
                }
            }
            ChunkyButton(L("Continuer", "Continue"), Modifier.padding(20.dp, 12.dp), kind = Chunky.GREEN, onClick = done)
        }
    }
}

@Composable
private fun RowScope.ElongaScore(art: String, value: String, caption: String) {
    Column(Modifier.weight(1f), horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(3.dp)) {
        if (art == "drum") NgomaDrum(28.dp, 0) else Art(art, 28.dp)
        Text(value, style = displayFont(27), color = Color(0xFF271946), textAlign = TextAlign.Center)
        Text(caption, style = textFont(14, W.BOLD), color = Color(0xFF645780), textAlign = TextAlign.Center)
    }
}
