package com.congolingo.loba.ui

import androidx.compose.ui.semantics.selected

import androidx.compose.ui.semantics.semantics

import androidx.compose.material.icons.rounded.CheckCircle

import android.content.Context
import android.media.AudioManager
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.compose.LocalLifecycleOwner
import androidx.lifecycle.compose.currentStateAsState
import com.congolingo.loba.core.Music
import android.net.Uri
import androidx.browser.customtabs.CustomTabsIntent
import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.Crossfade
import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.EaseInOut
import androidx.compose.animation.core.RepeatMode
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.spring
import androidx.compose.animation.core.tween
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.scaleIn
import androidx.compose.animation.scaleOut
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.systemBarsPadding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.requiredSize
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.layout.wrapContentHeight
import androidx.compose.foundation.layout.wrapContentWidth
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.rounded.MenuBook
import androidx.compose.material.icons.rounded.ChevronLeft
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.zIndex
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.TransformOrigin
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.platform.LocalConfiguration
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalUriHandler
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardCapitalization
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.min
import com.congolingo.loba.core.Api
import com.congolingo.loba.core.ApiError
import com.congolingo.loba.core.AppStore
import com.congolingo.loba.core.DRC
import com.congolingo.loba.core.Game
import com.congolingo.loba.core.GoogleAuthRequest
import com.congolingo.loba.core.Haptic
import com.congolingo.loba.core.L
import com.congolingo.loba.core.PracticeMode
import com.congolingo.loba.core.Sfx
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.MainScope
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import kotlinx.coroutines.withTimeoutOrNull
import kotlin.math.sin

private enum class QuietReason { AppMuted, Volume }

@Composable
fun RootView() {
    var launched by remember { mutableStateOf(false) }
    LaunchedEffect(Unit) { Sfx.warmUp(); AppStore.start() }
    LaunchedEffect(Unit) { DRC.refresh() }
    val context = LocalContext.current
    var needsNotice by remember { mutableStateOf(false) }
    val active = LocalLifecycleOwner.current.lifecycle.currentStateAsState().value.isAtLeast(Lifecycle.State.RESUMED)
    var quietReason by remember { mutableStateOf<QuietReason?>(null) }
    LaunchedEffect(launched, active) {
        if (!launched || !active) return@LaunchedEffect
        val audio = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
        while (true) {
            val reason = when {
                Music.mutedAll -> QuietReason.AppMuted
                audio.getStreamVolume(AudioManager.STREAM_MUSIC) == 0 || audio.isStreamMute(AudioManager.STREAM_MUSIC) -> QuietReason.Volume
                else -> null
            }
            if (reason == null) needsNotice = false
            else if (quietReason == null) needsNotice = true
            quietReason = reason
            delay(1000)
        }
    }
    var radio by remember { mutableStateOf<com.congolingo.loba.core.RadioMix?>(null) }
    var radioOwner by remember { mutableStateOf("") }
    val hello = remember { CompletableDeferred<Unit>() }
    LaunchedEffect(Unit) {
        // Kapi's hello is watched up to the moment the name has settled, however long the animation took to
        // load, but a phone that cannot load it is not kept waiting. Someone already known to this phone then
        // goes straight in; otherwise wait for the server's answer (a session may exist), a few seconds at most.
        if (!DebugFlags.quick) withTimeoutOrNull(9000) { hello.await() }
        repeat(30) { if (!AppStore.admitted && !AppStore.ready) delay(100) }
        launched = true
    }
    Box(Modifier.fillMaxSize().background(Color.White)) {
        val stage = if (!AppStore.admitted) 0 else if (!AppStore.state.onboarded) 1 else 2
        Crossfade(stage, animationSpec = tween(300), label = "root") {
            when (it) {
                0 -> LandingView()
                1 -> OnboardingView()
                else -> TabsView()
            }
        }
        val reason = quietReason
        if (launched && active && needsNotice && reason != null) {
            fun acknowledge() {
                needsNotice = false
            }
            androidx.compose.ui.window.Dialog(onDismissRequest = { acknowledge() }) {
                Column(
                    Modifier.widthIn(max = 350.dp).verticalScroll(rememberScrollState()),
                    horizontalAlignment = Alignment.CenterHorizontally,
                    verticalArrangement = Arrangement.spacedBy((-8).dp)
                ) {
                    androidx.compose.foundation.Image(
                        androidx.compose.ui.res.painterResource(drawableId("exit-kapi")), null,
                        Modifier.height(102.dp).zIndex(1f)
                    )
                    Column(
                        Modifier.fillMaxWidth().background(Paper, RoundedCornerShape(26.dp)).padding(22.dp),
                        horizontalAlignment = Alignment.CenterHorizontally,
                        verticalArrangement = Arrangement.spacedBy(14.dp)
                    ) {
                        Text(L("Écoute avec Kapi", "Listen with Kapi"), style = displayFont(26), color = Ink, textAlign = TextAlign.Center)
                        Text(when (reason) {
                            QuietReason.AppMuted -> L("Le son est coupé dans CongoLingo. Réactive-le dans les réglages du jeu.", "CongoLingo is muted. Turn sound back on in the game settings.")
                            QuietReason.Volume -> L("Le volume multimédia est coupé. Monte-le pour entendre Kapi.", "Your media volume is muted. Turn it up to hear Kapi.")
                        },
                            style = textFont(17), color = Ink2, textAlign = TextAlign.Center)
                        ChunkyButton(L("C’est parti !", "Let’s play!")) { acknowledge() }
                    }
                }
            }
        }
        DebugLaunch()
        AnimatedVisibility(!launched, enter = fadeIn(tween(0)), exit = fadeOut(tween(400)) + scaleOut(tween(400), targetScale = 1.08f)) {
            SplashView(onReady = { hello.complete(Unit) }) { session ->
                if (!launched) {
                    radioOwner = AppStore.radioKey
                    radio = session
                    hello.complete(Unit)
                }
            }
        }
        radio?.let { session ->
            FullScreenCover(onDismiss = { radio = null }) { KapiRadio(session,radioOwner) { radio = null } }
        }
    }
}

