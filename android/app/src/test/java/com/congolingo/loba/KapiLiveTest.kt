package com.congolingo.loba

import com.congolingo.loba.ui.checkedPage
import org.json.JSONArray
import org.json.JSONObject
import org.junit.Assert.*
import org.junit.Test

class KapiLiveTest {
    private fun page()=JSONObject().put("lines",JSONArray().put("Sango nini?")).put("starts",JSONArray().put(0))
        .put("audio","A".repeat(320)).put("step",1).put("total",5).put("cursor","opaque")
    @Test fun respectsModeAndOrder() {
        val p=page()
        assertSame(p,checkedPage(p,1,"story"))
        assertSame(p,checkedPage(p,1,"listen"))
        assertTrue(runCatching { checkedPage(p,1,"chat") }.isFailure)
        assertTrue(runCatching { checkedPage(p,2,"story") }.isFailure)
        assertSame(p,checkedPage(p.put("total",7),1,"chat"))
    }
    @Test fun rejectsUnplayableOrInconsistentPages() {
        for (p in listOf(page().put("audio",""),page().put("lines",JSONArray()),page().put("cursor",""),
            page().put("starts",JSONArray().put(-1)),page().put("starts",JSONArray().put(1).put(2)))) {
            assertTrue(runCatching { checkedPage(p,1,"story") }.isFailure)
        }
        val last=page().put("step",5)
        assertTrue(runCatching {checkedPage(last,5,"story")}.isFailure)
        assertSame(last,checkedPage(last.put("cursor",JSONObject.NULL),5,"story"))
    }
}
