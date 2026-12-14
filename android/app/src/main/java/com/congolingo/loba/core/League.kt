package com.congolingo.loba.core

import androidx.compose.runtime.*
import java.security.MessageDigest
import java.text.Normalizer
import java.time.*
import java.time.temporal.TemporalAdjusters
import java.util.UUID
import kotlinx.coroutines.*
import org.json.*

internal class LeagueWeek(val week:String, val events:JSONArray=JSONArray()){
    companion object {
        fun monday(now:LocalDate)=now.with(TemporalAdjusters.previousOrSame(DayOfWeek.MONDAY)).toString()
        fun digest(s:String)=MessageDigest.getInstance("SHA-256").digest(
            Normalizer.normalize(s.trim().lowercase(),Normalizer.Form.NFC).toByteArray()
        ).joinToString("") { "%02x".format(it) }
        val games=setOf("runner","gems","river","wires","heritage","academy","numbers","map","puzzle","guess","beats","market")
        val practice=setOf("review","radio","book","voice","phrase","story")
        fun group(k:String)=when(k){in games->"games";in practice->"practice";else->k}
        val rates=mapOf("word" to 5,"lesson" to 15,"games" to 4,"practice" to 3)
        val limits=mapOf("word" to 50,"lesson" to 10,"games" to 15,"practice" to 10)
    }
    val items get()=(0 until events.length()).map { events.getJSONObject(it) }
    fun count(group:String)=items.count { group(it.getString("kind"))==group }
    val points get()=items.sumOf { rates[group(it.getString("kind"))] ?: 0 }+items.map { it.getString("day") }.distinct().size*5
    fun add(kind:String,term:String?,date:LocalDate):Boolean {
        if(monday(date)!=week || kind !in games && kind !in practice && kind!="word" && kind!="lesson")return false
        val key=group(kind)
        val day=date.toString()
        val hash=if(kind=="word" && !term.isNullOrBlank())digest(term) else null
        if(kind=="word" && (hash==null || items.any { it.optString("term")==hash }))return false
        if(items.count { it.getString("day")==day && group(it.getString("kind"))==key }>=limits.getValue(key))return false
        events.put(JSONObject().put("kind",kind).put("id",UUID.randomUUID().toString()).put("day",day).put("term",hash))
        return true
    }
}

internal object League {
    private val scope=MainScope()
    private var timer:Job?=null
    private var identity=""
    private var epoch=0
    private var key=""
    var joined by mutableStateOf(false)
        private set
    var local by mutableStateOf(LeagueWeek(""))
        private set
    var board by mutableStateOf<JSONObject?>(null)
        private set
    var error by mutableStateOf("")
    var busy by mutableStateOf(false)
    private fun today()=LocalDate.now(ZoneOffset.UTC)
    fun clear(){
        timer?.cancel();epoch++;identity="";board=null;joined=false;busy=false;error="";local=LeagueWeek("")
    }
    fun select(){
        val next=PlayCheckpoint.key(AppStore.learner?.email,AppStore.state.lang,"league")
        val week=LeagueWeek.monday(today())
        if(identity==next && week==local.week)return
        clear()
        identity=next;key=next
        val saved=PlayCheckpoint.load(key)?.takeIf { it.optString("week")==week }
        local=LeagueWeek(week,saved?.optJSONArray("events") ?: JSONArray())
        joined=saved?.optBoolean("joined")==true
    }
    private fun save(){
        PlayCheckpoint.save(key,JSONObject().put("week",local.week).put("joined",joined).put("events",local.events))
    }
    fun record(kind:String,term:String?=null){
        if(AppStore.state.lang !in listOf("ln","sw"))return
        select()
        if(!local.add(kind,term,today()))return
        local=LeagueWeek(local.week,local.events)
        save()
        if(joined){
            timer?.cancel()
            timer=scope.launch { delay(2000);timer=null;sync() }
        }
    }
    fun sync(action:String="sync",code:String=""){
        select()
        val email=AppStore.learner?.email ?: return
        if(busy || (!joined && action!="join"))return
        val id=epoch
        val body=JSONObject().put("owner",LeagueWeek.digest(email)).put("lang",AppStore.state.lang)
            .put("week",local.week).put("action",action).put("code",code.trim().uppercase())
            .put("events",if(action=="leave")JSONArray() else JSONArray(local.events.toString()))
        busy=true;error=""
        scope.launch {
            try{
                val data=Api.league(body)
                if(id!=epoch)return@launch
                joined=!data.optBoolean("left")
                board=if(joined)data else null
                save()
            }catch(e:Exception){
                if(id!=epoch)return@launch
                if(e is ApiError && e.status==403){joined=false;board=null;save()}
                error=if(action=="accept")L("Vérifie le code et la langue.","Check the code and language.")
                      else L("Synchronisation impossible. Tes points restent ici.","Can’t sync right now. Your points are saved here.")
            }finally{if(id==epoch)busy=false}
        }
    }
}
