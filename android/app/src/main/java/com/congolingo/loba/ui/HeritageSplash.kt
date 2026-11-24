package com.congolingo.loba.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.unit.dp
import com.airbnb.lottie.compose.LottieAnimation
import com.airbnb.lottie.compose.LottieCompositionSpec
import com.airbnb.lottie.compose.animateLottieCompositionAsState
import com.airbnb.lottie.compose.rememberLottieComposition
import com.congolingo.loba.core.AppStore
import com.congolingo.loba.core.appContext
import kotlinx.coroutines.delay
import com.congolingo.loba.core.L
import com.congolingo.loba.core.UiLang

/** The cream the launch animation is painted on, so the screen is one colour whatever its shape. */
val SplashGround = Color(0xFFFBF3E5)

/**
 * The launch screen: Kapi's hello. Three okapi stripes part, Kapi peeks out, leaps, lands, and the name
 * settles under it with a "Mbote!". The animation is the app's own (`assets/kapi-splash`); it plays once
 * and rests on its last frame until the app is ready. With motion off it shows the last frame straight away.
 * [onReady] is called one second after the name settles at the animation's "ready" mark.
 */
@Composable
fun SplashView(onReady: () -> Unit = {}) {
    val label = L("Mbote ! CongoLingo. Nos langues. Nos histoires. Chargement.", "Mbote! CongoLingo. Our languages. Our stories. Loading.")
    val french = AppStore.state.ui == UiLang.FR
    // The tagline is a picture of lettering, so French has its own.
    val scene = remember(french) {
        runCatching { appContext.assets.open("kapi-splash/kapi-splash.json").bufferedReader().use { it.readText() } }.getOrNull()
            ?.let { if (french) it.replace("kapi-splash-tagline.png", "kapi-splash-tagline-fr.png") else it }
    }
    Box(Modifier.fillMaxSize().background(SplashGround).clearAndSetSemantics { contentDescription = label }, contentAlignment = Alignment.Center) {
        if (scene == null) LaunchedEffect(Unit) { onReady() }
        if (scene != null) {
            val composition by rememberLottieComposition(
                LottieCompositionSpec.JsonString(scene), imageAssetsFolder = "kapi-splash/", cacheKey = if (french) "kapi-splash-fr" else "kapi-splash",
            )
            val progress by animateLottieCompositionAsState(composition, isPlaying = !Motion.still, iterations = 1)
            val settled = progress >= 0.75f
            LaunchedEffect(settled, composition != null) {
                if (Motion.still && composition != null) {
                    delay(2500)
                    onReady()
                } else if (settled) {
                    delay(1000)
                    onReady()
                }
            }
            LottieAnimation(
                composition, progress = { if (Motion.still) 1f else progress },
                modifier = Modifier.fillMaxSize().padding(vertical = 8.dp), contentScale = ContentScale.Fit,
            )
        }
    }
}
