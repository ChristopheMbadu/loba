package com.congolingo.loba.ui

import android.Manifest
import android.annotation.SuppressLint
import android.content.Context
import android.content.pm.PackageManager
import android.media.*
import android.util.AtomicFile
import android.util.Base64
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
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
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.core.content.ContextCompat
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.LifecycleEventObserver
import androidx.lifecycle.compose.LocalLifecycleOwner
import com.congolingo.loba.core.Api
import com.congolingo.loba.core.L
import com.congolingo.loba.core.Music
import com.congolingo.loba.core.Sfx
import com.congolingo.loba.core.Voice
import com.congolingo.loba.core.Word
import kotlinx.coroutines.*
import okhttp3.MediaType.Companion.toMediaType
import okhttp3.Request
import okhttp3.RequestBody.Companion.toRequestBody
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.security.MessageDigest
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicBoolean
import kotlin.math.abs

private const val endpoint = "/api/learn/kapi"
private val kapiClient by lazy {
    Api.client.newBuilder().followRedirects(false).retryOnConnectionFailure(false)
        .callTimeout(145,TimeUnit.SECONDS).readTimeout(143,TimeUnit.SECONDS).build()
}
private class ServiceError(val status: Int): Exception()
private suspend fun kapiRequest(input: JSONObject? = null, audio: ByteArray? = null): JSONObject {
    val url = if (audio != null) "/api/learn/speech?mode=call" else endpoint
    val builder = Request.Builder().url(Api.url(url)).header("Cache-Control","no-store")
    if (input != null || audio != null) {
        val body = audio?.toRequestBody("application/octet-stream".toMediaType()) ?:
            requireNotNull(input).toString().toRequestBody("application/json".toMediaType())
        builder.header("Origin",Api.origin).post(body)
    }
    val http = kapiClient.newCall(builder.build())
    if (input == null && audio == null) http.timeout().timeout(8,TimeUnit.SECONDS)
    return suspendCancellableCoroutine { cont ->
        cont.invokeOnCancellation { http.cancel() }
        http.enqueue(object : okhttp3.Callback {
            override fun onFailure(call: okhttp3.Call, e: java.io.IOException) {
                if (cont.isActive) cont.resumeWith(Result.failure(e))
            }
            override fun onResponse(call: okhttp3.Call, response: okhttp3.Response) {
                val result = runCatching {
                    response.use {
                        if (it.code != 200) throw ServiceError(it.code)
                        val data = requireNotNull(it.body).byteStream().buffered().use { stream ->
                            val out = java.io.ByteArrayOutputStream()
                            val block = ByteArray(8192)
                            while (true) {
                                val n = stream.read(block)
                                if (n < 0) break
                                check(out.size()+n <= 1_650_000)
                                out.write(block,0,n)
                            }
                            out.toByteArray()
                        }
                        JSONObject(String(data,Charsets.UTF_8))
                    }
                }
                if (cont.isActive) cont.resumeWith(result)
            }
        })
    }
}
internal suspend fun kapiEnabled(): Boolean = try { kapiRequest().optBoolean("available") }
catch (e: CancellationException) { throw e } catch (_: Exception) { false }

internal fun storyFile(context: Context, email: String): File {
    val key = MessageDigest.getInstance("SHA-256").digest(email.lowercase().toByteArray()).joinToString("") { "%02x".format(it) }
    return File(context.noBackupFilesDir,"kapi-$key.json")
}
private fun JSONObject.lines(): List<String> {
    val lines = getJSONArray("lines")
    return List(lines.length()) { lines.getString(it) }
}
internal fun checkedPage(p: JSONObject, index: Int, mode: String): JSONObject {
    val total = if (mode == "chat") 7 else 5
    require(p.getInt("step")==index && p.getInt("total")==total && index in 1..total)
    require(p.isNull("cursor") == (index == total))
    require(p.lines().size in 1..4 && p.getString("audio").length in 120..1600000)
    if(index!=total) require(p.optString("cursor").isNotBlank())
    val starts=p.getJSONArray("starts")
    require(starts.length()==0 || starts.length()==p.lines().size)
    for(i in 0 until starts.length()) {
        val t=starts.getDouble(i)
        require(t.isFinite() && t>=0 && (i==0 || t>=starts.getDouble(i-1)))
    }
    return p
}
private fun savedStory(file: File): JSONObject? = runCatching {
    require(file.length() in 1L..9000000L)
    val data = JSONObject(String(AtomicFile(file).readFully(),Charsets.UTF_8))
    val pages = data.getJSONArray("pages")
    val mode = data.getString("mode")
    require(mode in listOf("story","listen") && pages.length() in 1..5)
    for (i in 0 until pages.length()) checkedPage(pages.getJSONObject(i),i+1,mode)
    data
}.getOrNull()

