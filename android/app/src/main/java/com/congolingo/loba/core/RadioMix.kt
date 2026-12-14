package com.congolingo.loba.core

import org.json.JSONArray
import org.json.JSONObject

/** A short session scoped to a course and a local date. Rebuild the queue by replaying
 * saved answers. No audio, account details or lesson copies go into the draft. */
class RadioMix private constructor(
    val words: List<Word>, val ui: UiLang, val language: String, val day: String
) {
    private val targets = mutableListOf(0, 1, 2)
    private val answers = mutableListOf<Int>()
    val turn get() = answers.size
    val finished get() = turn == targets.size
    val reverse get() = turn >= 3
    val target get() = targets.getOrNull(turn)
    val firstPass get() = (0 until minOf(3,turn)).count { answers[it] == it }
    val rescued get() = answers.indices.count { it >= 3 && answers[it] == targets[it] }
    var earned: Int? = null
        private set
    val order: List<Int> get() {
        val options = mutableListOf(0,1,2)
        var seed = hash("$day:$turn:" + words.joinToString("") { it.term })
        for (i in 2 downTo 1) {
            java.util.Collections.swap(options, i, seed % (i + 1))
            seed /= i + 1
        }
        return options
    }
    fun clip(word: Word): String? {
        val id = normalized(word.term)
        return if (language == "ln" && id in local) "radio_$id" else null
    }
    fun answer(choice: Int): Boolean {
        val index = target ?: return false
        if (choice !in words.indices) return false
        if (!reverse && index != choice) targets.add(index)
        answers.add(choice)
        return true
    }

    fun settle(state: GameState, now: Double, today: String): GameState {
        if (!finished || earned != null || state.lang != language || day != today) return state
        var next = state
        var combo = 0
        var best = 0
        var misses = 0
        for (i in answers.indices) {
            val term = words[targets[i]].term
            val correct = answers[i] == targets[i]
            if (correct) { combo++; best = maxOf(combo,best) } else { combo = 0; misses++ }
            if (i >= 3 && !correct) continue
            if (correct && (next.words[Rules.wordKey(language,term)]?.due ?: 0.0) > now) continue
            next = Rules.recordWord(next,language,term,correct,now)
        }
        val result = Rules.SessionResult(Rules.SessionKind.PRACTICE, mistakes = misses, bestCombo = best)
        val (updated,reward) = Rules.completeSession(next,result,now,today)
        earned = reward.xp
        return updated
    }

    fun saved(): JSONObject = JSONObject().put("day",day).put("terms",JSONArray(words.map { it.term }))
        .put("answers",JSONArray(answers)).put("earned",earned)

    companion object {
        private val local = setOf("mbote","matondo","sangonini","ozalimalamu","nazalimalamu","kendemalamu","tikalamalamu","lobamalembe","nayokite")
        private fun normalized(text: String) = text.lowercase().replace(Regex("[\\p{P}\\s\\p{Z}]"),"")
        private fun hash(text: String) = text.toByteArray().fold(17L) { result, b ->
            (result * 131 + (b.toInt() and 255)) % 2147483647L
        }.toInt()

        fun make(s: GameState, pool: List<Word>, day: String, now: Double, saved: JSONObject? = null): RadioMix? {
            fun distinct(input: List<Word>): List<Word> {
                val terms = mutableSetOf<String>()
                val captions = mutableSetOf<String>()
                val result = mutableListOf<Word>()
                for (word in input) {
                    val a = normalized(word.term)
                    val b = normalized(word.meaning(s.ui))
                    if (a.isEmpty() || b.isEmpty() || a in terms || b in captions) continue
                    terms.add(a); captions.add(b); result.add(word)
                    if (result.size == 3) break
                }
                return result
            }
            if (saved != null && saved.optString("day") == day) {
                val ids = saved.optJSONArray("terms")
                val answers = saved.optJSONArray("answers")
                if (ids != null && ids.length() == 3 && answers != null && answers.length() <= 6) {
                    val trio = distinct((0..2).mapNotNull { i -> pool.firstOrNull { it.term == ids.optString(i) } })
                    if (trio.size == 3) {
                        val mix = RadioMix(trio,s.ui,s.lang,day)
                        val paid = saved.optInt("earned",-1)
                        if ((0 until answers.length()).all { mix.answer(answers.optInt(it,-1)) } && mix.finished == (paid >= 0)) {
                            mix.earned = paid.takeIf { it >= 0 }
                            return mix
                        }
                    }
                }
            }
            val due = Rules.reviewWords(s,s.lang,pool,now)
            val ranked = pool.sortedWith(compareBy<Word> { Rules.wordKey(s.lang,it.term) in s.words }
                .thenBy { it.audio == null && !(s.lang == "ln" && normalized(it.term) in local) }
                .thenBy { hash("$day:${it.term}:$day${it.term}") })
            val trio = distinct(due.take(2) + ranked.filter { Rules.wordKey(s.lang,it.term) !in s.words } + due + ranked)
            return if (trio.size == 3) RadioMix(trio,s.ui,s.lang,day) else null
        }
    }
}
