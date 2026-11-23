package com.congolingo.loba

import com.congolingo.loba.core.WidgetMoment
import com.congolingo.loba.core.WidgetMoment.Mood
import com.congolingo.loba.core.WidgetSnapshot
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.time.LocalDateTime

class WidgetMomentTest {
    private fun at(hour: Int, minute: Int = 0): LocalDateTime = LocalDateTime.of(2026, 11, 22, hour, minute)
    private val today = "2026-11-22"
    private val yesterday = "2026-11-21"
    /** A learner with a 12-day streak who has not opened a lesson yet today. */
    private val waiting = WidgetSnapshot(streak = 12, lastActiveDay = yesterday, goal = 20, xpDay = yesterday, xp = 35, started = true)
    /** The same learner after today's lesson. */
    private val done = waiting.copy(streak = 13, lastActiveDay = today, xpDay = today, xp = 25)

    @Test fun nobodyHasStartedYet() {
        val none = WidgetMoment.at(null, at(9))
        assertEquals(Mood.AWAY, none.mood)
        assertEquals(0, none.streak)
        assertEquals(20, none.goal)
        assertTrue(none.french)
        assertEquals("Mbote !", none.call)
        assertEquals("Ouvre l’appli pour commencer.", none.line)
        assertEquals("w-kapi-wave", none.art)
        // Signed out, or still on the welcome screen: the numbers left on the phone are not shown.
        val signedOut = WidgetMoment.at(done.copy(started = false, french = false, goal = 40), at(9))
        assertEquals(WidgetMoment(Mood.AWAY, 0, false, 0, 40, false, 15), signedOut)
        assertEquals("Open the app to begin.", signedOut.line)
    }

    @Test fun noStreakIsAFreshStartAtAnyHour() {
        val fresh = WidgetSnapshot(started = true)
        for (hour in listOf(0, 9, 13, 18, 22)) assertEquals(Mood.FRESH, WidgetMoment.at(fresh, at(hour)).mood)
        val moment = WidgetMoment.at(fresh, at(9))
        assertEquals(0, moment.streak)
        assertFalse(moment.done)
        assertEquals("Tobanda !", moment.call)
        assertEquals("Commence ta série aujourd’hui.", moment.line)
        assertEquals("jours", moment.streakLabel)
        assertEquals("Start your streak today.", moment.copy(french = false).line)
    }

    @Test fun theMoodFollowsTheHoursOfTheDay() {
        val moods = mapOf(
            0 to Mood.HELLO, 11 to Mood.HELLO, 12 to Mood.WAITING, 16 to Mood.WAITING,
            17 to Mood.WORRIED, 20 to Mood.WORRIED, 21 to Mood.LAST_CALL, 23 to Mood.LAST_CALL,
        )
        for ((hour, mood) in moods) {
            val moment = WidgetMoment.at(waiting, at(hour, 30))
            assertEquals("at $hour h", mood, moment.mood)
            assertEquals(12, moment.streak)
            assertFalse(moment.done)
        }
        assertEquals(Mood.HELLO, WidgetMoment.at(waiting, at(11, 59)).mood)
        assertEquals(Mood.WAITING, WidgetMoment.at(waiting, at(12)).mood)
    }

    @Test fun eachMoodHasItsWordsAndItsPicture() {
        fun words(hour: Int, french: Boolean = true) = WidgetMoment.at(waiting.copy(french = french), at(hour)).let { listOf(it.call, it.line, it.art) }
        assertEquals(listOf("Mbote !", "Ta leçon du jour t’attend.", "w-kapi-wave"), words(9))
        assertEquals(listOf("Mbote !", "Today’s lesson is waiting.", "w-kapi-wave"), words(9, french = false))
        assertEquals(listOf("Yaka !", "5 minutes pour garder ta série.", "w-kapi-blink"), words(13))
        assertEquals(listOf("Yaka !", "5 minutes to keep your streak.", "w-kapi-blink"), words(13, french = false))
        assertEquals(listOf("Kobosana te !", "Ta série de 12 j t’attend encore.", "w-kapi-crouch"), words(18))
        assertEquals(listOf("Kobosana te !", "Your 12-day streak is still waiting.", "w-kapi-crouch"), words(18, french = false))
        assertEquals(listOf("Noki noki !", "Plus que 3 h pour sauver ta série !", "w-kapi-land"), words(21))
        assertEquals(listOf("Noki noki !", "Only 1 h left to save your streak!", "w-kapi-land"), words(23, french = false))
        assertEquals("days", WidgetMoment.at(waiting.copy(french = false), at(9)).streakLabel)
        assertEquals("jour", WidgetMoment.at(waiting.copy(streak = 1), at(9)).streakLabel)
        assertEquals("day", WidgetMoment.at(waiting.copy(streak = 1, french = false), at(9)).streakLabel)
    }