/**
 * For screenshots while developing: `demo` skips sign-in and onboarding, `screen` opens that screen. See DebugFlags.
 * Two more values of `screen`: `onboarding` (with `demo`) stops on the two questions asked before the first lesson,
 * and `signup` (without `demo`) opens the sign-up sheet over the welcome screen.
 */
@Composable
private fun DebugLaunch() {
    var cover by remember { mutableStateOf<String?>(null) }
    LaunchedEffect(Unit) {
        if (DebugFlags.screen in listOf("runner","gems","academy","beats","heritage","wires","river","league")) {
            cover = DebugFlags.screen
            return@LaunchedEffect
        }
        if (!DebugFlags.demo) return@LaunchedEffect
        AppStore.continueAsGuest()
        if (!AppStore.state.onboarded && DebugFlags.screen != "onboarding") AppStore.finishOnboarding("ln", 20)
        if (DebugFlags.screen in listOf("lesson", "build", "review", "puzzle", "puzzles", "map", "basics")) cover = DebugFlags.screen
    }
    val name = cover ?: return
    val close = { cover = null }
    FullScreenCover(onDismiss = close) {
        val unit = AppStore.units.firstOrNull()
        when {
            name == "runner" -> WordWires(runner=true,onClose=close)
            name == "gems" -> WordWires(gems=true,onClose=close)
            name == "academy" -> WordWires(mandombe=true,onClose=close)
            name == "beats" -> KapiBeats(close)
            name == "heritage" -> WordWires(heritage=true,onClose=close)
            name == "river" -> WordWires(river=true,onClose=close)
            name == "wires" -> WordWires(onClose=close)
            name == "league" -> LeagueScreen("Lingala League",close)
            name == "map" -> MapGameView(onClose = close)
            name == "basics" -> BasicsGame(onClose = close)
            name == "puzzle" || name == "puzzles" -> PuzzleHub(autostart = name == "puzzle", onClose = close)
            name == "review" -> LessonView(LessonMode.Practice(PracticeMode.REVIEW), onClose = close)
            unit != null -> LessonView(LessonMode.Lesson(unit, if (name == "build") 3 else 0), onClose = close)
        }
    }
}

// MARK: - Welcome

