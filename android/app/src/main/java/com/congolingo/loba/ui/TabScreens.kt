package com.congolingo.loba.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.RowScope
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.defaultMinSize
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.Check
import androidx.compose.material.icons.rounded.CheckCircle
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.foundation.layout.width
import androidx.compose.material.icons.rounded.UnfoldMore
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.Icon
import androidx.compose.material3.Switch
import androidx.compose.material3.SwitchDefaults
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalUriHandler
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.congolingo.loba.LobaWidgets
import com.congolingo.loba.R
import com.congolingo.loba.core.Basics
import com.congolingo.loba.core.PuzzleScores
import com.congolingo.loba.core.MapProgress
import com.congolingo.loba.core.Api
import com.congolingo.loba.core.ApiError
import com.congolingo.loba.core.AppStore
import com.congolingo.loba.core.Game
import com.congolingo.loba.core.Haptic
import com.congolingo.loba.core.L
import com.congolingo.loba.core.Music
import com.congolingo.loba.core.PracticeMode
import com.congolingo.loba.core.Reminder
import com.congolingo.loba.core.Rules
import com.congolingo.loba.core.Sfx
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.launch
import kotlin.math.min

// MARK: - Practice

@Composable
fun PracticeView() {
    var mode by remember { mutableStateOf<PracticeMode?>(null) }
    var gems by remember { mutableStateOf(false) }
    var beats by remember { mutableStateOf(false) }
    var runner by remember { mutableStateOf(false) }
    var heritage by remember { mutableStateOf(false) }
    var mandombe by remember { mutableStateOf(false) }
    var river by remember { mutableStateOf(false) }
    var wires by remember { mutableStateOf(false) }
    var puzzle by remember { mutableStateOf(false) }
    var guessing by remember { mutableStateOf(false) }
    var phrasebook by remember { mutableStateOf(false) }
    var map by remember { mutableStateOf(false) }
    var radio by remember { mutableStateOf<com.congolingo.loba.core.RadioMix?>(null) }
    var radioOwner by remember { mutableStateOf("") }
    var books by remember { mutableStateOf(false) }
    var basics by remember { mutableStateOf(false) }

    val s = AppStore.state
    val pool = Rules.unlockedWords(s, AppStore.units)
    val due = Rules.reviewWords(s, s.lang, pool, Game.now()).size
    val seen = s.words.keys.any { it.startsWith("${s.lang}:") }
    val listen = s.voice && pool.count { it.audio != null } >= 4
    val lingala = s.lang == "ln"
    val mix = remember(s, AppStore.radioKey, AppStore.today, AppStore.units, radio) { AppStore.todaysMix() }
    val call = if (lingala && AppStore.signedIn) KapiEntry(AppStore.learner?.email, pool) else null
    val scores = PuzzleScores.all
    val games = buildList {
        add(PracticeItem(R.drawable.practice_gemquest, TileTone.GOLD, "Gem Quest",
            L("Aligne les gemmes et révise tes mots.", "Match gems and review your words.")) { gems=true })
        add(PracticeItem(R.drawable.practice_runner, TileTone.MINT, "Kapi Run",
            L("Traverse Kinshasa en 2184 et ouvre les portes.", "Race through Kinshasa in 2184 and unlock the gates.")) { runner = true })
        add(PracticeItem(R.drawable.practice_books, TileTone.LILAC, L("Histoire et cultures", "History & culture"),
            L("Explore la RDC en famille.", "Explore the DRC together.")) { heritage = true })
        add(PracticeItem(R.drawable.practice_mandombe, TileTone.BLUE, L("Académie Mandombe", "Mandombe Academy"),
            L("Trace, lis et compose des phrases.", "Trace, read and build sentences.")) { mandombe = true })
        add(PracticeItem(R.drawable.practice_river, TileTone.BLUE, L("Fleuve Congo", "Congo River"),
            L("Six niveaux sur le fleuve.", "Six levels on the river.")) { river = true })
        add(PracticeItem(R.drawable.practice_wires, TileTone.PEACH, L("Mots reliés", "Word Wires"),
            L("Relie les lettres ou les mots.", "Connect letters or words.")) { wires = true })
        add(PracticeItem(R.drawable.practice_hunt, TileTone.MINT, L("Mots mêlés", "Word hunt"),
            L("Retrouve les mots cachés.", "Find the hidden words."),
            stars = AppStore.units.sumOf { scores[it.id] ?: 0 }) { puzzle = true })
        add(PracticeItem(R.drawable.practice_map, TileTone.BLUE, L("Carte du Congo", "Congo map"),
            L("Replace les 26 provinces.", "Place all 26 provinces."),
            stars = MapProgress.stars.values.sum()) { map = true })
        if (lingala) add(PracticeItem(R.drawable.practice_numbers, TileTone.GOLD, L("Chiffres et couleurs", "Count & colour"),
            L("Fais les courses avec Kapi.", "Shop with Kapi in Lingala."),
            stars = Basics.readStars(Basics.key()).values.sum()) { basics = true })
        add(PracticeItem(R.drawable.practice_guess, TileTone.LILAC, L("Devine le mot", "Guess the word"),
            L("Jouez à deux.", "Play with a partner.")) { guessing = true })
    }
    val audio = buildList {
        if (call != null) add(call)
        if (lingala) add(PracticeItem(R.drawable.practice_radio,TileTone.GOLD,"Kapi Beats",
            L("Crée ton rythme en lingala.","Mix a beat in Lingala.")){ beats=true })
        val hint = when {
            !s.voice -> L("Active la voix.", "Turn on voice audio.")
            !listen -> L("Il faut 4 mots enregistrés.", "Needs 4 recorded words.")
            else -> L("Tends l’oreille", "Train your ear")
        }
        add(PracticeItem(R.drawable.practice_listen, TileTone.LILAC, L("Écoute", "Listening"),
            hint, enabled = listen) { mode = PracticeMode.LISTEN })
        if (lingala) add(PracticeItem(R.drawable.practice_books, TileTone.PEACH, L("Livres illustrés", "Storybooks"),
            L("Lis en lingala de Kinshasa.", "Read in Kinshasa Lingala.")) { books = true })
    }
    val saved = Notebook.read(Notebook.key()).size
    val reviewLabel = when {
        !seen -> L("Termine une leçon pour commencer.", "Finish a lesson to unlock.")
        due == 0 -> L("À jour ! Rejoue quand tu veux.", "All caught up! Practise again.")
        due == 1 -> L("1 mot à revoir", "1 word to review")
        else -> L("$due mots à revoir", "$due words to review")
    }
    val phraseLabel = when (saved) {
        0 -> L("Garde tes mots et tes phrases.", "Save words and phrases.")
        1 -> L("1 entrée enregistrée", "1 entry saved")
        else -> L("$saved entrées enregistrées", "$saved entries saved")
    }
    val words = listOf(
        PracticeItem(R.drawable.practice_review, TileTone.MINT, L("Révision intelligente", "Smart review"),
            reviewLabel, enabled = seen) { mode = PracticeMode.REVIEW },
        PracticeItem(R.drawable.practice_phrase, TileTone.BLUE, L("Mon carnet", "My phrasebook"),
            phraseLabel) { phrasebook = true },
    )
    PracticeRoom(games, audio, words, call != null, mix) {
        radioOwner = AppStore.radioKey
        radio = mix
    }

    if (gems) FullScreenCover(onDismiss={ gems=false }) { WordWires(gems=true) { gems=false } }
    if (beats) FullScreenCover(onDismiss={ beats=false }) { KapiBeats { beats=false } }
    if (runner) FullScreenCover(onDismiss = { runner = false }) { WordWires(runner = true) { runner = false } }
    if (heritage) FullScreenCover(onDismiss = { heritage = false }) { WordWires(heritage = true) { heritage = false } }
    if (mandombe) FullScreenCover(onDismiss = { mandombe = false }) { WordWires(mandombe = true) { mandombe = false } }
    if (river) FullScreenCover(onDismiss = { river = false }) { WordWires(river = true) { river = false } }
    if (wires) FullScreenCover(onDismiss = { wires = false }) { WordWires { wires = false } }
    mode?.let { m -> FullScreenCover(onDismiss = { mode = null }) { LessonView(LessonMode.Practice(m), onClose = { mode = null }) } }
    radio?.let { session ->
        FullScreenCover(onDismiss = { radio = null }) { KapiRadio(session,radioOwner) { radio = null } }
    }
    if (books) FullScreenCover(onDismiss = { books = false }) { KidsBooksView { books = false } }
    if (basics) FullScreenCover(onDismiss = { basics = false }) { BasicsGame(onClose = { basics = false }) }
    if (puzzle) FullScreenCover(onDismiss = { puzzle = false }) { PuzzleHub(onClose = { puzzle = false }) }
    if (guessing) {
        FullScreenCover(onDismiss = { guessing = false }) {
            GuessWordGame(words = pool.filter { it.guessWord }, ui = s.ui, notebook = Notebook.key(), onClose = { guessing = false })
        }
    }
    if (phrasebook) Sheet(onDismiss = { phrasebook = false }, container = Paper) { PhrasebookView(key = Notebook.key(), onClose = { phrasebook = false }) }
    if (map) FullScreenCover(onDismiss = { map = false }) { MapGameView(onClose = { map = false }) }
}

