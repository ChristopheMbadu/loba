using System;
using System.Collections.Generic;
using System.Linq;

namespace Congolingo.Ituri
{
    [Serializable] public class Card
    {
        public string answer, prompt, en, fr;
        public bool phrase, audio;
        [NonSerialized] public int index;
        public string Id => answer.Trim().ToLowerInvariant();
        public int Kind => int.TryParse(prompt, out _) ? 2 : (phrase ? 1 : 0);
    }
    [Serializable] public class Course
    {
        public string language, code, runnerProgress;
        public bool quiet, fr, still;
        public Card[] words;
    }
    [Serializable] public class Passport
    {
        public int cleared, best, gems, atGate;
        public bool fast;
        public int wallet, style, power, secrets, day, week, weekly, daily, pendingPlayer, pendingStumbles;
        public bool pendingBonus;
        public int[] records = new int[200];
        public int[] family = new int[2];
        public string target;
        public string[] learned = Array.Empty<string>();
    }
    public enum Mode { Camp, Running, Paused, Gate, Reward }
    public enum Item { Gem, Rock, Log, Vine }
    public class Marker
    {
        public Item type;
        public int lane;
        public float z;
        public bool passed;
    }
    public sealed class Trail
    {
        public const int Count = 200;
        public int World => (Level-1)/20;
        public int Local => (Level-1)%20+1;
        public int Chapter => Math.Min(Count,book.cleared+1);
        public int PowerCount => Math.Min(6,1+book.cleared/3);
        public int Styles => Math.Min(5,1+book.cleared/5);
        public int RouteSeed, Branch, Player=-1;
        public bool Finale => Local==20;
        public bool Fork => Level>1 && Branch==0 && Distance>=29 && mode==Mode.Running;
        public bool Used, Shield, Scouting;
        public bool Canoe => World==3||World==6;
        public bool ExploringBelow;
        float scoutDepth,diveAt=44;
        static float Ease(float x){x=Math.Clamp(x,0,1);return x*x*(3-2*x);}
        public float Dive => World!=6 ? 0 : Scouting ? scoutDepth :
            Traversing && InCrossing ? Ease((diveAt-Remaining)/5.8f)*Ease((Remaining-18)/5.8f) : 0;
        public int Finds;
        public void Scout(int world){
            if(mode!=Mode.Camp || world<0 || world>=10)return;
            Level=world*20+1; Scouting=true;mode=Mode.Running;
            Distance=X=Jump=Duck=laneDuration=laneTime=Energy=Impact=0;
            scoutDepth=0;ExploringBelow=false;Pace=0;Lane=Finds=0;Blocked=null;Branch=1;ChallengeDone=true;
            Used=Shield=Traversing=false; markers.Clear();
            for(int i=0;i<5;i++)markers.Add(new Marker{type=Item.Gem,lane=rng.Next(-1,2),z=12+17*i});
        }
        public void Explore(float dt, int dir){
            if(!Scouting || mode!=Mode.Running)return;
            if(World==6)scoutDepth=Math.Clamp(scoutDepth+(ExploringBelow?1:-1)*dt*1.17f,0,1);
            Distance=Math.Clamp(Distance+dt*dir*6,0,100);
            Pace=dir==0?0:1;
            X+=Math.Clamp(Lane-X,-4*dt,4*dt);
            foreach(var item in markers)if(!item.passed && Math.Abs(Distance-item.z)<1 && Math.Abs(X-item.lane)<.53f){
                item.passed=true;Finds++;cue?.Invoke("gem");
            }
        }
        public float Energy, Clock;
        public bool Active(int kind)=>book.power==kind && Energy>0;
        public bool Bonus;
        public bool Select(int level) {
            if(mode!=Mode.Camp || level<1 || level>Chapter)return false;
            Level=level;return true;
        }
        public void Turn(int direction) {
            if(!Fork || direction==0)return;
            Branch=Math.Sign(direction);
            // The shortcut cuts the last straight. The longer path adds a hidden cache.
            if(Branch<0)markers.RemoveAll(m=>m.z>Length-7);
            else {
                for(int i=0;i<3;i++)markers.Add(new Marker{type=Item.Gem,lane=1,z=Length-11+i*2});
            }
            CrossingLayout();
        }
        public void UsePower(){
            if(mode!=Mode.Running || Used || Blocked!=null)return;
            Used=true;
            if(book.power==1)Shield=true;
            else Energy=book.power==4?3.5f:5;
            cue?.Invoke("jump");
        }
        public float Glide=>Active(2)?Math.Min(1,Math.Min((5-Energy)*3,Energy*3))*1.55f:0;
        public void Daily(DateTime date) {
            int day=(date.Date-new DateTime(2020,1,6)).Days;
            if(book.day!=day){book.day=day;book.daily=0;}
            if(book.week!=day/7){book.week=day/7;book.weekly=0;}
        }
        public int Goal=>6+Math.Abs(book.day%6);
        public string[] Memory=Array.Empty<string>();
        public bool ChallengeDone;
        public bool ChallengeReady=>Distance>=Math.Min(Length*.54f,Length-51) && Blocked==null && Jump<=0 && Duck<=0 && !markers.Exists(m=>!m.passed && m.type!=Item.Gem && m.z<Distance+6);
        public int Challenge => (Level-1)%8;
        public bool Study => !ChallengeDone && mode==Mode.Running && (ChallengeReady || Remaining<=46);
        public enum Crossing { Wall, Vine, Slide, Rapids, Cable, Cart, Dive, Lift, Chase, Canopy }
        public Crossing MoveType => (Crossing)World;
        public bool InCrossing => !Scouting && (mode==Mode.Running || mode==Mode.Paused) && Remaining<44 && Remaining>18;
        public float Span => InCrossing ? (44-Remaining)/26 : 0;
        public float Envelope => (float)Math.Sin(Span*Math.PI);
        public bool Traversing;
        public float Ride => Traversing ? Envelope : 0;
        public float Lift => MoveType==Crossing.Wall?Ride*1.45f:
            MoveType==Crossing.Canopy && Traversing && InCrossing ?
                4.25f*Ease((diveAt-Remaining)/10)*Ease((Remaining-18)/10):
            MoveType==Crossing.Vine && Traversing && InCrossing ?
                2.85f*Ease((diveAt-Remaining)/11)*Ease((Remaining-18)/11):
            MoveType==Crossing.Lift && Traversing && InCrossing ?
                2.5f*Ease((diveAt-Remaining)/6.5f)*Ease((Remaining-18)/6.5f):
            MoveType==Crossing.Cable?Ride*2:0;
        public bool Descend => MoveType==Crossing.Dive||MoveType==Crossing.Slide;
        public bool AutoRide => MoveType==Crossing.Cart||MoveType==Crossing.Rapids||MoveType==Crossing.Chase;
        // Reserve a continuous, hazard-free landing zone after choosing the route.
        void CrossingLayout(){
            markers.RemoveAll(m=>m.z>Length-49 && m.z<Length-12);
            for(int j=0;j<8;j++)markers.Add(new Marker{type=Item.Gem,lane=MoveType==Crossing.Wall?1:(j/3)%3-1,z=Length-43+3*j});
            markers.Sort((a,b)=>a.z.CompareTo(b.z));
        }
        public float Remaining=>Length-Distance;
        public readonly List<Marker> markers = new List<Marker>();
        public readonly Passport book;
        public readonly List<Card> pool;
        public readonly Random rng;
        public Mode mode { get; private set; }
        public int Level { get; private set; }
        public Card Target { get; private set; }
        public List<Card> Choices { get; private set; }
        public int Lane { get; private set; }
        public int Jewels { get; private set; }
        public int Misses { get; private set; }
        public int Stumbles { get; private set; }
        public float X, Distance, Jump, Duck;
        // Metres in the same coordinate system as Forest and Mascot. Expand each
        // obstacle by the leading and trailing parts of the animal it can hit.
        public const float LaneWidth=1.81f, DuckTime=1.08f;
        const float AccelerationTime=.28f;
        // The pirogue spans 4.48 m. Allow time to clear a floating trunk from a standing retry.
        float JumpTime => Canoe ? Math.Max(1.16f,(5.25f/Speed+.25f)/.63f) : 1.05f;
        const float LogTop=.80f, RockGap=1.44f;
        float Front(Item type) => Canoe && type!=Item.Vine ? (type==Item.Log?2.8f:3.12f) : type==Item.Rock ? 1.32f : type==Item.Log ? .94f : 1.15f;
        float Rear(Item type) => Canoe && type!=Item.Vine ? (type==Item.Log?2.45f:2.78f) : type==Item.Rock ? 1.21f : type==Item.Log ? 1.04f : 1.02f;
        public Marker Blocked { get; private set; }
        public float Impact { get; private set; }
        public float Pace { get; private set; }
        public float Crouch => Math.Max(0,Math.Min(1,Math.Min(Duck,DuckTime-Duck)*8));
        float laneStart, laneTime, laneDuration;
        bool retry;
        static float Arc(float phase) => 5.4f*phase*(1-phase);
        static bool Beside(float x,Marker m) => Math.Abs(x-m.lane)*LaneWidth >= RockGap;
        public float SecondsToContact(Marker m) => (m.z-Distance-Front(m.type))/Speed;
        public float Length => 112 + (Local-1)*4 + World*3 + (Finale?44:0) + (Branch<0?-18:0);
        public float RailHop => World==5 ? .19f*(float)Math.Abs(Math.Sin(X*Math.PI)) : 0;
        public float Height => Arc(Jump)+Glide+Lift;
        public float Speed => ((book.fast ? 10f : 6.6f) + Local*.095f+World*.075f)*(Active(3)?1.27f:1);
        public Action<string> cue;
        public Action save;
        public Trail(Course course, Passport state, int seed)
        {
            rng = new Random(seed);
            book = state ?? new Passport();
            Daily(DateTime.Now);
            if(book.cleared < 0 || book.cleared > Count) book.cleared = 0;
            if(book.learned == null) book.learned = Array.Empty<string>();
            Array.Resize(ref book.records,Count);
            Array.Resize(ref book.family,2);
            if(book.power<0 || book.power>=PowerCount)book.power=0;
            if(book.style<0 || book.style>=Styles)book.style=0;
            pool = new List<Card>();
            int id = -1;
            foreach(var card in course.words ?? Array.Empty<Card>()) {
                id++;
                if(card == null || string.IsNullOrWhiteSpace(card.answer)) continue;
                if(string.IsNullOrWhiteSpace(card.prompt)) card.prompt = course.fr ? card.fr : card.en;
                if(string.IsNullOrWhiteSpace(card.prompt)) continue;
                card.index = id;
                var other = pool.Find(c => c.Id == card.Id);
                if(other == null) pool.Add(card);
                else {
                    other.phrase |= card.phrase;
                    if(card.audio && !other.audio) { other.index = id; other.audio = true; }
                }
            }
            Level = Math.Min(Count,book.cleared+1);
            if(book.atGate>0 && book.atGate<=Chapter && Playable) {
                Level=book.atGate;
                Bonus=book.pendingBonus; Stumbles=book.pendingStumbles;
                Player=book.pendingPlayer==1?0:book.pendingPlayer==2?1:-1;
                Target = pool.Find(c=>c.Id == book.target) ?? Pick();
                Distance = Length;
                Gate();
            }
        }
        public bool Playable => pool.Select(c=>c.prompt.Trim()).Distinct(StringComparer.OrdinalIgnoreCase).Take(2).Count()==2;
        Card Pick() {
            var kind = Challenge==2 ? 2 : Challenge==1 ? 1 : 0;
            var fresh = pool.Where(c=>!book.learned.Contains(c.Id)).ToList();
            var candidates = fresh.Count>0 ? fresh : pool.Where(c=>c.Id!=book.target).ToList();
            if(fresh.Count==0){
                var recent=book.learned.Skip(Math.Max(0,book.learned.Length-pool.Count/2));
                var older=candidates.Where(c=>!recent.Contains(c.Id)).ToList();
                if(older.Count>0)candidates=older;
            }
            var preferred = candidates.Where(c=>c.Kind==kind).ToList();
            if(preferred.Count==0 && kind!=0 && fresh.Count==0)preferred=pool.Where(c=>c.Kind==kind && c.Id!=book.target).ToList();
            if(preferred.Count>0) candidates=preferred;
            return candidates[rng.Next(candidates.Count)];
        }
        public void StartRun() {
            if(!Playable || (mode!=Mode.Camp && mode!=Mode.Reward)) return;
            if(mode==Mode.Reward)Level=Math.Min(Count,Level+1);
            RouteSeed=rng.Next(10000);
            diveAt=44;Traversing=false;Branch=0;Clock=Energy=0;Shield=Used=Bonus=ChallengeDone=false;
            Target=Pick();
            Memory=pool.Where(c=>c!=Target).OrderBy(c=>rng.Next()).Take(2).Select(c=>c.answer).Concat(new[]{Target.answer}).OrderBy(c=>rng.Next()).ToArray();
            mode=Mode.Running;
            Lane=Jewels=Misses=Stumbles=0;
            X=Distance=Jump=Duck=Impact=laneTime=laneDuration=0;
            Blocked=null; retry=false; Pace=1;
            markers.Clear();
            var layout=Player<0?rng:new Random(Level*917+book.day);
            if(Player>=0)RouteSeed=layout.Next(10000);
            int lane=0, row=0;
            for(float z=18; z<Length-10; z+=layout.Next(16,22)+(row%4==0?3:0), row++) {
                Item item = (Item)(1 + (row==0 ? (Level-1)%3 : layout.Next(3)));
                if(row>0 && Local%4==0 && row%2==0)item=Item.Rock;
                if(row>0 && Local%4==1 && row%2==1)item=Item.Log;
                if(row>0 && Local%4==2 && row%2==1)item=Item.Vine;
                int obstacle = lane;
                if(item == Item.Rock) lane = lane==0 ? (layout.Next(2)==0 ? -1 : 1) : 0;
                for(int i=3;i>=1;i--) markers.Add(new Marker{z=z-3*i, lane=lane,type=Item.Gem});
                markers.Add(new Marker{z=z, lane=item==Item.Rock?obstacle:0,type=item});
            }
            if(Level==1)CrossingLayout();
            save?.Invoke();
        }
        public void Move(int dx, int dy) {
            if(mode!=Mode.Running) return;
            if(Study)return;
            if(InCrossing && !AutoRide && dy!=0 && (Descend?dy<0:dy>0)){
                if(!Traversing){diveAt=Remaining;Traversing=true;cue?.Invoke("jump");if(MoveType==Crossing.Wall)Aim(1);}
                return;
            }
            if(InCrossing && Traversing && MoveType==Crossing.Wall)return;
            if(dx!=0) {
                int dest=Math.Max(-1,Math.Min(1,Lane+Math.Sign(dx)));
                if(dest==Lane)return;
                // Don't turn back across a rock until the hindquarters are past.
                foreach(var m in markers) {
                    if(m.passed || m.type!=Item.Rock || Distance<=m.z-Front(m.type))continue;
                    if(!Beside(dest,m) || (X-m.lane)*(dest-m.lane)<=0)return;
                }
                Aim(dest);
                if(dy==0)return;
            }
            if(dy==0)return;
            if(Blocked!=null) {
                // Buffer the correction during the brace or landing.
                if(Blocked.type==(dy>0?Item.Log:Item.Vine))retry=true;
                return;
            }
            foreach(var m in markers)
                if(!m.passed && m.type==Item.Vine && Distance>=m.z-Front(m.type))return;
            if(Jump<=0)ActionMove(dy);
        }
        void Aim(int dest) {
            laneStart=X;laneTime=0;Lane=dest;
            laneDuration=.30f*Math.Abs(dest-X);
        }
        void ActionMove(int dy) {
            if(dy>0) { Jump=1; Duck=0; cue?.Invoke("jump"); }
            else if(Duck<=0)Duck=DuckTime;
        }
        // Test the whole crossing, not just the instant the front feet arrive.
        // The jump is concave, so both endpoints above the log guarantee clearance.
        bool Clears(Marker m, float next) {
            if(m.type==Item.Rock)return Beside(X,m);
            float remaining=(m.z+Rear(m.type)-next)/Speed;
            remaining+=.5f*AccelerationTime*(1-Pace)*(1-Pace);
            if(m.type==Item.Log)return Height>=LogTop && Arc(Jump-remaining/JumpTime)>=LogTop;
            return Crouch>=.98f && Duck>=remaining+.125f;
        }
        void Tick(float t) {
            Impact=Math.Max(0,Impact-t);
            Jump=Math.Max(0,Jump-t/JumpTime);
            Duck=Math.Max(0,Duck-t);
            if(laneTime<laneDuration) {
                laneTime=Math.Min(laneDuration,laneTime+t);
                float u=laneTime/laneDuration;
                X=u>=1?Lane:laneStart+(Lane-laneStart)*u*u*(3-2*u);
            }
            if(Blocked!=null) {
                if(Impact>.18f)return;
                if(retry && Jump==0 && Duck==0) {
                    retry=false; ActionMove(Blocked.type==Item.Log?1:-1);
                }
                if(!Clears(Blocked,Distance))return;
                Blocked=null;retry=false;
            }
            Pace=Math.Min(1,Pace+t/AccelerationTime);
            float boost=InCrossing && (Traversing||AutoRide)?1+.28f*Envelope:1;
            if(World==6&&InCrossing&&Traversing)boost=.55f;
            if(World==7&&InCrossing&&Traversing)boost=.87f;
            if(World==9&&InCrossing&&Traversing)boost=.76f;
            if(World==1&&InCrossing&&Traversing)boost=.89f;
            float next=Math.Min(Length,Distance+Speed*t*Pace*boost);
            foreach(var m in markers) {
                if(m.passed)continue;
                if(m.type==Item.Gem) {
                    if(next<m.z)continue;
                    m.passed=true;
                    if(Math.Abs(X-m.lane)<.55f || Active(0)) { if(Branch==1 && m.z==Length-7)Bonus=true; Jewels+=InCrossing && Traversing?2:1; cue?.Invoke("gem"); }
                    continue;
                }
                float contact=m.z-Front(m.type);
                if(next<contact)continue;
                if(Distance<=contact && !Clears(m,next)) {
                    if(Shield || Active(2) || Active(3)){
                        Shield=false;m.passed=true;cue?.Invoke("gem");continue;
                    }
                    Distance=contact; Blocked=m; Pace=0; Impact=.34f;
                    Stumbles++; cue?.Invoke("bump");return;
                }
                if(m.type==Item.Rock && (Lane==m.lane || (Lane-m.lane)*(X-m.lane)<0))
                    Aim(m.lane+Math.Sign(X-m.lane));
                if(next>=m.z+Rear(m.type))m.passed=true;
            }
            Distance=next; if(Remaining<=18)Traversing=false;
        }
        public void Pause(bool pause) {
            if(mode==Mode.Running || mode==Mode.Paused) mode=pause?Mode.Paused:Mode.Running;
        }
        public void Step(float dt) {
            if(mode!=Mode.Running || Scouting) return;
            while(dt>0 && mode==Mode.Running) {
                float t=Math.Min(dt,1f/120); dt-=t;
                if(Study)return;
                Energy=Math.Max(0,Energy-t);Clock+=t;
                Tick(Active(4)?t*.48f:t);
                // Follow the lane already chosen. Never interrupt a jump, swipe or stride.
                if(Fork)Turn(Lane<0?-1:1);
                if(Distance>=Length) {
                    X=Lane=0;book.atGate=Level; book.target=Target.Id; book.gems=Jewels;
                    book.pendingPlayer=Player+1;book.pendingStumbles=Stumbles;book.pendingBonus=Bonus;
                    Gate(); save?.Invoke();
                }
            }
        }
        void Gate() {
            mode=Mode.Gate; Jewels=book.gems;
            var options=pool.Where(c=>c.Id!=Target.Id && !string.Equals(c.prompt.Trim(),Target.prompt.Trim(),StringComparison.OrdinalIgnoreCase))
                .OrderBy(c=>c.Kind==Target.Kind?0:1).ThenBy(c=>rng.Next())
                .GroupBy(c=>c.prompt.Trim(),StringComparer.OrdinalIgnoreCase).Take(2).Select(g=>g.First()).ToList();
            options.Insert(rng.Next(options.Count+1),Target);
            Choices=options;
        }
        public bool Answer(int index) {
            if(mode!=Mode.Gate || index<0 || index>=Choices.Count) return false;
            if(Choices[index]!=Target) { Misses++; cue?.Invoke("miss"); return false; }
            Daily(DateTime.Now);
            if(Bonus)book.secrets++;
            book.daily+=Jewels;book.weekly++;
            int reward=Jewels+(Bonus?15:0)+(Stumbles==0?5:0);
            if(book.daily>=Goal && book.daily-Jewels<Goal)reward+=20;
            if(book.weekly==7)reward+=50;
            book.wallet+=reward;
            book.records[Level-1]=Math.Max(book.records[Level-1],Jewels);
            if(Player>=0)book.family[Player]=Math.Max(book.family[Player],Jewels);
            book.cleared=Math.Max(book.cleared,Level); book.atGate=0; book.best=Math.Max(book.best,Jewels);
            book.learned=book.learned.Where(id=>id!=Target.Id).Concat(new[]{Target.Id}).ToArray();
            mode=Mode.Reward; save?.Invoke(); cue?.Invoke("win"); return true;
        }
        public void Camp() { if(mode==Mode.Paused || mode==Mode.Reward) { mode=Mode.Camp; Scouting=false;Distance=0; markers.Clear(); Level=Math.Min(Count,book.cleared+1); } }
    }
}