    @Test fun doneTodayIsProudThenRestsFromNine() {
        val proud = WidgetMoment.at(done, at(20, 59))
        assertEquals(Mood.PROUD, proud.mood)
        assertTrue(proud.done)
        assertEquals(13, proud.streak)
        assertEquals(listOf("Malamu mingi !", "Série à l’abri pour aujourd’hui.", "w-kapi-jump"), listOf(proud.call, proud.line, proud.art))
        assertEquals("Streak safe for today.", proud.copy(french = false).line)
        assertEquals(Mood.PROUD, WidgetMoment.at(done, at(0)).mood)

        val rest = WidgetMoment.at(done, at(21))
        assertEquals(Mood.REST, rest.mood)
        assertTrue(rest.done)
        assertEquals(13, rest.streak)
        assertEquals(listOf("Lala malamu", "Repose-toi. À demain !", "w-elephant-rest"), listOf(rest.call, rest.line, rest.art))
        assertEquals("Rest now. See you tomorrow!", rest.copy(french = false).line)
    }

    @Test fun aMissedDayIsForgivenOnlyWhileAFreezeCoversIt() {
        val missedOne = waiting.copy(lastActiveDay = "2026-11-20")
        val covered = WidgetMoment.at(missedOne.copy(freezes = 1), at(9))
        assertEquals(12, covered.streak)
        assertEquals(Mood.HELLO, covered.mood)

        val lapsed = WidgetMoment.at(missedOne, at(18))
        assertEquals(0, lapsed.streak)
        assertEquals(Mood.FRESH, lapsed.mood)

        // Two days missed need two freezes.
        val missedTwo = waiting.copy(lastActiveDay = "2026-11-19")
        assertEquals(0, WidgetMoment.at(missedTwo.copy(freezes = 1), at(9)).streak)
        assertEquals(12, WidgetMoment.at(missedTwo.copy(freezes = 2), at(9)).streak)
        // A day that cannot be read counts as no streak.
        assertEquals(0, WidgetMoment.at(waiting.copy(lastActiveDay = "soon"), at(9)).streak)
        assertEquals(0, WidgetMoment.at(waiting.copy(lastActiveDay = null), at(9)).streak)
    }

    @Test fun xpOnlyCountsWhenItWasEarnedToday() {
        assertEquals(0, WidgetMoment.at(waiting, at(9)).xp)
        assertEquals(25, WidgetMoment.at(done, at(9)).xp)
        assertEquals(35, WidgetMoment.at(waiting.copy(xpDay = today), at(9)).xp)
        assertEquals(40, WidgetMoment.at(done.copy(goal = 40), at(9)).goal)
    }

    @Test fun hoursLeftNeverReachZero() {
        assertEquals(3, WidgetMoment.at(waiting, at(21)).hoursLeft)
        assertEquals(2, WidgetMoment.at(waiting, at(22, 45)).hoursLeft)
        assertEquals(1, WidgetMoment.at(waiting, at(23, 59)).hoursLeft)
    }

    @Test fun theWidgetIsDrawnAgainAtEachTurnOfTheDay() {
        assertEquals(listOf(0, 12, 17, 21), WidgetMoment.turns)
        assertEquals(at(12), WidgetMoment.nextTurn(at(0)))
        assertEquals(at(12), WidgetMoment.nextTurn(at(11, 59)))
        assertEquals(at(17), WidgetMoment.nextTurn(at(12)))
        assertEquals(at(21), WidgetMoment.nextTurn(at(17, 1)))
        assertEquals(LocalDateTime.of(2026, 11, 23, 0, 0), WidgetMoment.nextTurn(at(21)))
        assertEquals(LocalDateTime.of(2026, 11, 23, 0, 0), WidgetMoment.nextTurn(at(23, 59)))
    }

    @Test fun theSnapshotSurvivesBeingSaved() {
        for (snapshot in listOf(waiting, done.copy(french = false, freezes = 2), WidgetSnapshot())) {
            assertEquals(snapshot, WidgetSnapshot.from(org.json.JSONObject(snapshot.json.toString())))
        }
        assertNull(WidgetSnapshot.from(org.json.JSONObject("{\"streak\":3}")))
        // Only what the widget shows: nothing that says who the learner is.
        assertEquals(setOf("streak", "lastActiveDay", "freezes", "goal", "xpDay", "xp", "french", "started"), waiting.json.keys().asSequence().toSet())
    }
}
