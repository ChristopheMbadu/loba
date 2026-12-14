package com.congolingo.loba

import com.congolingo.loba.core.*
import java.io.File
import org.json.JSONObject
import org.json.JSONArray
import org.junit.Assert.*
import org.junit.Test

class CurriculumJourneyTest {
    @Test fun completeBothCoursesWithRetriesAndReloads() {
        val path = System.getenv("CONGOLINGO_TEST_CATALOG") ?: "src/main/assets/lessons.json"
        val raw = File(path).readText()
        val bundled = raw.trimStart().startsWith("[")
        val expected = if (bundled) JSONArray(raw).length() else JSONObject(raw).getJSONArray("lessons").length()
        val catalog = if (bundled) CatalogParser.bundled(raw) else requireNotNull(CatalogParser.published(raw))
        var count = 0
        for (language in catalog.languages.map { it.code }) {
            val units = catalog.units(language)
            assertTrue(units.isNotEmpty())
            for (ui in UiLang.entries) for (audio in listOf(true, false)) {
                var state = GameState(lang = language, ui = ui)
                for ((position, unit) in units.withIndex()) {
                    assertTrue(Rules.unitUnlocked(state, units, position))
                    for (index in 0 until lessonsPerUnit) {
                        if (position < units.lastIndex) assertFalse(Rules.unitUnlocked(state, units, position + 1))
                        val queue = LessonBuilder.lesson(unit, index, Rules.unlockedWords(state, units), audio, emptySet())
                        assertTrue(queue.isNotEmpty())
                        var session = LessonSession(queue).grade(Grade.WRONG).next()
                        repeat(queue.size) { session = session.grade(Grade.CORRECT).next() }
                        assertTrue(session.finished && session.mistakes == 1 && session.progress == 1.0)
                        val result = Rules.SessionResult(Rules.SessionKind.LESSON, unit.id, index, session.mistakes, session.bestCombo)
                        val (after, reward) = Rules.completeSession(state, result, 1000.0, "2026-12-14")
                        assertEquals(10, reward.xp)
                        assertEquals(state.xp + reward.xp, after.xp)
                        state = requireNotNull(GameState.from(JSONObject(after.json.toString())))
                        assertEquals(index + 1, state.progress[unit.id])
                        assertEquals(after.xp, state.xp)
                        assertEquals(language, state.lang)
                        assertEquals(ui, state.ui)
                        count++
                    }
                    assertTrue(Rules.unitDone(state, unit))
                }
            }
        }
        assertEquals(expected * lessonsPerUnit * 4, count)
    }
}
