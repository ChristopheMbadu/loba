package com.congolingo.loba.ui

import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Typeface
import android.view.View
import android.widget.RemoteViews
import com.congolingo.loba.R
import com.congolingo.loba.core.WidgetMoment
import com.congolingo.loba.core.WidgetMoment.Mood
import kotlin.math.ceil
import kotlin.math.roundToInt

/**
 * The colours of the widgets: the app's paper, cocoa and bright cloth colours.
 * A widget is drawn by the home screen, not by the app, so its colours, lettering and layouts are
 * resources (`res/values/widget.xml`, `res/layout/w_*.xml`) and this file only chooses among them.
 */
object WidgetLook {
    const val ink = 0xff2a2540.toInt()

    fun faded(color: Int, opacity: Double): Int = (color and 0xffffff) or ((255 * opacity).roundToInt() shl 24)
}

/** The two faces of the widget, filled in for one moment of the day. */
object WidgetFaces {
    /** The small square widget: the streak, a word from Kapi, and Kapi. */
    fun small(context: Context, moment: WidgetMoment): RemoteViews {
        val views = face(context, R.layout.w_small, moment, wide = false)
        views.setContentDescription(android.R.id.background, "${moment.streak} ${moment.streakLabel}. ${moment.call} ${moment.line}")
        return views
    }

    /** The wide widget: the same, with today's goal as a strip of cloth being filled. */
    fun wide(context: Context, moment: WidgetMoment): RemoteViews {
        val views = face(context, R.layout.w_wide, moment, wide = true)
        val progress = "${moment.xp}/${moment.goal} XP"
        views.setContentDescription(android.R.id.background, "${moment.streak} ${moment.streakLabel}. ${moment.call} ${moment.line} $progress")
        views.setViewVisibility(R.id.w_goal, if (moment.mood == Mood.AWAY) View.GONE else View.VISIBLE)
        val share = minOf(1.0, moment.xp.toDouble() / maxOf(1, moment.goal))
        views.setProgressBar(R.id.w_bar, 100, maxOf(5, (share * 100).roundToInt()), false)
        views.setTextViewText(R.id.w_xp, progress)
        views.setTextColor(R.id.w_xp, WidgetLook.faded(WidgetLook.ink, 0.85))
        return views
    }

    /** What both faces share: the cloth, the flame and the number of days, Kapi's word, and Kapi. */
    private fun face(context: Context, layout: Int, moment: WidgetMoment, wide: Boolean): RemoteViews {
        val views = RemoteViews(context.packageName, layout)
        val mood = moment.mood
        val ink = WidgetLook.ink

        // The flame is pale until today's lesson is done, and grey when there is no streak.
        val lit = moment.streak > 0 && (moment.done || mood != Mood.FRESH)
        views.setImageViewResource(R.id.w_flame, if (!lit) R.drawable.art_flame_off else if (moment.done) R.drawable.art_flame else R.drawable.w_flame_pale)
        views.setTextViewText(R.id.w_streak, "${moment.streak}")
        views.setTextColor(R.id.w_streak, ink)
        views.setTextViewText(R.id.w_days, moment.streakLabel)
        views.setTextColor(R.id.w_days, WidgetLook.faded(ink, 0.75))
        views.setTextViewText(R.id.w_call, moment.call)
        views.setTextColor(R.id.w_call, ink)
        // The home screen shows text views in its own typeface, so the number, "days" and Kapi's word are drawn here
        // in the app's lettering and shown as pictures. The text stays for screen readers, on the widget as a whole.
        runCatching {
            val streak = WidgetLettering.draw(context, "${moment.streak}", if (wide) 36f else 30f, moment.streakLabel, if (wide) 13f else 11f, ink)
            val call = WidgetLettering.draw(context, moment.call, if (wide) 19f else 15f, null, 0f, ink)
            views.setImageViewBitmap(R.id.w_streak_art, streak)
            views.setImageViewBitmap(R.id.w_call_art, call)
            for (drawn in listOf(R.id.w_streak_art, R.id.w_call_art)) views.setViewVisibility(drawn, View.VISIBLE)
            for (written in listOf(R.id.w_streak, R.id.w_days, R.id.w_call)) views.setViewVisibility(written, View.GONE)
        }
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

/** Words drawn in the app's own lettering: Fredoka for the large ones, Nunito for a small label after them. */
private object WidgetLettering {
    private var fredoka: Typeface? = null
    private var nunito: Typeface? = null

    /** One of the app's variable fonts; the weight is asked for on the paint that uses it. */
    private fun font(context: Context, id: Int): Typeface = runCatching { context.resources.getFont(id) }.getOrDefault(Typeface.DEFAULT_BOLD)

    /** [big] at [bigDp], then [small] (if any) at [smallDp] and three-quarter strength, on the same line. */
    fun draw(context: Context, big: String, bigDp: Float, small: String?, smallDp: Float, ink: Int): Bitmap {
        val density = context.resources.displayMetrics.density
        val large = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            typeface = fredoka ?: font(context, R.font.fredoka).also { fredoka = it }
            fontVariationSettings = "'wght' 650"
            textSize = bigDp * density; color = ink
        }
        val label = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            typeface = nunito ?: font(context, R.font.nunito).also { nunito = it }
            fontVariationSettings = "'wght' 850"
            textSize = smallDp * density; color = WidgetLook.faded(ink, 0.75)
        }
        val gap = if (small == null) 0f else 4 * density
        val width = large.measureText(big) + gap + (small?.let { label.measureText(it) } ?: 0f)
        val metrics = large.fontMetrics
        // Fredoka leaves air above its capitals; a fifth of it is trimmed so lines sit as close as in the app.
        val top = metrics.ascent * 0.86f
        val bitmap = Bitmap.createBitmap(maxOf(1, ceil(width).toInt()), maxOf(1, ceil(metrics.descent - top).toInt()), Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        canvas.drawText(big, 0f, -top, large)
        if (small != null) canvas.drawText(small, large.measureText(big) + gap, -top, label)
        return bitmap
    }
}