@Composable
fun LandingView() {
    var auth by remember { mutableStateOf(if (DebugFlags.screen == "signup") AuthMode.SIGNUP else null) }
    var greeting by remember { mutableIntStateOf(0) }
    val appear = remember { Animatable(0f) }
    val bob by rememberInfiniteTransition(label = "bob").animateFloat(
        -1f, 1f, infiniteRepeatable(tween(1700, easing = EaseInOut), RepeatMode.Reverse), label = "bob",
    )
    val sway = if (Motion.still) 0f else bob
    val ui = AppStore.state.ui
    val greetings = AppStore.catalog.languages.filter { it.greeting.isNotEmpty() }
        .map { "${it.greeting} !" to it.name(ui).replaceFirstChar { c -> c.uppercase() } }
        .ifEmpty { listOf("Mbote !" to "Lingala") }

    LaunchedEffect(Unit) { appear.animateTo(1f, spring(dampingRatio = 0.55f, stiffness = 120f)) }
    LaunchedEffect(Unit) {
        while (true) {
            delay(2600)
            greeting += 1
        }
    }

    val topBar: @Composable (Modifier) -> Unit = { modifier ->
        Row(modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
            Text(
                "CongoLingo", style = displayFont(30), color = Ink,
                modifier = Modifier.graphicsLayer { rotationZ = -2f }.patch(Paper, radius = 16.dp, lift = 3.dp).padding(horizontal = 14.dp, vertical = 4.dp),
            )
            Spacer(Modifier.weight(1f))
            UiSwitch()
        }
    }

    // Kapi arriving by pirogue.
    val scene: @Composable (Dp, Modifier) -> Unit = { height, modifier ->
        val water = 0.34f
        BoxWithConstraints(modifier.fillMaxWidth().height(height).clipToBounds(), contentAlignment = Alignment.BottomCenter) {
            HomeRiverBackground()
            Box(
                Modifier
                    .graphicsLayer {
                        val s = 0.85f + 0.15f * appear.value
                        scaleX = s; scaleY = s; alpha = appear.value.coerceIn(0f, 1f)
                        transformOrigin = TransformOrigin(0.5f, 1f)
                    }
                    .padding(bottom = height * water * 0.42f)
                    // To the right of the middle, but never so far that the bow leaves a narrow screen.
                    .offset(x = min(50.dp, (maxWidth - 250.dp) / 2).coerceAtLeast(0.dp)),
            ) {
                Box(Modifier.size(250.dp, 176.dp), contentAlignment = Alignment.BottomCenter) {
                    Pirogue(Modifier.size(250.dp, 52.dp))
                    val rock = Modifier.graphicsLayer {
                        translationY = (-3f * sway).dp.toPx()
                        rotationZ = -1.5f * sway
                        transformOrigin = TransformOrigin(0.5f, 1f)
                    }
                    KapiView(height = 176.dp, modifier = Modifier.offset(y = (-17).dp).then(rock))
                    Pirogue(Modifier.then(rock).size(250.dp, 52.dp), front = true)
                }
                AnimatedContent(
                    greeting, Modifier.offset(x = 18.dp, y = (-62).dp), label = "greeting",
                    transitionSpec = {
                        (scaleIn(spring(dampingRatio = 0.55f), initialScale = 0.6f, transformOrigin = TransformOrigin(1f, 1f)) + fadeIn()) togetherWith fadeOut(tween(150))
                    },
                ) { n ->
                    val g = greetings[n % greetings.size]
                    Bubble {
                        Column(horizontalAlignment = Alignment.CenterHorizontally) {
                            Text(g.first, style = displayFont(24), color = Grape)
                            Text(g.second, style = textFont(14), color = Ink2)
                        }
                    }
                }
            }
        }
    }

    val pitch: @Composable () -> Unit = {
        Column(Modifier.widthIn(max = 560.dp).padding(horizontal = 28.dp), verticalArrangement = Arrangement.spacedBy(10.dp), horizontalAlignment = Alignment.CenterHorizontally) {
            Text(L("Parle enfin la langue de la famille.", "Finally speak the family language."), style = displayFont(30), color = Ink, textAlign = TextAlign.Center)
            Text(
                L("Les langues du Congo, cinq minutes par jour. Gratuit, sans pub.", "The languages of Congo, five minutes a day. Free, no ads."),
                style = textFont(17), color = Ink2, textAlign = TextAlign.Center,
            )
        }
    }

    val actions: @Composable () -> Unit = {
        Column(Modifier.widthIn(max = 560.dp).padding(horizontal = 24.dp).padding(bottom = 12.dp), verticalArrangement = Arrangement.spacedBy(10.dp), horizontalAlignment = Alignment.CenterHorizontally) {
            ChunkyButton(L("Commencer", "Get started")) { auth = AuthMode.SIGNUP }
            ChunkyButton(L("J’ai déjà un compte", "I already have an account"), kind = Chunky.OUTLINE) { auth = AuthMode.LOGIN }
            Row(Modifier.padding(top = 4.dp), horizontalArrangement = Arrangement.spacedBy(18.dp), verticalAlignment = Alignment.CenterVertically) {
                Box(Modifier.tappable { AppStore.continueAsGuest() }.heightIn(min = 44.dp), contentAlignment = Alignment.Center) {
                    Text(L("Plus tard, sans compte", "Later, without an account"), style = textFont(14, W.BOLD), color = Cocoa)
                }
            }
        }
    }

    val screen = LocalConfiguration.current
    Box(Modifier.fillMaxSize().background(Paper)) {
        if (screen.screenWidthDp >= 840 && screen.screenWidthDp > screen.screenHeightDp) {
            // A tablet held sideways: the land is a picture on the left, the words and the buttons on the right.
            BoxWithConstraints(Modifier.fillMaxSize().systemBarsPadding(), contentAlignment = Alignment.Center) {
                val tall = min(maxHeight * 0.72f, 560.dp)
                Row(Modifier.widthIn(max = 1100.dp).padding(horizontal = 40.dp), horizontalArrangement = Arrangement.spacedBy(40.dp), verticalAlignment = Alignment.CenterVertically) {
                    scene(tall, Modifier.weight(1f).clip(RoundedCornerShape(36.dp)))
                    Column(Modifier.weight(1f).wrapContentWidth().widthIn(max = 460.dp), verticalArrangement = Arrangement.spacedBy(28.dp), horizontalAlignment = Alignment.CenterHorizontally) {
                        topBar(Modifier)
                        pitch()
                        actions()
                    }
                }
            }
        } else {
            // The land fills the top of the screen; the words are a sheet of paper laid over its foot.
            Column(Modifier.fillMaxSize()) {
                BoxWithConstraints(Modifier.weight(1f).fillMaxWidth()) {
                    // 28dp taller than its place, so the land shows behind the sheet's round corners.
                    scene(maxHeight + 28.dp, Modifier.wrapContentHeight(Alignment.Top, unbounded = true))
                    topBar(Modifier.statusBarsPadding().padding(horizontal = 20.dp).padding(top = 6.dp))
                }
                Box(Modifier.fillMaxWidth().background(Paper, RoundedCornerShape(topStart = 30.dp, topEnd = 30.dp))) {
                    KubaBand(Modifier.padding(horizontal = 30.dp).offset(y = 8.dp), color = Grape.copy(alpha=.56f), background = Sand, height = 6.dp)
                    Column(
                        Modifier.fillMaxWidth().navigationBarsPadding().padding(top = 28.dp),
                        verticalArrangement = Arrangement.spacedBy(18.dp), horizontalAlignment = Alignment.CenterHorizontally,
                    ) {
                        pitch()
                        actions()
                    }
                }
            }
        }
    }

    auth?.let { mode -> Sheet(onDismiss = { auth = null }, container = Paper) { AuthView(mode, onClose = { auth = null }) } }
}

