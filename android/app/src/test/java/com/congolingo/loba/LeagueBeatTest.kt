package com.congolingo.loba

import com.congolingo.loba.core.*
import org.json.JSONArray
import org.junit.Assert.*
import org.junit.Test
import java.io.File
import java.time.LocalDate
import java.nio.ByteBuffer
import java.nio.ByteOrder

class LeagueBeatTest {
    private val day=LocalDate.parse("2026-12-14")
    @Test fun sameScoringAsIos(){
        val week=LeagueWeek(day.toString())
        assertTrue(week.add("word"," École ",day))
        assertFalse(week.add("word","e\u0301cole",day.plusDays(1)))
        assertTrue(week.add("lesson",null,day))
        assertTrue(week.add("gems",null,day))
        assertTrue(week.add("voice",null,day))
        assertEquals(32,week.points)
        val restored=LeagueWeek(week.week,JSONArray(week.events.toString()))
        assertEquals(32,restored.points)
        assertFalse(restored.add("word","école",day))
        assertFalse(restored.add("runner",null,day.plusDays(7)))
        assertFalse(restored.add("points",null,day))
        assertFalse(restored.events.toString().contains("cole"))
    }
    @Test fun sharedLimits(){
        val week=LeagueWeek(day.toString())
        repeat(70){i-> listOf("word","lesson","runner","radio").forEach {week.add(it,"w$i",day)} }
        assertEquals(495,week.points)
        assertFalse(week.add("gems",null,day))
        assertFalse(week.add("phrase",null,day))
        assertTrue(week.add("gems",null,day.plusDays(1)))
        assertEquals(504,week.points)
    }
    @Test fun musicExport(){
        val mixer=BeatMix{ File("src/main/assets",it).readBytes() }
        val audio=mixer.wav(listOf(0,1,2,3),4)
        assertEquals(44+189000*4,audio.size)
        assertEquals("RIFF",String(audio,0,4))
        assertEquals(22050,ByteBuffer.wrap(audio).order(ByteOrder.LITTLE_ENDIAN).getInt(24))
        assertTrue(audio.drop(44).any{it.toInt()!=0})
        assertFalse(mixer.wav(listOf(1,2,3,0),4).contentEquals(audio))
    }
}