@SuppressLint("MissingPermission")
private suspend fun hearVoice(): ByteArray = withContext(Dispatchers.IO) {
    val format = AudioFormat.ENCODING_PCM_16BIT
    val channel = AudioFormat.CHANNEL_IN_MONO
    val min = AudioRecord.getMinBufferSize(16000,channel,format)
    check(min > 0)
    val mic = AudioRecord(MediaRecorder.AudioSource.MIC,16000,channel,format,maxOf(min,6400))
    try {
        val data = ByteArray(256000)
        var offset = 0
        var voiced = 0
        var last = 0
        mic.startRecording()
        check(mic.recordingState == AudioRecord.RECORDSTATE_RECORDING)
        while (offset < data.size) {
            ensureActive()
            val n = mic.read(data,offset,minOf(1600,data.size-offset))
            check(n > 0 && n%2==0)
            var peak = 0
            for (i in offset until offset+n step 2) {
                peak = maxOf(peak,abs((data[i].toInt() and 255) or (data[i+1].toInt() shl 8)))
            }
            offset += n
            if (peak > 680) { voiced++; last=offset }
            if (voiced>=3 && offset-last>=25600) break
        }
        if (voiced<3 || offset<8000) throw ServiceError(204)
        data.copyOf(offset)
    } finally {
        runCatching { mic.stop() }
        mic.release()
    }
}