/** A dugout canoe. Drawn twice: the whole hull behind Loba, then the near side in front, so Loba sits inside it. */
@Composable
fun Pirogue(modifier: Modifier = Modifier, front: Boolean = false) {
    Canvas(modifier) {
        val w = size.width
        val h = size.height
        if (!front) {
            val inside = Path().apply {
                moveTo(0f, h * 0.18f)
                quadraticTo(w / 2, -h * 0.12f, w, h * 0.18f)
                quadraticTo(w / 2, h * 0.5f, 0f, h * 0.18f)
            }
            drawPath(inside, hexColor("6b3f1c"))
            return@Canvas
        }
        val hull = Path().apply {
            moveTo(0f, h * 0.18f)
            quadraticTo(w / 2, h * 0.5f, w, h * 0.18f)
            quadraticTo(w * 0.98f, h * 0.55f, w * 0.9f, h * 0.78f)
            quadraticTo(w / 2, h * 1.12f, w * 0.1f, h * 0.78f)
            quadraticTo(w * 0.02f, h * 0.55f, 0f, h * 0.18f)
        }
        drawPath(hull, hexColor("8c4f1f"))
        val rim = Path().apply { moveTo(0f, h * 0.18f); quadraticTo(w / 2, h * 0.5f, w, h * 0.18f) }
        drawPath(rim, hexColor("b5682a"), style = Stroke(7.dp.toPx(), cap = StrokeCap.Round))
        val band = Path().apply { moveTo(w * 0.12f, h * 0.5f); quadraticTo(w / 2, h * 0.82f, w * 0.88f, h * 0.5f) }
        drawPath(band, Sun, style = Stroke(3.5.dp.toPx(), cap = StrokeCap.Round))
    }
}

