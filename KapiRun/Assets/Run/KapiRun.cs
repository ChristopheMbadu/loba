using System;
using System.Collections.Generic;
using UnityEngine;
using static UnityEngine.Mathf;

namespace Congolingo.Ituri
{
    public sealed partial class KapiRun : MonoBehaviour
    {
        Course deck;
        Trail trail;
        Forest forest;
        AudioSource voice, effects;
        Font display;
        Texture2D titleArt;
        static readonly Color midnight=Sculpt.Paint(0x0b1436),aqua=Sculpt.Paint(0x60fff6),
            track=Sculpt.Paint(0x27375c),gold=Sculpt.Paint(0xffdb45);
        bool hosted=false, french, fast, dragging;
        Vector2 origin;
        int wrong=-1;
        float time, beat, correctAt;
        float W,H,scale;
        GUIStyle label;
        string L(string en,string fr)=>french?fr:en;
        readonly Dictionary<string,AudioClip> sounds=new Dictionary<string,AudioClip>();
        static readonly Color ink=Sculpt.Paint(0x123c32),cream=Sculpt.Paint(0xfff6de),sun=Sculpt.Paint(0xffcb46),leaf=Sculpt.Paint(0x08765b);
        static readonly Color shade=new Color(.024f,.13f,.115f,.88f);
        string Key=>"ituri-v1-"+deck.code;
#if (UNITY_WEBGL || UNITY_IOS) && !UNITY_EDITOR
        [System.Runtime.InteropServices.DllImport("__Internal")] static extern string RunDeck();
        [System.Runtime.InteropServices.DllImport("__Internal")] static extern void RunEvent(string message);
#endif
        void Send(string message) {
#if (UNITY_WEBGL || UNITY_IOS) && !UNITY_EDITOR
            if(hosted) RunEvent(message);
#endif
        }
        [RuntimeInitializeOnLoadMethod(RuntimeInitializeLoadType.AfterSceneLoad)]
        static void Launch() {
            if(Camera.main) Camera.main.gameObject.SetActive(false);
            new GameObject("Kapi Run").AddComponent<KapiRun>();
        }
        void Start() {
            Application.targetFrameRate=60;
            titleArt=Resources.Load<Texture2D>("KapiTitle");
            display=Resources.Load<Font>("Fredoka");
            voice=gameObject.AddComponent<AudioSource>();effects=gameObject.AddComponent<AudioSource>();
            foreach(var clip in Resources.LoadAll<AudioClip>(""))sounds[clip.name]=clip;
            forest=new Forest(transform);
#if (UNITY_WEBGL || UNITY_IOS) && !UNITY_EDITOR
            var config=RunDeck();
#if UNITY_IOS
            Debug.Log("Kapi iOS renderer: "+SystemInfo.graphicsDeviceType);
#endif
            if(!string.IsNullOrEmpty(config)) {hosted=true;deck=JsonUtility.FromJson<Course>(config);}
#endif
#if UNITY_EDITOR
            if(UnityEditor.SessionState.GetBool(CheckKey,false)){
                UnityEditor.SessionState.EraseBool(CheckKey);
                deck=JsonUtility.FromJson<Course>(Resources.Load<TextAsset>("ln").text);
                hosted=true;deck.quiet=true;
                Load("ln");trail.save=null;
                StartCoroutine(Journey());return;
            }
#endif
            french=hosted?deck.fr:PlayerPrefs.GetInt("ituri-fr",0)==1;
            Load(hosted?deck.code:PlayerPrefs.GetString("ituri-course","ln"));
#if UNITY_IOS && !UNITY_EDITOR
            StartCoroutine(RevealWhenPresented());
#else
            Send("ready");
#endif
        }
        System.Collections.IEnumerator RevealWhenPresented(){
            // Start runs before the first draw. Let Metal present a complete
            // frame behind the native cover, including the camp controls.
            yield return new WaitForEndOfFrame();
            yield return new WaitForEndOfFrame();
            Send("ready");
        }
        void Load(string code) {
            if(!hosted) {
                deck=JsonUtility.FromJson<Course>(Resources.Load<TextAsset>(code=="sw"?"sw":"ln").text);
                deck.fr=french;
                PlayerPrefs.SetString("ituri-course",deck.code);
                PlayerPrefs.SetInt("ituri-fr",french?1:0);
            }
            var raw=hosted?deck.runnerProgress:PlayerPrefs.GetString(Key,"");
            Passport p=null;
            if(!string.IsNullOrWhiteSpace(raw)) { try{p=JsonUtility.FromJson<Passport>(raw);}catch(ArgumentException){} }
            trail=new Trail(deck,p,Guid.NewGuid().GetHashCode());
            trail.Daily(DateTime.Now);fast=trail.book.fast;
            trail.save=Save; trail.cue=Cue;
            if(trail.mode==Mode.Gate)Say(true);
            forest.Draw(trail,1,deck.still);
        }
        void Save(){
            var data=JsonUtility.ToJson(trail.book);
            if(hosted) Send("run"+data);
            else {PlayerPrefs.SetString(Key,data);PlayerPrefs.Save();}
        }
        void Cue(string id) {
            if(id=="bump")Send("rapids");
            if(id=="miss" || id=="win") Send(id);
            if(hosted && (id=="miss" || id=="win")) return;
            if(id=="gem") Play("coin",.29f);
            if(id=="jump")Play("whoosh",.36f);
            if(id=="win")Play("wire_win",.55f);
            if(id=="bump" || id=="miss") Play("drum",.48f);
        }
        void Play(string clip,float volume){
            if(!deck.quiet && sounds.TryGetValue(clip,out var audio)) effects.PlayOneShot(audio,volume);
        }
        string Recording=>"kc_"+trail.Target.Id.Trim('!','?','.',' ').Replace(' ','_');
        bool CanHear=>trail.Target.audio || (deck.code=="ln" && sounds.ContainsKey(Recording));
        void Say(bool auto) {
            if(!CanHear || (auto && deck.quiet))return;
            if(hosted && trail.Target.audio) Send((auto?"hear":"say")+trail.Target.index);
            else if(deck.code=="ln" && sounds.TryGetValue(Recording,out var a)) {voice.clip=a;voice.Play();}
        }
        void Stop(){CancelEcho();voice.Stop();Send("stop");}
        void Run(){
            Stop();
            trail.StartRun();introduced=false;resumeAt=0;panel=Panel.Home;album=false;
            forest.Stage(trail);wrong=-1;dragging=false;beat=0;
            Play("whoosh",.38f);
        }
        void Close(){
            Stop();
            if(hosted)Send("close");
            else if(trail.mode!=Mode.Gate) {trail.Pause(true);trail.Camp();}
        }
        void OnApplicationPause(bool paused){ if(paused && trail!=null) {trail.Pause(true);Stop();} }
        void OnApplicationFocus(bool focused){ if(!focused) OnApplicationPause(true); }
        void Update() {
            if(trail==null)return;
            float dt=Min(.075f,Time.deltaTime);
            if(trail.mode!=Mode.Paused)time+=dt;
            if(Input.GetKeyDown(KeyCode.Escape)) {
                if(trail.mode==Mode.Running || trail.mode==Mode.Paused) trail.Pause(trail.mode==Mode.Running);
                else Close();
            }
            if(trail.Study&&!introduced)Prepare();
            if(trail.Scouting){
                trail.Explore(dt,walk);
            }else if(trail.mode==Mode.Running && !trail.Study && time>=resumeAt) {
                if(Input.GetMouseButtonDown(0)) {origin=Input.mousePosition;dragging=origin.y<Screen.safeArea.yMax-80*scale;}
                if(dragging && (Input.GetMouseButton(0)||Input.GetMouseButtonUp(0))) {
                    Vector2 d=(Vector2)Input.mousePosition-origin;
                    if(d.magnitude>Max(12f,scale*24)){
                        if(Abs(d.x)>Abs(d.y))trail.Move((int)Sign(d.x),0);
                        else trail.Move(0,(int)Sign(d.y));
                        dragging=false;
                    }
                }
                if(Input.GetKeyDown(KeyCode.LeftArrow))trail.Move(-1,0);
                if(Input.GetKeyDown(KeyCode.RightArrow))trail.Move(1,0);
                if(Input.GetKeyDown(KeyCode.UpArrow)||Input.GetKeyDown(KeyCode.Space))trail.Move(0,1);
                if(Input.GetKeyDown(KeyCode.DownArrow))trail.Move(0,-1);
                trail.Step(dt);
                if(trail.Study&&!introduced)Prepare();
                if(trail.mode==Mode.Gate){effects.Stop();Say(true);wrong=-1;}
            }
            forest.Watch(Time.unscaledDeltaTime,trail.mode==Mode.Running);
            forest.Draw(trail,trail.mode==Mode.Paused||trail.Study?0:dt,deck.still);
            if(trail.mode==Mode.Running && !trail.Study && forest.Footfall && trail.Duck==0)
                Play(beat++%4==0?"drum":"shaker",.105f);
        }