private enum class Stage { SETUP, WRITING, PLAYING, LISTENING, TRANSCRIBING, PAUSED, DONE }
private class LiveSession(val context: Context, val scope: CoroutineScope, val file: File) {
    var stage by mutableStateOf(Stage.SETUP)
    var enabled by mutableStateOf(false)
    var mode by mutableStateOf("chat")
    var topic by mutableStateOf("kinshasa")
    var level by mutableStateOf("starter")
    var idea by mutableStateOf("")
    var review by mutableStateOf("")
    var heard by mutableStateOf("")
    var translated by mutableStateOf(false)
    var hints by mutableStateOf(false)
    var replay by mutableStateOf(false)
    var slow by mutableStateOf(false)
    var error by mutableStateOf("")
    var page by mutableStateOf<JSONObject?>(null)
    var saved by mutableStateOf<JSONObject?>(null)
    var sentence by mutableIntStateOf(-1)
    val pages = mutableStateListOf<JSONObject>()
    val active get() = stage !in listOf(Stage.SETUP,Stage.PAUSED,Stage.DONE)
    private var pending: String? = null
    private var task: Job? = null
    private var playback: MediaPlayer? = null
    fun stop() {
        task?.cancel()
        task=null
        playback?.let { runCatching { it.stop() } }
        sentence = -1
    }
    fun pause() { if (active) { stop(); stage=Stage.PAUSED } }
    fun finish() { stop(); stage=Stage.DONE; error="" }
    fun clear() {
        stop()
        error=""; review=""; heard=""; pending=null; page=null; pages.clear()
        replay=false; translated=false; hints=false; idea=""; stage=Stage.SETUP
    }
    fun restore(book: JSONObject) {
        clear()
        mode=book.getString("mode"); topic=book.getString("topic"); level=book.getString("level")
        val list=book.getJSONArray("pages")
        for (i in 0 until list.length()) pages.add(list.getJSONObject(i))
        page=pages.last()
    }
    fun save() {
        if (mode=="chat" || pages.isEmpty()) return
        val book=JSONObject().put("mode",mode).put("topic",topic).put("level",level).put("pages",JSONArray(pages.toList()))
        scope.launch {
            try {
                withContext(Dispatchers.IO) {
                    val atomic=AtomicFile(file)
                    val stream=atomic.startWrite()
                    try { stream.write(book.toString().toByteArray()); atomic.finishWrite(stream) }
                    catch (e:Exception) { atomic.failWrite(stream); throw e }
                }
                saved=book
                error=L("Histoire enregistrée","Story saved")
            } catch (e:CancellationException) { throw e }
            catch (_:Exception) { error=L("Enregistrement impossible","Could not save the story") }
        }
    }
    private suspend fun play(p:JSONObject) {
        currentCoroutineContext().ensureActive()
        check(!Music.mutedAll && context.getSystemService(AudioManager::class.java).getStreamVolume(AudioManager.STREAM_MUSIC)>0)
        page=p
        val bytes=Base64.decode(p.getString("audio"),Base64.DEFAULT)
        val player=MediaPlayer()
        playback=player
        try {
            player.setDataSource(object:MediaDataSource() {
                override fun getSize()=bytes.size.toLong()
                override fun close() {}
                override fun readAt(position:Long,buffer:ByteArray,offset:Int,size:Int):Int {
                    if (position<0 || position>=bytes.size) return -1
                    val n=minOf(size,bytes.size-position.toInt())
                    bytes.copyInto(buffer,offset,position.toInt(),position.toInt()+n)
                    return n
                }
            })
            player.prepare()
            val ended=AtomicBoolean()
            val failed=AtomicBoolean()
            player.setOnCompletionListener { ended.set(true) }
            player.setOnErrorListener { _,_,_ -> failed.set(true); true }
            val times=p.getJSONArray("starts")
            stage=Stage.PLAYING
            player.start()
            if (slow) player.playbackParams=player.playbackParams.setSpeed(0.8f)
            withTimeout(90000) {
                while (!ended.get()) {
                    delay(55)
                    check(!failed.get() && !Music.mutedAll)
                    val position=player.currentPosition/1000.0
                    sentence=(0 until times.length()).lastOrNull { times.getDouble(it)<=position } ?: -1
                }
            }
        } finally {
            player.release()
            if (playback === player) { playback=null; sentence = -1 }
        }
    }
    fun run(replayPages: List<JSONObject>? = null) {
        if (!enabled && replayPages == null) return
        val prev=task
        stop()
        replay=replayPages!=null
        error=""
        stage=Stage.WRITING
        task=scope.launch {
            try {
                prev?.join()
                if (Music.mutedAll || context.getSystemService(AudioManager::class.java).getStreamVolume(AudioManager.STREAM_MUSIC)==0)
                    throw ServiceError(460)
                if (replayPages!=null) {
                    for (item in replayPages) play(item)
                    stage=Stage.DONE
                    return@launch
                }
                while (isActive) {
                    if (pages.isEmpty() || pending!=null) {
                        stage=Stage.WRITING
                        val body=JSONObject().put("consent",true)
                        if (pages.isEmpty()) body.put("mode",mode).put("topic",topic).put("ui",L("fr","en"))
                            .put("level",level).put("idea",idea).put("review",review)
                        else body.put("reply",pending).put("cursor",pages.last().getString("cursor"))
                        val next=checkedPage(kapiRequest(input=body),pages.size+1,mode)
                        ensureActive()
                        pages.add(next); pending=null; hints=false
                    }
                    val last=pages.last()
                    play(last)
                    if (last.isNull("cursor")) { stage=Stage.DONE; break }
                    delay(300)
                    if (mode=="listen") { pending=""; continue }
                    stage=Stage.LISTENING
                    val audio=hearVoice()
                    ensureActive()
                    stage=Stage.TRANSCRIBING
                    val transcript=kapiRequest(audio=audio)
                    val answer=transcript.optString("text").trim()
                    if (answer.isEmpty() || answer.length>320 || transcript.optString("provider")!="meta") throw ServiceError(204)
                    heard=answer
                    when (answer.lowercase().trimEnd('.','!','?')) {
                        "loba lisusu" -> continue
                        "loba malembe" -> { slow=true; continue }
                        else -> pending=answer
                    }
                }
            } catch (_:TimeoutCancellationException) { stage=Stage.PAUSED; error=L("Lecture interrompue","Playback stopped") }
            catch(e:CancellationException) { throw e }
            catch(e:Exception) {
                if (!isActive) return@launch
                stage=Stage.PAUSED
                error=when ((e as? ServiceError)?.status) {
                    204 -> L("Je n’ai pas entendu. Réessaie.","I didn’t catch that. Try again.")
                    401 -> L("Reconnecte-toi.","Sign in again.")
                    410 -> L("Signet expiré. Réécoute les pages enregistrées.","Bookmark expired. Replay the saved pages.")
                    422 -> { pending=null; L("Change de sujet.","Try another topic.") }
                    429 -> L("Réessaie dans 15 minutes.","Try again in 15 minutes.")
                    460 -> L("Active le son et monte le volume.","Turn sound on and raise the volume.")
                    else -> L("Session interrompue. Vérifie le son et le réseau.","Session paused. Check audio and connection.")
                }
            }
        }
    }
}