/** Moving water: three bands of waves sliding past each other. */
@Composable
fun River(modifier: Modifier = Modifier) {
    val clock = rememberAmbient()
    Canvas(modifier) {
        val t = clock.value.toFloat()
        drawRect(Sky)
        val step = 6.dp.toPx()
        listOf(0.3f, 0.55f, 0.8f).forEachIndexed { i, y ->
            val wave = Path()
            val phase = t * (0.6f + i * 0.25f)
            var x = 0f
            while (x <= size.width) {
                val py = size.height * y + sin(x / 26.dp.toPx() + phase + i) * 4.dp.toPx()
                if (x == 0f) wave.moveTo(x, py) else wave.lineTo(x, py)
                x += step
            }
            drawPath(wave, Color.White.copy(alpha = 0.35f), style = Stroke(3.dp.toPx(), cap = StrokeCap.Round))
        }
    }
}

// MARK: - Sign up, sign in

enum class AuthMode { SIGNUP, LOGIN }

/** Shown inside a `Sheet`. */
@Composable
fun AuthView(initial: AuthMode, onClose: () -> Unit) {
    var recovering by remember { mutableStateOf(false) }
    var resetComplete by remember { mutableStateOf(false) }
    var mode by remember { mutableStateOf(initial) }
    var name by remember { mutableStateOf("") }
    var email by remember { mutableStateOf("") }
    var password by remember { mutableStateOf("") }
    var error by remember { mutableStateOf("") }
    var busy by remember { mutableStateOf(false) }
    val scope = rememberCoroutineScope()
    val context = LocalContext.current
    val links = LocalUriHandler.current
    val signup = mode == AuthMode.SIGNUP
    val valid = email.contains("@") && password.length >= 8 && (!signup || name.isNotBlank())

    DisposableEffect(Unit) { onDispose { GoogleSignIn.cancel() } }

    fun run(work: suspend () -> Unit) {
        if (busy) return
        busy = true
        error = ""
        scope.launch {
            try {
                work()
                Sfx.play(Sfx.Cue.COIN); Haptic.success()
                onClose()
            } catch (e: ApiError) {
                error = if (e.offline) L("Impossible de joindre CongoLingo. Vérifie ta connexion.", "Can’t reach CongoLingo. Check your connection.") else e.message
                Haptic.error()
            } catch (_: GoogleSignIn.Cancelled) {
            } catch (e: CancellationException) {
                throw e
            } catch (_: Exception) {
                error = L("La connexion a échoué. Réessaie.", "Sign-in failed. Please try again.")
            } finally {
                busy = false
            }
        }
    }

    suspend fun submit() {
        val mail = email.trim().lowercase()
        if (signup) {
            // Progress made before signing up is kept with the new account.
            AppStore.signedUp(Api.signup(name.trim(), mail, password, if (AppStore.state.xp > 0) AppStore.state.json else null))
        } else {
            AppStore.signedInWith(Api.login(mail, password))
        }
    }

    if (recovering) {
        RecoveryForm(email, { email = it }, onBack = { recovering = false }) {
            password = ""; error = ""; resetComplete = true; recovering = false
        }
        return
    }

    Column(
        Modifier.fillMaxWidth().background(Paper).verticalScroll(rememberScrollState()).imePadding().navigationBarsPadding().padding(24.dp),
        verticalArrangement = Arrangement.spacedBy(16.dp),
    ) {
        GameScene {
            Row(Modifier.fillMaxWidth(),verticalAlignment=Alignment.CenterVertically) {
                Column(Modifier.weight(1f).padding(start=18.dp,top=20.dp,bottom=20.dp),verticalArrangement=Arrangement.spacedBy(6.dp)) {
                    Text(if (signup) L("Crée ton compte","Create your account") else L("Connexion","Sign in"),style=displayFont(27),color=CreamInk)
                    Text(if (signup) L("Retrouve tes progrès sur tous tes appareils.","Keep your progress on every device.") else L("Reprends là où tu t’es arrêté.","Pick up where you left off."),
                        style=textFont(15,W.BOLD),color=Color.White)
                }
                Box(Modifier.width(124.dp).height(142.dp),contentAlignment=Alignment.TopCenter) {
                    LivePortrait(Modifier.requiredSize(126.dp,189.dp).offset(y=33.dp))
                }
            }
        }
        if (signup) {
            Text(
                L("Pour entendre les mots, monte le volume multimédia de ton téléphone.", "To hear each word, turn up your phone’s media volume."),Modifier.gameTile(TileTone.BLUE).padding(14.dp),
                style = textFont(16, W.BOLD), color = Ink
            )
        }

        if (AppStore.googleAvailable) {
            ChunkyButton(
                L("Continuer avec Google", "Continue with Google"), kind = Chunky.OUTLINE, enabled = !busy,
                leading = {
                    Box(Modifier.size(22.dp).background(if (busy) Muted else Sky, CircleShape), contentAlignment = Alignment.Center) {
                        Text("G", style = textFont(14, W.BLACK), color = Color.White)
                    }
                },
            ) { run { GoogleSignIn.signIn(context) } }
        }

        if (signup) {
            Field(L("Prénom", "First name")) {
                LobaTextField(name, { name = it }, keyboardOptions = KeyboardOptions(capitalization = KeyboardCapitalization.Words, autoCorrectEnabled = false, imeAction = ImeAction.Next))
            }
        }
        Field("Email") {
            LobaTextField(email, { email = it }, keyboardOptions = KeyboardOptions(capitalization = KeyboardCapitalization.None, autoCorrectEnabled = false, keyboardType = KeyboardType.Email, imeAction = ImeAction.Next))
        }
        Field(L("Mot de passe", "Password")) {
            LobaTextField(
                password, { password = it }, placeholder = if (signup) L("8 caractères ou plus", "8 characters or more") else "", password = true,
                keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Password, imeAction = ImeAction.Done),
            )
        }
        if (!signup) {
            val resetLabel = L("Mot de passe oublié ?", "Forgot password?")
            Text(resetLabel, style = textFont(15, W.BOLD), color = Grape,
                modifier = Modifier.tappable { if (!busy) { resetComplete = false; recovering = true } }.padding(vertical = 12.dp))
        }
        if (!signup && resetComplete) Text(L("Mot de passe modifié. Connecte-toi.", "Password updated. Sign in with your new password."))
        if (error.isNotEmpty()) {
            Text(error, style = textFont(15, W.BOLD), color = CoralShade, modifier = Modifier.fillMaxWidth().background(CoralTint, RoundedCornerShape(14.dp)).padding(12.dp))
        }
        ChunkyButton(
            if (busy) "…" else if (signup) L("Créer mon compte", "Create my account") else L("Me connecter", "Sign in"),
            enabled = valid && !busy,
        ) { run { submit() } }

        Box(Modifier.fillMaxWidth().heightIn(min = 44.dp).tappable { error = ""; mode = if (signup) AuthMode.LOGIN else AuthMode.SIGNUP }, contentAlignment = Alignment.Center) {
            Text(
                if (signup) L("J’ai déjà un compte", "I already have an account") else L("Nouveau ? Créer un compte", "New here? Create an account"),
                style = textFont(15, W.HEAVY), color = Grape,
            )
        }

        if (signup) {
            Text(
                L("En créant un compte, tu acceptes notre politique de confidentialité.", "By creating an account you accept our privacy policy."),
                style = textFont(13), color = Muted, textAlign = TextAlign.Center,
                modifier = Modifier.fillMaxWidth().heightIn(min = 44.dp).tappable { links.openUri(Api.url("/privacy.html")) },
            )
        }
    }
}

