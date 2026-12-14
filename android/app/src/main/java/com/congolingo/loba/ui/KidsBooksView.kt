package com.congolingo.loba.ui

import com.congolingo.loba.core.Api
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import okhttp3.Request
import android.media.MediaPlayer
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Button
import androidx.compose.material3.Text
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.unit.dp
import androidx.compose.foundation.Image
import android.graphics.BitmapFactory
import androidx.compose.ui.graphics.asImageBitmap
import com.congolingo.loba.core.Music
import com.congolingo.loba.core.L
import androidx.compose.foundation.background
import androidx.compose.foundation.pager.HorizontalPager
import androidx.compose.foundation.pager.rememberPagerState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.TextButton
import androidx.compose.ui.Alignment
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ImageShader
import androidx.compose.ui.graphics.ShaderBrush
import androidx.compose.ui.graphics.TileMode
import androidx.compose.ui.draw.drawWithContent
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.drawscope.clipPath
import androidx.compose.ui.graphics.nativeCanvas
import kotlin.math.sin
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.text.font.FontFamily
import kotlinx.coroutines.launch
import org.json.JSONArray

@Composable
fun KidsBooksView(onClose: () -> Unit) {
    val context = LocalContext.current
    val cache = remember { context.getSharedPreferences("stories", 0) }
    var books by remember { mutableStateOf(JSONArray(cache.getString("catalog", null)
        ?: context.assets.open("kids-books.json").bufferedReader().use { it.readText() })) }
    LaunchedEffect(Unit) {
        val fresh = withContext(Dispatchers.IO) {
            runCatching {
                Api.client.newCall(Request.Builder().url(Api.url("/api/v1/stories")).build()).execute().use { response ->
                    if (!response.isSuccessful) return@use null
                    JSONArray(response.body!!.string()).also { shelf ->
                        for (i in 0 until shelf.length()) require(shelf.getJSONObject(i).getJSONArray("pages").length() > 0)
                    }
                }
            }.getOrNull()
        }
        if (fresh != null) {
            cache.edit().putString("catalog",fresh.toString()).apply()
            books = fresh
        }
    }
    var selection by rememberSaveable { mutableStateOf<String?>(null) }
    val selected = remember(selection) { (0 until books.length()).map { books.getJSONObject(it) }.find { it.getString("id") == selection } }
    var translated by rememberSaveable(selection) { mutableStateOf(false) }
    var player by remember(selection) { mutableStateOf<MediaPlayer?>(null) }
    DisposableEffect(selection) { onDispose { val old = player; player = null; old?.release(); Music.voice(false) } }
    val scroll = rememberScrollState()
    val scope = rememberCoroutineScope()
    Column(Modifier.fillMaxSize().then(if (selected == null) Modifier.verticalScroll(scroll) else Modifier).readable(680.dp).padding(horizontal = 12.dp),
        verticalArrangement = Arrangement.spacedBy(6.dp)) {
        if (selected == null) {
            TextButton(onClick=onClose) { Text(L("Fermer","Close"),style=textFont(16,W.HEAVY),color=Grape) }
            GameIntro(com.congolingo.loba.R.drawable.practice_books,L("Livres illustrés","Storybooks"),
                L("Lis et écoute en lingala.","Read and listen in Lingala."),TileTone.PEACH)
            for (i in 0 until books.length()) {
                val item = books.getJSONObject(i)
                val art = item.optJSONArray("pages")?.optJSONObject(0)?.optString("art").orEmpty()
                val cover = remember(art) {
                    if (art.isEmpty()) null else runCatching {
                        val options = BitmapFactory.Options().apply { inSampleSize = 4 }
                        context.assets.open("$art.jpg").use { BitmapFactory.decodeStream(it,null,options)?.asImageBitmap() }
                    }.getOrNull()
                }
                Row(Modifier.fillMaxWidth().padding(top=8.dp).gameTile(TileTone.IVORY)
                    .tappable { selection = item.getString("id") }.padding(12.dp),verticalAlignment=Alignment.CenterVertically,
                    horizontalArrangement=Arrangement.spacedBy(12.dp)) {
                    if (cover!=null) Image(cover,null,Modifier.size(68.dp).clip(RoundedCornerShape(12.dp)))
                    else GameArt(com.congolingo.loba.R.drawable.practice_books,Modifier.width(68.dp))
                    Text(item.getString("title"),Modifier.weight(1f),style=displayFont(21),color=Ink)
                    Text("›",style=displayFont(24),color=Grape)
                }
            }
        } else {
            val book = selected
            val pages = book.getJSONArray("pages")
            val pager = rememberPagerState { pages.length() }
            LaunchedEffect(pager.settledPage) { if(pages.length()>1 && pager.settledPage==pages.length()-1) com.congolingo.loba.core.League.record("book") }
            val paper = remember {
                val bitmap = context.assets.open("book-paper.jpg").use { BitmapFactory.decodeStream(it).asImageBitmap() }
                ShaderBrush(ImageShader(bitmap, TileMode.Repeated, TileMode.Repeated))
            }
            Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
                TextButton(onClick = { selection = null }) { Text(L("Livres", "Books")) }
                TextButton(onClick = { translated = !translated }) { Text(L("Traduction", "Translation")) }
                val path = book.optString("audioPath")
                if (path.startsWith("/api/v1/stories/")) {
                    TextButton(onClick = {
                        if (player != null) {
                            player?.release()
                            player = null
                            Music.voice(false)
                        } else {
                            val audio = MediaPlayer()
                            fun finish() {
                                if (player === audio) {
                                    player = null
                                    audio.release()
                                    Music.voice(false)
                                }
                            }
                            player = audio
                            try {
                                audio.setDataSource(Api.url(path))
                                audio.setOnPreparedListener { if (player === it) { it.start(); Music.voice(true) } }
                                audio.setOnCompletionListener { finish() }
                                audio.setOnErrorListener { _, _, _ -> finish(); true }
                                audio.prepareAsync()
                            } catch (_: Exception) { finish() }
                        }
                    }) { Text(if (player == null) L("Écouter", "Listen") else L("Arrêter", "Stop")) }
                }
            }
            Text(book.getString("title"), style = textFont(20), color = Ink)
            HorizontalPager(state = pager, modifier = Modifier.weight(1f).fillMaxWidth()) { i ->
                val current = pages.getJSONObject(i)
                val name = current.getString("art")
                val image = remember(name) {
                    if (name.isEmpty()) null else runCatching { context.assets.open("$name.jpg").use { BitmapFactory.decodeStream(it).asImageBitmap() } }.getOrNull()
                }
                val shape = RoundedCornerShape(9.dp)
                BoxWithConstraints(Modifier.fillMaxSize().graphicsLayer {
                    // The pager supplies gesture physics. Both leaves stay over the book binding.
                    translationX = (pager.currentPage + pager.currentPageOffsetFraction - i) * size.width
                }.bookFold { i - pager.currentPage - pager.currentPageOffsetFraction }
                    .padding(horizontal = 4.dp, vertical = 6.dp).shadow(3.dp, shape).clip(shape).background(paper)) {
                    val artHeight = (maxHeight * 0.53f).coerceIn(140.dp, 345.dp)
                    Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(22.dp),
                        verticalArrangement = Arrangement.spacedBy(14.dp)) {
                        if (image != null) Image(image, null, Modifier.fillMaxWidth().height(artHeight))
                        Text(current.getString("ln"), style = textFont(24), fontFamily = FontFamily.Serif, color = Ink)
                        if (translated) Text(L(current.getString("fr"), current.getString("en")), style = textFont(18), color = Ink)
                        Text("—  ${i+1}  —", Modifier.align(Alignment.CenterHorizontally), color = Muted)
                    }
                    Spacer(Modifier.fillMaxHeight().width(18.dp).background(Brush.horizontalGradient(listOf(Color(0x30754B26), Color.Transparent))))
                }
            }
            val page = pager.currentPage
            Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
                TextButton(enabled = page > 0, onClick = { scope.launch { pager.animateScrollToPage(page - 1) } }) { Text(L("Retour", "Back")) }
                Text("${page + 1} / ${pages.length()}", color = Muted)
                val last = page + 1 == pages.length()
                Button(onClick = { if (last) selection = null else scope.launch { pager.animateScrollToPage(page + 1) } }) {
                    Text(if (last) L("Fin", "Finish") else L("Suite", "Next"))
                }
            }
        }
    }
}

