package com.congolingo.loba

import com.congolingo.loba.core.Basics
import org.junit.Assert.*
import org.junit.Test
import java.io.File
import kotlin.random.Random

/** The same checks as `BasicsTests.swift`, on the same `basics.json`. */
class BasicsTest {
    private val json by lazy { File("src/main/assets/basics.json").readText() }
    private val ln by lazy { Basics.decode(json, "ln")!! }

    @Test fun publishedRecordingsFollowTheMeaning() {
        val number = com.congolingo.loba.core.Word("corrected number", "35", "35", "number-recording")
        val blue = com.congolingo.loba.core.Word("corrected blue", "bleu", "blue", "colour-recording")
        val data = ln.withStudio(listOf(number, blue, number.copy(term = "duplicate", audio = null)))
        assertEquals(number, data.numbers.entries[35])
        assertEquals(listOf("corrected", "number"), Basics.parts(35, data.numbers))
        assertEquals(blue, data.colors.first { it.id == "blue" }.recording)
        assertEquals(Basics.word(34, ln.numbers), Basics.word(34, data.numbers))
    }

    @Test fun numbersAreSpelledFromTheirParts() {
        val n = ln.numbers
        val expected = listOf(
            1 to "moko", 7 to "nsambo", 10 to "zomi", 11 to "zomi na moko", 19 to "zomi na libwa", 20 to "ntuku mibale",
            35 to "ntuku misato na mitano", 90 to "ntuku libwa", 99 to "ntuku libwa na libwa", 100 to "nkama",
        )
        for ((number, word) in expected) assertEquals("$number", word, Basics.word(number, n))
        assertEquals(listOf("ntuku", "minei", "na", "mwambe"), Basics.parts(48, n))
    }

    @Test fun sixColoursAndNoDataForAnUnknownLanguage() {
        assertEquals(6, ln.colors.size)
        assertEquals(6, ln.colors.map { it.id }.toSet().size)
        assertNull(Basics.decode(json, "xx"))
    }

    @Test fun starsAndLevelsOpeningInOrder() {
        assertEquals(listOf(3, 2, 1, 0), listOf(0, 2, 4, 5).map { Basics.stars(it, 8) })
        assertTrue(Basics.open(Basics.levels[0], emptyMap()))
        assertFalse(Basics.open(Basics.levels[1], emptyMap()))
        assertTrue(Basics.open(Basics.levels[1], mapOf("n1" to 1)))
        assertTrue("colours are open from the start", Basics.open(Basics.levels.last(), emptyMap()))
    }

    @Test fun everyRoundIsWellFormed() {
        val rng = Random(7)
        for (level in Basics.levels) {
            repeat(50) {
                val round = Basics.round(level, ln, rng = rng)
                assertEquals("${level.id}: eight questions", 8, round.size)
                for (ask in round) {
                    when (ask) {
                        is Basics.Ask.Count -> { numberChoices(level, ask.n, ask.options); assertTrue("only small numbers are counted", ask.n <= 10) }
                        is Basics.Ask.Read -> numberChoices(level, ask.n, ask.options)
                        is Basics.Ask.Build -> {
                            val left = ask.tray.toMutableList()
                            for (part in Basics.parts(ask.n, ln.numbers)) assertTrue("${level.id}: tray for ${ask.n} lacks $part", left.remove(part))
                            assertEquals("${level.id}: two words that do not belong", 2, left.size)
                        }
                        is Basics.Ask.Paint -> colourChoices(level, ask.color, ask.options)
                        is Basics.Ask.Name -> colourChoices(level, ask.color, ask.options)
                    }
                }
            }
        }
    }

    private fun numberChoices(level: Basics.Level, value: Int, options: List<Int>) {
        assertTrue("${level.id}: choices for $value", value in options && options.toSet().size == options.size && options.size == minOf(4, level.numbers.size))
        assertTrue("${level.id}: $value belongs", value in level.numbers)
    }

    private fun colourChoices(level: Basics.Level, color: Int, options: List<Int>) {
        assertTrue("${level.id}: colour choices", color in options && options.toSet().size == 4)
    }
}
