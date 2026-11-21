package com.congolingo.loba

import com.congolingo.loba.core.*
import org.json.JSONObject
import org.junit.Assert.*
import org.junit.Test
import java.io.File
import kotlin.random.Random

class PlayCheckpointTest {
    private val unit get() = CatalogParser.bundled(File("src/main/assets/lessons.json").readText()).units("ln").first()
    @Test fun exerciseQueueAndGradedAnswersSurviveRestart() {
        val w = unit.words.first()
        val words = unit.words
        val sentence = Sentence("Bonjour maman", "Hello mother", "Mbote Mama", listOf("Mai"))
        val kinds = listOf(ExerciseKind.Meaning(w, words, true), ExerciseKind.Term(w, words), ExerciseKind.Listen(w, words),
            ExerciseKind.Match(words), ExerciseKind.Build(sentence, listOf("Mama", "Mai", "Mbote")), ExerciseKind.Type(w))
        val session = LessonSession(kinds.mapIndexed { i, k -> Exercise("e$i", k) }).grade(Grade.WRONG)
        val saved = LessonCheckpoint(session, LessonDraft(answer = LessonAnswer.Choice(words.last())))
        val restored = LessonCheckpoint.from(JSONObject(saved.json.toString()))!!
        assertEquals(saved, restored)
        assertEquals(session, restored.session.grade(Grade.CORRECT))
        assertEquals(1, restored.session.next().index)
        assertTrue(restored.session.queue.last().retry)
        assertNull(LessonCheckpoint.from(saved.json.put("index", -1)))
        assertNull(LessonCheckpoint.from(saved.json.put("index", session.queue.size)))
    }
    @Test fun partialPairsAndUnsubmittedAnswersSurviveRestart() {
        val words = unit.words.take(4)
        val session = LessonSession(listOf(Exercise("match", ExerciseKind.Match(words))))
        val draft = LessonDraft(matched = setOf(0, 2), meaningOrder = listOf(2, 0, 3, 1))
        val saved = LessonCheckpoint(session, draft)
        assertEquals(saved, LessonCheckpoint.from(JSONObject(saved.json.toString())))
        for (answer in listOf(LessonAnswer.Tiles(listOf("Mbote", "Mama")), LessonAnswer.Text("Mbɔ́te"), LessonAnswer.Matched)) {
            val withAnswer = saved.copy(draft = draft.copy(answer = answer))
            assertEquals(withAnswer, LessonCheckpoint.from(JSONObject(withAnswer.json.toString())))
        }
        assertNull(LessonCheckpoint.from(saved.copy(draft = draft.copy(matched = setOf(99))).json))
        assertNull(LessonCheckpoint.from(saved.copy(draft = draft.copy(meaningOrder = listOf(0, 0, 1, 2))).json))
    }
    @Test fun exactPuzzleAndHintsSurviveRestart() {
        val unit = unit
        val units = CatalogParser.bundled(File("src/main/assets/lessons.json").readText()).units("ln")
        val puzzle = Puzzle.make(unit, units, Random(7))!!
        val found = puzzle.entries.take(2).map { it.id }
        val checkpoint = PuzzleCheckpoint(puzzle, found, setOf(found.last()))
        assertEquals(checkpoint, PuzzleCheckpoint.from(JSONObject(checkpoint.json.toString()), unit))
        assertNull(PuzzleCheckpoint.from(checkpoint.json.put("unit", "wrong"), unit))
        assertNull(PuzzleCheckpoint.from(checkpoint.json.put("grid", org.json.JSONArray(listOf("bad"))), unit))
        assertNull(PuzzleCheckpoint.from(checkpoint.copy(found = puzzle.entries.map { it.id }).json, unit))
    }
    @Test fun draftsAreSeparatedByAccountLanguageAndActivity() {
        val key = PlayCheckpoint.key("a@example.com", "ln", "lesson:u:0")
        assertEquals(key, PlayCheckpoint.key("A@EXAMPLE.COM", "ln", "lesson:u:0"))
        assertNotEquals(key, PlayCheckpoint.key("b@example.com", "ln", "lesson:u:0"))
        assertNotEquals(key, PlayCheckpoint.key("a@example.com", "sw", "lesson:u:0"))
        assertNotEquals(key, PlayCheckpoint.key("a@example.com", "ln", "lesson:u:1"))
        assertNotEquals(key, PlayCheckpoint.key(null, "ln", "lesson:u:0"))
    }
}
