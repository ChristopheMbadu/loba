package com.congolingo.loba.ui

import android.Manifest
import android.annotation.SuppressLint
import android.content.pm.PackageManager
import android.graphics.BitmapFactory
import android.media.*
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.core.content.ContextCompat
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.LifecycleEventObserver
import androidx.lifecycle.compose.LocalLifecycleOwner
import com.congolingo.loba.core.Api
import com.congolingo.loba.core.AppStore
import com.congolingo.loba.core.Grading
import com.congolingo.loba.core.Haptic
import com.congolingo.loba.core.L
import com.congolingo.loba.core.Music
import com.congolingo.loba.core.Sfx
import com.congolingo.loba.core.Voice
import com.congolingo.loba.core.Word
import kotlinx.coroutines.*
import okhttp3.Call
import okhttp3.MediaType.Companion.toMediaType
import okhttp3.Request
import okhttp3.RequestBody.Companion.toRequestBody
import org.json.JSONObject
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicBoolean
import kotlin.math.abs

private val violet = Color(0xff5824bf)
private val gold = Color(0xffffdb69)
private val sky = Brush.linearGradient(listOf(Color(0xff321474), violet, Color(0xff8151ec)))
private val speechTitle get() = L("Parle avec Kapi", "Speak with Kapi")
private const val rate = 16000
private const val capacity = rate * 2 * 8
private enum class Turn { READY, PERMISSION, RECORDING, PREVIEW, WAITING, RESULT }
private val speechClient by lazy {
    Api.client.newBuilder().followRedirects(false).retryOnConnectionFailure(false)
        .callTimeout(155, TimeUnit.SECONDS).readTimeout(150, TimeUnit.SECONDS).build()
}

// Only invoked after runtime permission. A small block bounds the delay before release.
@SuppressLint("MissingPermission")
private suspend fun recordClip(stop: AtomicBoolean, meter: (Int, Float) -> Unit): ByteArray = withContext(Dispatchers.IO) {
    val mono = AudioFormat.CHANNEL_IN_MONO
    val pcm = AudioFormat.ENCODING_PCM_16BIT
    val min = AudioRecord.getMinBufferSize(rate, mono, pcm)
    check(min > 0)
    val audio = AudioRecord(MediaRecorder.AudioSource.MIC, rate, mono, pcm, maxOf(min, 6400))
    try {
        check(audio.state == AudioRecord.STATE_INITIALIZED)
        val bytes = ByteArray(capacity)
        var offset = 0
        audio.startRecording()
        check(audio.recordingState == AudioRecord.RECORDSTATE_RECORDING)
        while (!stop.get() && offset < capacity) {
            ensureActive()
            val n = audio.read(bytes, offset, minOf(1600, capacity - offset))
            check(n > 0 && n % 2 == 0)
            var peak = 0
            for (i in offset until offset + n step 2) {
                peak = maxOf(peak, abs((bytes[i].toInt() and 255) or (bytes[i + 1].toInt() shl 8)))
            }
            offset += n
            withContext(Dispatchers.Main) { meter(maxOf(1, 8 - offset / (rate * 2)), (peak / 8500f).coerceAtMost(1f)) }
        }
        bytes.copyOf(offset)
    } finally {
        if (audio.recordingState == AudioRecord.RECORDSTATE_RECORDING) runCatching { audio.stop() }
        audio.release()
    }
}

private class RoundAudio(private val scope: CoroutineScope) {
    var step by mutableStateOf(Turn.READY)
    var online by mutableStateOf(false)
    suspend fun checkService() {
        val body = Api.fetch(Api.url("/api/learn/speech")) ?: return
        if (step == Turn.READY) online = runCatching { JSONObject(String(body, Charsets.UTF_8)).optBoolean("available") }.getOrDefault(false)
    }
    var note by mutableStateOf("")
    var heard by mutableStateOf("")
    var seconds by mutableIntStateOf(8)
    var level by mutableFloatStateOf(0f)
    private var recording: Job? = null
    private var upload: Job? = null
    private var call: Call? = null
    private var pcm: ByteArray? = null
    private var stop = AtomicBoolean()
    private var track: AudioTrack? = null