@Composable
private fun Field(label: String, content: @Composable () -> Unit) {
    Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
        Text(label, style = textFont(15, W.BOLD), color = Ink)
        content()
    }
}

/**
 * Google sign-in happens in a browser tab; the server then hands a one-time code back to the app at loba://auth,
 * which MainActivity passes to `returned`.
 */
object GoogleSignIn {
    /** The learner closed the browser, or Google reported a cancellation. Silent. */
    class Cancelled : Exception()

    private var pending: CompletableDeferred<String>? = null

    fun returned(url: String) { pending?.complete(url) }

    /** The app is in front again. If no code came with it, the learner closed the browser. */
    fun resumed() {
        val waiting = pending ?: return
        MainScope().launch {
            delay(800)
            if (pending === waiting) waiting.completeExceptionally(Cancelled())
        }
    }

    fun cancel() { pending?.completeExceptionally(Cancelled()) }

    /** Throws ApiError with a message for the learner, or Cancelled. */
    suspend fun signIn(context: Context) {
        if (pending != null) throw Cancelled()
        val request = GoogleAuthRequest()
        val waiting = CompletableDeferred<String>()
        pending = waiting
        val callback = try {
            try {
                CustomTabsIntent.Builder().build().launchUrl(context, Uri.parse(request.startURL(Api.origin)))
            } catch (_: Exception) {
                throw ApiError(400, L("Impossible d’ouvrir la connexion Google. [GOOGLE-START]", "Could not open Google sign-in. [GOOGLE-START]"))
            }
            waiting.await()
        } finally {
            // Retained until it completes, including cancellation and failed starts.
            if (pending === waiting) pending = null
        }
        val code = try {
            request.code(callback)
        } catch (e: GoogleAuthRequest.Failure.InvalidCallback) {
            throw ApiError(400, L("Le lien de retour de connexion est invalide. Réessaie. [GOOGLE-CALLBACK-${e.issue.raw}]", "The sign-in return link is invalid. Try again. [GOOGLE-CALLBACK-${e.issue.raw}]"))
        } catch (_: GoogleAuthRequest.Failure.InvalidState) {
            throw ApiError(400, L("Cette tentative de connexion a expiré ou ne correspond pas. Réessaie. [GOOGLE-STATE]", "This sign-in attempt expired or did not match. Try again. [GOOGLE-STATE]"))
        } catch (_: GoogleAuthRequest.Failure.InvalidCode) {
            throw ApiError(400, L("Le code de connexion reçu est invalide. Réessaie. [GOOGLE-CODE]", "The received sign-in code is invalid. Try again. [GOOGLE-CODE]"))
        } catch (e: GoogleAuthRequest.Failure.Provider) {
            if (e.reason == "google_cancelled") throw Cancelled()
            throw ApiError(
                400,
                if (e.reason == "google_existing") L("Un compte existe déjà avec cette adresse. Connecte-toi avec ton mot de passe, puis relie Google depuis le site.", "An account already exists with this email. Sign in with your password, then link Google from the website.")
                else L("La connexion Google a échoué. Réessaie.", "Google sign-in failed. Please try again."),
            )
        }
        AppStore.signedInWith(Api.redeemGoogle(code, request.verifier))
    }
}