// MARK: - Quests

@Composable
fun QuestsView() {
    val today = AppStore.today
    val daily = AppStore.state.daily
    val quests = Rules.dailyQuests(AppStore.state,today)
    val done = quests.count { it.done }
    fun claimed(q: Rules.Quest) = daily.day == today && q.id.raw in daily.claimed
    val ready = quests.filter { it.done && !claimed(it) }.sumOf { it.reward }
    val art = mapOf("xp" to "bolt", "lessons" to "book", "combo" to "flame", "perfect" to "target")
    Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState()).readable(720.dp).padding(horizontal=18.dp,vertical=16.dp), verticalArrangement = Arrangement.spacedBy(15.dp)) {
        GameHeading(L("Quêtes","Quests"),L("Aujourd’hui","Today"))
        RewardScene(L("$done sur ${quests.size}","$done of ${quests.size}"),
            when {
                ready > 0 -> L("$ready gemmes à récupérer","$ready gems to claim")
                done == quests.size -> L("À demain !","All done for today!")
                else -> L("Quêtes terminées","Quests complete")
            },R.drawable.practice_cup)
        for (q in quests) {
            val tone = if (claimed(q)) TileTone.MINT else if (q.done) TileTone.GOLD else TileTone.IVORY
            Row(Modifier.fillMaxWidth().gameTile(tone).heightIn(min=86.dp).padding(14.dp),
                horizontalArrangement=Arrangement.spacedBy(12.dp),verticalAlignment=Alignment.CenterVertically) {
                Art(art.getValue(q.id.raw),39.dp)
                Column(Modifier.weight(1f),verticalArrangement=Arrangement.spacedBy(8.dp)) {
                    Text(questTitle(q),style=displayFont(18),color=Ink)
                    Row(verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.spacedBy(8.dp)) {
                        Meter(q.value.toDouble() / maxOf(1,q.goal), Modifier.weight(1f),if (q.done) Leaf else Grape,10.dp)
                        Text("${minOf(q.value,q.goal)}/${q.goal}",style=textFont(13,W.HEAVY),color=Ink2)
                    }
                }
                when {
                    claimed(q) -> Icon(Icons.Rounded.CheckCircle,L("Récupéré","Claimed"),Modifier.width(48.dp).size(30.dp),tint=hexColor("156849"))
                    q.done -> ChunkyButton("+${q.reward}",kind=Chunky.SUN,small=true,
                        modifier=Modifier.semantics { contentDescription = L("Récupérer ${q.reward} gemmes","Claim ${q.reward} gems") },
                        leading={ Art("gem",19.dp) }) {
                        AppStore.claim(q.id)
                        Sfx.play(Sfx.Cue.COIN); Haptic.success()
                    }
                    else -> Row(verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.spacedBy(3.dp)) {
                        Art("gem",19.dp)
                        Text("+${q.reward}",style=displayFont(16),color=Ink)
                    }
                }
            }
        }
    }
}

