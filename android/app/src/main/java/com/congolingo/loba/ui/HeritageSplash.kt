package com.congolingo.loba.ui

import android.content.Context
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.RectF
import android.os.SystemClock
import android.view.View
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.runtime.remember
import androidx.compose.runtime.getValue
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.material3.Text
import androidx.compose.ui.Alignment
import androidx.compose.ui.unit.dp
import androidx.compose.ui.semantics.semantics
import com.congolingo.loba.core.AppStore
import com.congolingo.loba.core.RadioMix
import kotlin.math.sin
import kotlin.math.cos
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.viewinterop.AndroidView
import com.congolingo.loba.core.L
import androidx.compose.foundation.layout.height
import com.congolingo.loba.core.KapiClip
import kotlinx.coroutines.delay
import kotlin.math.min

val SplashGround = Color(0xFF491198)

@Composable
fun SplashView(onReady: () -> Unit, play: (RadioMix) -> Unit) {
    val still = Motion.still
    val ready by rememberUpdatedState(onReady)
    val label = L("Passer l’accueil", "Skip greeting")
    BoxWithConstraints(Modifier.fillMaxSize().background(SplashGround),contentAlignment=Alignment.Center) {
        RiverSky()
        AndroidView(factory = { SplashArtwork(it) }, modifier = Modifier.fillMaxSize(), update = { it.still = still })
        val h = minOf(maxHeight, maxWidth * 2.2f)
        val body = h * .584f
        KapiMotion(KapiClip.MBOTE, Modifier.offset(y = h * .05f).width(body * 2 / 3).height(body))
        Box(Modifier.fillMaxSize().semantics { contentDescription = label }.clickable { ready() })
        val mix = if (AppStore.admitted && AppStore.ready && AppStore.state.onboarded && h >= 620.dp)
            remember(AppStore.radioKey,AppStore.today) { AppStore.todaysMix() } else null
        if (mix != null) {
            RadioBanner(mix,Modifier.width(minOf(maxWidth*.84f,380.dp)).offset(y=h*.399f)) { play(mix) }
        } else {
            Text(L("Toucher pour continuer","Tap to continue"),Modifier.offset(y=h*.4f)
                .background(Color(0x99210C55),CircleShape).padding(horizontal=20.dp,vertical=9.dp),
                color=Color.White,style=textFont(16,W.HEAVY))
        }
    }
    LaunchedEffect(still) {
        delay(if (still) 2500L else KapiClip.MBOTE.durationMs + 120L)
        ready()
    }
}

private class SplashArtwork(context: Context) : View(context) {
    var still = false
        set(value) { if (field != value) { field = value; invalidate() } }
    private fun picture(name: String) = context.assets.open("kapi-splash/$name.png").use { requireNotNull(BitmapFactory.decodeStream(it)) }
    private val brand = picture("splash-wordmark")
    private val greeting = picture("kapi-greeting-badge")
    private val paint = Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG)
    private val bounds = RectF()
    private var start = -1L

    override fun onDraw(canvas: Canvas) {
        val now = SystemClock.uptimeMillis()
        if (start < 0) start = now
        val elapsed = now - start
        val h = min(height.toFloat(), width * 2.2f)
        val top = (height - h) / 2
        val logo = min(width * .84f, h * .46f)
        val body = h * .584f
        val t = if (still) 0f else elapsed / 1000f
        for (i in 0 until 28) {
            val a = i * 2.39996f
            val x = width * (.5f + .45f * sin(a + .05f*t))
            val y = height * (.12f + .67f * ((i*13%29)/29f) + .014f * cos(t+a))
            val r = (1.3f + .9f * cos(a + t*2.4f)) * width / 400
            paint.color = 0x34FFB74D
            canvas.drawCircle(x,y,r*3,paint)
            paint.color = android.graphics.Color.WHITE
            canvas.drawCircle(x,y,r,paint)
        }
        canvas.save()
        canvas.translate(width/2f,top+h*.806f)
        canvas.scale(body*.24f,body*.029f)
        paint.shader = shadow
        canvas.drawCircle(0f,0f,1f,paint)
        paint.shader = null
        canvas.restore()
        fun entrance(delay: Long, span: Float): Float {
            val q = if (still) 0f else ((elapsed-delay)/span).coerceIn(0f,1f)-1f
            return 1f + q*q*(2.70158f*q + 1.70158f)
        }
        val half = logo * (.72f + .28f * entrance(0,840f)) / 2
        val bh = half * brand.height / brand.width
        val cx = width/2f
        val cy = top + h*.155f
        bounds.set(cx-half,cy-bh,cx+half,cy+bh)
        canvas.drawBitmap(brand, null, bounds, paint)
        val badge = logo * .24f * entrance(350,570f)
        val gh = badge * greeting.height/greeting.width
        canvas.save()
        canvas.translate(cx,top + h*.238f)
        canvas.rotate(-4f)
        bounds.set(-badge,-gh,badge,gh)
        canvas.drawBitmap(greeting,null,bounds,paint)
        canvas.restore()
        if (!still && elapsed < KapiClip.MBOTE.durationMs + 120L) postInvalidateDelayed(32L)
    }
    private val shadow = android.graphics.RadialGradient(0f,0f,1f,0x99000000.toInt(),0,android.graphics.Shader.TileMode.CLAMP)
}
