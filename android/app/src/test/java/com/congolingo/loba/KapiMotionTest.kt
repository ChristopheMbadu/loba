package com.congolingo.loba

import com.congolingo.loba.core.*
import java.io.File
import org.junit.Assert.*
import org.junit.Test

class KapiMotionTest {
    @Test fun elongaUsesTheSavedResult() {
        val perfect = Rules.SessionResult(Rules.SessionKind.LESSON, "greetings", 0, 0, 5)
        val ordinary = perfect.copy(mistakes = 1)
        val last = ordinary.copy(lessonIndex = lessonsPerUnit - 1)
        fun finish(state: GameState, lesson: Rules.SessionResult) = Rules.completeSession(state, lesson, 0.0, "2026-12-12")
        val (after, reward) = finish(GameState(), perfect)
        assertEquals(Rules.Celebration.PERFECT, reward.celebration)
        assertEquals(1, after.lessonsDone)
        assertEquals(Game.perfectReward, reward.gems)
        assertNull(finish(GameState(), ordinary).second.celebration)
        val (complete, unit) = finish(after, last)
        assertEquals(Rules.Celebration.UNIT, unit.celebration)
        assertEquals(0, unit.gems)
        assertNull(finish(complete, last).second.celebration)
        val six = GameState(streak = 6, lastActiveDay = "2026-12-11")
        val (seven, week) = finish(six, ordinary)
        assertEquals(Rules.Celebration.WEEK, week.celebration)
        assertEquals(7, seven.streak)
        assertNull(finish(seven, ordinary).second.celebration)
        assertNull(finish(six, perfect.copy(kind = Rules.SessionKind.PRACTICE)).second.celebration)
    }

    @Test fun completeTransparentReels() {
        for (clip in KapiClip.entries) {
            val bytes = File("src/main/assets/kapi-splash/${clip.filename}.frames").readBytes()
            val reel = KapiReel(bytes, clip)
            assertEquals(bytes.size, reel.offset(clip.frames))
            for (i in 0 until clip.frames) {
                assertTrue(reel.length(i) > 30)
                assertEquals("VP8X", String(bytes, reel.offset(i) + 12, 4, Charsets.US_ASCII))
                assertTrue((bytes[reel.offset(i) + 20].toInt() and 0x10) != 0)
            }
            assertTrue(runCatching { KapiReel(bytes.copyOf(bytes.size - 1), clip) }.isFailure)
        }
    }
}
