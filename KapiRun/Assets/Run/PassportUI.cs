using System;
using System.Linq;
using UnityEngine;
using static UnityEngine.Mathf;
namespace Congolingo.Ituri {
    public sealed partial class KapiRun {
        enum Panel { Home, Map, Pack, Journal, Family }
        Panel panel;
        readonly Texture2D[] cards=new Texture2D[10];
        void Postcard(int i,Rect r){
            if(!cards[i])cards[i]=Resources.Load<Texture2D>("Route"+i);
            if(cards[i])GUI.DrawTexture(r,cards[i],ScaleMode.ScaleAndCrop);
        }
        int region, page, puzzle, cursor, amount, bad=-1;
        string[] pieces;
        int[] order;
        bool[] used;
        bool reveal, introduced;
        float resumeAt;
        Passport Book=>trail.book;
        static readonly string[] names={"Kinshasa 2184","Ituri","Nyiragongo","Congo","Virunga","Katanga","Kivu","Matadi","Kundelungu","Kongo"};
        static readonly string[] artifacts={"Radio|Radio","Woven basket|Panier tressé","Lava stone|Pierre de lave","Paddle|Pagaie","Walking stick|Bâton de marche","Copper bracelet|Bracelet en cuivre","Fishing net|Filet de pêche","Mooring rope|Amarre","Calabash|Calebasse","Raffia cloth|Tissu en raphia"};
        static readonly string[] notes={
            "Hear the voices of a riverside city. This future skyline is imaginary.|Écoute les voix de la ville au bord du fleuve. Ce paysage futuriste est imaginaire.",
            "Interlaced plant fibres make a light basket strong enough for a harvest.|Les fibres végétales entrelacées donnent au panier léger la solidité pour porter une récolte.",
            "Bubbles of gas can leave tiny holes in cooling lava.|Les bulles de gaz peuvent laisser de petits trous dans la lave qui refroidit.",
            "A paddle pushes water backward to move a canoe forward.|Une pagaie pousse l’eau en arrière pour faire avancer une pirogue.",
            "On a steep path, a stick gives a climber a third point of contact.|Sur un sentier raide, le bâton donne au marcheur un troisième point d’appui.",
            "Copper can be hammered into shape without melting it.|On peut donner forme au cuivre en le martelant sans le faire fondre.",
            "A net with wider openings lets smaller fish escape.|Un filet aux mailles larges laisse passer les petits poissons.",
            "A mooring rope holds a ship beside the quay while cargo moves.|Une amarre maintient le bateau à quai pendant le chargement.",
            "A dried gourd can become a bowl or the body of a musical instrument.|Une courge séchée peut devenir un bol ou la caisse d’un instrument de musique.",
            "Raffia fibres come from palm leaves. Weavers turn the strands into cloth.|Les fibres de raphia viennent des feuilles de palmier. Les tisserands en font du tissu."};
        static readonly string[] powers={"Magnet|Aimant","Shield|Bouclier","Wings|Ailes","Sprint|Sprint","Slow time|Ralenti","Echo|Écho"};
        static readonly string[] tips={"Pull in gold from all lanes.|Attire l’or de toutes les pistes.","Absorb one hit.|Absorbe un choc.","Glide past obstacles.|Plane au-dessus des obstacles.","Dash through obstacles.|Traverse les obstacles en accélérant.","More time to react.|Plus de temps pour réagir.","Hear the word and see its meaning.|Écoute le mot et découvre son sens."};
        static readonly string[] moves={"Jump to wall run|Saute sur le mur","Jump for the vine|Saute vers la liane","Duck to slide|Baisse-toi pour glisser","Steer through the rapids|Garde le cap","Jump to zipline|Saute vers le câble","Steer the cart|Guide le wagon","Duck to dive|Baisse-toi pour plonger","Jump onto the lift|Saute sur la plateforme","Outrun the dust!|Sème la poussière !","Jump for the canopy|Saute vers les branches"};
        static readonly string[] tasks={"Word hunt|Chasse aux mots","Build a sentence|Construis une phrase","Count the gems|Compte les gemmes","Find the path|Trouve le chemin","Memory trail|Défi mémoire","Guide the traveller|Guide le voyageur","Market list|Liste du marché","Speak with Kapi|Parle avec Kapi"};
        string Local(string pair){int i=pair.IndexOf('|');return french?pair.Substring(i+1):pair.Substring(0,i);}
        void Line(float y,string text,int size=19,float height=36,bool accent=false){
            Text(new Rect(28,y,W-56,height),text,size,accent?gold:cream,true);
        }
        bool Bar(float y,string text,bool primary=false,float height=45){
            return Button(new Rect(28,y,W-56,height),text,primary?gold:track,primary?midnight:cream,17);
        }
        void Home(){
            float width=(W-82)/3;
            if(Button(new Rect(65,10,width,44),L("Map","Carte"),midnight,aqua,16)){region=trail.World;panel=Panel.Map;}
            if(Button(new Rect(71+width,10,width,44),L("Gear","Équip."),midnight,cream,16))panel=Panel.Pack;
            if(Button(new Rect(77+width*2,10,width,44),L("Book","Carnet"),midnight,gold,16)){panel=Panel.Journal;page=0;}
        }
        void Panels(){
            float y=H*.5f-278;
            Block(new Rect(12,y,W-24,569),midnight,24);
            if(Bar(y+505,L("Back to camp","Retour au camp"))){panel=Panel.Home;return;}
            if(panel==Panel.Map){
                float dx=(W-60)/5;
                Postcard(region,new Rect(23,y+15,W-46,145));
                Block(new Rect(23,y+99,W-46,61),new Color(.025f,.055f,.15f,.82f),3);
                if(Button(new Rect(29,y+39,47,47),"<",midnight,aqua))region=(region+9)%10;
                if(Button(new Rect(W-76,y+39,47,47),">",midnight,aqua))region=(region+1)%10;
                Line(y+98,(region+1)+"   /   "+names[region],23);
                Line(y+130,region*20>=trail.Chapter?L("Clear mission ","Termine la mission ")+(region*20):L("Pick a mission","Choisis une mission"),15,26,true);
                for(int i=0;i<10;i++){
                    int done=Clamp(Book.cleared-i*20,0,20);
                    var r=new Rect(30+i*dx*.5f,y+168,dx*.5f,52);
                    Block(new Rect(r.x+2,r.y+16,r.width-4,12),region==i?gold:done==20?leaf:track,6);
                    if(GUI.Button(r,GUIContent.none,GUIStyle.none))region=i;
                }
                for(int i=0;i<20;i++){
                    int number=region*20+i+1;
                    var r=new Rect(30+i%5*dx,y+222+i/5*56,dx-4,46);
                    bool open=number<=trail.Chapter;
                    if(Button(r,number.ToString(),number==trail.Level?gold:number<=Book.cleared?leaf:track,number==trail.Level?midnight:open?cream:Color.gray,16)&&trail.Select(number)){
                        panel=Panel.Home;Play("coin",.3f);
                    }
                }
                if(Button(new Rect(28,y+452,W*.5f-32,44),L("Explore","Explorer"),aqua,midnight,17)){
                    trail.Scout(region);walk=0;forest.Stage(trail);panel=Panel.Home;
                }
                if(Button(new Rect(W*.5f+4,y+452,W*.5f-32,44),L("Pass & play","À tour de rôle"),gold,midnight,17))panel=Panel.Family;
            }else if(panel==Panel.Pack){
                Line(y+12,L("Kapi’s kit","Le sac de Kapi"),25,35,true);
                Line(y+50,Book.wallet+L(" gold  •  "," or  •  ")+Book.secrets+L(" caches"," trésors"),17);
                for(int i=0;i<6;i++){
                    bool ok=i<trail.PowerCount;
                    bool chosen=Book.power==i;
                    if(Button(new Rect(28+(W-50)/2*(i%2),y+96+i/2*56,(W-62)/2,46),Local(powers[i])+(ok?"":"  ·  "+i*3),chosen?aqua:track,chosen?midnight:ok?cream:Color.gray,16)&&ok){Book.power=i;Save();}
                }
                Line(y+262,Local(tips[Book.power]),17,48);
                Line(y+312,L("Scarves","Foulards"),21,38,true);
                for(int i=0;i<5;i++){
                    float dx=(W-50)/5;
                    var rect=new Rect(28+dx*i,y+355,dx-6,47);
                    if(Button(rect,i>=trail.Styles?(i*5).ToString():i==0?"–":Book.style==i?"•":"",Sculpt.Paint(Scarves[i]),cream)&&i<trail.Styles){Book.style=i;Save();}
                }
                Line(y+415,L("Numbers show how many gates you need. Use your power once per run.","Les nombres indiquent les portes à ouvrir. Un pouvoir par course."),16,68);
            }else if(panel==Panel.Family){
                Line(y+18,L("Pass & play","À tour de rôle"),26,55,true);
                Line(y+78,L("Take turns on this phone. Pick the same mission and compare your gold.","Jouez à tour de rôle sur ce téléphone. Choisissez la même mission et comparez votre or."),19,110);
                for(int j=0;j<2;j++)if(Bar(y+207+j*70,L("Player ","Joueur ")+(j+1)+"    •    "+Book.family[j]+L(" gold"," or"),trail.Player==j)){trail.Player=j;panel=Panel.Home;}
                if(Bar(y+355,L("Solo run","Course solo"),trail.Player<0)){trail.Player=-1;panel=Panel.Home;}
            }else{
                Line(y+10,L("My discoveries","Mes découvertes"),24,38,true);
                Line(y+54,L("Daily gold  ","Or du jour  ")+Book.daily+"/"+trail.Goal+"   •   +20",17);
                Line(y+85,L("Weekly gates  ","Portes de la semaine  ")+Book.weekly+"/7   •   +50",17);
                Line(y+124,Book.learned.Length+L(" words & phrases"," mots et phrases"),19,38,true);
                if(Bar(y+441,L("Souvenir album","Album de souvenirs"),true)){album=true;region=trail.World;return;}
                for(int i=0;i<5;i++){
                    int n=Book.learned.Length-1-page*5-i;if(n<0)break;
                    var card=trail.pool.Find(c=>c.Id==Book.learned[n]);
                    if(card!=null && Bar(y+164+i*45,card.answer+"   •   "+card.prompt,false,39))Listen(card);
                }
                if(Button(new Rect(28,y+392,90,42),"<",track,cream))page=Max(0,page-1);
                if(Button(new Rect(W-118,y+392,90,42),">",track,cream)&&5*(page+1)<Book.learned.Length)page++;
            }
        }
        bool album;
        internal static readonly int[] Scarves={0x283953,0xed3c48,0x0a928b,0x764cd4,0xf6aa12};
        void Album(){
            float y=H*.5f-200;
            Block(new Rect(12,y,W-24,414),midnight,24);
            Postcard(region,new Rect(24,y-103,W-48,98));
            Line(y+15,names[region],25,42,true);
            bool open=Book.cleared>=20*(region+1);
            Line(y+75,open?Local(artifacts[region]):L("Finish mission ","Termine la mission ")+(20*(region+1)),23);
            if(open)Line(y+113,Local(notes[region]),19,119);
            Line(y+227,(region+1)+" / 10",15);
            if(Button(new Rect(28,y+270,110,48),"<",track,aqua))region=(region+9)%10;
            if(Button(new Rect(W-138,y+270,110,48),">",track,aqua))region=(region+1)%10;
            if(Bar(y+343,L("Back","Retour"),true)){album=false;panel=Panel.Journal;}
        }
        void Listen(Card card){
            if(hosted && card.audio)Send("say"+card.index);
            else if(deck.code=="ln" && sounds.TryGetValue("kc_"+card.Id.Trim('!','?','.',' ').Replace(' ','_'),out var audio))voice.PlayOneShot(audio);
        }
    }
}