@Composable private fun KapiChoices(items:List<Pair<String,String>>,value:String,choose:(String)->Unit) {
    Column(verticalArrangement=Arrangement.spacedBy(6.dp)) {
        items.chunked(if(items.size==3) 3 else 2).forEach { row ->
            Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.spacedBy(6.dp)) {
                row.forEach { (id,label) ->
                    Button(onClick={choose(id)},modifier=Modifier.weight(1f).heightIn(min=48.dp),
                        contentPadding=PaddingValues(5.dp),shape=RoundedCornerShape(16.dp),
                        colors=ButtonDefaults.buttonColors(
                            containerColor=if(value==id) Color(0xffffdb77) else Color.White.copy(alpha=0.13f),
                            contentColor=if(value==id) Color(0xff231441) else Color.White)
                    ) { Text(label,style=textFont(15,W.HEAVY),textAlign=TextAlign.Center) }
                }
            }
        }
    }
}

@Composable internal fun KapiEntry(email: String?, pool: List<Word>): PracticeItem? {
    val context=LocalContext.current
    val file=remember(email) { email?.let { storyFile(context,it) } }
    val practice = pool.any { it.audio != null }
    var screen by remember(email) { mutableStateOf<String?>(null) }
    // Neither cached stories nor server configuration can opt store builds in.
    val available = com.congolingo.loba.BuildConfig.DEBUG && file != null
    fun back() {
        screen = if (available && screen != "menu") "menu" else null
    }
    screen?.let { selected ->
        FullScreenCover(onDismiss = ::back) {
            when (selected) {
                "menu" -> KapiActivities(practice, close = { screen = null }) { screen = it }
                "guided" -> SpeakWithKapi(pool, ::back)
                else -> if (file != null) LiveScreen(file, selected, ::back)
            }
        }
    }
    if (!available && !practice) return null
    return PracticeItem(com.congolingo.loba.R.drawable.practice_call, TileTone.MINT,
        if (available) L("Avec Kapi", "With Kapi") else L("Appeler Kapi", "Call Kapi"),
        if (available) L("Parole et récits", "Chat & stories") else L("Dialogues guidés", "Guided calls")
    ) { screen = if (available) "menu" else "guided" }
}

@Composable private fun KapiActivities(practice: Boolean, close: () -> Unit, choose: (String) -> Unit) {
    val gold = Color(0xffffdb77)
    CompositionLocalProvider(LocalContentColor provides Color.White) {
        Column(Modifier.fillMaxSize().background(Brush.linearGradient(listOf(Color(0xff211045),Color(0xff5425a9),Color(0xff362074))))
            .safeDrawingPadding().readable(520.dp).padding(horizontal=20.dp, vertical=8.dp)) {
            Box(Modifier.fillMaxWidth(), contentAlignment = Alignment.Center) {
                IconButton(close, Modifier.align(Alignment.CenterStart).background(Color.White.copy(.14f), CircleShape)) {
                    Icon(Icons.Rounded.Close, L("Fermer","Close"))
                }
                Text(L("Avec Kapi","With Kapi"),style=displayFont(25))
            }
            Column(Modifier.fillMaxWidth().verticalScroll(rememberScrollState()).padding(vertical=14.dp),
                verticalArrangement=Arrangement.spacedBy(12.dp), horizontalAlignment=Alignment.CenterHorizontally) {
                Box(Modifier.size(155.dp).border(1.dp,gold.copy(.28f),CircleShape).padding(11.dp)
                    .clip(CircleShape).background(gold),contentAlignment=Alignment.TopCenter) {
                    LivePortrait(Modifier.requiredSize(150.dp,225.dp).offset(y=48.dp))
                }
                Text("Mbote!",style=displayFont(34),color=gold)
                KapiChoice(com.congolingo.loba.R.drawable.practice_guess, TileTone.MINT, L("Discuter","Free chat"),
                    L("Parle à Kapi avec tes propres mots.","Talk to Kapi in your own words.")) { choose("chat") }
                if (practice) KapiChoice(com.congolingo.loba.R.drawable.practice_call, TileTone.GOLD, L("Pratique guidée","Guided practice"),
                    L("Écoute, enregistre et compare.","Listen, record and compare phrases.")) { choose("guided") }
                KapiChoice(com.congolingo.loba.R.drawable.practice_books, TileTone.PEACH, L("Inventer une histoire","Create a story"),
                    L("Tes réponses changent le récit.","Your answers shape what happens.")) { choose("story") }
                KapiChoice(com.congolingo.loba.R.drawable.practice_listen, TileTone.BLUE, L("Écouter une histoire","Listen to a story"),
                    L("Kapi raconte, ton micro reste coupé.","Kapi narrates with your mic off.")) { choose("listen") }
            }
        }
    }
}