// MARK: - First run: language and daily goal

@Composable
fun OnboardingView() {
    var step by remember { mutableIntStateOf(0) }
    var lang by remember {
        mutableStateOf(if (AppStore.catalog.curriculum[AppStore.state.lang] != null) AppStore.state.lang else AppStore.catalog.languages.firstOrNull()?.code ?: "")
    }
    var goal by remember { mutableIntStateOf(AppStore.state.goal) }
    val ui = AppStore.state.ui

    Column(Modifier.fillMaxSize().raffiaGround().systemBarsPadding().readable()) {
        Row(Modifier.padding(horizontal = 20.dp, vertical = 12.dp), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            if (step == 1) {
                Box(Modifier.size(44.dp).tappable { step = 0 }, contentAlignment = Alignment.Center) {
                    Icon(Icons.Rounded.ChevronLeft, L("Retour", "Back"), Modifier.size(28.dp), tint = Muted)
                }
            }
            LessonTrail(solved = step + 1, total = 3, combo = 0, stumbled = false, last = step == 1, modifier = Modifier.weight(1f))
            UiSwitch()
        }

        Column(Modifier.weight(1f).verticalScroll(rememberScrollState()).padding(20.dp), verticalArrangement = Arrangement.spacedBy(14.dp)) {
            Row(verticalAlignment = Alignment.Bottom, horizontalArrangement = Arrangement.spacedBy(4.dp)) {
                FriendView(if (step == 0) Clip.BonoboWelcome else Clip.PangolinThinking, 104.dp, pause = 0.8)
                Bubble(Modifier.padding(bottom = 24.dp)) {
                    Text(
                        if (step == 0) L("Quelle langue veux-tu apprendre ?", "Which language do you want to learn?") else L("Combien veux-tu apprendre par jour ?", "How much do you want to learn each day?"),
                        style = textFont(17, W.BOLD), color = Ink,
                    )
                }
            }
            if (step == 0) {
                AppStore.catalog.languages.forEachIndexed { i, l ->
                    Row(
                        Modifier.fillMaxWidth().tappable { Sfx.play(Sfx.Cue.TILE, i); lang = l.code }.gameTile(if (lang == l.code) TileTone.MINT else TileTone.IVORY).semantics { selected = lang == l.code }.padding(16.dp),
                        horizontalArrangement = Arrangement.spacedBy(14.dp), verticalAlignment = Alignment.CenterVertically,
                    ) {
                        LangBadge(l.code, hexColor(l.color))
                        Column(Modifier.weight(1f),verticalArrangement = Arrangement.spacedBy(2.dp)) {
                            Text(l.name(ui).replaceFirstChar { it.uppercase() }, style = displayFont(20), color = Ink)
                            Text(l.region(ui), style = textFont(14), color = Ink2)
                        }
                        if (lang == l.code) Icon(Icons.Rounded.CheckCircle,null,Modifier.size(22.dp),tint=hexColor("156849"))
                    }
                }
            } else {
                val labels = listOf(L("Tranquille", "Easy"), L("Régulier", "Regular"), L("Sérieux", "Serious"), L("Intense", "Intense"))
                Game.goals.forEachIndexed { i, g ->
                    Row(
                        Modifier.fillMaxWidth().tappable { Sfx.play(Sfx.Cue.TILE, i); goal = g }.gameTile(if (goal == g) TileTone.MINT else TileTone.IVORY).semantics { selected = goal == g }.padding(16.dp),
                        horizontalArrangement = Arrangement.spacedBy(8.dp), verticalAlignment = Alignment.CenterVertically,
                    ) {
                        Art("bolt", 28.dp)
                        Text("$g XP", style = displayFont(20), color = Ink)
                        Spacer(Modifier.weight(1f))
                        Text(labels[i], style = textFont(15), color = Ink2)
                        if (goal == g) Icon(Icons.Rounded.CheckCircle,null,Modifier.size(22.dp),tint=hexColor("156849"))
                    }
                }
            }
        }
        ChunkyButton(if (step == 0) L("Continuer", "Continue") else L("C’est parti !", "Let’s go!"), Modifier.padding(20.dp), enabled = lang.isNotEmpty()) {
            if (step == 0) step = 1 else { Sfx.play(Sfx.Cue.STREAK); AppStore.finishOnboarding(lang, goal) }
        }
    }
}