private fun questTitle(q: Rules.Quest): String = when (q.id) {
    Rules.QuestId.XP -> L("Gagne ${q.goal} XP", "Earn ${q.goal} XP")
    Rules.QuestId.LESSONS -> L("Termine ${q.goal} leçons", "Finish ${q.goal} lessons")
    Rules.QuestId.COMBO -> L("${q.goal} bonnes réponses d’affilée", "${q.goal} right answers in a row")
    Rules.QuestId.PERFECT -> L("Une leçon sans faute", "One flawless lesson")
}

// MARK: - Shop

@Composable
fun ShopView() {
    val s = AppStore.state
    val now = Game.now()
    val full = Rules.syncHearts(s,now).hearts >= Game.maxHearts
    Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState()).readable(720.dp).padding(horizontal=18.dp,vertical=16.dp),verticalArrangement=Arrangement.spacedBy(15.dp)) {
        GameHeading(L("Boutique","Shop"))
        RewardScene(L("${s.gems} gemmes","${s.gems} gems"),L("Gagne des gemmes avec les quêtes.","Earn gems from quests."),R.drawable.practice_purse)
        ShopRow(Rules.ShopItem.REFILL,R.drawable.practice_refill,TileTone.PEACH,L("Recharge de cœurs","Heart refill"),
            if (full) L("Tous tes cœurs sont pleins.","Your hearts are full.") else L("Retrouve tes ${Game.maxHearts} cœurs.","Restore all ${Game.maxHearts} hearts."))
        ShopRow(Rules.ShopItem.FREEZE,R.drawable.practice_ice,TileTone.BLUE,L("Gel de série","Streak freeze"),
            L("Un jour manqué sans perdre ta série. ${s.freezes}/${Game.maxFreezes} en réserve.","Skip a day and keep your streak. ${s.freezes}/${Game.maxFreezes} saved."))
        ShopRow(Rules.ShopItem.DOUBLE_XP,R.drawable.practice_boost,TileTone.GOLD,L("Double XP","Double XP"),
            if (now < s.doubleXpUntil) L("Bonus en cours !","Boost active!") else L("Deux fois plus d’XP pendant 15 min.","Earn twice the XP for 15 min."))
    }
}

