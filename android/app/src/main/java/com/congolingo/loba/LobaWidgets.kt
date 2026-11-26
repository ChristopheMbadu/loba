package com.congolingo.loba

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.util.SizeF
import android.widget.RemoteViews
import com.congolingo.loba.core.WidgetMoment
import com.congolingo.loba.core.WidgetSnapshot
import com.congolingo.loba.ui.WidgetFaces
import java.time.LocalDateTime
import java.time.ZoneId

/**
 * The home-screen widget: the streak, a word from Kapi, and Kapi. Two cells wide it shows the small face;
 * stretched to four it shows the wide one, with today's goal.
 */
open class StreakWidget : AppWidgetProvider() {
    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        // A turn of the day, or the clock was set or moved to another time zone: the mood follows the clock.
        when (intent.action) {
            LobaWidgets.turn, Intent.ACTION_TIME_CHANGED, Intent.ACTION_TIMEZONE_CHANGED -> LobaWidgets.redraw(context)
        }
    }

    // Also sent by Android after the phone restarts and after the app is updated.
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) = LobaWidgets.redraw(context)
    override fun onAppWidgetOptionsChanged(context: Context, manager: AppWidgetManager, id: Int, options: Bundle) = LobaWidgets.redraw(context)
    override fun onDisabled(context: Context) = LobaWidgets.redraw(context)
}

/** The same widget, offered four cells wide in the phone's list of widgets. */
class StreakWidgetWide : StreakWidget()

/**
 * Reads what the app last saved and draws every widget on the home screen, then asks to be woken at the
 * next turn of the day: noon, the late afternoon, nine in the evening and midnight.
 * iOS lays the same day out as a timeline (`LobaWidgets.swift`).
 */
object LobaWidgets {
    const val turn = "com.congolingo.loba.WIDGET_TURN"
    /** From this width (in dp) the wide face fits: four cells on any home screen. */
    private const val wideFrom = 250

    fun redraw(context: Context) {
        val manager = AppWidgetManager.getInstance(context) ?: return
        val moment = WidgetMoment.at(WidgetSnapshot.load())
        var shown = 0
        for ((provider, wide) in listOf(StreakWidget::class.java to false, StreakWidgetWide::class.java to true)) {
            for (id in manager.getAppWidgetIds(ComponentName(context, provider))) {
                manager.updateAppWidget(id, views(context, manager, id, moment, wide))
                shown += 1
            }
        }
        book(context, shown > 0)
    }

    /** The face that fits the widget's size. Android 12 and later choose between the two by themselves, also when the phone is turned. */
    private fun views(context: Context, manager: AppWidgetManager, id: Int, moment: WidgetMoment, wide: Boolean): RemoteViews {
        if (Build.VERSION.SDK_INT >= 31) {
            return RemoteViews(mapOf(
                SizeF(40f, 40f) to WidgetFaces.small(context, moment),
                SizeF(wideFrom.toFloat(), 40f) to WidgetFaces.wide(context, moment),
            ))
        }
        // Before the home screen has measured the widget, go by the size it was offered in.
        val width = manager.getAppWidgetOptions(id).getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH)
        return if (if (width > 0) width >= wideFrom else wide) WidgetFaces.wide(context, moment) else WidgetFaces.small(context, moment)
    }

    /**
     * Books the next redraw, or cancels it when no widget is left. The alarm is not exact and does not
     * wake a sleeping phone: the widget only has to be right by the time someone looks at it.
     */
    private fun book(context: Context, any: Boolean) {
        val alarms = context.getSystemService(AlarmManager::class.java) ?: return
        val wake = PendingIntent.getBroadcast(
            context, 0, Intent(context, StreakWidget::class.java).setAction(turn), PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        if (!any) {
            alarms.cancel(wake)
            return
        }
        // A moment past the hour, so the day and the hour are surely the new ones.
        val next = WidgetMoment.nextTurn(LocalDateTime.now()).atZone(ZoneId.systemDefault()).toInstant().toEpochMilli() + 1000
        alarms.setWindow(AlarmManager.RTC, next, 10 * 60 * 1000L, wake)
    }

    /** Whether this home screen lets an app offer its widget (the "Add the widget" row in the profile). */
    fun canPin(context: Context): Boolean = AppWidgetManager.getInstance(context)?.isRequestPinAppWidgetSupported == true

    /** Asks the home screen to place the widget; the learner confirms in Android's own sheet. */
    fun pin(context: Context): Boolean {
        return AppWidgetManager.getInstance(context)?.requestPinAppWidget(ComponentName(context, StreakWidget::class.java), null, null) == true
    }
}
