package com.congolingo.loba.ui

import android.content.Context
import android.util.Base64
import android.webkit.WebView
import com.congolingo.loba.core.*
import org.json.JSONArray
import org.json.JSONObject

internal class GemDeck {
    private val state=AppStore.state
    private val lang=state.lang
    private val ui=if(lang=="en") UiLang.FR else state.ui
    private val key=PlayCheckpoint.key(AppStore.learner?.email,lang,"gemquest-v1")
    private val name=AppStore.language?.name(ui) ?: lang
    private val words=Rules.unlockedWords(state,AppStore.units).run {
        val answers=mutableSetOf<String>()
        val prompts=mutableSetOf<String>()
        filter {
            val a=it.term.trim().lowercase()
            val p=it.meaning(ui).trim().lowercase()
            a.length in 1..32 && p.length in 1..40 && a!=p && a !in answers && p !in prompts &&
                answers.add(a) && prompts.add(p)
        }.let { if(it.size<2 && lang in listOf("ln","sw","en")) emptyList() else it }
    }
    fun page(context:Context):String {
        val deck=JSONObject().put("code",lang).put("fr",ui==UiLang.FR).put("language",name)
            .put("quiet",Music.mutedAll || !state.sound).put("muted",Music.mutedAll)
            .put("externalSave",true).put("canClose",true).put("lockCourse",true).put("still",Motion.still)
            .put("state",PlayCheckpoint.load(key)).put("words",JSONArray(words.mapIndexed { i,w ->
                JSONObject().put("id",i).put("answer",w.term).put("prompt",w.meaning(ui)).put("audio",!Music.mutedAll && w.audio!=null)
            }))
        return context.assets.open("GemQuest.html").bufferedReader().use { it.readText() }
            .replace("__CONGOLINGO_GEM_QUEST_DECK__",Base64.encodeToString(deck.toString().toByteArray(),Base64.NO_WRAP))
    }
    fun receive(view:WebView,raw:String,signal:(String)->Unit) {
        if(raw.length>512000)return
        val e=runCatching{JSONObject(raw)}.getOrNull() ?: return
        val type=e.optString("type")
        if(type=="error")return signal(type)
        if(e.optString("code")!=lang || key!=PlayCheckpoint.key(AppStore.learner?.email,AppStore.state.lang,"gemquest-v1"))return signal("close")
        val word=words.getOrNull(e.optInt("id",-1))
        when(type) {
            "ready","close"->signal(type)
            "stop"->Voice.stop()
            "save"->e.optJSONObject("state")?.let { if(it.optInt("version")==1 && it.optString("scope").startsWith("local.$lang."))PlayCheckpoint.save(key,it) }
            "haptic"->when(e.optString("cue")) {
                "finish"->Haptic.success()
                "select"->Haptic.tap()
                else->Haptic.thud()
            }
            "complete"->League.record("gems")
            "review"->if(word!=null && e.opt("correct") is Boolean)AppStore.recordWord(word.term,e.getBoolean("correct"))
            "word","listen"->if(word?.audio!=null && e.optBoolean("audible")){
                val token=e.optInt("token",-1)
                Voice.say(word,automatic=type=="word"){heard->
                    view.post { if(view.isAttachedToWindow)view.evaluateJavascript("window.GemQuestVoiceDone?.($token,$heard)",null) }
                }
            }
        }
    }
}
