import SwiftUI

private let night=Color(hex:"201747"), violet=Color(hex:"553593"), sunny=Color(hex:"FFD458"), sea=Color(hex:"77F4D0")
private let sky=LinearGradient(colors:[violet,night],startPoint:.topLeading,endPoint:.bottomTrailing)
private func titleFor(_ lang:String)->String{
    let name=lang=="sw" ? "Swahili" : "Lingala"
    return L("Ligue "+name,name+" League")
}

struct LeagueEntry:View {
    @Environment(AppStore.self) private var store
    @State private var open=false
    var body:some View {
        if ["ln","sw"].contains(store.state.lang) {
            Button { open=true } label:{
                HStack(spacing:12){
                    Image(systemName:"trophy.fill").font(.system(size:30)).foregroundStyle(sunny)
                        .frame(width:54,height:54).background(.white.opacity(0.12),in:Circle())
                    VStack(alignment:.leading,spacing:2){
                        Text(titleFor(store.state.lang)).font(.display(21))
                        Text(L("Classement et duels","Rankings & duels")).font(.text(14,.bold)).foregroundStyle(sea)
                    }
                    Spacer(minLength:2)
                    Text(String(store.league.reply?.me?.points ?? store.league.local.points)+" pts").font(.display(16)).foregroundStyle(sunny)
                    Image(systemName:"chevron.right").font(.footnote.bold())
                }.foregroundStyle(.white).padding(14).background(sky,in:RoundedRectangle(cornerRadius:24))
                .shadow(color:night,radius:0,y:4)
            }.buttonStyle(PracticePress())
            .fullScreenCover(isPresented:$open){ LeagueView() }
        }
    }
}