        void Block(Rect r,Color c,float radius=18) {
            GUI.DrawTexture(r,Texture2D.whiteTexture,ScaleMode.StretchToFill,true,0,c,0,radius);
        }
        void Text(Rect r,string txt,int size,Color c,bool bold=false) {
            label.fontSize=size;label.normal.textColor=c;label.fontStyle=bold?FontStyle.Bold:FontStyle.Normal;
            while(label.fontSize>13 && label.CalcHeight(new GUIContent(txt),r.width)>r.height)label.fontSize--;
            GUI.Label(r,txt,label);
        }
        bool Button(Rect r,string txt,Color bg,Color fg,int size=19) {
            Block(new Rect(r.x,r.y+4,r.width,r.height),new Color(ink.r,ink.g,ink.b,.68f),16);
            Block(r,bg,16);
            Text(new Rect(r.x+6,r.y,r.width-12,r.height),txt,size,fg,true);
            return GUI.Button(r,GUIContent.none,GUIStyle.none);
        }
        void Title(string txt,float y,int size,Color c) {
            Text(new Rect(2,y+4,W-4,size*1.42f),txt,size,ink,true);
            Text(new Rect(0,y,W,size*1.42f),txt,size,c,true);
        }
        void OnGUI() {
            if(trail==null || forest==null)return;
            label=label??new GUIStyle(GUI.skin.label){font=display,wordWrap=true,alignment=TextAnchor.MiddleCenter,richText=false,padding=new RectOffset()};
            var a=Screen.safeArea;
            scale=Min(a.width/380f,a.height/660f);
            if(scale<=0)return;
            W=Min(a.width/scale,540);H=a.height/scale;
            var saved=GUI.matrix;
            GUI.matrix=Matrix4x4.TRS(new Vector3(a.x+(a.width-W*scale)*.5f,Screen.height-a.yMax,0),Quaternion.identity,Vector3.one*scale);
            if(hosted && (panel==Panel.Home || trail.mode!=Mode.Camp) && Button(new Rect(10,10,46,46),"×",cream,ink,27))Close();
            switch(trail.mode){
                case Mode.Camp: if(album)Album();else if(panel==Panel.Home)Camp();else Panels();break;
                case Mode.Running: if(trail.Scouting)Walk();else if(trail.Study)Lesson();else Hud();break;
                case Mode.Paused: PauseMenu();break;
                case Mode.Gate: Gate();break;
                case Mode.Reward: Reward();break;
            }
            GUI.matrix=saved;
        }
        void Camp() {
            float cx=W*.5f, width=Min(W-26,414), left=cx-width*.5f;
            float pulse=deck.still?0:(1+Sin(time*3.7f))*.5f;
            float logo=Min(W*.9f,H*.49f);
            var titleRect=new Rect(cx-logo*.5f,Max(57,H*.085f)+pulse*3,logo,logo*.3f);
            GUI.DrawTexture(titleRect,titleArt,ScaleMode.ScaleToFit);
            if(trail.World>0){
                var tag=new Rect(cx-logo*.31f,titleRect.y+logo*.195f,logo*.62f,logo*.099f);
                Block(tag,midnight,16);Text(tag,names[trail.World],17,aqua,true);
            }
            if(!hosted){
                if(Button(new Rect(10,10,132,44),deck.language,cream,ink,17))Load(deck.code=="ln"?"sw":"ln");
                if(Button(new Rect(W-72,10,62,44),french?"FR":"EN",cream,ink,17)){french=!french;Load(deck.code);}
            }
            // Fit a compact route and a pair of thumb-sized controls inside the safe area.
            float p=H-201;
            if(hosted)Home();
            else if(Button(new Rect(W*.5f-44,10,88,44),L("Map","Carte"),midnight,cream,16)){region=trail.World;panel=Panel.Map;}
            Block(new Rect(left+12,p-42,width-24,36),midnight,18);
            Line(p-42,names[trail.World]+"   •   "+Local(tasks[trail.Challenge]),16,36,true);
            Block(new Rect(left,p+5,width,193),new Color(.01f,.02f,.08f,.65f),25);
            Block(new Rect(left,p,width,193),new Color(.35f,.96f,1,.65f),25);
            Block(new Rect(left+1.5f,p+1.5f,width-3,190),midnight,24);
            int cleared=Clamp(Book.cleared-trail.World*20,0,20);
            Text(new Rect(left+10,p+3,width-20,31),deck.language+"    •    "+cleared+L(" / 20 gates"," / 20 portes"),17,cream,true);
            float step=(width-36)/20;
            for(int j=0;j<20;j++){
                float x=left+18+j*step;
                Block(new Rect(x,p+40,step-3,10),j+1==trail.Local?gold:j<cleared?aqua:track,5);
            }
            if(!trail.Playable){Text(new Rect(left+16,p+55,width-32,126),L("Unlock a lesson with two different meanings to play.","Débloque une leçon avec deux sens différents pour jouer."),21,cream);return;}
            float half=(width-36)*.5f;
            for(int j=0;j<2;j++){
                bool selected=fast==(j==1);
                Rect r=new Rect(left+14+(half+8)*j,p+67,half,46);
                Block(r,selected?aqua:track,14);
                Text(new Rect(r.x+3,r.y+1,half-6,25),j==0?L("Explorer","Explorateur"):L("Adventure","Aventure"),17,selected?midnight:cream,true);
                Text(new Rect(r.x+3,r.y+23,half-6,20),j==0?L("Easy pace","Tranquille"):L("Fast pace","Rapide"),13,selected?midnight:aqua);
                if(GUI.Button(r,GUIContent.none,GUIStyle.none)){
                    fast=j==1;trail.book.fast=fast;Save();
                }
            }
            Rect start=new Rect(left+14,p+123,width-28,51);
            Block(new Rect(start.x,start.y+5,start.width,51),Sculpt.Paint(0xe2731b),17);
            Block(start,gold,17);
            Block(new Rect(start.x+18,start.y+2,start.width-36,2),cream,1);
            Text(new Rect(start.x+10,start.y,start.width-20,51),(trail.Level<=Book.cleared?L("Replay ","Rejouer "):L("Play mission ","Jouer la mission "))+trail.Level,22,midnight,true);
            if(GUI.Button(start,GUIContent.none,GUIStyle.none))Run();
        }
        int walk;
        void Walk(){
            Block(new Rect(64,10,W-78,48),midnight,16);
            Text(new Rect(68,10,W-86,48),names[region]+"   •   "+trail.Finds+" / 5",20,gold,true);
            if(trail.World==6 && Button(new Rect(W*.5f-78,70,156,48),trail.ExploringBelow?L("Surface","Remonter"):L("Dive","Plonger"),aqua,ink,18))
                trail.ExploringBelow=!trail.ExploringBelow;
            if(Button(new Rect(W*.5f-78,H-150,156,44),L("Back to map","Voir la carte"),midnight,aqua)){
                trail.Pause(true);trail.Camp();panel=Panel.Map;walk=0;return;
            }
            float w=(W-32)/4;
            if(Button(new Rect(10,H-82,w,54),"<",cream,ink))trail.Move(-1,0);
            if(Button(new Rect(22+3*w,H-82,w,54),">",cream,ink))trail.Move(1,0);
            walk=0;
            for(int i=0;i<2;i++){
                var r=new Rect(14+(w+4)*i+w,H-82,w,54);
                Block(r,i==0?aqua:gold,16);
                Text(r,i==0?L("Reverse","Reculer"):L("Go","Avancer"),16,ink,true);
                if(r.Contains(Event.current.mousePosition) && Input.GetMouseButton(0))walk=i==0?-1:1;
            }
            if(trail.Finds==5)Line(H*.32f,L("All five found!","Les cinq trouvés !"),26,60,true);
        }
        void Hud(){
            Block(new Rect(63,9,W-126,60),shade);
            Text(new Rect(65,10,W-130,37),"Mission "+trail.Level+"    •    "+trail.Jewels+L(" gold"," or"),18,cream,true);
            Block(new Rect(79,50,W-158,8),leaf,4);
            Block(new Rect(79,50,Max(6,(W-158)*trail.Distance/trail.Length),8),sun,4);
            if(Button(new Rect(W-57,10,46,46),"II",cream,ink))trail.Pause(true);
            string hint=trail.Branch==1 && trail.Remaining<22 && trail.Remaining>7?L("Right lane  +15","À droite  +15"):L("Follow the gold","Suis l’or");
            if(!trail.Used){
                if(Button(new Rect(15,80,122,44),Local(powers[Book.power]),aqua,midnight,16)){
                    trail.UsePower();if(Book.power==5)Say(true);
                }
            }else if(trail.Energy>0||trail.Shield){
                Block(new Rect(16,78,W-32,46),midnight);
                Line(81,trail.Active(5)?trail.Target.answer+"  •  "+trail.Target.prompt:Local(powers[Book.power])+(trail.Shield?"":"  "+CeilToInt(trail.Energy)),18,41,true);
            }
            if(time<resumeAt)Line(H*.45f,L("Ready!","Prêt !"),32,50,true);
            foreach(var m in trail.markers) {
                if(m.passed || m.type==Item.Gem || trail.SecondsToContact(m)<=0)continue;
                if(m.type==Item.Rock && trail.Lane!=m.lane)continue;
                float until=(m.z-trail.Distance)/trail.Speed;
                if(until<2.9f){
                    if(m.type==Item.Rock)hint=L("Swipe sideways","Glisse sur le côté");
                    if(m.type==Item.Log)hint=L("Swipe up to jump","Glisse vers le haut");
                    if(m.type==Item.Vine)hint=L("Swipe down to duck","Glisse vers le bas");
                    if(until<(trail.Canoe && m.type==Item.Log?2.8f/trail.Speed+.46f:m.type==Item.Rock?.98f:.62f))hint=m.type==Item.Rock?L("Dodge!","Évite !"):m.type==Item.Log?L("Jump!","Saute !"):L("Duck!","Baisse-toi !");
                }
                break;
            }
            if(trail.Blocked!=null) {
                var obstacle=trail.Blocked;
                if(obstacle.type==Item.Rock)
                    hint=obstacle.lane<0?L("Move right","Va à droite"):obstacle.lane>0?L("Move left","Va à gauche"):L("Move left or right","À gauche ou à droite");
                else hint=obstacle.type==Item.Log?L("Jump over the log","Saute par-dessus le tronc"):L("Duck under the branch","Passe sous la branche");
            }
            if(trail.InCrossing){
                hint=Local(moves[trail.World]);
                if(trail.Traversing)hint=L("Double gold!","Or doublé !");
            }
            Block(new Rect(36,H-130,W-72,40),shade);
            Text(new Rect(38,H-130,W-76,40),hint,18,cream,true);
            float w=(W-38)/4;
            if(Button(new Rect(16,H-78,w-4,54),L("Left","Gauche"),cream,ink,16))trail.Move(-1,0);
            if(Button(new Rect(18+w,H-78,w-4,54),L("Jump","Saut"),sun,ink,16))trail.Move(0,1);
            if(Button(new Rect(20+w*2,H-78,w-4,54),L("Duck","Bas"),sun,ink,16))trail.Move(0,-1);
            if(Button(new Rect(22+w*3,H-78,w-4,54),L("Right","Droite"),cream,ink,16))trail.Move(1,0);
        }
        void PauseMenu(){
            float y=H*.5f-125;
            Block(new Rect(20,y,W-40,245),shade);
            Text(new Rect(30,y+12,W-60,62),"Pause",35,cream,true);
            if(Button(new Rect(38,y+86,W-76,54),L("Resume","Continuer"),sun,ink)){dragging=false;trail.Pause(false);}
            if(Button(new Rect(38,y+157,W-76,54),L("Back to camp","Retour au camp"),cream,ink))trail.Camp();
        }
        void Gate(){
            float y=H-433;
            Block(new Rect(12,y,W-24,421),cream,26);
            Text(new Rect(24,y+8,W-48,32),L("GATE ","PORTE ")+trail.Level+"   /   "+deck.language,17,leaf,true);
            Text(new Rect(30,y+42,W-60,74),trail.Target.answer,33,ink,true);
            if(CanHear && Button(new Rect(W*.5f-77,y+119,154,44),L("Listen again","Réécouter"),leaf,cream,17))Say(false);
            string help=wrong<0?L("What does it mean?","Qu’est-ce que ça veut dire ?"):L("Try another meaning","Essaie un autre sens");
            Text(new Rect(21,y+168,W-42,40),help,19,ink,true);
            for(int i=0;i<trail.Choices.Count;i++){
                var r=new Rect(26,y+212+i*67,W-52,58);
                if(Button(r,trail.Choices[i].prompt,i==wrong?Sculpt.Paint(0xf6c4a4):leaf,i==wrong?ink:cream,19)){
                    if(trail.Answer(i)){ correctAt=time; return; }
                    wrong=i;
                }
            }
        }
        void Reward(){
            if(trail.Finale && !deck.still && time-correctAt<1.65f){
                Line(80,names[trail.World],32,66,true);
                Line(H-115,L("Chapter complete","Étape terminée"),28,66);
                return;
            }
            float y=H-276;
            Block(new Rect(12,y,W-24,262),shade,24);
            Text(new Rect(24,y+7,W-48,38),trail.Finale?Local(artifacts[trail.World])+L(" unlocked!"," débloqué !"):L("Gate unlocked!","Porte ouverte !"),23,sun,true);
            Text(new Rect(27,y+45,W-54,104),trail.Target.answer+"\n"+trail.Target.prompt,23,cream,true);
            Text(new Rect(27,y+148,W-54,33),trail.Jewels+L(" gold    •    Best "," or    •    Record ")+Book.records[trail.Level-1]+(trail.Bonus?"   +15":""),17,sun);
            if(CanHear && Button(new Rect(26,y+191,106,52),L("Replay","Écouter"),cream,ink,17))Say(false);
            float start=CanHear?142:26;
            if(Button(new Rect(W*.5f-83,y-56,166,44),L("Camp","Camp"),midnight,cream,16)){Stop();trail.Camp();return;}
            if(time-correctAt>(trail.Finale?1.8f:.55f) && Button(new Rect(start,y+191,W-26-start,52),trail.Level==Trail.Count?L("Back to camp","Retour au camp"):L("Next mission","Mission suivante"),sun,ink,22)){
                if(trail.Level==Trail.Count){Stop();trail.Camp();}else Run();
            }
        }
    }
}
