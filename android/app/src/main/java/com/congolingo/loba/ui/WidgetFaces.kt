package com.congolingo.loba.ui

import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.view.View
import android.widget.RemoteViews
import com.congolingo.loba.R
import com.congolingo.loba.core.WidgetMoment
import com.congolingo.loba.core.WidgetMoment.Mood
import kotlin.math.roundToInt

/**
 * The colours of the widgets: the app's paper, cocoa and bright cloth colours.
 * A widget is drawn by the home screen, not by the app, so its colours, lettering and layouts are
 * resources (`res/values/widget.xml`, `res/layout/w_*.xml`) and this file only chooses among them.
 */
object WidgetLook {
    private const val ink = 0xff2a2540.toInt()

    /** The cloth the widget is cut from, with its row of stitches: cocoa thread, or white on coral and green. */
    fun ground(mood: Mood): Int = when (mood) {
        Mood.AWAY, Mood.FRESH, Mood.HELLO -> R.drawable.w_ground_paper
        Mood.WAITING -> R.drawable.w_ground_sun_tint
        Mood.WORRIED -> R.drawable.w_ground_sun
        Mood.LAST_CALL -> R.drawable.w_ground_coral
        Mood.PROUD -> R.drawable.w_ground_leaf
        Mood.REST -> R.drawable.w_ground_sky_tint
    }

    /** The ink that reads on that cloth. */
    fun onGround(mood: Mood): Int = if (mood == Mood.LAST_CALL || mood == Mood.PROUD) Color.WHITE else ink

    fun faded(color: Int, opacity: Double): Int = (color and 0xffffff) or ((255 * opacity).roundToInt() shl 24)
}

/** The two faces of the widget, filled in for one moment of the day. */
object WidgetFaces {
    /** The small square widget: the streak, a word from Kapi, and Kapi. */
    fun small(context: Context, moment: WidgetMoment): RemoteViews {
        val views = face(context, R.layout.w_small, moment)
        views.setContentDescription(android.R.id.background, "${moment.streak} ${moment.streakLabel}. ${moment.call} ${moment.line}")
        return views
    }

    /** The wide widget: the same, with today's goal as a strip of cloth being filled. */
    fun wide(context: Context, moment: WidgetMoment): RemoteViews {
        val views = face(context, R.layout.w_wide, moment)
        val progress = "${moment.xp}/${moment.goal} XP"
        views.setContentDescription(android.R.id.background, "${moment.streak} ${moment.streakLabel}. ${moment.call} ${moment.line} $progress")
        views.setViewVisibility(R.id.w_goal, if (moment.mood == Mood.AWAY) View.GONE else View.VISIBLE)
        // Green on the pale cloths, white on the coral and green ones. Never empty: a dot marks where the strip starts.
        val white = moment.mood == Mood.PROUD || moment.mood == Mood.LAST_CALL
        val share = minOf(1.0, moment.xp.toDouble() / maxOf(1, moment.goal))
        views.setViewVisibility(R.id.w_bar, if (white) View.GONE else View.VISIBLE)
        views.setViewVisibility(R.id.w_bar_white, if (white) View.VISIBLE else View.GONE)
        views.setProgressBar(if (white) R.id.w_bar_white else R.id.w_bar, 100, maxOf(5, (share * 100).roundToInt()), false)
        views.setTextViewText(R.id.w_xp, progress)
        views.setTextColor(R.id.w_xp, WidgetLook.faded(WidgetLook.onGround(moment.mood), 0.85))
        return views
    }

    /** What both faces share: the cloth, the flame and the number of days, Kapi's word, and Kapi. */
    private fun face(context: Context, layout: Int, moment: WidgetMoment): RemoteViews {
        val views = RemoteViews(context.packageName, layout)
        val mood = moment.mood
        val ink = WidgetLook.onGround(mood)
        views.setInt(android.R.id.background, "setBackgroundResource", WidgetLook.ground(mood))

        // The flame is pale until today's lesson is done, and grey when there is no streak.
        val lit = moment.streak > 0 && (moment.done || mood != Mood.FRESH)
        views.setImageViewResource(R.id.w_flame, if (!lit) R.drawable.art_flame_off else if (moment.done) R.drawable.art_flame else R.drawable.w_flame_pale)
        views.setTextViewText(R.id.w_streak, "${moment.streak}")
        views.setTextColor(R.id.w_streak, ink)
        views.setTextViewText(R.id.w_days, moment.streakLabel)
        views.setTextColor(R.id.w_days, WidgetLook.faded(ink, 0.75))
        views.setTextViewText(R.id.w_call, moment.call)
        views.setTextColor(R.id.w_call, ink)
        views.setTextViewText(R.id.w_line, moment.line)
        views.setTextColor(R.id.w_line, WidgetLook.faded(ink, 0.85))

        views.removeAllViews(R.id.w_mascot)
        views.addView(R.id.w_mascot, mascot(context, moment))

        val open = context.packageManager.getLaunchIntentForPackage(context.packageName)?.addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP)
        if (open != null) {
            views.setOnClickPendingIntent(android.R.id.background, PendingIntent.getActivity(context, 0, open, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT))
        }
        return views
    }

    private val poses = listOf(R.id.w_pose_1, R.id.w_pose_2, R.id.w_pose_3, R.id.w_pose_4, R.id.w_pose_5, R.id.w_pose_6)

    /**
     * Kapi (or the sleeping elephant). Where iOS can only play one leap at each change of mood, here he
     * stands in the mood's pose and leaps every few seconds (`w_kapi.xml`). The sleeping elephant keeps
     * still, and so does Kapi before anyone has started.
     */
    private fun mascot(context: Context, moment: WidgetMoment): RemoteViews {
        val art = drawableId(moment.art)
        if (moment.mood == Mood.REST || moment.mood == Mood.AWAY) {
            return RemoteViews(context.packageName, R.layout.w_still).apply { setImageViewResource(R.id.w_still, art) }
        }
        return RemoteViews(context.packageName, R.layout.w_kapi).apply { for (pose in poses) setImageViewResource(pose, art) }
    }
}
