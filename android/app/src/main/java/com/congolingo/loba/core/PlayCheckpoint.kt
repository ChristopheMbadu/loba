package com.congolingo.loba.core

import org.json.JSONArray
import org.json.JSONObject
import java.util.Locale

/** Local drafts are separate from completed progress synced to the account. */
object PlayCheckpoint {
    private const val prefix = "loba-play-v1:"
    fun key(owner: String?, language: String, activity: String) =
        prefix + JSONArray(listOf(owner?.lowercase(Locale.ROOT) ?: "guest", language, activity)).toString()
    fun save(key: String, json: JSONObject) { Prefs.store.edit().putString(key, json.toString()).apply() }
    fun load(key: String): JSONObject? = try { Prefs.store.getString(key, null)?.let(::JSONObject) } catch (_: Exception) { null }
    fun remove(key: String) { Prefs.store.edit().remove(key).apply() }
    fun clear() {
        val edit = Prefs.store.edit()
        Prefs.store.all.keys.filter { it.startsWith(prefix) }.forEach { edit.remove(it) }
        edit.apply()
    }
}

sealed class LessonAnswer {
    data class Choice(val word: Word) : LessonAnswer()
    data class Tiles(val tiles: List<String>) : LessonAnswer()
    data class Text(val text: String) : LessonAnswer()
    data object Matched : LessonAnswer()
}

data class LessonDraft(val answer: LessonAnswer? = null, val matched: Set<Int> = emptySet(), val meaningOrder: List<Int> = emptyList())

private fun Word.saved() = JSONObject().put("term", term).put("fr", fr).put("en", en).put("audio", audio)
    .put("guessWord", guessWord).put("example", example).put("exampleFr", exampleFr).put("exampleEn", exampleEn).put("exampleAudio", exampleAudio)
private fun Sentence.saved() = JSONObject().put("fr", fr).put("en", en).put("answer", answer).put("distractors", JSONArray(distractors)).put("audio", audio)
private fun JSONObject.word(key: String) = requireNotNull(CatalogParser.word(getJSONObject(key)))
private fun JSONObject.words(key: String) = getJSONArray(key).items().map { requireNotNull(CatalogParser.word(it)) }
private fun JSONObject.strings(key: String) = getJSONArray(key).items().map { it as String }
private fun JSONObject.ints(key: String) = getJSONArray(key).items().map { (it as Number).toInt() }

private fun Exercise.saved(): JSONObject {
    val o = JSONObject().put("id", id).put("retry", retry)
    fun word(w: Word) { o.put("word", w.saved()) }
    fun options(ws: List<Word>) { o.put("options", JSONArray(ws.map { it.saved() })) }
    when (val k = kind) {
        is ExerciseKind.Meaning -> { o.put("kind", "meaning").put("new", k.isNew); word(k.word); options(k.options) }
        is ExerciseKind.Term -> { o.put("kind", "term"); word(k.word); options(k.options) }
        is ExerciseKind.Listen -> { o.put("kind", "listen"); word(k.word); options(k.options) }
        is ExerciseKind.Match -> { o.put("kind", "match"); options(k.words) }
        is ExerciseKind.Build -> { o.put("kind", "build").put("sentence", k.sentence.saved()).put("tiles", JSONArray(k.tiles)) }
        is ExerciseKind.Type -> { o.put("kind", "type"); word(k.word) }
    }
    return o
}
private fun exercise(o: JSONObject): Exercise {
    val kind = when (o.getString("kind")) {
        "meaning" -> ExerciseKind.Meaning(o.word("word"), o.words("options"), o.getBoolean("new"))
        "term" -> ExerciseKind.Term(o.word("word"), o.words("options"))
        "listen" -> ExerciseKind.Listen(o.word("word"), o.words("options"))
        "match" -> ExerciseKind.Match(o.words("options"))
        "build" -> ExerciseKind.Build(requireNotNull(CatalogParser.sentence(o.getJSONObject("sentence"))), o.strings("tiles"))
        "type" -> ExerciseKind.Type(o.word("word"))
        else -> error("Unknown exercise")
    }
    return Exercise(o.getString("id"), kind, o.getBoolean("retry"))
}