@Composable
private fun ShopRow(item: Rules.ShopItem,art:Int,tone:TileTone,title:String,text:String) {
    val can = Rules.canBuy(AppStore.state,item,Game.now())
    val shortfall = item.price - AppStore.state.gems
    val priceButton: @Composable () -> Unit = {
        ChunkyButton("${item.price}",kind=Chunky.OUTLINE,small=true,enabled=can,leading={ Art("gem",20.dp) },
            modifier=Modifier.semantics { contentDescription = L("Acheter $title pour ${item.price} gemmes","Buy $title for ${item.price} gems") }) {
            AppStore.buy(item)
            Sfx.play(if (item == Rules.ShopItem.REFILL) Sfx.Cue.HEART else Sfx.Cue.COIN); Haptic.success()
        }
    }
    val fontScale = androidx.compose.ui.platform.LocalDensity.current.fontScale
    androidx.compose.foundation.layout.BoxWithConstraints(Modifier.fillMaxWidth().gameTile(tone)) {
        val narrow = maxWidth < 330.dp || fontScale > 1.15f
        Row(Modifier.fillMaxWidth().heightIn(min=110.dp).padding(start=4.dp,end=12.dp,top=15.dp,bottom=15.dp),
            horizontalArrangement=Arrangement.spacedBy(if (narrow) 10.dp else 5.dp),verticalAlignment=Alignment.CenterVertically) {
            Column(Modifier.padding(start=if (narrow) 6.dp else 0.dp),horizontalAlignment=Alignment.CenterHorizontally,verticalArrangement=Arrangement.spacedBy(6.dp)) {
                GameArt(art,Modifier.width(80.dp))
                if (narrow) priceButton()
            }
            Column(Modifier.weight(1f),verticalArrangement=Arrangement.spacedBy(4.dp)) {
                Text(title,style=displayFont(20),color=Ink)
                Text(text,style=textFont(14,W.BOLD),color=Ink2)
                if (shortfall > 0) Text(L("Il manque $shortfall gemmes","$shortfall more gems needed"),style=textFont(13,W.HEAVY),color=Grape)
            }
            if (!narrow) priceButton()
        }
    }
}