@Composable
private fun RecoveryForm(email: String, editEmail: (String) -> Unit, onBack: () -> Unit, completed: () -> Unit) {
    var sent by remember { mutableStateOf(false) }
    var busy by remember { mutableStateOf(false) }
    var code by remember { mutableStateOf("") }
    var password by remember { mutableStateOf("") }
    var confirmation by remember { mutableStateOf("") }
    var error by remember { mutableStateOf("") }
    val scope = rememberCoroutineScope()
    Column(Modifier.fillMaxWidth().verticalScroll(rememberScrollState()).imePadding().navigationBarsPadding().padding(24.dp),
        verticalArrangement = Arrangement.spacedBy(16.dp)) {
        Text(L("Réinitialiser le mot de passe", "Reset your password"), style = displayFont(26))
        if (sent) {
            Text(L("Si un compte utilise cette adresse, un code a été envoyé à", "If this address has a password account, we sent a code to") + " " + email)
            Field(L("Code reçu par e-mail", "Code from your email")) {
                LobaTextField(code, { if (!busy) code = it }, keyboardOptions = KeyboardOptions(autoCorrectEnabled = false))
            }
            Field(L("Nouveau mot de passe (8 caractères minimum)", "New password (at least 8 characters)")) {
                LobaTextField(password, { if (!busy) password = it }, password = true, keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Password))
            }
            Field(L("Confirmer le mot de passe", "Confirm password")) {
                LobaTextField(confirmation, { if (!busy) confirmation = it }, password = true, keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Password))
            }
            if (confirmation.isNotEmpty() && confirmation != password) Text(L("Les mots de passe diffèrent.", "Passwords don’t match."))
        } else {
            Field("Email") { LobaTextField(email, { if (!busy) editEmail(it) }, keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Email)) }
        }
        if (error.isNotEmpty()) Text(error, color = CoralShade)
        val valid = if (sent) code.trim().length == 16 && password.length in 8..256 && password == confirmation else email.contains("@")
        ChunkyButton(if (busy) "…" else if (sent) L("Enregistrer", "Save new password") else L("Envoyer le code", "Send reset code"), enabled = valid && !busy) {
            if (!busy) {
                busy = true
                error = ""
                scope.launch {
                    try {
                        if (sent) {
                            Api.resetPassword(email, code, password)
                            completed()
                        } else {
                            Api.requestReset(email, AppStore.state.ui.raw)
                            sent = true
                        }
                    } catch (e: CancellationException) {
                        throw e
                    } catch (e: ApiError) {
                        error = when {
                            e.offline -> L("Vérifie ta connexion et réessaie.", "Check your connection and try again.")
                            e.status == 429 -> L("Réessaie dans 15 minutes.", "Try again in 15 minutes.")
                            e.status == 400 && sent -> L("Code invalide ou expiré. Demande un nouveau code.", "Invalid or expired code. Request a new code.")
                            else -> e.message
                        }
                    } catch (_: Exception) {
                        error = L("Réessaie dans un instant.", "Try again in a moment.")
                    } finally { busy = false }
                }
            }
        }
        if (sent) ChunkyButton(L("Demander un nouveau code", "Request another code"), kind = Chunky.OUTLINE, enabled = !busy) { code = ""; error = ""; sent = false }
        ChunkyButton(L("Retour à la connexion", "Back to sign in"), kind = Chunky.OUTLINE, enabled = !busy, onClick = onBack)
    }
}