data class LessonCheckpoint(val session: LessonSession, val draft: LessonDraft) {
    val json: JSONObject get() {
        val s = session
        val o = JSONObject().put("queue", JSONArray(s.queue.map { it.saved() })).put("index", s.index).put("total", s.total)
            .put("solved", s.solved).put("status", s.status.name).put("mistakes", s.mistakes).put("combo", s.combo).put("bestCombo", s.bestCombo)
            .put("matched", JSONArray(draft.matched.toList())).put("meaningOrder", JSONArray(draft.meaningOrder))
        val answer = when (val a = draft.answer) {
            is LessonAnswer.Choice -> JSONObject().put("kind", "choice").put("word", a.word.saved())
            is LessonAnswer.Tiles -> JSONObject().put("kind", "tiles").put("tiles", JSONArray(a.tiles))
            is LessonAnswer.Text -> JSONObject().put("kind", "text").put("text", a.text)
            LessonAnswer.Matched -> JSONObject().put("kind", "matched")
            null -> null
        }
        return o.put("answer", answer)
    }
    companion object {
        fun from(o: JSONObject?): LessonCheckpoint? = try {
            requireNotNull(o)
            val queue = o.getJSONArray("queue").items().map { exercise(it as JSONObject) }
            val s = LessonSession(queue, o.getInt("index"), o.getInt("total"), o.getInt("solved"), SessionStatus.valueOf(o.getString("status")),
                o.getInt("mistakes"), o.getInt("combo"), o.getInt("bestCombo"))
            require(queue.size in 1..500 && s.index in queue.indices && s.total in 1..queue.size && s.solved in 0..s.total)
            require(s.mistakes >= 0 && s.combo >= 0 && s.bestCombo >= s.combo && queue.map { it.id }.toSet().size == queue.size)
            val a = o.optJSONObject("answer")
            val answer = when (a?.getString("kind")) {
                "choice" -> LessonAnswer.Choice(a.word("word"))
                "tiles" -> LessonAnswer.Tiles(a.strings("tiles"))
                "text" -> LessonAnswer.Text(a.getString("text"))
                "matched" -> LessonAnswer.Matched
                null -> null
                else -> error("Unknown answer")
            }
            val draft = LessonDraft(answer, o.ints("matched").toSet(), o.ints("meaningOrder"))
            val match = s.current?.kind as? ExerciseKind.Match
            if (match != null) {
                val indices = match.words.indices.toSet()
                require(indices.isNotEmpty() && indices.containsAll(draft.matched))
                require(draft.meaningOrder.isEmpty() || (draft.meaningOrder.size == indices.size && draft.meaningOrder.toSet() == indices))
            }
            LessonCheckpoint(s, draft)
        } catch (_: Exception) { null }
    }
}

data class PuzzleCheckpoint(val puzzle: Puzzle, val found: List<String>, val hinted: Set<String>) {
    val json: JSONObject get() = JSONObject().put("unit", puzzle.unit.id).put("grid", JSONArray(puzzle.grid.map { JSONArray(it) }))
        .put("found", JSONArray(found)).put("hinted", JSONArray(hinted.toList()))
        .put("entries", JSONArray(puzzle.entries.map { e ->
            JSONObject().put("word", e.word.saved()).put("cells", JSONArray(e.cells.map { JSONArray(listOf(it.row, it.col)) }))
                .put("example", e.example?.let { JSONArray(listOf(it.text, it.fr, it.en)) })
        }))
    companion object {
        fun from(o: JSONObject?, unit: LessonUnit): PuzzleCheckpoint? = try {
            requireNotNull(o)
            require(o.getString("unit") == unit.id)
            val grid = o.getJSONArray("grid").items().map { (it as JSONArray).items().map { s -> s as String } }
            require(grid.size == Puzzle.size && grid.all { it.size == Puzzle.size })
            val entries = o.getJSONArray("entries").items().map {
                val e = it as JSONObject
                val word = e.word("word")
                val letters = requireNotNull(Puzzle.letters(word.term))
                val cells = e.getJSONArray("cells").items().map { cell ->
                    val pair = cell as JSONArray
                    require(pair.length() == 2)
                    Puzzle.Cell(pair.getInt(0), pair.getInt(1)).also { c -> require(c.row in 0 until Puzzle.size && c.col in 0 until Puzzle.size) }
                }
                require(cells.size == letters.size && cells.map { c -> grid[c.row][c.col] } == letters)
                val example = e.optJSONArray("example")?.let { ex -> require(ex.length() == 3); Puzzle.Example(ex.getString(0), ex.getString(1), ex.getString(2)) }
                Puzzle.Entry(word, letters, cells, example)
            }
            val found = o.strings("found"); val hinted = o.strings("hinted").toSet(); val ids = entries.map { it.id }.toSet()
            require(entries.size in 3..Puzzle.count && ids.size == entries.size && found.size == found.toSet().size)
            require(ids.containsAll(found) && ids.containsAll(hinted) && found.size < entries.size)
            PuzzleCheckpoint(Puzzle(unit, entries, grid), found, hinted)
        } catch (_: Exception) { null }
    }
}