    fun silence() {
        Voice.stop()
        track?.release()
        track = null
    }
    fun reset() {
        stop.set(true)
        recording?.cancel()
        upload?.cancel()
        call?.cancel()
        call = null
        silence()
        pcm = null
        seconds = 8
        level = 0f
        step = Turn.READY
        note = ""
        heard = ""
    }
    fun record() {
        reset()
        val flag = AtomicBoolean().also { stop = it }
        step = Turn.RECORDING
        recording = scope.launch {
            try {
                val bytes = recordClip(flag) { left, value -> seconds = left; level = value }
                level = 0f
                if (bytes.size < 8000) {
                    step = Turn.READY
                    note = L("Parle un peu plus longtemps.", "Try a longer recording.")
                } else {
                    pcm = bytes
                    step = Turn.PREVIEW
                }
            } catch (e: CancellationException) { throw e }
            catch (_: Exception) {
                step = Turn.READY
                level = 0f
                note = L("Micro indisponible.", "Microphone unavailable.")
            }
        }
    }
    fun finish() { stop.set(true) }
    fun play(example: Word? = null) {
        silence()
        note = ""
        if (Music.mutedAll) { note = L("Active le son.", "Turn on sound."); return }
        if (example != null) { Voice.say(example); return }
        val bytes = pcm ?: return
        try {
            val player = AudioTrack.Builder()
                .setAudioAttributes(AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_MEDIA).setContentType(AudioAttributes.CONTENT_TYPE_SPEECH).build())
                .setAudioFormat(AudioFormat.Builder().setSampleRate(rate).setChannelMask(AudioFormat.CHANNEL_OUT_MONO).setEncoding(AudioFormat.ENCODING_PCM_16BIT).build())
                .setTransferMode(AudioTrack.MODE_STATIC).setBufferSizeInBytes(bytes.size).build()
            track = player
            check(player.write(bytes, 0, bytes.size) == bytes.size)
            player.play()
        } catch (_: Exception) { silence(); note = L("Lecture indisponible.", "Audio unavailable.") }
    }
    fun send(expected: String) {
        val clip = pcm ?: return
        if (!online || step != Turn.PREVIEW) return
        silence()
        note = ""
        step = Turn.WAITING
        val request = Request.Builder().url(Api.url("/api/learn/speech")).header("Origin", Api.origin)
            .post(clip.toRequestBody("application/octet-stream".toMediaType())).build()
        val task = speechClient.newCall(request)
        call = task
        upload = scope.launch {
            try {
                val (status, text) = withContext(Dispatchers.IO) {
                    task.execute().use { res ->
                        res.code to if (res.code == 200) JSONObject(res.body!!.string()).getString("text").trim() else ""
                    }
                }
                call = null
                when (status) {
                    200 -> {
                        heard = text
                        step = Turn.RESULT
                        if (matches(expected)) { Haptic.success(); Sfx.play(Sfx.Cue.CORRECT) }
                        return@launch
                    }
                    429 -> note = L("Reviens dans 15 minutes.", "Try again in 15 minutes.")
                    401 -> note = L("Reconnecte-toi pour continuer.", "Sign in again to continue.")
                    else -> error("Speech unavailable")
                }
            } catch (e: CancellationException) { throw e }
            catch (_: Exception) {
                ensureActive()
                note = L("Kapi est indisponible. Réessaie dans un instant.", "Kapi is unavailable. Try again in a moment.")
            }
            step = Turn.PREVIEW
        }
    }
    fun matches(term: String) = heard.isNotBlank() && Grading.normalize(heard) == Grading.normalize(term)
}

@Composable internal fun LivePortrait(modifier: Modifier) {
    val context = LocalContext.current
    val image = remember {
        context.assets.open("kapi-splash/kapi-wave-portrait.png").use {
            BitmapFactory.decodeStream(it, null, BitmapFactory.Options().apply { inSampleSize = 2 })!!.asImageBitmap()
        }
    }
    Image(image, null, modifier)
}

