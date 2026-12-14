package com.congolingo.loba.ui

import com.congolingo.loba.core.League
import android.annotation.SuppressLint
import android.content.Context
import android.content.Intent
import androidx.core.content.FileProvider
import com.congolingo.loba.core.PlayCheckpoint
import com.congolingo.loba.core.Basics
import com.congolingo.loba.core.BasicsData
import java.io.File
import android.util.Base64
import android.webkit.JavascriptInterface
import android.webkit.WebResourceRequest
import android.webkit.WebView
import android.webkit.WebViewClient
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
import androidx.compose.material3.Button
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.Text
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.dp
import androidx.compose.ui.viewinterop.AndroidView
import com.congolingo.loba.R
import com.congolingo.loba.core.AppStore
import com.congolingo.loba.core.Haptic
import com.congolingo.loba.core.Music
import com.congolingo.loba.core.L
import com.congolingo.loba.core.Rules
import com.congolingo.loba.core.Sfx
import com.congolingo.loba.core.Voice
import com.congolingo.loba.core.Word
import com.congolingo.loba.core.UiLang
import kotlinx.coroutines.delay
import org.json.JSONArray
import org.json.JSONObject

// Only unlocked course text is embedded. No account details, remote origins or file URLs.
private data class RiverWord(val code: String, val word: Word, val phrase: Boolean)

private fun riverPool(): List<RiverWord> {
    val state = AppStore.state
    return listOf("ln", "sw", state.lang).distinct().flatMap { code ->
        val units = AppStore.catalog.units(code)
        units.filterIndexed { i, _ -> Rules.unitUnlocked(state, units, i) }.flatMap { unit ->
            unit.words.map { RiverWord(code, it, false) } + unit.sentences.map {
                RiverWord(code, Word(it.answer, it.fr, it.en, it.audio), true)
            }
        }
    }
}

private val runnerKey get() = PlayCheckpoint.key(AppStore.learner?.email,AppStore.state.lang,"ituri-v1")
private val marketKey get() = PlayCheckpoint.key(AppStore.learner?.email,AppStore.state.lang,"market-v1")
private val heritageKey get() = PlayCheckpoint.key(AppStore.learner?.email,"cd","heritage-v1")
private val academyKey get() = PlayCheckpoint.key(AppStore.learner?.email,"ln","mandombe-v1")

private fun shareAcademyImage(context: Context, encoded: String) {
    val dir = File(context.cacheDir,"academy").apply { mkdirs() }
    dir.listFiles()?.filter { it.lastModified() < System.currentTimeMillis() - 86400000L }?.forEach { it.delete() }
    val image = File.createTempFile("Mandombe-", ".png",dir)
    image.writeBytes(Base64.decode(encoded, Base64.DEFAULT))
    val uri = FileProvider.getUriForFile(context,context.packageName + ".academy",image)
    val intent = Intent(Intent.ACTION_SEND).apply {
        type = "image/png"
        putExtra(Intent.EXTRA_STREAM, uri)
        addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
    }
    context.startActivity(Intent.createChooser(intent,null))
}