@Composable private fun KapiChoice(art: Int, tone: TileTone, title: String, subtitle: String, choose: () -> Unit) {
    Row(Modifier.fillMaxWidth().gameTile(tone).clip(RoundedCornerShape(22.dp))
        .clickable(onClick=choose).heightIn(min=92.dp).padding(start=4.dp,end=14.dp,top=14.dp,bottom=14.dp),
        verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.spacedBy(6.dp)) {
        GameArt(art,Modifier.width(78.dp))
        Column(Modifier.weight(1f),verticalArrangement=Arrangement.spacedBy(4.dp)) {
            Text(title,style=displayFont(20),color=Ink)
            Text(subtitle,style=textFont(14,W.BOLD),color=Ink2)
        }
        Icon(Icons.Rounded.ChevronRight,null,tint=Ink)
    }
}

@Composable private fun LiveScreen(file: File, initialMode: String, close:()->Unit) {
    val context=LocalContext.current
    val lifecycle=LocalLifecycleOwner.current.lifecycle
    val scope=rememberCoroutineScope()
    val live=remember(file,initialMode) { LiveSession(context.applicationContext,scope,file).apply { mode=initialMode } }
    var waiting by remember { mutableStateOf(false) }
    var checking by remember { mutableStateOf(true) }
    val permission=rememberLauncherForActivityResult(ActivityResultContracts.RequestPermission()) { granted ->
        if (waiting && granted && lifecycle.currentState.isAtLeast(Lifecycle.State.STARTED)) live.run()
        else if (waiting) live.error=L("Autorise le micro ou choisis Écouter.","Allow microphone access or choose Listen.")
        waiting=false
    }
    fun begin() {
        if (live.mode=="listen" || ContextCompat.checkSelfPermission(context,Manifest.permission.RECORD_AUDIO)==PackageManager.PERMISSION_GRANTED)
            live.run()
        else { waiting=true; permission.launch(Manifest.permission.RECORD_AUDIO) }
    }
    fun again() {
        if (live.replay) live.run(live.page?.let { listOf(it) } ?: live.pages.toList())
        else begin()
    }
    LaunchedEffect(live) {
        live.saved=withContext(Dispatchers.IO) { savedStory(file) }
        live.enabled=kapiEnabled(); checking=false
    }
    DisposableEffect(lifecycle) {
        Music.practiceSpeech(true); Voice.stop(); Sfx.stopAll()
        val observer=LifecycleEventObserver { _,event ->
            if (event==Lifecycle.Event.ON_PAUSE || event==Lifecycle.Event.ON_STOP) live.pause()
            if (event==Lifecycle.Event.ON_STOP) waiting=false
        }
        lifecycle.addObserver(observer)
        val audio=context.getSystemService(AudioManager::class.java)
        val devices=object:AudioDeviceCallback() {
            override fun onAudioDevicesRemoved(removed:Array<out AudioDeviceInfo>) {
                if (removed.any { it.isSink }) live.pause()
            }
        }
        audio.registerAudioDeviceCallback(devices,android.os.Handler(android.os.Looper.getMainLooper()))
        onDispose {
            audio.unregisterAudioDeviceCallback(devices)
            lifecycle.removeObserver(observer);live.stop();Music.practiceSpeech(false)
        }
    }
    val mint=Color(0xff72f1c4)
    val gold=Color(0xffffdb77)
    val ink=Color(0xff221343)
    val scroll=rememberScrollState()
    LaunchedEffect(live.page,live.stage) { if (live.stage!=Stage.SETUP) scroll.scrollTo(0) }
    CompositionLocalProvider(LocalContentColor provides Color.White) {
        Column(Modifier.fillMaxSize().background(Brush.linearGradient(listOf(ink,Color(0xff5425a9),Color(0xff362074))))
            .safeDrawingPadding().imePadding().readable(560.dp).padding(18.dp),horizontalAlignment=Alignment.CenterHorizontally) {
            Row(verticalAlignment=Alignment.CenterVertically) {
                IconButton({live.stop();close()}) { Icon(Icons.Rounded.ChevronLeft,L("Retour","Back")) }
                Text("Kapi",style=displayFont(27),modifier=Modifier.weight(1f))
                Text(when {
                    live.replay || live.mode=="listen" -> L("Micro coupé","Mic off")
                    live.mode=="story" -> L("Inventer une histoire","Create a story")
                    else -> L("Discuter","Free chat")
                },color=gold)
            }
            Column(Modifier.weight(1f).fillMaxWidth().verticalScroll(scroll),verticalArrangement=Arrangement.spacedBy(12.dp),
                horizontalAlignment=Alignment.CenterHorizontally) {
                LivePortrait(Modifier.size(110.dp,155.dp))
                if(live.error.isNotEmpty()) Text(live.error,color=gold,textAlign=TextAlign.Center)
                when(live.stage) {
                    Stage.SETUP -> {
                        Text(if(live.mode=="chat") L("On parle de quoi ?","What shall we talk about?")
                            else L("Choisis un thème","Choose a story theme"),style=displayFont(22),textAlign=TextAlign.Center)
                        KapiChoices(listOf("kinshasa" to "Kinshasa","adventure" to L("Aventure","Adventure"),
                            "folktale" to L("Conte","Folktale"),"friendship" to L("Amitié","Friendship"),
                            "culture" to "Culture","bedtime" to L("Au coucher","Bedtime")),live.topic) { live.topic=it }
                        OutlinedTextField(live.idea,{live.idea=it.take(100)},Modifier.fillMaxWidth(),
                            label={Text(L("Ton idée","Your idea"),color=gold)},singleLine=true,
                            colors=OutlinedTextFieldDefaults.colors(focusedTextColor=Color.White,unfocusedTextColor=Color.White,focusedBorderColor=mint,unfocusedBorderColor=Color.White))
                        KapiChoices(listOf("starter" to L("Débutant","Starter"),"everyday" to L("Courant","Everyday"),"challenge" to L("Avancé","Challenge")),live.level) { live.level=it }
                        if(live.review.isNotEmpty()) TextButton({live.review=""}) { Text(L("À revoir","Review")+" · "+live.review+" ×",color=gold) }
                        Text(L("Chaque réponse au micro (8 s max.) est transcrite sur Modal. OpenAI traite le sujet et le texte. ElevenLabs lit les passages. Écouter laisse le micro coupé. Évite les détails personnels. L’IA peut se tromper.",
                            "Each mic reply (up to 8s) goes to Modal for transcription. OpenAI processes your topic and conversation text. ElevenLabs voices Kapi. Listen mode keeps the mic off. Avoid personal details. AI can make mistakes."),style=textFont(14))
                        if (!checking && !live.enabled) Text(L("Test privé indisponible.","Private test unavailable."),color=gold)
                        live.saved?.let { saved ->
                            val items=saved.getJSONArray("pages")
                            Text(L("Mon histoire","My story"),style=displayFont(21))
                            Text(items.getJSONObject(0).lines().first())
                            Button({live.restore(saved);live.run(live.pages.toList())}) { Text(L("Réécouter sans micro","Replay with mic off")) }
                            if (live.enabled && !items.getJSONObject(items.length()-1).isNull("cursor"))
                                Button({live.restore(saved);begin()}) { Text(if (saved.getString("mode")=="listen") L("Continuer","Continue") else L("Reprendre avec le micro","Resume with mic")) }
                            TextButton({AtomicFile(file).delete();live.saved=null}) { Text(L("Supprimer","Delete from this device"),color=gold) }
                        }
                    }
                    Stage.DONE -> {
                        LaunchedEffect(Unit) { if(live.pages.isNotEmpty()) com.congolingo.loba.core.League.record("voice") }
                        Text("Matondo!",style=displayFont(25))
                        if (live.pages.isNotEmpty()) Button({live.run(live.pages.toList())}) { Text(L("Réécouter sans micro","Replay all with mic off")) }
                        live.pages.forEach { page ->
                            Column(Modifier.fillMaxWidth().background(Color.White.copy(.12f),RoundedCornerShape(18.dp)).padding(14.dp)) {
                                TextButton({live.run(listOf(page))}) {
                                    Icon(Icons.Rounded.VolumeUp,null,tint=mint)
                                    Text(page.lines().joinToString(" "),style=textFont(17,W.HEAVY),color=Color.White)
                                }
                                Text(page.optString("translation"))
                                if(page.optString("tip").isNotBlank()) Text(page.optString("tip"),color=gold)
                                if(live.enabled) TextButton({live.clear();live.mode="chat";live.review=page.getString("word")}) {
                                    Text(L("Revoir","Review")+" · "+page.getString("word")+" · "+page.getString("meaning"),color=mint)
                                }
                            }
                        }
                    }
                    else -> {
                        Text(when(live.stage) {
                            Stage.WRITING->L("Kapi prépare la suite…","Kapi is creating…")
                            Stage.TRANSCRIBING->L("Transcription par Meta…","Meta is transcribing…")
                            Stage.PLAYING->L("Kapi parle","Kapi is speaking")
                            Stage.LISTENING->L("À toi de parler","Your turn to speak")
                            else->L("En pause","Paused")
                        },style=displayFont(22),color=if(live.stage==Stage.LISTENING) mint else gold)
                        live.page?.let { p ->
                            Text(p.getInt("step").toString()+" / "+p.getInt("total"),color=gold)
                            p.lines().forEachIndexed { i,line -> Text(line,style=displayFont(21),color=if(live.sentence==i) gold else Color.White) }
                            if (live.translated) Text(p.getString("translation"))
                            if (live.heard.isNotEmpty() && !live.replay) Text(L("Meta a entendu","Meta heard")+" · "+live.heard,color=mint)
                            if (p.optString("tip").isNotBlank()) Text(p.optString("tip"),color=gold)
                            if (live.hints && !live.replay) Text(p.optString("hint"),color=mint)
                            Row {
                                TextButton({live.translated=!live.translated}) { Text(L("Traduction","Translation"),color=gold) }
                                if (!live.replay && p.optString("hint").isNotBlank()) TextButton({live.hints=!live.hints}) { Text(L("Indice","Hint"),color=mint) }
                            }
                        }
                    }
                }
                if (live.mode!="chat" && live.pages.isNotEmpty() && live.stage in listOf(Stage.PAUSED,Stage.DONE))
                    Button({live.save()}) { Text(if(live.saved==null) L("Garder cette histoire","Save this story") else L("Remplacer la sauvegarde","Replace saved story")) }
                Spacer(Modifier.height(6.dp))
            }
            when(live.stage) {
                Stage.SETUP -> Button({
                    if (live.enabled) begin() else scope.launch { checking=true;live.enabled=kapiEnabled();checking=false }
                },Modifier.fillMaxWidth().heightIn(min=55.dp),enabled=!checking && !waiting,colors=ButtonDefaults.buttonColors(containerColor=mint,contentColor=ink)) {
                    Text(if (!live.enabled) L("Vérifier l’accès","Check access") else if(live.mode=="listen") L("Écouter","Listen") else L("Démarrer avec le micro","Start with mic"),style=displayFont(19))
                }
                Stage.DONE -> Button(close,Modifier.fillMaxWidth()) { Text(L("Nouvelle session","New session")) }
                else -> Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.SpaceEvenly) {
                    if (live.stage==Stage.PAUSED) Button({again()}) { Text(L("Reprendre","Resume")) }
                    else IconButton({live.pause()}) { Icon(Icons.Rounded.Pause,L("Pause","Pause")) }
                    IconButton({live.finish()}) { Icon(Icons.Rounded.CallEnd,L("Fin","End"),tint=gold) }
                    if (live.stage==Stage.PLAYING || live.stage==Stage.LISTENING)
                        IconButton({again()}) { Icon(Icons.Rounded.Replay,L("Répéter","Repeat")) }
                    TextButton({live.slow=!live.slow;if(live.stage==Stage.PLAYING) again()}) { Text(if(live.slow) "0.8×" else "1×",color=mint) }
                }
            }
        }
    }
}