// MARK: - Profile

@Composable
fun ProfileView() {
    var page by rememberSaveable { mutableStateOf(0) }
    var reminder by remember { mutableStateOf(Reminder.isOn) }
    var editing by remember { mutableStateOf(false) }
    var auth by remember { mutableStateOf<AuthMode?>(null) }
    var confirmErase by remember { mutableStateOf(false) }
    var confirmSignOut by remember { mutableStateOf(false) }
    var confirmDelete by remember { mutableStateOf(false) }
    var password by remember { mutableStateOf("") }
    var accountError by remember { mutableStateOf("") }
    val scope = rememberCoroutineScope()
    val links = LocalUriHandler.current
    val context = LocalContext.current
    var widgetHelp by remember { mutableStateOf(false) }
    if (widgetHelp) AlertDialog(
        onDismissRequest = { widgetHelp = false },
        title = { Text(L("Ajouter le widget Kapi", "Add the Kapi widget")) },
        text = { Text(L("Maintiens le doigt sur une zone vide de ton écran d’accueil. Ouvre Widgets, cherche CongoLingo, puis maintiens le widget et dépose-le sur ton écran.", "Touch and hold an empty spot on your Home Screen. Open Widgets, find CongoLingo, then touch and hold the widget and drag it onto your screen.")) },
        confirmButton = { TextButton(onClick = { widgetHelp = false }) { Text(L("Compris", "Got it")) } },
    )

    val s = AppStore.state
    val ui = s.ui
    val learner = AppStore.learner
    Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState()).readable(720.dp).padding(horizontal=18.dp,vertical=16.dp), verticalArrangement=Arrangement.spacedBy(15.dp)) {
        GameHeading(L("Profil","Profile"))
        GameScene(Modifier.tappable { editing = true }) {
            Row(Modifier.fillMaxWidth().padding(18.dp),horizontalArrangement=Arrangement.spacedBy(14.dp),verticalAlignment=Alignment.CenterVertically) {
                Box(Modifier.size(78.dp).background(CreamInk,CircleShape).border(3.dp,Mango,CircleShape),contentAlignment=Alignment.Center) {
                    if (s.avatar == "🦜") Art("navProfile",62.dp) else Text(s.avatar,fontSize=43.sp,color=Ink)
                }
                Column(Modifier.weight(1f),verticalArrangement=Arrangement.spacedBy(6.dp)) {
                    Text(s.name.ifEmpty { learner?.name ?: L("Apprenant","Learner") },style=displayFont(26),color=CreamInk)
                    Text(L("Modifier le profil","Edit profile"),style=textFont(15,W.HEAVY),color=Mango)
                }
            }
        }
        GameSwitch(listOf(L("Progrès","Progress"),L("Réglages","Settings")),page) { page = it }
        if (page == 0) {
            Column(verticalArrangement = Arrangement.spacedBy(12.dp)) {
                Row(horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                    StatCell("flame", "${Rules.visibleStreak(s, AppStore.today)}", L("Jours de série", "Day streak"))
                    StatCell("bolt", "${s.xp}", "XP")
                }
                Row(horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                    StatCell("word", "${Rules.wordsLearned(s, s.lang)}", L("Mots appris", "Words learned"))
                    StatCell("trophy", "${s.bestStreak}", L("Meilleure série", "Best streak"))
                }
            }

            Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                Text(L("Cette semaine", "This week"), style = displayFont(22), color = Ink)
                Box(Modifier.fillMaxWidth().card().padding(vertical = 12.dp, horizontal = 6.dp)) { WeekStrip(Modifier.fillMaxWidth()) }
            }

        } else {
            Column(Modifier.fillMaxWidth().gameTile(TileTone.IVORY).padding(12.dp)) {
                SectionTitle(L("Apprentissage","Learning"))
                AndroidVersion()
                SettingRow(L("Widget Kapi", "Kapi widget"), sub = L("Ta série sur l’écran d’accueil.", "Your streak on your Home Screen.")) {
                    ChunkyButton(L("Ajouter", "Add widget"), kind = Chunky.OUTLINE, small = true) {
                        if (!LobaWidgets.canPin(context) || !LobaWidgets.pin(context)) widgetHelp = true
                    }
                }
                SettingRow(L("J’apprends", "I’m learning")) {
                    PickerMenu(s.lang, AppStore.catalog.languages.map { it.code to capitalized(it.name(ui)) }) { AppStore.setLang(it) }
                }
                SettingRow(L("Langue de l’interface", "Interface language")) { UiSwitch() }
                SettingRow(L("Objectif du jour", "Daily goal")) {
                    PickerMenu(s.goal, Game.goals.map { it to "$it XP" }) { AppStore.setGoal(it) }
                }
                ToggleRow(L("Rappel du soir (19 h)", "Evening reminder (7 pm)"), reminder) { scope.launch { reminder = Reminder.set(!reminder) } }
            }
            Column(Modifier.fillMaxWidth().gameTile(TileTone.IVORY).padding(12.dp)) {
                SectionTitle(L("Audio","Audio"))
                ToggleRow(L("Effets sonores", "Sound effects"), s.sound) { AppStore.toggleSound() }
                ToggleRow(L("Couper tous les sons", "Mute all audio"), Music.mutedAll) { Music.toggleMute() }
                SettingRow(L("Ambiance musicale", "Music style"), sub = L("Rumba congolaise ou mélodies sans paroles.", "Congolese rumba or tunes without vocals.")) {
                    PickerMenu(Music.style, listOf("groove" to L("Rumba", "Rumba"), "instrumental" to L("Instrumentales", "Game instrumentals"))) { Music.chooseStyle(it) }
                }
                ToggleRow(L("Ambiance sonore", "Background audio"), Music.enabled) { Music.toggle() }
                ToggleRow(L("Enregistrements audio", "Audio recordings"), s.voice) { AppStore.toggleVoice() }


            }

            Column(Modifier.fillMaxWidth().gameTile(TileTone.IVORY).padding(12.dp)) {
                SectionTitle(L("Compte", "Account"))
                if (learner != null) {
                    SettingRow(learner.name, sub = learner.email) {
                        ChunkyButton(L("Déconnexion", "Sign out"), kind = Chunky.OUTLINE, small = true) { confirmSignOut = true }
                    }
                } else {
                    Column(Modifier.padding(vertical = 12.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
                        Text(
                            L("Ta progression est gardée sur ce téléphone. Crée un compte pour la retrouver partout.", "Your progress is kept on this phone. Create an account to find it everywhere."),
                            style = textFont(15), color = Ink2,
                        )
                        ChunkyButton(L("Créer un compte", "Create an account"), kind = Chunky.GREEN) { auth = AuthMode.SIGNUP }
                        ChunkyButton(L("J’ai déjà un compte", "I already have an account"), kind = Chunky.OUTLINE) { auth = AuthMode.LOGIN }
                    }
                }
            }

            if (accountError.isNotEmpty()) Text(accountError, style = textFont(14, W.BOLD), color = CoralShade)
            Text(
                L("Politique de confidentialité", "Privacy policy"), style = textFont(15, W.BOLD), color = Grape,
                modifier = Modifier.tappable { try { links.openUri(Api.url("/privacy.html")) } catch (_: Exception) {} },
            )
            Text(
                L("Effacer ma progression", "Erase my progress"), style = textFont(14, W.HEAVY), color = CoralShade,
                modifier = Modifier.tappable { confirmErase = true },
            )
            if (AppStore.signedIn) {
                Text(
                    L("Supprimer mon compte", "Delete my account"), style = textFont(14, W.HEAVY), color = CoralShade,
                    modifier = Modifier.tappable { password = ""; confirmDelete = true },
                )
            }
        }
    }

    if (editing) Sheet(onDismiss = { editing = false }, expanded = false) { EditProfile(scope, onClose = { editing = false }) }
    auth?.let { m -> Sheet(onDismiss = { auth = null }, container = Paper) { AuthView(initial = m, onClose = { auth = null }) } }
    if (confirmErase) {
        Confirm(
            L("Effacer ta progression ?", "Erase your progress?"), L("XP, série, mots appris : tout repart de zéro.", "XP, streak, words learned: everything starts over."),
            L("Tout effacer", "Erase everything"), onDismiss = { confirmErase = false },
        ) { AppStore.eraseProgress() }
    }
    if (confirmSignOut) {
        Confirm(
            L("Se déconnecter ?", "Sign out?"), L("Ta progression reste sur ton compte.", "Your progress stays on your account."),
            L("Déconnexion", "Sign out"), onDismiss = { confirmSignOut = false },
        ) { scope.launch { AppStore.signOut() } }
    }
    if (confirmDelete) {
        val failed = L("La suppression a échoué.", "Deletion failed.")
        Confirm(
            L("Supprimer ton compte ?", "Delete your account?"),
            L("Ton compte et toute ta progression seront supprimés. C’est irréversible.", "Your account and all your progress will be deleted. This cannot be undone."),
            L("Supprimer définitivement", "Delete permanently"), onDismiss = { confirmDelete = false },
            field = if (AppStore.learner?.passwordLogin != false) {
                { LobaTextField(password, { password = it }, placeholder = L("Mot de passe", "Password"), password = true) }
            } else null,
        ) {
            val typed = password
            scope.launch {
                try {
                    AppStore.deleteAccount(typed)
                    accountError = ""
                } catch (e: CancellationException) {
                    throw e
                } catch (e: Exception) {
                    accountError = (e as? ApiError)?.message ?: failed
                }
            }
        }
    }
}