/** Clip the two leaves along one crease, and mirror the lifted paper around it. */
private fun Modifier.bookFold(offset: () -> Float): Modifier = drawWithContent {
    val distance = offset()
    if (distance == 0f) {
        drawContent()
        return@drawWithContent
    }
    if (kotlin.math.abs(distance) >= 1f) return@drawWithContent
    val outgoing = distance < 0f
    val progress = if (outgoing) -distance else 1f - distance
    val normal = Offset(.84f, -kotlin.math.sqrt(1f - .84f * .84f))
    val crease = (1f - progress) * normal.x * size.width + progress * normal.y * size.height
    val center = normal * crease
    val tangent = Offset(-normal.y, normal.x)
    val span = 3f * (size.width + size.height)
    fun halfPlane(depth: Float): Path {
        val start = center - tangent * span
        val end = center + tangent * span
        val edge = normal * depth
        return Path().apply {
            moveTo(start.x, start.y)
            lineTo(start.x + edge.x, start.y + edge.y)
            lineTo(end.x + edge.x, end.y + edge.y)
            lineTo(end.x, end.y)
            close()
        }
    }
    val width = (size.width * .065f).coerceAtMost(32.dp.toPx()) * sin(Math.PI * progress).toFloat()
    if (!outgoing) {
        clipPath(halfPlane(span)) {
            this@drawWithContent.drawContent()
            drawRect(Brush.linearGradient(listOf(Color.Black.copy(alpha = .24f), Color.Transparent),
                center, center + normal * width.coerceAtLeast(1f)))
        }
    } else {
        clipPath(halfPlane(-span)) {
            this@drawWithContent.drawContent()
            val canvas = drawContext.canvas.nativeCanvas
            canvas.save()
            try {
                // Reflection about n·point = crease keeps the edge of the folded leaf attached.
                val nx = normal.x
                val ny = normal.y
                val reflection = android.graphics.Matrix().apply {
                    setValues(floatArrayOf(1-2*nx*nx, -2*nx*ny, 2*crease*nx,
                        -2*nx*ny, 1-2*ny*ny, 2*crease*ny, 0f, 0f, 1f))
                }
                canvas.concat(reflection)
                clipPath(halfPlane(span)) {
                    this@drawWithContent.drawContent()
                    drawRect(Color(0xE5F5EAD6))
                    drawRect(Brush.linearGradient(listOf(Color.Black.copy(alpha=.15f), Color.White.copy(alpha=.22f), Color.Transparent),
                        center, center + normal * width.coerceAtLeast(1f)))
                }
            } finally { canvas.restore() }
        }
    }
}