private fun wirePage(context: Context, riverWords: List<RiverWord>?, runner: Boolean, mandombe: Boolean, heritage: Boolean, market: BasicsData?): String {
    val state = AppStore.state
    val units = AppStore.units
    val open = units.filterIndexed { index, _ -> Rules.unitUnlocked(state, units, index) }
    val phrases = if (riverWords != null) emptyList() else open.flatMap { it.sentences }.map {
        JSONObject().put("prompt", it.prompt(state.ui)).put("answer", it.answer)
            .put("distractors", JSONArray(it.distractors))
    }
    val words = riverWords?.map {
        JSONObject().put("prompt", it.word.meaning(state.ui)).put("answer", it.word.term)
            .put("audio", it.word.audio != null).put("code", it.code).put("phrase", it.phrase)
    } ?: open.flatMap { it.words }.map {
        JSONObject().put("prompt", it.meaning(state.ui)).put("answer", it.term).put("audio", it.audio != null)
    }
    val data = JSONObject().put("fr", state.ui == UiLang.FR).put("still", Motion.still)
        .put("quiet", !state.sound || Music.mutedAll || (runner && !state.voice)).put("music",Music.on)
        .put("log", if (riverWords!=null) context.getSharedPreferences("river",0).getString("log","") else "")
        .put("code", state.lang).put("language", AppStore.language?.name(state.ui) ?: state.lang)
        .put("sentences", JSONArray(phrases)).put("words", JSONArray(words))
    fun encode(bytes: ByteArray) = Base64.encodeToString(bytes, Base64.NO_WRAP)
    val font = context.resources.openRawResource(R.raw.game_fredoka).use { encode(it.readBytes()) }
    if (runner) {
        data.put("runnerProgress",PlayCheckpoint.load(runnerKey)?.toString() ?: "{}")
        // Android can defer the scene callback while the opaque loading cover is up.
        // Also accept the Unity loader resolving and presenting two animation frames.
        return context.assets.open("kapi-run.html").bufferedReader().use { it.readText() }
            .replace("Math.min(devicePixelRatio,1.65)", "Math.min(devicePixelRatio,1.5,1440/Math.max(innerHeight,innerWidth))")
            .replace("canvas.focus()", "canvas.focus(); requestAnimationFrame(()=>requestAnimationFrame(()=>window.WiresAudio.postMessage('ready')))")
            .replace("__DECK__",encode(data.toString().toByteArray()))
    }
    if (riverWords != null) return context.assets.open("congo-river.html").bufferedReader().use { it.readText() }
        .replace("__DECK__", encode(data.toString().toByteArray())).replace("__FONT__", font)
    if (heritage) {
        fun asset(name: String) = context.assets.open(name).use { encode(it.readBytes()) }
        val progress = PlayCheckpoint.load(heritageKey)?.toString() ?: "{}"
        return context.assets.open("heritage.html").bufferedReader().use { it.readText() }
            .replace("__FR__", (state.ui == UiLang.FR).toString()).replace("__STILL__", Motion.still.toString())
            .replace("__FONT__",font).replace("__SAVE__",encode(progress.toByteArray()))
            .replace("__DATA__",asset("heritage.txt")).replace("__MAP__",asset("drc-map.json"))
            .replace("__ART__",(0..9).joinToString(",") { asset("voyage$it.jpg") })
    }
    val actor = context.assets.open("wires-kapi.png").use { encode(it.readBytes()) }
    if (market != null) {
        val items = JSONArray()
        for (n in 1..100) items.put(JSONObject().put("word",Basics.word(n,market.numbers)).put("audio",market.numbers.entries[n]?.audio != null))
        for (paint in market.colors) items.put(JSONObject().put("word",paint.term).put("audio",paint.recording?.audio != null)
            .put("hex",paint.hex).put("label",if (state.ui == UiLang.FR) paint.fr else paint.en))
        val progress = PlayCheckpoint.load(marketKey)?.toString() ?: "{}"
        return context.assets.open("market.html").bufferedReader().use { it.readText() }
            .replace("__DATA__",encode(items.toString().toByteArray())).replace("__SAVE__",encode(progress.toByteArray()))
            .replace("__FR__",(state.ui == UiLang.FR).toString()).replace("__STILL__",Motion.still.toString())
            .replace("__FONT__",font).replace("__ACTOR__",actor)
    }
    if (mandombe) {
        val media = JSONObject()
        for (key in listOf("kc_mbote","kc_matondo","kc_wapi","kc_awa","kc_kuna","kc_lobi","kc_mbisi","kc_moninga","kc_nasepeli","kc_nalembi","kc_zomi","kc_te","kc_nazali_malamu","kc_ozali_malamu","kc_loba_lisusu","kc_loba_malembe","kc_nayoki_te","kc_nakoya_lobi","kc_tikala_malamu","kc_kende_malamu","kc_nalembi_lelo","kc_nalingi_kosomba_mbisi","kc_tokende_kobina","book_sapatu_01","book_sapatu_03","book_sapatu_05","book_sapatu_06","book_mbula_01","book_mbula_02","book_mbula_03","book_mbula_06")) {
            val ext = if (key.startsWith("book_")) ".jpg" else ".wav"
            media.put(key, context.assets.open(key+ext).use { encode(it.readBytes()) })
        }
        val progress = PlayCheckpoint.load(academyKey)?.toString() ?: "{}"
        return context.assets.open("mandombe.html").bufferedReader().use { it.readText() }
        .replace("__PROGRESS__", encode(progress.toByteArray()))
        .replace("__MEDIA__", media.toString()).replace("__QUIET__", (!state.sound || Music.mutedAll).toString())
        .replace("__FR__", (state.ui == UiLang.FR).toString()).replace("__STILL__", Motion.still.toString())
        .replace("__FONT__", font).replace("__ACTOR__", actor)
    }
    return context.assets.open("word-wires.html").bufferedReader().use { it.readText() }
        .replace("__DECK__", encode(data.toString().toByteArray()))
        .replace("__FONT__", font).replace("__ACTOR__", actor)
}