@Composable
private fun RowScope.StatCell(art: String, value: String, label: String) {
    val tone = when (art) { "flame" -> TileTone.PEACH; "bolt" -> TileTone.GOLD; "word" -> TileTone.MINT; else -> TileTone.LILAC }
    Row(Modifier.weight(1f).gameTile(tone).heightIn(min=86.dp).padding(12.dp), horizontalArrangement = Arrangement.spacedBy(12.dp), verticalAlignment = Alignment.CenterVertically) {
        Art(art, 34.dp)
        Column(Modifier.weight(1f)) {
            Text(value, style = displayFont(22), color = Ink)
            Text(label, style = textFont(13,W.HEAVY), color = Ink2)
        }
    }
}

@Composable
private fun SectionTitle(title: String) {
    Text(title, style = displayFont(22), color = Ink, modifier = Modifier.padding(bottom = 4.dp))
}

@Composable
private fun SettingRow(label: String, sub: String? = null, trailing: @Composable () -> Unit) {
    Row(
        Modifier.fillMaxWidth()
            .drawBehind { drawRect(Line, Offset(0f, size.height - 2.dp.toPx()), Size(size.width, 2.dp.toPx())) }
            .padding(vertical = 12.dp),
        horizontalArrangement = Arrangement.spacedBy(8.dp), verticalAlignment = Alignment.CenterVertically,
    ) {
        Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(2.dp)) {
            Text(label, style = textFont(17, W.BOLD), color = Ink)
            if (sub != null) Text(sub, style = textFont(14), color = Muted)
        }
        trailing()
    }
}

