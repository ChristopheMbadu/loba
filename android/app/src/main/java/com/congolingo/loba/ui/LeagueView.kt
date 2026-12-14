package com.congolingo.loba.ui

import android.content.Intent
import android.net.Uri
import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.unit.dp
import com.congolingo.loba.BuildConfig
import com.congolingo.loba.core.*
import kotlinx.coroutines.delay

@Composable internal fun AndroidVersion(){
    val context=LocalContext.current
    TextButton(onClick={
        val url="https://play.google.com/store/apps/details?id=com.congolingo.loba"
        runCatching{context.startActivity(Intent(Intent.ACTION_VIEW,Uri.parse(url)))}
    }) {
        Column {
            Text("Congolingo · "+BuildConfig.VERSION_NAME+" ("+BuildConfig.VERSION_CODE+")",style=displayFont(18),color=Ink)
            Text(L("Vérifier sur Google Play","Check for updates on Google Play"),style=textFont(15),color=PlumShade)
        }
    }
}

@Composable internal fun LeagueEntry(){
    val lang=AppStore.state.lang
    if(lang!="ln" && lang!="sw")return
    val name=if(lang=="ln")"Lingala" else "Swahili"
    val title=L("Ligue $name","$name League")
    var open by remember(lang,AppStore.learner?.email){mutableStateOf(false)}
    LaunchedEffect(lang,AppStore.learner?.email,AppStore.today){League.select();League.sync()}
    Row(Modifier.fillMaxWidth().gameTile(TileTone.DUSK).clickable{open=true}.padding(16.dp),
        verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.spacedBy(12.dp)){
        Art("trophy",42.dp)
        Column(Modifier.weight(1f)){
            Text(title,color=Color.White,style=displayFont(21))
            Text(L("Classement et duels","Rankings & duels"),color=Color(0xff83f3d5),style=textFont(15))
        }
        Text("${League.local.points} pts ›",style=displayFont(18),color=Sun)
    }
    if(open)FullScreenCover(onDismiss={open=false}){ LeagueScreen(title){open=false} }
}