// A single, one-way channel for local audio, haptics and dismissal.
private class WireCues(private val view: WebView, val receive: (String) -> Unit) {
    @JavascriptInterface fun postMessage(event: String) {
        view.post { if (view.isAttachedToWindow) receive(event) }
    }
}

@SuppressLint("SetJavaScriptEnabled")
@Composable
fun WordWires(gems:Boolean=false, river: Boolean = false, mandombe: Boolean = false, heritage: Boolean = false, market: BasicsData? = null, runner: Boolean = false, onClose: () -> Unit) {
    val gem = remember(gems) { if(gems) GemDeck() else null }
    var reply by remember { mutableStateOf<String?>(null) }
    reply?.let { RiverEcho(it) { reply=null } }
    val clips = remember(river, runner) {
        if (runner) {
            val code = AppStore.state.lang
            val data = Basics.bundled(code)?.withStudio(AppStore.units.flatMap { it.words })
            val numbers = if (data == null) emptyList() else (1..10).map { n ->
                RiverWord(code, Word(Basics.word(n,data.numbers),n.toString(),n.toString(),data.numbers.entries[n]?.audio),false)
            }
            riverPool().filter { it.code == code } + numbers
        } else if (river) riverPool() else null
    }
    DisposableEffect(river) { onDispose { if (gems || river || runner || market != null) Voice.stop() } }
    val close by rememberUpdatedState(onClose)
    var failed by remember { mutableStateOf(false) }
    var ready by remember { mutableStateOf(false) }
    LaunchedEffect(Unit) { Sfx.prepareWires() }
    LaunchedEffect(ready) {
        if (!ready) { delay(if (runner) 60000L else 10000L); failed = true }
    }
    Box(Modifier.fillMaxSize().background(Color(0xFFFFF6E6)).safeDrawingPadding(),
        contentAlignment = Alignment.Center) {
        // Mount after the full-screen slide. Chromium measures the visible rectangle
        // before rasterizing and can retain a clipped viewport if attached offscreen.
        var mounted by remember { mutableStateOf(Motion.still) }
        LaunchedEffect(Unit) { if (!mounted) { delay(330); mounted = true } }
        if (mounted && !failed) AndroidView(
            modifier = Modifier.fillMaxSize(),
            factory = { context ->
                WebView(context).apply {
                    // Wrap-content WebViews can resolve viewport units to zero inside Compose.
                    layoutParams = android.view.ViewGroup.LayoutParams(
                        android.view.ViewGroup.LayoutParams.MATCH_PARENT,
                        android.view.ViewGroup.LayoutParams.MATCH_PARENT)
                    isFocusableInTouchMode = true
                    setBackgroundColor(0xFFFFF6E6.toInt())
                    settings.apply {
                        allowFileAccess = false
                        allowContentAccess = false
                        blockNetworkLoads = true
                        javaScriptEnabled = true
                        domStorageEnabled = true
                    }
                    // Stream large offline pages directly to Chromium without a data URL.
                    val localPage = "https://appassets.androidplatform.net/activity.html"
                    val payload = java.util.concurrent.atomic.AtomicReference<ByteArray>()
                    webViewClient = object : WebViewClient() {
                        override fun shouldInterceptRequest(view: WebView, request: WebResourceRequest): android.webkit.WebResourceResponse {
                            val bytes = if (request.isForMainFrame && request.url.toString() == localPage)
                                payload.getAndSet(null) else null
                            return if (bytes != null) android.webkit.WebResourceResponse(
                                "text/html", "UTF-8", 200, "OK", mapOf("Cache-Control" to "no-store"), bytes.inputStream()
                            ) else android.webkit.WebResourceResponse("text/plain", "UTF-8", 403, "Forbidden", emptyMap(), null)
                        }
                        override fun shouldOverrideUrlLoading(view: WebView, request: WebResourceRequest) = true
                    }
                    if(gem!=null) addJavascriptInterface(WireCues(this) { raw ->
                        gem.receive(this,raw) { when(it) {
                            "ready" -> ready=true
                            "close" -> close()
                            "error" -> failed=true
                        } }
                    },"GemQuestHost")
                    else addJavascriptInterface(WireCues(this) { event ->
                        if (runner && event.startsWith("run{") && event.toByteArray().size < 262144) {
                            runCatching { PlayCheckpoint.save(runnerKey, JSONObject(event.drop(3))) }
                        } else if (market != null && event.startsWith("market{") && event.length < 16000) {
                            runCatching { PlayCheckpoint.save(marketKey, JSONObject(event.drop(6))) }
                        } else if (market != null && (event.startsWith("listen:") || event.startsWith("prompt:"))) {
                            event.drop(7).toIntOrNull()?.let { n ->
                                val word = if (n in 1..100) market.numbers.entries[n] else market.colors.getOrNull(n-101)?.recording
                                if (word?.audio != null) Voice.say(word, automatic = event.startsWith("prompt:"))
                            }
                        } else if (heritage && event.startsWith("heritage{") && event.length < 64000) {
                            runCatching { PlayCheckpoint.save(heritageKey, JSONObject(event.drop(8))) }
                        } else if (mandombe && event.startsWith("academy{") && event.length < 8192) {
                            runCatching { PlayCheckpoint.save(academyKey, JSONObject(event.drop(7))) }
                        } else if (mandombe && event.startsWith("card:") && event.length < 4000000) {
                            runCatching { shareAcademyImage(context,event.drop(5)) }
                                .onFailure { android.widget.Toast.makeText(context,L("Partage indisponible","Sharing unavailable"),android.widget.Toast.LENGTH_SHORT).show() }
                        } else if (river && event.startsWith("save{") && event.toByteArray().size < 8192) {
                            context.getSharedPreferences("river",0).edit().putString("log",event.drop(4)).apply()
                        } else if (river && event.startsWith("earned:")) {
                            event.drop(7).toIntOrNull()?.let { clips?.getOrNull(it) }?.takeIf { it.code==AppStore.state.lang }?.let { League.record("word",it.word.term) }
                        } else if (river && event.startsWith("reply")) {
                            reply=event.drop(5).take(60)
                        } else if (clips != null && (event.startsWith("hear") || event.startsWith("say"))) {
                            val automatic = event.startsWith("hear")
                            event.drop(if (automatic) 4 else 3).toIntOrNull()?.let { clips.getOrNull(it) }
                                ?.let { Voice.say(it.word, automatic = automatic) }
                        } else when (event) {
                            "stop" -> if (gems || river || runner || market != null) Voice.stop()
                            "paddle" -> if (river) { Haptic.tap(); Sfx.play(Sfx.Cue.RIVER_PADDLE) }
                            "rapids" -> if (river || runner) Haptic.thud()
                            "ready" -> ready = true
                            "close" -> close()
                            "error" -> failed = true
                            "win" -> {
                                League.record(when { runner->"runner"; river->"river"; heritage->"heritage"; mandombe->"academy"; market!=null->"market"; else->"wires" })
                                if(runner) PlayCheckpoint.load(runnerKey)?.optJSONArray("learned")?.let { it.optString(it.length()-1).takeIf(String::isNotBlank)?.let { term->League.record("word",term) } }
                                Haptic.success(); Sfx.play(Sfx.Cue.WIRE_WIN) }
                            "miss" -> { Haptic.error(); Sfx.play(Sfx.Cue.WIRE_MISS) }
                            "undo" -> { Haptic.tap(); Sfx.play(Sfx.Cue.WIRE_UNDO) }
                            "end" -> { Haptic.success(); Sfx.play(Sfx.Cue.WIRE_END) }
                            "hint" -> { Haptic.tap(); Sfx.play(Sfx.Cue.WIRE_HINT) }
                            "next" -> { Haptic.tap(); Sfx.play(Sfx.Cue.POP) }
                            else -> if (event.startsWith("tile")) {
                                val index = event.drop(4).toIntOrNull()
                                if (index != null && index in 0..8) {
                                    Haptic.tap()
                                    Sfx.play(Sfx.Cue.WIRE, index)
                                }
                            }
                        }
                    }, "WiresAudio")
                    runCatching { gem?.page(context) ?: wirePage(context, clips, runner, mandombe, heritage, market) }.onSuccess {
                        val diagnostic = """<script>
                        window.addEventListener('error',e=>console.error('GameError '+e.message+' '+e.lineno))
                        window.addEventListener('unhandledrejection',e=>console.error('GameReject '+e.reason))
                        setTimeout(()=>{const c=document.querySelector('canvas');console.log('GameSurface '+[innerWidth,innerHeight,document.visibilityState,c?.width,c?.height,c?.clientWidth,c?.clientHeight,document.body.innerText.length,document.hasFocus()])},6000)
                        </script>"""
                        val html = if (0 != (context.applicationInfo.flags and android.content.pm.ApplicationInfo.FLAG_DEBUGGABLE))
                            it.replaceFirst("</head>", diagnostic+"</head>") else it
                        val viewport = """<script>
                            (() => {
                              const fit = () => {
                                if (innerHeight > 0) document.documentElement.style.setProperty('--screen-h',innerHeight+'px')
                              }
                              fit()
                              addEventListener('resize',fit)
                              addEventListener('pageshow',fit)
                            })()
                        </script><style>
                            html {height:var(--screen-h,100vh)!important}
                            canvas#screen {height:var(--screen-h,100vh)!important}
                        </style>"""
                        payload.set(html.replace("100dvh", "var(--screen-h,100vh)")
                            .replaceFirst("</head>",viewport+"</head>").toByteArray())
                        post { if (isAttachedToWindow) {
                            requestFocus()
                            loadUrl(localPage)
                        } }
                    }.onFailure { post { failed = true } }
                }
            },
            update = { view -> view.keepScreenOn = runner && !ready },
            onRelease = { view ->
                view.removeJavascriptInterface("GemQuestHost")
                view.removeJavascriptInterface("WiresAudio")
                view.stopLoading()
                view.destroy()
            }
        )
        if (!ready && !failed && runner) {
            androidx.compose.foundation.Image(
                painter=androidx.compose.ui.res.painterResource(R.drawable.kapi_welcome),
                contentDescription="Kapi Run",contentScale=androidx.compose.ui.layout.ContentScale.Crop,
                modifier=Modifier.fillMaxSize())
            Column(Modifier.align(Alignment.BottomCenter).padding(20.dp),horizontalAlignment=Alignment.CenterHorizontally) {
                CircularProgressIndicator(color=Sun)
                Text(L("Entrée à Kinshasa…","Entering Kinshasa…"),color=Color.White,style=displayFont(20))
                Button(onClick={close()}) {Text(L("Retour","Back"))}
            }
        } else if (!ready || failed) Column(horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(20.dp)) {
            if (failed) Text(L("Le jeu n’a pas pu démarrer.", "The game couldn’t start."))
            else CircularProgressIndicator()
            Button(onClick = { close() }) { Text(L("Retour", "Back")) }
        }
    }
}