@Composable
private fun ToggleRow(label: String, on: Boolean, flip: () -> Unit) {
    SettingRow(label) {
        Switch(
            modifier=Modifier.semantics { contentDescription = label },
            checked = on, onCheckedChange = { Sfx.play(Sfx.Cue.TAP); flip() },
            colors = SwitchDefaults.colors(
                checkedThumbColor = Color.White, checkedTrackColor = Grape, checkedBorderColor = Grape,
                uncheckedThumbColor = Color.White, uncheckedTrackColor = LineShade, uncheckedBorderColor = LineShade,
            ),
        )
    }
}

/** The iOS menu picker: the current choice in violet, opening a list of the others. */
@Composable
private fun <T> PickerMenu(selected: T, options: List<Pair<T, String>>, onPick: (T) -> Unit) {
    var open by remember { mutableStateOf(false) }
    Box {
        Row(
            Modifier.tappable { open = true }.defaultMinSize(minHeight = 44.dp).padding(start = 8.dp),
            horizontalArrangement = Arrangement.spacedBy(4.dp), verticalAlignment = Alignment.CenterVertically,
        ) {
            Text(options.firstOrNull { it.first == selected }?.second ?: "", style = textFont(17), color = Grape)
            Icon(Icons.Rounded.UnfoldMore, null, Modifier.size(18.dp), tint = Sky)
        }
        DropdownMenu(expanded = open, onDismissRequest = { open = false }, containerColor = Color.White) {
            for ((value, label) in options) {
                DropdownMenuItem(
                    text = { Text(label, style = textFont(17, if (value == selected) W.HEAVY else W.SEMIBOLD), color = if (value == selected) Grape else Ink) },
                    onClick = { open = false; onPick(value) },
                )
            }
        }
    }
}

