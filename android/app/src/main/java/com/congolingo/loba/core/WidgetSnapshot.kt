package com.congolingo.loba.core

import org.json.JSONObject
import java.time.LocalDate
import java.time.LocalDateTime
import java.time.temporal.ChronoUnit

/**
 * What the home-screen widgets know about the learner. The app saves it each time the streak, today's XP
 * or the language changes; the widgets only ever read it.
 * Nothing that identifies the learner is in here. iOS keeps the same fields in `WidgetSnapshot.swift`.
 */
data class WidgetSnapshot(
    /** The streak as it stood on `lastActiveDay`. */
    val streak: Int = 0,
    val lastActiveDay: String? = null,
    val freezes: Int = 0,
    val goal: Int = 20,
    /** The day `xp` was earned on (YYYY-MM-DD, local). */
    val xpDay: String = "",
    val xp: Int = 0,
    val french: Boolean = true,
    /** False until someone has started learning on this phone. */
    val started: Boolean = false,
) {
    val json: JSONObject
        get() = JSONObject().put("streak", streak).put("lastActiveDay", lastActiveDay ?: JSONObject.NULL).put("freezes", freezes)
            .put("goal", goal).put("xpDay", xpDay).put("xp", xp).put("french", french).put("started", started)

    fun save() = Prefs.store.edit().putString(key, json.toString()).apply()

    companion object {
        private const val key = "widget-snapshot"

        fun from(o: JSONObject): WidgetSnapshot? = try {
            WidgetSnapshot(
                o.getInt("streak"), if (o.isNull("lastActiveDay")) null else o.getString("lastActiveDay"), o.getInt("freezes"),
                o.getInt("goal"), o.getString("xpDay"), o.getInt("xp"), o.getBoolean("french"), o.getBoolean("started"),
            )
        } catch (_: Exception) { null }

        fun load(): WidgetSnapshot? = Prefs.store.getString(key, null)?.let { try { from(JSONObject(it)) } catch (_: Exception) { null } }
    }
}

/**
 * How the widget should look at one moment: the same snapshot reads differently in the morning,
 * in the evening with the streak still to save, and once today's lesson is done.
 */
data class WidgetMoment(
    val mood: Mood,
    /** The streak to show at this moment (0 once it has lapsed). */
    val streak: Int,
    val done: Boolean,
    val xp: Int,
    val goal: Int,
    val french: Boolean,
    /** Whole hours left in the day, for the last call. */
    val hoursLeft: Int,
) {
    enum class Mood { AWAY, FRESH, HELLO, WAITING, WORRIED, LAST_CALL, PROUD, REST }

    private fun l(fr: String, en: String): String = if (french) fr else en

    /** A word of Lingala, said the way Kapi would say it. */
    val call: String
        get() = when (mood) {
            Mood.AWAY, Mood.HELLO -> "Mbote !"
            Mood.FRESH -> "Tobanda !"
            Mood.WAITING -> "Yaka !"
            Mood.WORRIED -> "Kobosana te !"
            Mood.LAST_CALL -> "Noki noki !"
            Mood.PROUD -> "Malamu mingi !"
            Mood.REST -> "Lala malamu"
        }

    val line: String
        get() = when (mood) {
            Mood.AWAY -> l("Ouvre l’appli pour commencer.", "Open the app to begin.")
            Mood.FRESH -> l("Commence ta série aujourd’hui.", "Start your streak today.")
            Mood.HELLO -> l("Ta leçon du jour t’attend.", "Today’s lesson is waiting.")
            Mood.WAITING -> l("5 minutes pour garder ta série.", "5 minutes to keep your streak.")
            Mood.WORRIED -> l("Ta série de $streak j t’attend encore.", "Your $streak-day streak is still waiting.")
            Mood.LAST_CALL -> l("Plus que $hoursLeft h pour sauver ta série !", "Only $hoursLeft h left to save your streak!")
            Mood.PROUD -> l("Série à l’abri pour aujourd’hui.", "Streak safe for today.")
            Mood.REST -> l("Repose-toi. À demain !", "Rest now. See you tomorrow!")
        }

    val streakLabel: String get() = l(if (streak == 1) "jour" else "jours", if (streak == 1) "day" else "days")

    /** Kapi's pose (or the sleeping elephant, once the day is done and it is late). */
    val art: String
        get() = when (mood) {
            Mood.AWAY, Mood.FRESH, Mood.HELLO -> "w-kapi-wave"
            Mood.WAITING -> "w-kapi-blink"
            Mood.WORRIED -> "w-kapi-crouch"
            Mood.LAST_CALL -> "w-kapi-land"
            Mood.PROUD -> "w-kapi-jump"
            Mood.REST -> "w-elephant-rest"
        }

    companion object {
        /** The hours at which the mood can change, so the widget is redrawn then. */
        val turns = listOf(0, 12, 17, 21)

        private fun days(from: String, to: String): Int? = try {
            ChronoUnit.DAYS.between(LocalDate.parse(from), LocalDate.parse(to)).toInt()
        } catch (_: Exception) { null }

        /** The look of the widget at `now` (iOS: `WidgetMoment(snapshot, at: date)`). */
        fun at(snapshot: WidgetSnapshot?, now: LocalDateTime = LocalDateTime.now()): WidgetMoment {
            val today = Game.dayKey(now.toLocalDate())
            val hour = now.hour
            val hoursLeft = maxOf(1, 24 - hour)
            if (snapshot == null || !snapshot.started) {
                return WidgetMoment(Mood.AWAY, 0, false, 0, snapshot?.goal ?: 20, snapshot?.french ?: true, hoursLeft)
            }
            val s = snapshot
            val done = s.lastActiveDay == today
            // The same rule as the app: a day missed is forgiven while there are freezes to cover it.
            val gap = s.lastActiveDay?.let { days(it, today) }
            val streak = if (gap != null && (gap <= 1 || gap - 1 <= s.freezes)) s.streak else 0
            val mood = when {
                done -> if (hour >= 21) Mood.REST else Mood.PROUD
                streak == 0 -> Mood.FRESH
                hour < 12 -> Mood.HELLO
                hour < 17 -> Mood.WAITING
                hour < 21 -> Mood.WORRIED
                else -> Mood.LAST_CALL
            }
            return WidgetMoment(mood, streak, done, if (s.xpDay == today) s.xp else 0, s.goal, s.french, hoursLeft)
        }

        /** The next of the `turns` after `now`: when the widget has to be drawn again. */
        fun nextTurn(now: LocalDateTime): LocalDateTime {
            val today = now.toLocalDate()
            return (0L..1L).flatMap { day -> turns.map { today.plusDays(day).atTime(it, 0) } }.first { it > now }
        }
    }
}
