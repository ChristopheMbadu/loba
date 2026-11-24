package com.congolingo.loba.core

import org.json.JSONObject
import kotlin.random.Random

/**
 * Numbers and colours: the words come from `basics.json`, kept apart from the screens so a teacher can
 * correct them. iOS reads the same file in `Basics.swift`.
 */
data class BasicsData(val numbers: Numbers, val colors: List<Paint>) {
    data class Numbers(
        /** The words for 1 to 9, at their own index (index 0 is empty). */
        val units: List<String>,
        val ten: String,
        /** The word that goes before a unit to make tens: "ntuku mibale" is 20. */
        val tens: String,
        val and: String,
        val hundred: String,
        val entries: Map<Int, Word> = emptyMap(),
    )

    data class Paint(val id: String, val term: String, val hex: String, val fr: String, val en: String, val recording: Word? = null)
    fun withStudio(words: List<Word>): BasicsData {
        val entries = mutableMapOf<Int, Word>()
        val paints = colors.toMutableList()
        val byTerm = (1..100).associateBy { Basics.word(it, numbers).lowercase() }
        for (word in words) {
            val n = word.fr.toIntOrNull() ?: word.en.toIntOrNull() ?: byTerm[word.term.lowercase()]
            if (n != null && n in 1..100) {
                if (entries[n]?.audio == null || word.audio != null) entries[n] = word
            } else {
                val i = paints.indexOfFirst { it.en.equals(word.en, true) || it.fr.equals(word.fr, true) }
                if (i >= 0 && (paints[i].recording?.audio == null || word.audio != null)) {
                    paints[i] = paints[i].copy(term = word.term, recording = word)
                }
            }
        }
        return copy(numbers = numbers.copy(entries = entries), colors = paints)
    }
}

object Basics {
    /** The words of one language, from the text of `basics.json`. Null when the language is not there or a word is missing. */
    fun decode(json: String, lang: String): BasicsData? = try {
        val o = JSONObject(json).getJSONObject("languages").getJSONObject(lang)
        val n = o.getJSONObject("numbers")
        val units = n.getJSONArray("units").items().map { it as String }
        require(units.size == 10)
        val colors = o.getJSONArray("colors").items().map {
            val c = it as JSONObject
            BasicsData.Paint(c.getString("id"), c.getString("term"), c.getString("hex"), c.getString("fr"), c.getString("en"))
        }
        BasicsData(BasicsData.Numbers(units, n.getString("ten"), n.getString("tens"), n.getString("and"), n.getString("hundred")), colors)
    } catch (_: Exception) { null }

    fun bundled(lang: String): BasicsData? =
        try { decode(appContext.assets.open("basics.json").bufferedReader().use { it.readText() }, lang) } catch (_: Exception) { null }

    /** The words that make a number from 1 to 100, in order: 35 is ["ntuku", "misato", "na", "mitano"]. */
    fun parts(n: Int, d: BasicsData.Numbers): List<String> {
        d.entries[n]?.let { return it.term.split(Regex("\\s+")) }
        if (n >= 100) return listOf(d.hundred)
        val tens = n / 10
        val unit = n % 10
        val out = (if (tens == 1) listOf(d.ten) else if (tens > 1) listOf(d.tens, d.units[tens]) else emptyList()).toMutableList()
        if (unit > 0) {
            if (out.isNotEmpty()) out += d.and
            out += d.units[unit]
        }
        return out
    }

    fun word(n: Int, d: BasicsData.Numbers): String = parts(n, d).joinToString(" ")

    // MARK: levels

    /** @param numbers the numbers practised; none for the colours. */
    data class Level(val id: String, val numbers: List<Int>) {
        val colours: Boolean get() = numbers.isEmpty()
    }

    val levels = listOf(
        Level("n1", (1..5).toList()),
        Level("n2", (6..10).toList()),
        Level("n3", (11..19).toList()),
        Level("n4", (20..90 step 10).toList()),
        Level("n5", (21..100).filter { it % 10 != 0 || it == 100 }),
        Level("c1", emptyList()),
    )

    /** A level opens once the one before it has a star. The colours are open from the start. */
    fun open(level: Level, stars: Map<String, Int>): Boolean {
        val at = levels.indexOf(level)
        if (level.colours || at <= 0) return true
        return (stars[levels[at - 1].id] ?: 0) > 0
    }

    fun stars(mistakes: Int, total: Int): Int = if (mistakes == 0) 3 else if (mistakes <= 2) 2 else if (mistakes * 2 <= total) 1 else 0

    // MARK: questions

    sealed class Ask {
        /** This many shapes: which word? */
        data class Count(val n: Int, val options: List<Int>) : Ask()
        /** This word: which figure? */
        data class Read(val n: Int, val options: List<Int>) : Ask()
        /** This figure: put its words in order, from a tray with a few that do not belong. */
        data class Build(val n: Int, val tray: List<String>) : Ask()
        /** This colour word: which paint? (Places in `colors`.) */
        data class Paint(val color: Int, val options: List<Int>) : Ask()
        /** This paint: which word? */
        data class Name(val color: Int, val options: List<Int>) : Ask()
    }

    private fun choices(answer: Int, pool: List<Int>, rng: Random): List<Int> =
        (pool.filter { it != answer }.shuffled(rng).take(3) + answer).shuffled(rng)

    fun round(level: Level, data: BasicsData, count: Int = 8, rng: Random = Random): List<Ask> {
        val pool = if (level.colours) data.colors.indices.toList() else level.numbers
        if (pool.isEmpty()) return emptyList()
        val order = mutableListOf<Int>()
        while (order.size < count) order += pool.shuffled(rng)
        if (level.colours) {
            return order.take(count).mapIndexed { i, c ->
                val options = choices(c, pool, rng)
                if (i % 2 == 0) Ask.Paint(c, options) else Ask.Name(c, options)
            }
        }
        val small = pool.max() <= 10
        return order.take(count).mapIndexed { i, n ->
            if (small) return@mapIndexed if (i % 2 == 0) Ask.Count(n, choices(n, pool, rng)) else Ask.Read(n, choices(n, pool, rng))
            // Past ten, numbers are built from parts: mostly that, with a reading question now and then.
            if (i % 3 == 2) return@mapIndexed Ask.Read(n, choices(n, pool, rng))
            val right = parts(n, data.numbers)
            val extra = data.numbers.units.filter { it.isNotEmpty() && it !in right }.shuffled(rng).take(2)
            Ask.Build(n, (right + extra).shuffled(rng))
        }
    }

    // MARK: stars, kept on this phone for each learner and language

    fun key(): String = "basics.${AppStore.learner?.email?.lowercase() ?: "guest"}.${AppStore.state.lang}"

    fun readStars(key: String): Map<String, Int> = Prefs.intMap(key)

    fun keep(stars: Int, level: Level, key: String) {
        val all = readStars(key)
        Prefs.setIntMap(key, all + (level.id to maxOf(all[level.id] ?: 0, stars)))
    }
}