@SuppressLint("MissingPermission")
@Composable
private fun RiverEcho(prompt: String, onDone: () -> Unit) {
    val context = androidx.compose.ui.platform.LocalContext.current
    val owner = androidx.lifecycle.compose.LocalLifecycleOwner.current
    val path = remember { java.io.File(context.cacheDir, "river-"+java.util.UUID.randomUUID()+".m4a") }
    var recorder by remember { mutableStateOf<android.media.MediaRecorder?>(null) }
    var player by remember { mutableStateOf<android.media.MediaPlayer?>(null) }
    var failed by remember { mutableStateOf(false) }
    var playable by remember { mutableStateOf(false) }
    fun stop() {
        recorder?.let { r ->
            playable = runCatching { r.stop() }.isSuccess
            r.release()
            recorder = null
        }
    }
    fun record() {
        if (!owner.lifecycle.currentState.isAtLeast(androidx.lifecycle.Lifecycle.State.STARTED)) return
        player?.release()
        player = null
        failed = false
        playable = false
        @Suppress("DEPRECATION")
        val r = android.media.MediaRecorder()
        runCatching {
            r.setAudioSource(android.media.MediaRecorder.AudioSource.MIC)
            r.setOutputFormat(android.media.MediaRecorder.OutputFormat.MPEG_4)
            r.setAudioEncoder(android.media.MediaRecorder.AudioEncoder.AAC)
            r.setOutputFile(path.absolutePath)
            r.setMaxDuration(5000)
            r.prepare()
            r.start()
            recorder = r
        }.onFailure { r.release(); failed = true }
    }
    val ask = androidx.activity.compose.rememberLauncherForActivityResult(
        androidx.activity.result.contract.ActivityResultContracts.RequestPermission()
    ) { granted -> if (granted) record() else failed = true }
    LaunchedEffect(recorder) { if (recorder != null) { delay(4850); stop() } }
    DisposableEffect(owner) {
        Voice.stop()
        Music.practiceSpeech(true)
        val observer = androidx.lifecycle.LifecycleEventObserver { _, event ->
            if (event == androidx.lifecycle.Lifecycle.Event.ON_STOP) { stop(); player?.release(); player=null; onDone() }
        }
        owner.lifecycle.addObserver(observer)
        onDispose {
            owner.lifecycle.removeObserver(observer)
            stop()
            player?.release()
            path.delete()
            Music.practiceSpeech(false)
        }
    }
    androidx.compose.material3.AlertDialog(onDismissRequest=onDone,
        title={ Text(prompt) },
        text={ Column(verticalArrangement=Arrangement.spacedBy(12.dp)) {
            Text(L("Répète la phrase. Les 5 secondes restent sur ton appareil et sont effacées à la fermeture.",
                "Say it back. Your 5-second clip stays on this device and is deleted when you close this window."))
            if(failed) Text(L("Vérifie le micro et le son.", "Check microphone access and sound."))
            Button(onClick={ if (recorder!=null) stop() else ask.launch(android.Manifest.permission.RECORD_AUDIO) }) {
                Text(if(recorder!=null) L("Arrêter","Stop") else L("Enregistrer","Record"))
            }
            if (playable) Button(onClick={
                player?.release()
                player=null
                if (Music.mutedAll) failed=true else {
                    val p=android.media.MediaPlayer()
                    runCatching { p.setDataSource(path.absolutePath); p.prepare(); p.start(); player=p }.onFailure { p.release(); failed=true }
                }
            }) { Text(L("Écouter","Play my reply")) }
        } },
        confirmButton={ Button(onClick=onDone) { Text(L("Fermer","Done")) } })
}
