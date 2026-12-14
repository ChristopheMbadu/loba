package com.congolingo.loba.ui

import android.content.Intent
import android.media.MediaPlayer
import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Button
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.lifecycle.compose.LocalLifecycleOwner
import androidx.compose.ui.unit.dp
import androidx.core.content.FileProvider
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.LifecycleEventObserver
import com.congolingo.loba.R
import com.congolingo.loba.core.*
import java.io.File
import kotlinx.coroutines.*

@Composable internal fun KapiBeats(close:()->Unit){
    val context=LocalContext.current
    val owner=LocalLifecycleOwner.current
    val names=listOf("Mbote","Ozali malamu?","Nazali malamu","Tokende kobina!")
    val meanings=listOf(L("Bonjour","Hello"),L("Ça va ?","How are you?"),L("Je vais bien","I’m fine"),L("Allons danser !","Let’s go dancing!"))
    val clips=listOf("kc_mbote","kc_ozali_malamu","kc_nazali_malamu","kc_tokende_kobina")
    val tones=listOf(TileTone.MINT,TileTone.GOLD,TileTone.LILAC,TileTone.PEACH)
    val rounds=remember{listOf(listOf(0),listOf(1,2),listOf(0,3),listOf(0,1,2,3))}
    var level by remember { mutableIntStateOf(0) }
    var sequence by remember{mutableStateOf(rounds.first())}
    var draft by remember {mutableStateOf(emptyList<Int>())}
    var error by remember{mutableStateOf(false)}
    var won by remember{mutableStateOf(false)}
    var revision by remember{mutableIntStateOf(0)}
    var playing by remember{mutableStateOf(false)}
    var pulse by remember{mutableIntStateOf(-1)}
    var ready by remember{mutableStateOf<File?>(null)}
    var failed by remember{mutableStateOf(false)}
    val mixer=remember{lazy{BeatMix { name->context.assets.open(name).use{it.readBytes()} }}}
    val player=remember{MediaPlayer()}
    val studio=level==4
    fun perform(line:List<Int>){
        draft=emptyList();error=false;won=false;ready=null;sequence=line;playing=true;revision++
    }
    DisposableEffect(owner){
        Music.practiceSpeech(true)
        val observer=LifecycleEventObserver{_,event->
            if(event==Lifecycle.Event.ON_PAUSE && playing) {if(pulse>=0)runCatching{player.pause()}; Voice.stop()}
            if(event==Lifecycle.Event.ON_RESUME && playing && pulse>=0)runCatching{player.start()}
        }
        owner.lifecycle.addObserver(observer)
        onDispose{owner.lifecycle.removeObserver(observer);player.release();Voice.stop();Music.practiceSpeech(false)}
    }
    LaunchedEffect(revision){
        if(revision==0)return@LaunchedEffect
        failed=false
        try{
            Voice.stop()
            val line=sequence
            val stage=level
            val file=withContext(Dispatchers.IO){
                val dir=File(context.cacheDir,"academy").apply{mkdirs()}
                dir.listFiles()?.filter{it.name.startsWith("Kapi-Beats-") && it.lastModified()<System.currentTimeMillis()-86400000}?.forEach{it.delete()}
                val out=if(stage==4)File.createTempFile("Kapi-Beats-",".wav",dir) else File(context.cacheDir,"beat-round.wav")
                out.writeBytes(mixer.value.wav(line,stage));out
            }
            if(studio)ready=file
            player.reset();player.setDataSource(file.path);player.prepare()
            if(Music.mutedAll || !AppStore.state.sound)player.setVolume(0f,0f) else player.setVolume(1f,1f)
            while(!owner.lifecycle.currentState.isAtLeast(Lifecycle.State.RESUMED))delay(70)
            player.start()
            while(player.isPlaying || !owner.lifecycle.currentState.isAtLeast(Lifecycle.State.RESUMED)){
                pulse=line[(player.currentPosition*line.size/player.duration.coerceAtLeast(1)).coerceIn(line.indices)]
                delay(40)
            }
        }catch(e:CancellationException){throw e}catch(_:Exception){failed=true}
        finally{playing=false;pulse=-1}
    }
    Column(Modifier.fillMaxSize().background(Dusk).safeDrawingPadding().verticalScroll(rememberScrollState()).readable(620.dp).padding(18.dp),
        horizontalAlignment=Alignment.CenterHorizontally,verticalArrangement=Arrangement.spacedBy(14.dp)){
        Row(Modifier.fillMaxWidth(),verticalAlignment=Alignment.CenterVertically){
            Text("Kapi Beats",style=displayFont(30),color=Sun,modifier=Modifier.weight(1f))
            Button(onClick=close){Text(L("Fermer","Close"))}
        }
        GameArt(R.drawable.practice_radio,Modifier.size(120.dp))
        Text(if(studio)"Studio · 112 BPM" else "Lingala · ${level+1} / 4",color=Color.White,style=displayFont(22))
        Text(when {
            failed->L("Audio indisponible. Réessaie.","Audio unavailable. Try replay.")
            revision==0->L("Écoute Kapi, puis joue les phrases dans le même ordre.","Listen to Kapi, then tap the phrases in order.")
            playing->L("Écoute…","Listen…")
            studio->L("Choisis quatre phrases pour ton mix.","Pick four phrases for your mix.")
            error->L("Essaie encore. Cherche ","Try again. Look for ")+names[sequence[draft.size]]
            won->L("Bravo !","You got it!")
            else->L("À toi de jouer !","Your turn!")
        },color=Color.White,style=textFont(18))
        Row(horizontalArrangement=Arrangement.spacedBy(8.dp)){
            for(i in sequence.indices) Box(Modifier.size(44.dp).background(if(i<draft.size)Sun else PlumShade,RoundedCornerShape(14.dp)),contentAlignment=Alignment.Center){
                Text(draft.getOrNull(i)?.let{(it+1).toString()} ?: "·",color=if(i<draft.size)Ink else Color.White,style=displayFont(20))
            }
        }
        for(row in 0..1)Row(horizontalArrangement=Arrangement.spacedBy(12.dp)){
            for(i in row*2..row*2+1) Column(Modifier.weight(1f).gameTile(tones[i]).clickable(enabled=revision>0 && !playing && !won){
                Haptic.tap()
                if(!Music.mutedAll && AppStore.state.sound)Voice.say(Word(names[i],meanings[i],meanings[i],null),localClip=clips[i])
                if(!studio && sequence[draft.size]!=i){error=true;Haptic.error()}
                else {
                    draft=draft+i;error=false
                    if(studio && draft.size==4)perform(draft)
                    else if(!studio && draft.size==sequence.size){
                        won=true;Haptic.success();League.record("beats")
                        draft.forEach{ League.record("word",names[it]) }
                    }
                }
            }.padding(14.dp),horizontalAlignment=Alignment.CenterHorizontally){
                Text(if(pulse==i)"♫" else (i+1).toString(),style=displayFont(27),color=PlumShade)
                Text(names[i],style=displayFont(18),color=Ink)
                Text(meanings[i],style=textFont(15),color=Ink2)
            }
        }
        if(!playing){
            Button(onClick={
                if(won)level++
                perform(if(level==4)sequence else rounds[level])
            },modifier=Modifier.fillMaxWidth()){
                Text(when{revision==0->L("Commencer","Start");won && level==3->"Studio";won->L("Continuer","Continue");else->L("Réécouter","Replay")})
            }
            if(studio){
                Button(onClick={if(draft.isNotEmpty())draft=draft.dropLast(1) else {level=0;perform(rounds.first())}}){
                    Text(if(draft.isNotEmpty())L("Annuler","Undo") else L("Rejouer","Play again"))
                }
                ready?.takeIf{draft.isEmpty()}?.let{file->
                    Button(onClick={
                        val uri=FileProvider.getUriForFile(context,context.packageName+".academy",file)
                        val send=Intent(Intent.ACTION_SEND).setType("audio/wav").putExtra(Intent.EXTRA_STREAM,uri).addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                        context.startActivity(Intent.createChooser(send,null))
                    }){Text(L("Partager mon mix","Share my mix"))}
                }
            }
        }
    }
}