private struct LeagueView:View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var code=""
    @State private var leaving=false
    @State private var byWords=false
    private var league:League{store.league}
    private var local:LeagueWeek{league.local}
    private var me:LeagueReply.Row?{league.reply?.me}
    private func run(_ action:String){
        let entry=code.trimmingCharacters(in:.whitespacesAndNewlines).uppercased()
        Task{ await league.sync(action,code:entry) }
    }
    var body:some View {
        VStack(spacing:0){
            HStack{
                Button{dismiss()}label:{Image(systemName:"chevron.left").frame(width:44,height:44)}.accessibilityLabel(L("Retour","Back"))
                Spacer()
                Text(titleFor(store.state.lang)).font(.display(24))
                Spacer()
                if league.busy {ProgressView().frame(width:44,height:44)}
                else { Button{run("sync")}label:{Image(systemName:"arrow.clockwise").frame(width:44,height:44)}
                        .accessibilityLabel(L("Actualiser","Refresh")).disabled(!local.joined) }
            }.padding(.horizontal,10).font(.headline.bold())
            ScrollView{
                VStack(spacing:20){
                    score
                    if let issue=league.error{
                        Text(issue).font(.text(16,.bold)).multilineTextAlignment(.center).foregroundStyle(Color.ink2)
                    }
                    if local.joined {
                        if let data=league.reply {
                            duel(data)
                            board(data)
                        }else{ action(L("Actualiser le classement","Refresh standings"),"sync") }
                    }else {
                        VStack(spacing:12){
                            Text(L("Qui atteindra 100 points en premier ?","Who can reach 100 points first?")).font(.display(23))
                            Text(L("Invite un proche avec un code ou joue contre un adversaire au hasard. Chacun joue à son rythme.","Invite a friend with a code or get a random opponent. Play at your own pace."))
                            if store.signedIn {
                                action(L("Rejoindre la ligue","Join this week’s league"),"join")
                                Text(L("La ligue affiche un pseudo, tes points et tes statistiques. Les activités de la semaine et les identifiants de mots sont synchronisés. Aucun nom ni e-mail affiché.","Joining syncs this week’s activity counts and word IDs. Others see a nickname and your stats. Your name and email stay private.")).font(.text(14,.medium)).foregroundStyle(Color.ink2)
                            }else{
                                Text(L("Connecte-toi dans ton profil pour jouer en ligne. Les points invités restent sur cet appareil.","Sign in from Profile to compete online. Guest points stay on this device.")).foregroundStyle(violet).bold()
                            }
                        }.multilineTextAlignment(.center).padding(18).background(.white,in:RoundedRectangle(cornerRadius:22))
                    }
                    activityDetail
                    scoring
                    if local.joined{
                        Button(L("Quitter la ligue","Leave league"),role:.destructive){leaving=true}
                            .confirmationDialog(L("Masquer ton score et terminer le duel ?","Hide your score and end the duel?"),isPresented:$leaving,titleVisibility:.visible){
                                Button(L("Quitter","Leave"),role:.destructive){run("leave")}
                            }
                    }
                }.padding(16).frame(maxWidth:620).frame(maxWidth:.infinity)
            }.scrollDismissesKeyboard(.interactively).refreshable{await league.sync()}
        }.font(.text(16,.medium)).foregroundStyle(Color.ink).background(Color.paper.ignoresSafeArea())
        .task(id:store.state.lang){
            while !Task.isCancelled {
                league.select(store.learner?.email,store.state.lang)
                await league.sync()
                try? await Task.sleep(for:.seconds(20))
            }
        }
    }
    private var score:some View{
        let points=me?.points ?? local.points
        let goal=(points/100+1)*100
        return VStack(spacing:12){
            HStack{
                VStack(alignment:.leading,spacing:4){
                    Text(me?.alias ?? L("Sur cet appareil","On this device")).font(.text(15,.heavy)).foregroundStyle(sea)
                    Text("\(points) pts").font(.display(42))
                    if let me {Text("#\(me.rank) / \(me.total)").font(.display(20)).foregroundStyle(sunny)}
                }
                Spacer()
                GameArt("runner").frame(width:112,height:105).clipped().accessibilityHidden(true)
            }
            ProgressView(value:Double(points%100),total:100).tint(sunny)
            Text(L("Encore \(goal-points) points pour atteindre \(goal)","\(goal-points) more points to reach \(goal)")).font(.text(15,.bold))
            HStack(spacing:2){
                metric(me?.words ?? local.count("word"),L("Mots","Words"))
                metric(me?.lessons ?? local.count("lesson"),L("Leçons","Lessons"))
                metric(me?.games ?? local.count("games"),L("Jeux","Games"))
                metric(me?.days ?? Set(local.events.map(\.day)).count,L("Jours","Days"))
            }.padding(.vertical,10).background(.white.opacity(0.11),in:RoundedRectangle(cornerRadius:16))
            Text(L("Nouvelle semaine lundi à 00 h UTC","Resets Monday at 00:00 UTC")).font(.text(13,.bold))
        }.padding(18).foregroundStyle(.white).background(sky,in:RoundedRectangle(cornerRadius:26))
    }
    private func metric(_ n:Int,_ label:String)->some View{
        VStack{Text(String(n)).font(.display(22)).foregroundStyle(sunny);Text(label).font(.text(13,.bold))}.frame(maxWidth:.infinity)
    }
    private func action(_ name:String,_ key:String)->some View{
        Button{run(key)}label:{Text(name).font(.display(18)).padding(12).frame(maxWidth:.infinity,minHeight:48)
            .background(key=="invite" ? sea:sunny,in:RoundedRectangle(cornerRadius:16)).foregroundStyle(night)}
            .disabled(league.busy)
    }
    private func duel(_ data:LeagueReply)->some View{
        VStack(spacing:12){
            Text(L("Duel • 100 points","Duel • 100 points")).font(.display(23))
            if let d=data.duel{
                Text(d.outcome=="won" ? L("Victoire !","You won!") : d.outcome=="lost" ? L("Victoire de ","Winner • ")+d.alias : L("La course est lancée !","The race is on!")).font(.display(19)).foregroundStyle(violet)
                race(L("Toi","You"),d.mine,violet)
                race(d.alias,d.theirs,Color(hex:"08765B"))
                Button(d.outcome=="racing" ? L("Quitter le duel","End duel"):L("Nouveau duel","New duel")){run("cancel")}
            }else if let ticket=data.ticket{
                if ticket=="random"{
                    Text(L("En attente d’un adversaire. Continue à apprendre !","Waiting for a player. Keep learning while you wait."))
                }else{
                    Text(ticket).font(.system(size:25,weight:.bold,design:.monospaced)).textSelection(.enabled)
                    ShareLink(item:titleFor(store.state.lang)+" • Congolingo • "+ticket+" • "+L("Pratique → Ligue","Practice → League")){
                        Label(L("Partager le code","Share code"),systemImage:"square.and.arrow.up").font(.display(19))
                    }
                }
                Button(L("Annuler","Cancel")){run("cancel")}
            }else{
                Text(L("Les points gagnés après le jumelage comptent. Le duel se termine lundi au plus tard.","Only points earned after pairing count. Duels end at the weekly reset.")).foregroundStyle(Color.ink2)
                action(L("Adversaire au hasard","Find a random player"),"random")
                action(L("Inviter un proche","Invite a friend"),"invite")
                HStack{
                    TextField(L("Code reçu","Invite code"),text:$code).textInputAutocapitalization(.characters).autocorrectionDisabled()
                    Button(L("Rejoindre","Join")){run("accept")}.disabled(code.trimmingCharacters(in:.whitespacesAndNewlines).count != 10)
                }.padding(14).background(Color.paper,in:RoundedRectangle(cornerRadius:15))
            }
        }.disabled(league.busy).multilineTextAlignment(.center).padding(16).background(.white,in:RoundedRectangle(cornerRadius:22))
    }
    private func race(_ name:String,_ points:Int,_ color:Color)->some View{
        VStack{HStack{Text(name);Spacer();Text("\(points) / 100").bold()};ProgressView(value:Double(min(100,points)),total:100).tint(color)}
    }
    private func board(_ data:LeagueReply)->some View{
        let rows=data.board.filter{ $0.mine || (byWords ? $0.wordRank : $0.rank) <= 25 }.sorted{ byWords ? $0.wordRank<$1.wordRank : $0.rank<$1.rank }
        return VStack(spacing:10){
            Text(L("Classement de la semaine","Weekly standings")).font(.display(24))
            Picker("",selection:$byWords){Text(L("Points","Points")).tag(false);Text(L("Mots","Words")).tag(true)}.pickerStyle(.segmented)
            ForEach(rows){ row in
                HStack{
                    let place=byWords ? row.wordRank : row.rank
                    Text("#\(place)").font(.display(19)).foregroundStyle(place<=3 ? violet:Color.ink2)
                    VStack(alignment:.leading){
                        Text(row.alias+(row.mine ? L(" • toi"," • you"):"")).font(.display(17))
                        Text("\(row.words) "+L("mots","words")+"  ·  \(row.games) "+L("jeux","games")).font(.text(14,.bold)).foregroundStyle(Color.ink2)
                    }
                    Spacer()
                    Text("\(row.points) pts").font(.display(17))
                }.padding(12).background(row.mine ? sea.opacity(0.36):.white,in:RoundedRectangle(cornerRadius:14))
            }
        }
    }
    private var activityDetail:some View{
        let names=["word":L("Mots","Words"),"lesson":L("Leçons","Lessons"),"runner":"Kapi Run","gems":"Gem Quest",
                   "river":L("Fleuve Congo","Congo River"),"wires":L("Phrases","Word Wires"),"heritage":L("Histoire et culture","History & culture"),
                   "academy":"Mandombe","numbers":L("Nombres et couleurs","Numbers & colours"),"map":L("Carte","Map"),
                   "puzzle":L("Mots croisés","Crossword"),"guess":L("Devine le mot","Guess the word"),"beats":"Kapi Beats",
                   "market":L("Marché","Market"),"review":L("Révision","Review"),"radio":"Kapi Radio","book":L("Livres","Books"),
                   "voice":L("Parler à Kapi","Call Kapi"),"phrase":L("Carnet","Phrasebook"),"story":L("Histoires","Stories")]
        let grouped=Dictionary(grouping:local.events,by: \.kind)
        return DisclosureGroup(L("Mes points sur cet appareil","My points on this device")){
            VStack(spacing:8){
                ForEach(grouped.keys.sorted(),id:\.self){ k in
                    let list=grouped[k] ?? []
                    HStack{
                        Text(names[k] ?? k)
                        Spacer()
                        Text("\(list.count) × \(list.first?.value ?? 0)").foregroundStyle(Color.ink2)
                        Text("+\(list.reduce(0){$0+$1.value})").font(.display(17)).frame(minWidth:44,alignment:.trailing)
                    }
                }
                HStack{
                    Text(L("Bonus quotidien","Daily bonuses"));Spacer()
                    Text("+\(Set(local.events.map(\.day)).count*5)").font(.display(17))
                }
                Divider()
                HStack{Text(L("Total","Total"));Spacer();Text("\(local.points) pts").font(.display(20))}
            }.font(.text(15,.medium)).padding(.top,12)
        }.font(.display(19)).padding(16).background(.white,in:RoundedRectangle(cornerRadius:22))
    }
    private var scoring:some View{
        VStack(alignment:.leading,spacing:11){
            Text(L("Gagner des points","How to score")).font(.display(22))
            rule(5,L("Mot correct inédit cette semaine • 50/jour","Distinct correct word this week • 50/day"))
            rule(15,L("Leçon terminée • 10/jour","Completed lesson • 10/day"))
            rule(4,L("Défi de jeu réussi • 15/jour","Game challenge won • 15/day"))
            rule(3,L("Révision, lecture, phrase ou écoute • 10/jour","Review, reading, phrase or audio activity • 10/day"))
            rule(5,L("Premier effort du jour","First activity each day"))
        }.padding(16).background(.white,in:RoundedRectangle(cornerRadius:22))
    }
    private func rule(_ n:Int,_ text:String)->some View{
        HStack{Text("+\(n)").font(.display(17)).foregroundStyle(violet).frame(width:40);Text(text).font(.text(15,.bold));Spacer(minLength:0)}
    }
}