@Composable private fun SpeakButton(label: String, icon: ImageVector, hot: Boolean = false, action: () -> Unit) {
    Button(action, Modifier.fillMaxWidth().heightIn(min = 58.dp), shape = RoundedCornerShape(18.dp),
        colors = ButtonDefaults.buttonColors(containerColor = if (hot) Color(0xffc33158) else violet, contentColor = Color.White)) {
        Icon(icon, null)
        Spacer(Modifier.width(9.dp))
        Text(label, style = displayFont(20), textAlign = TextAlign.Center)
    }
}

@Composable fun SpeakWithKapi(pool: List<Word>, close: () -> Unit) {
    val context = LocalContext.current
    val scope = rememberCoroutineScope()
    val mic = remember { RoundAudio(scope) }
    val lifecycle = LocalLifecycleOwner.current.lifecycle
    val words = remember { pool.filter { it.audio != null }.distinctBy { Grading.normalize(it.term) }.shuffled().take(3) }
    var index by remember { mutableIntStateOf(0) }
    var matched by remember { mutableIntStateOf(0) }
    var attempts by remember { mutableIntStateOf(0) }
    LaunchedEffect(mic) { mic.checkService() }
    val word = words.getOrNull(index)
    val permission = rememberLauncherForActivityResult(ActivityResultContracts.RequestPermission()) { granted ->
        if (mic.step == Turn.PERMISSION) {
            if (granted) mic.record() else {
                mic.step = Turn.READY
                mic.note = L("Autorise le micro dans les paramètres.", "Allow microphone access in Settings.")
            }
        }
    }
    fun start() {
        if (ContextCompat.checkSelfPermission(context, Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED) mic.record()
        else { mic.reset(); mic.step = Turn.PERMISSION; permission.launch(Manifest.permission.RECORD_AUDIO) }
    }
    DisposableEffect(lifecycle) {
        Music.practiceSpeech(true)
        val observer = LifecycleEventObserver { _, event ->
            if (event == Lifecycle.Event.ON_STOP || (event == Lifecycle.Event.ON_PAUSE && mic.step == Turn.RECORDING)) mic.reset()
        }
        lifecycle.addObserver(observer)
        onDispose { lifecycle.removeObserver(observer); mic.reset(); Music.practiceSpeech(false) }
    }
    val pulse by animateFloatAsState(mic.level, label = "Voice level")
    Column(Modifier.fillMaxSize().background(sky).safeDrawingPadding().verticalScroll(rememberScrollState())
        .readable(560.dp).padding(20.dp), horizontalAlignment = Alignment.CenterHorizontally) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Text(speechTitle, style = displayFont(24), color = Color.White, modifier = Modifier.weight(1f))
            IconButton(close, Modifier.background(Color.White.copy(.15f), CircleShape)) {
                Icon(Icons.Rounded.Close, L("Fermer", "Close"), tint = Color.White)
            }
        }
        Row(Modifier.padding(vertical = 12.dp), horizontalArrangement = Arrangement.spacedBy(6.dp), verticalAlignment = Alignment.CenterVertically) {
            words.indices.forEach { i ->
                Spacer(Modifier.weight(1f).height(6.dp).background(if (i < index) gold else Color.White.copy(if (i == index) 1f else .25f), CircleShape))
            }
            Text("${minOf(index + 1, words.size)}/${words.size}", style = textFont(15, W.HEAVY), color = Color.White)
        }
        Box(Modifier.fillMaxWidth().height(198.dp).clipToBounds(), contentAlignment = Alignment.Center) {
            repeat(3) {
                Spacer(Modifier.requiredSize((165 + it * 50 + pulse * 46).dp).border(1.5.dp, Color.White.copy(.22f), CircleShape))
            }
            Icon(Icons.Rounded.AutoAwesome, null, Modifier.offset(x = (-105).dp, y = (-45).dp).size(30.dp), tint = gold)
            LivePortrait(Modifier.requiredSize(216.dp, 324.dp).offset(y = 51.dp))
        }
        Column(Modifier.offset(y = (-20).dp).fillMaxWidth().background(Color.White, RoundedCornerShape(28.dp)).padding(20.dp),
            horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(12.dp)) {
            if (word == null) {
                Text(L("Défi terminé !", "Round complete!"), style = displayFont(27), color = Ink)
                Text(if (attempts > 0) L("Phrases reconnues", "Matched phrases") + " · $matched/$attempts"
                    else L("Phrases travaillées", "Phrases practised") + " · ${words.size}", style = textFont(18), color = Ink)
                SpeakButton(L("Terminer", "Done"), Icons.Rounded.Check, action = close)
            } else {
                val correct = mic.matches(word.term)
                Text(word.term, style = displayFont(33), color = Ink, textAlign = TextAlign.Center)
                Text(word.meaning(AppStore.state.ui), style = textFont(18), color = Muted, textAlign = TextAlign.Center)
                TextButton({ mic.play(word) }, enabled = mic.step in listOf(Turn.READY, Turn.PREVIEW, Turn.RESULT)) {
                    Icon(Icons.Rounded.VolumeUp, null)
                    Text(L(" Écouter", " Listen"), style = textFont(16, W.HEAVY))
                }
                if (mic.note.isNotEmpty()) Text(mic.note, style = textFont(15), color = Ink, textAlign = TextAlign.Center)
                if (mic.step == Turn.RESULT) {
                    val message = when {
                        correct -> L("Malamu ! Même phrase.", "Malamu! Your words matched.")
                        mic.heard.isEmpty() -> L("Je n’ai pas bien entendu.", "I couldn’t hear you clearly.")
                        else -> L("Kapi a entendu", "Kapi heard")
                    }
                    Text(message + if (mic.heard.isEmpty()) "" else "\n“${mic.heard}”", style = textFont(18, W.HEAVY),
                        textAlign = TextAlign.Center, color = Ink, modifier = Modifier.fillMaxWidth()
                            .background(if (correct) Color(0xffcbf6dd) else Color(0xfffff0cd), RoundedCornerShape(16.dp)).padding(14.dp))
                }
                if (mic.step == Turn.PREVIEW || mic.step == Turn.RESULT) {
                    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceEvenly) {
                        TextButton({ mic.play() }, Modifier.weight(1f)) { Text(L("▶ Ma voix", "▶ My voice"), style = textFont(15, W.HEAVY)) }
                        TextButton({ start() }, Modifier.weight(1f)) { Text(L("↻ Réessayer", "↻ Try again"), style = textFont(15, W.HEAVY)) }
                    }
                }
                when (mic.step) {
                    Turn.READY -> SpeakButton(L("À toi de parler", "Tap to speak"), Icons.Rounded.Mic) { start() }
                    Turn.RECORDING -> SpeakButton(L("Arrêter", "Stop") + " · ${mic.seconds}s", Icons.Rounded.Stop, true) { mic.finish() }
                    Turn.PERMISSION, Turn.WAITING -> {
                        CircularProgressIndicator(color = violet)
                        Text(if (mic.step == Turn.WAITING) L("Kapi écoute…", "Kapi is listening…") else L("Micro…", "Microphone…"), style = textFont(16), color = Ink)
                    }
                    Turn.PREVIEW, Turn.RESULT -> if (mic.step == Turn.PREVIEW && mic.online && mic.note.isEmpty()) {
                        SpeakButton(L("Envoyer à Kapi", "Send to Kapi"), Icons.Rounded.GraphicEq) { mic.send(word.term) }
                    } else SpeakButton(if (index + 1 == words.size) L("Terminer", "Finish") else L("Phrase suivante", "Next phrase"), Icons.Rounded.ArrowForward) {
                        if (mic.step == Turn.RESULT) attempts++
                        if (correct) { matched++; com.congolingo.loba.core.League.record("voice"); com.congolingo.loba.core.League.record("word",word.term) }
                        mic.reset()
                        index++
                    }
                }
                Text(if (!mic.online) L("8 s maximum. Compare ta voix au modèle. Ton enregistrement reste sur cet appareil.", "Up to 8 seconds. Compare your voice with the example. Your recording stays on this device.")
                    else if (mic.step == Turn.RESULT) L("Kapi compare les mots entendus. La reconnaissance peut se tromper.", "Kapi compares the words it heard. Recognition can make mistakes.")
                    else L("8 s maximum. Réécoute avant d’envoyer ton extrait pour transcription.", "Up to 8 seconds. Replay before sending your clip for transcription."),
                    style = textFont(14), textAlign = TextAlign.Center, color = Muted)
            }
        }
    }
}