/** Swift's `.capitalized`: "lingala" → "Lingala". */
private fun capitalized(text: String): String = text.split(" ").joinToString(" ") { word -> word.replaceFirstChar { it.titlecase() } }

/** A question with a destructive answer and "Cancel": the iOS alerts of this page. */
@Composable
private fun Confirm(title: String, message: String, action: String, onDismiss: () -> Unit, field: (@Composable () -> Unit)? = null, onConfirm: () -> Unit) {
    AlertDialog(
        onDismissRequest = onDismiss,
        containerColor = Color.White,
        title = { Text(title, style = displayFont(22), color = Ink) },
        text = {
            Column(verticalArrangement = Arrangement.spacedBy(14.dp)) {
                Text(message, style = textFont(16), color = Ink2)
                field?.invoke()
            }
        },
        confirmButton = { TextButton(onClick = { onDismiss(); onConfirm() }) { Text(action, style = textFont(16, W.HEAVY), color = Coral) } },
        dismissButton = { TextButton(onClick = onDismiss) { Text(L("Annuler", "Cancel"), style = textFont(16, W.BOLD), color = Grape) } },
    )
}

/** `scope` outlives the sheet, so the new name still reaches the server after it closes. */
@Composable
private fun EditProfile(scope: CoroutineScope, onClose: () -> Unit) {
    var name by remember { mutableStateOf(AppStore.state.name.ifEmpty { AppStore.learner?.name ?: "" }) }
    var avatar by remember { mutableStateOf(AppStore.state.avatar) }
    Column(
        Modifier.fillMaxWidth().verticalScroll(rememberScrollState()).imePadding().padding(22.dp),
        verticalArrangement = Arrangement.spacedBy(16.dp),
    ) {
        Text(L("Ton profil", "Your profile"), style = displayFont(26), color = Ink)
        LobaTextField(name, { name = it }, placeholder = L("Ton prénom", "Your first name"))
        Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
            for (row in Game.avatars.chunked(6)) {
                Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                    for (a in row) {
                        val shape = RoundedCornerShape(14.dp)
                        Box(
                            Modifier.weight(1f).heightIn(min = 50.dp).clip(shape).background(if (avatar == a) SkyTint else Surface)
                                .border(2.dp, if (avatar == a) Sky else Line, shape)
                                .tappable { Sfx.play(Sfx.Cue.TILE, Game.avatars.indexOf(a)); avatar = a },
                            contentAlignment = Alignment.Center,
                        ) { if (a == "🦜") Art("navProfile", 34.dp) else Text(a, fontSize = 28.sp, color = Ink) }
                    }
                    repeat(6 - row.size) { Spacer(Modifier.weight(1f)) }
                }
            }
        }
        ChunkyButton(L("Enregistrer", "Save"), kind = Chunky.GREEN) {
            val trimmed = name.trim()
            AppStore.setProfile(trimmed, avatar)
            if (AppStore.signedIn && trimmed.isNotEmpty()) {
                scope.launch {
                    try { AppStore.rename(trimmed) } catch (e: CancellationException) { throw e } catch (_: Exception) {}
                }
            }
            onClose()
        }
    }
}