@Composable internal fun LeagueScreen(title:String,close:()->Unit){
    val context=LocalContext.current
    var code by remember{mutableStateOf("")}
    var words by remember{mutableStateOf(false)}
    var confirm by remember{mutableStateOf(false)}
    val local=League.local
    val data=League.board
    val list=data?.optJSONArray("board")
    val rows=(0 until (list?.length() ?: 0)).map{list!!.getJSONObject(it)}
    val me=rows.firstOrNull{it.optBoolean("mine")}
    val pts=me?.optInt("points") ?: local.points
    val count=me?.optInt("words") ?: local.count("word")
    val duel=data?.optJSONObject("duel")
    val ticket=data?.opt("ticket") as? String
    LaunchedEffect(Unit){while(true){ League.sync();delay(20000) }}
    Column(Modifier.fillMaxSize().background(Paper).safeDrawingPadding().readable(620.dp).padding(horizontal=18.dp)){
        Row(Modifier.fillMaxWidth(),verticalAlignment=Alignment.CenterVertically){
            Text(title,Modifier.weight(1f),style=displayFont(26),color=Ink)
            TextButton(onClick=close){ Text(L("Fermer","Close")) }
        }
        Column(Modifier.verticalScroll(rememberScrollState()).padding(bottom=22.dp),verticalArrangement=Arrangement.spacedBy(12.dp)){
            Column(Modifier.fillMaxWidth().gameTile(TileTone.DUSK).padding(20.dp)){
                Text(me?.optString("alias") ?: L("Cette semaine","This week"),style=displayFont(22),color=Color.White)
                Text("$pts pts  ·  $count "+L("mots","words"),style=displayFont(28),color=Sun)
                LinearProgressIndicator(progress={pts%100/100f},modifier=Modifier.fillMaxWidth().padding(vertical=10.dp),color=Leaf)
                Text(L("Prochain objectif","Next goal")+" · "+(pts/100+1)*100,color=Color.White)
            }
            Text(L("Mot unique +5 · Leçon +15 · Jeu +4 · Pratique +3 · Premier effort du jour +5. Remise à zéro le lundi (UTC).",
                "Unique word +5 · Lesson +15 · Game +4 · Practice +3 · First activity each day +5. Resets Monday (UTC)."),style=textFont(16),color=Ink2)
            if(League.busy)LinearProgressIndicator(Modifier.fillMaxWidth())
            if(League.error.isNotEmpty())Text(League.error,color=CoralShade)
            if(!AppStore.signedIn)Text(L("Connecte-toi depuis ton profil pour jouer en ligne.","Sign in from Profile to compete online."),color=Ink)
            else if(!League.joined){
                Text(L("Partage tes activités de la semaine et les identifiants de mots avec le serveur. Seuls ton pseudo et tes résultats sont visibles.",
                    "Share this week’s activity and word identifiers with the server. Other players see your alias and scores."),color=Ink)
                RaceAction(L("Rejoindre la ligue","Join this week’s league"),"join")
            }else{
                Text(L("Duel · 100 points","Duel · 100 points"),style=displayFont(23),color=Ink)
                if(duel!=null){
                    Text(L("Toi","You")+"  "+duel.optInt("mine")+" / 100",color=Ink)
                    Text(duel.optString("alias")+"  "+duel.optInt("theirs")+" / 100",color=Ink)
                    Text(when(duel.optString("outcome")){
                        "won"->L("Tu as gagné !","You won!")
                        "lost"->L("Ton adversaire a gagné.","Your opponent won.")
                        else->L("Le premier à 100 gagne.","First to 100 wins.")
                    },color=PlumShade,style=displayFont(20))
                    RaceAction(L("Terminer le duel","End duel"),"cancel")
                }else if(ticket!=null){
                    if(ticket=="random")Text(L("Recherche en cours…","Waiting for a player…"),color=Ink)
                    else {
                        Text(ticket,color=Ink,style=displayFont(26))
                        Button(onClick={
                            val send=Intent(Intent.ACTION_SEND).setType("text/plain").putExtra(Intent.EXTRA_TEXT,"Congolingo · $title\n$ticket")
                            context.startActivity(Intent.createChooser(send,null))
                        }){Text(L("Partager le code","Share code"))}
                    }
                    RaceAction(L("Annuler","Cancel"),"cancel")
                }else {
                    Text(L("Après le jumelage, gagne 100 nouveaux points avant ton adversaire.","After pairing, race to earn 100 new points across the app."),color=Ink2)
                    RaceAction(L("Inviter un proche","Invite a friend"),"invite")
                    RaceAction(L("Adversaire au hasard","Random opponent"),"random")
                    OutlinedTextField(value=code,onValueChange={ code=it.trim().uppercase().take(10) },singleLine=true,label={Text(L("Code reçu","Invite code"))},modifier=Modifier.fillMaxWidth())
                    Button(onClick={League.sync("accept",code)},enabled=!League.busy && code.length==10){Text(L("Rejoindre","Join"))}
                }
                Text(L("Classement","Rankings"),style=displayFont(23),color=Ink)
                Row{
                    FilterChip(selected=!words,onClick={words=false},label={Text("Points")})
                    Spacer(Modifier.width(12.dp))
                    FilterChip(selected=words,onClick={words=true},label={Text(L("Mots","Words"))})
                }
                val key=if(words)"wordRank" else "rank"
                rows.sortedBy{it.optInt(key)}.filterIndexed{i,r->i<25 || r.optBoolean("mine")}.forEach{r->
                    val mine=r.optBoolean("mine")
                    Row(Modifier.fillMaxWidth().background(if(mine)LeafTint else Color.White,RoundedCornerShape(16.dp)).padding(14.dp)){
                        Text("#"+r.optInt(key)+"  "+r.optString("alias"),Modifier.weight(1f),style=displayFont(17),color=Ink)
                        Text(r.optInt(if(words)"words" else "points").toString(),color=Ink)
                    }
                }
                TextButton(onClick={confirm=true}){Text(L("Quitter la ligue","Leave league"))}
            }
        }
    }
    if(confirm) AlertDialog(onDismissRequest={confirm=false},title={Text(L("Quitter la ligue ?","Leave this league?"))},
        confirmButton={TextButton(onClick={confirm=false;League.sync("leave")}){Text(L("Quitter","Leave"))}},
        dismissButton={TextButton(onClick={confirm=false}){Text(L("Annuler","Cancel"))}})
}
@Composable private fun RaceAction(label:String,action:String){
    Button(onClick={League.sync(action)},enabled=!League.busy,modifier=Modifier.fillMaxWidth()){
        Text(label,style=displayFont(18))
    }
}
