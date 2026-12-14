package com.congolingo.loba

import com.congolingo.loba.core.*
import org.json.JSONObject
import org.junit.Assert.*
import org.junit.Test

class RadioMixTest {
    private val today = "2026-12-12"
    private val now = 10000.0
    private val pool = listOf("Mbote","Matondo","Sango nini?","Nzela","Kende malamu")
        .mapIndexed { i,w -> Word(w,"mot $i","word $i",null) }
    private val state = GameState(lang="ln", words=mapOf("ln:Nzela" to WordStat(0,3,0.0),
        "ln:Mbote" to WordStat(1,1,0.0),"sw:Matondo" to WordStat(0,80,0.0)))

    @Test fun rankingAndSafety() {
        val mix = RadioMix.make(state,pool,today,now)!!
        assertEquals(listOf("Nzela","Mbote"),mix.words.take(2).map { it.term })
        assertEquals("radio_sangonini",mix.clip(pool[2]))
        assertNull(RadioMix.make(state,listOf(pool[0],pool[1],pool[0]),today,now))
        assertFalse(mix.answer(-1))
        assertFalse(mix.answer(3))
        mix.answer(0)
        assertEquals(0, RadioMix.make(state,pool,"2026-12-13",now,mix.saved())!!.turn)
        assertEquals(0, RadioMix.make(state,pool,today,now,mix.saved().put("answers",org.json.JSONArray("[6]")))!!.turn)
    }
    @Test fun dailyRotation() {
        val week = (10..16).map { day ->
            RadioMix.make(GameState(lang="ln"),pool,"2026-12-$day",now)!!.words.map { it.term }
        }
        assertTrue(week.distinct().size > 1)
    }
    @Test fun allAnswerPaths() {
        for (mask in 0..63) {
            val mix = RadioMix.make(state,pool,today,now)!!
            while (!mix.finished) {
                assertEquals(setOf(0,1,2),mix.order.toSet())
                assertTrue(mix.answer((mix.target!! + ((mask shr mix.turn) and 1)) % 3))
                if (!mix.finished) {
                    val back = RadioMix.make(state,pool.reversed(),today,now,JSONObject(mix.saved().toString()))!!
                    assertEquals(mix.target,back.target)
                    assertEquals(mix.order,back.order)
                }
            }
            assertEquals(6 - mix.firstPass,mix.turn)
            assertFalse(mix.answer(0))
            val done = mix.settle(state,now,today)
            assertEquals(state.hearts,done.hearts)
            assertEquals(if ((mask and 7) == 0) 13 else 8,done.xp)
            assertEquals(1,done.lessonsDone)
            assertEquals(done,mix.settle(done,now,today))
            assertTrue(RadioMix.make(done,pool,today,now,mix.saved())!!.finished)
        }
    }
}
