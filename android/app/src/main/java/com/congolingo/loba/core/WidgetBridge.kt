package com.congolingo.loba.core

import com.congolingo.loba.LobaWidgets

/** Tells the home-screen widgets what they need to know, whenever it changes. */
object WidgetBridge {
    private var last: WidgetSnapshot? = null

    fun publish(state: GameState, started: Boolean) {
        val snapshot = WidgetSnapshot(
            streak = state.streak, lastActiveDay = state.lastActiveDay, freezes = state.freezes, goal = state.goal,
            xpDay = state.daily.day, xp = state.daily.xp, french = state.ui == UiLang.FR, started = started,
        )
        if (snapshot == last) return
        last = snapshot
        snapshot.save()
        LobaWidgets.redraw(appContext)
    }
}
