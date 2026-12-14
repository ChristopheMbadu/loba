using System;
using System.IO;
using System.Text.Json;
using System.Linq;
using Congolingo.Ituri;

class Checks {
    static void Check(bool ok,[System.Runtime.CompilerServices.CallerLineNumber] int line=0) { if (!ok) throw new Exception("Trail invariant failed at "+line); }
    static void Correct(Trail run) {
        var m=run.Blocked;
        if(m.type==Item.Rock)run.Move(m.lane<=0?1:-1,0);
        else run.Move(0,m.type==Item.Log?1:-1);
    }
    static void Physics(Course course) {
        foreach(var type in new[]{Item.Rock,Item.Log,Item.Vine})
        foreach(var fast in new[]{false,true})
        foreach(var level in new[]{1,10})
        foreach(float dt in new[]{1f/120,1f/30,.075f,.33f}) {
            Trail Make() {
                var r=new Trail(course,new Passport{fast=fast,cleared=level-1},1);
                r.StartRun();r.markers.Clear();
                r.markers.Add(new Marker{type=type,z=18});
                return r;
            }
            var run=Make();var m=run.markers[0];
            int hits=0;run.cue=x=>{if(x=="bump")hits++;};
            run.Step(5);
            Check(run.Blocked==m && run.Distance>=16.4f && run.Distance<=17.12f && Math.Abs(run.SecondsToContact(m))<.001f && !m.passed && hits==1);
            float stop=run.Distance;
            run.Move(0,type==Item.Log?-1:1); run.Step(1.5f);
            Check(run.Distance==stop && hits==1);
            run.Pause(true);Correct(run);run.Step(1);run.Pause(false);run.Step(.1f);
            Check(run.Distance==stop);
            Correct(run);
            for(int i=0;i<300 && !m.passed;i++){
                run.Step(dt);
                if(run.Distance>stop && !m.passed) {
                    if(type==Item.Log)Check(run.Height>=.79f);
                    if(type==Item.Vine)Check(run.Crouch>.96f);
                    if(type==Item.Rock){run.Move(-1,0);Check(run.X*Trail.LaneWidth>=1.43f && run.Lane==1);}
                }
            }
            Check(run.Blocked==null && m.passed && hits==1);
            run=Make();run.Step(18/run.Speed-(type==Item.Rock?.78f:.51f));
            run.Move(type==Item.Rock?1:0,type==Item.Log?1:type==Item.Vine?-1:0);
            run.Step(2);
            if(run.Stumbles!=0)Console.WriteLine($"{type} fast={fast} level={level} stop={run.Distance}");
            Check(run.Stumbles==0 && run.markers[0].passed);
            run=Make();run.Step(18/run.Speed-(type==Item.Rock?.20f:1.01f));
            run.Move(type==Item.Rock?1:0,type==Item.Log?1:type==Item.Vine?-1:0);
            run.Step(1.1f);
            Check(run.Stumbles==1);
            if(type!=Item.Rock){Correct(run);run.Step(2);Check(run.markers[0].passed);}
        }
        foreach(bool fast in new[]{true,false})
        foreach(int level in new[]{61,80,121,140})
        foreach(Item obstacle in new[]{Item.Log,Item.Rock,Item.Vine}){
            Trail Canoe(){
                var r=new Trail(course,new Passport{cleared=level-1,fast=fast},41);
                r.StartRun();r.markers.Clear();r.markers.Add(new Marker{type=obstacle,z=18});
                return r;
            }
            var boat=Canoe();boat.Step(4);
            Check(boat.World==(level-1)/20 && boat.Canoe && boat.Blocked!=null);
            if(obstacle!=Item.Vine)Check(boat.Distance<=15.21f);
            Correct(boat);boat.Step(2);
            Check(boat.markers[0].passed && boat.Stumbles==1 && boat.Blocked==null);
            boat=Canoe();
            boat.Step(18/boat.Speed-(obstacle==Item.Log?(.4f+2.8f/boat.Speed):obstacle==Item.Rock?.84f:.5f));
            boat.Move(obstacle==Item.Rock?1:0,obstacle==Item.Log?1:obstacle==Item.Vine?-1:0);
            boat.Step(2);
            Check(boat.markers[0].passed && boat.Stumbles==0);
        }
        Console.WriteLine("Congo and Kivu bow contact, recovery and clean crossings passed at both speeds.");
        Console.WriteLine("48 obstacle scenarios passed including impact, wrong input, recovery, late and clean maneuvers.");
    }
    static void Campaign(Course course) {
        var old=new Trail(course,new Passport{cleared=10,learned=new[]{"mbote"},records=null,family=null},5);
        Check(old.Level==11 && old.book.learned.Length==1 && !old.Select(12));
        for(int w=0;w<10;w++){
            old.Scout(w);old.Explore(8,1);old.Step(100);
            Check(old.Distance==48&&old.Scouting&&old.World==w);
            old.Explore(8,-1);Check(old.Distance==0);
            old.Pause(true);old.Camp();
            Check(old.book.cleared==10 && old.Level==11 && !old.Scouting);
        }
        old.Scout(6);
        old.ExploringBelow=true;
        old.Explore(.2f,0);
        Check(old.Dive>0 && old.Dive<1 && old.Distance==0);
        old.Pause(true);
        var depth=old.Dive;old.Explore(2,1);
        Check(old.Dive==depth && old.Distance==0);
        old.Pause(false);old.Explore(3,1);
        Check(old.Dive==1 && old.Distance==18);
        old.ExploringBelow=false;old.Explore(3,-1);
        Check(old.Dive==0 && old.Distance==0);
        old.Pause(true);old.Camp();
        foreach(bool fast in new[]{false,true})
        foreach(float entry in new[]{43.9f,34f,21f}){
            var lake=new Trail(course,new Passport{cleared=120,fast=fast},11);
            lake.StartRun();lake.Distance=29;lake.Turn(1);lake.ChallengeDone=true;
            lake.markers.RemoveAll(m=>m.type!=Item.Gem);
            lake.Distance=lake.Length-entry;
            lake.Move(0,-1);Check(lake.Traversing&&lake.Dive==0);
            float peak=0;
            for(int j=0;j<700 && lake.InCrossing;j++){
                float previous=lake.Dive;
                lake.Step(1f/60);
                Check(Math.Abs(lake.Dive-previous)<.06);
                peak=Math.Max(peak,lake.Dive);
            }
            Check(peak>0 && (entry<30||peak==1) && lake.Dive==0 && !lake.Traversing);
        }
        foreach(bool fast in new[]{false,true})
        foreach(float entry in new[]{43.9f,34f,21f}){
            var port=new Trail(course,new Passport{cleared=140,fast=fast},11);
            port.StartRun();port.Distance=29;port.Turn(1);port.ChallengeDone=true;
            port.markers.RemoveAll(m=>m.type!=Item.Gem);
            port.Distance=port.Length-entry;
            port.Move(0,1);Check(port.Traversing&&port.Lift==0);
            float peak=0;
            for(int j=0;j<700 && port.InCrossing;j++){
                float previous=port.Lift;
                if(j==4){port.Pause(true);Check(port.Lift==previous);port.Pause(false);}
                port.Step(1f/60);
                Check(Math.Abs(port.Lift-previous)<.14);
                peak=Math.Max(peak,port.Lift);
            }
            Check(peak>0 && (entry<30||peak==2.5f) && port.Lift==0 && !port.Traversing);
        }
        foreach(bool fast in new[]{false,true})
        foreach(float entry in new[]{43.9f,39f,21f}){
            var canopy=new Trail(course,new Passport{cleared=180,fast=fast},11);
            canopy.StartRun();canopy.Distance=29;canopy.Turn(1);canopy.ChallengeDone=true;
            canopy.markers.RemoveAll(m=>m.type!=Item.Gem);
            canopy.Distance=canopy.Length-entry;
            canopy.Move(0,1);Check(canopy.Traversing&&canopy.Lift==0);
            float peak=0;
            for(int j=0;j<700 && canopy.InCrossing;j++){
                float previous=canopy.Lift;
                if(j==4){canopy.Pause(true);Check(canopy.Lift==previous);canopy.Pause(false);}
                canopy.Step(1f/60);
                Check(Math.Abs(canopy.Lift-previous)<.14);
                peak=Math.Max(peak,canopy.Lift);
            }
            Check(peak>0 && (entry<30||peak==4.25f) && canopy.Lift==0 && !canopy.Traversing);
        }
        Console.WriteLine("Kongo early and late canopy rides, pause and landing passed at both speeds.");
        foreach(bool fast in new[]{false,true})
        foreach(float entry in new[]{43.9f,41f,21f}){
            var vine=new Trail(course,new Passport{cleared=20,fast=fast},11);
            vine.StartRun();vine.Distance=29;vine.Turn(1);vine.ChallengeDone=true;
            vine.markers.RemoveAll(m=>m.type!=Item.Gem);
            vine.Distance=vine.Length-entry;
            vine.Move(0,1);Check(vine.Traversing&&vine.Lift==0);
            float peak=0;
            for(int j=0;j<700 && vine.InCrossing;j++){
                float previous=vine.Lift;
                if(j==4){vine.Pause(true);Check(vine.Lift==previous);vine.Pause(false);}
                vine.Step(1f/60);
                Check(Math.Abs(vine.Lift-previous)<.14);
                peak=Math.Max(peak,vine.Lift);
            }
            Check(peak>0 && (entry<30||peak==2.85f) && vine.Lift==0 && !vine.Traversing);
        }
        Console.WriteLine("Ituri early and late vine rides, pause and landing passed at both speeds.");
        foreach(bool fast in new[]{false,true})
        foreach(int hz in new[]{30,60,120}){
            var chase=new Trail(course,new Passport{cleared=160,fast=fast},22);
            chase.StartRun();chase.Distance=29;chase.Turn(1);chase.ChallengeDone=true;
            chase.Distance=chase.Length-43.95f;
            Check(chase.MoveType==Trail.Crossing.Chase && chase.AutoRide && chase.InCrossing);
            float peak=0;
            for(int j=0;j<8*hz && chase.InCrossing;j++){
                float oldDistance=chase.Distance, gust=chase.Envelope;
                if(j==12){
                    chase.Pause(true);chase.Step(1);
                    Check(chase.Distance==oldDistance && chase.Envelope==gust);
                    chase.Pause(false);
                }
                chase.Step(1f/hz);
                Check(chase.Distance>oldDistance && Math.Abs(chase.Envelope-gust)<.10f);
                peak=Math.Max(peak,chase.Envelope);
            }
            Check(chase.Remaining<=18 && chase.Envelope==0 && peak>.99f);
        }
        Console.WriteLine("Kundelungu dust chase passed at both speeds and 30, 60 and 120 Hz.");
        Console.WriteLine("Matadi lift, late boarding, pause and landing at both speeds passed.");
        Console.WriteLine("Kivu Explore, pause, early and late dives, both speeds and resurfacing passed.");
        var tram=new Trail(course,new Passport{cleared=100},11);
        tram.StartRun();
        Check(tram.World==5 && tram.RailHop==0);
        foreach(var direction in new[]{-1,1,1,-1}){
            tram.Move(direction,0);
            tram.Step(.15f);
            Check(tram.RailHop>.17f && tram.Height==0);
            tram.Step(.16f);
            Check(Math.Abs(tram.X-tram.Lane)<.001f && tram.RailHop<.001f);
        }
        Console.WriteLine("Katanga transfers cleared both directions and settled on all three tracks.");
        Check(old.Select(2));
        old.StartRun();
        Check(!old.Select(1));
        var state=new Passport{cleared=200,style=3,power=5};
        var atlas=new Trail(course,state,31);
        Check(atlas.Styles==5 && atlas.PowerCount==6);
        atlas.Daily(new DateTime(2026,12,14));state.daily=18;state.weekly=2;
        atlas.Daily(new DateTime(2026,12,15));Check(state.daily==0 && state.weekly==2);
        atlas.Daily(new DateTime(2026,12,21));Check(state.weekly==0);
        foreach(int lane in new[]{-1,0,1})foreach(bool fast in new[]{false,true})
        foreach(float dt in new[]{1f/120,1f/30,.075f}){
            var flow=new Trail(course,new Passport{cleared=1,fast=fast},12);
            flow.StartRun();flow.Distance=28.99f;flow.Move(lane,0);flow.Move(0,1);
            float full=flow.Length;
            flow.Step(dt);
            Check(flow.Distance>29 && !flow.Fork && flow.Jump>0 && flow.Lane==lane);
            Check(flow.Branch==(lane<0?-1:1) && flow.Length==full-(lane<0?18:0));
            Check(flow.markers.Any(m=>m.z==flow.Length-7 && m.lane==1 && m.type==Item.Gem)==(lane>=0));
            flow.Step(.25f);Check(flow.Distance>30 && flow.Lane==lane);
        }
        Console.WriteLine("Continuous routes passed in all lanes at both speeds with jump and bonus checks.");
        for(int i=0;i<10;i++)for(int power=0;power<6;power++) {
            state.power=power;
            var run=new Trail(course,state,111+power);
            Check(run.Select(i*20+20));run.Player=power%2;
            run.StartRun();float original=run.Length;bool fork=false, study=false, special=false;
            for(int tick=0;tick<5000&&run.mode==Mode.Running;tick++){
                if(!fork && run.Branch!=0){
                    fork=true;
                    Check(run.Length==original-(run.Branch<0?18:0));
                    Check(!run.markers.Any(m=>m.type!=Item.Gem&&m.z>run.Length-49&&m.z<run.Length-12));
                }
                if(run.Study){Check(!study);study=true;run.ChallengeDone=true;}
                if(run.Blocked!=null)Correct(run);
                if(!run.Used && run.Distance>6)run.UsePower();
                if(run.InCrossing&&!special){
                    special=true;
                    if(!run.AutoRide){run.Move(0,run.Descend?-1:1);Check(run.Traversing);}
                }
                Check(run.markers.Count<=100);
                run.Step(.025f);
            }
            Check(fork&&study&&special&&run.Used&&run.mode==Mode.Gate);
            int before=state.wallet;
            var reloaded=new Trail(course,state,9);
            Check(reloaded.Player==power%2&&reloaded.Level==i*20+20);
            Check(reloaded.Answer(reloaded.Choices.IndexOf(reloaded.Target)));
            Check(state.cleared==200&&state.wallet>=before);
        }
        Console.WriteLine("60 world and power combinations, legacy saves, locked routes, goals, replay and family records passed.");
    }
    static void Main() {
        var json = new JsonSerializerOptions{IncludeFields=true};
        Campaign(JsonSerializer.Deserialize<Course>(File.ReadAllText("Assets/Resources/ln.json"),json));
        Physics(JsonSerializer.Deserialize<Course>(File.ReadAllText("Assets/Resources/ln.json"),json));
        int verified=0;
        foreach(string code in new[]{"ln","sw"})
        foreach(bool fr in new[]{true,false})
        foreach(bool fast in new[]{true,false})
        for(int seed=0;seed<20;seed++) {
            var course=JsonSerializer.Deserialize<Course>(File.ReadAllText("Assets/Resources/"+code+".json"),json);
            course.fr=fr;
            var run=new Trail(course,new Passport{fast=fast},seed);
            Check(run.Playable);
            for(int i=1;i<=Trail.Count;i++){
                run.StartRun();
                Check(run.Level==i && !run.Answer(0));
                run.Move(1,1);run.Step(.45f);
                Check(run.Height>1 && run.X==1);
                run.Pause(true);float d=run.Distance;run.Step(1);
                Check(run.Distance==d);
                run.Pause(false);
                for(int tick=0;tick<3600 && run.mode==Mode.Running;tick++) {
                    if(run.Study)run.ChallengeDone=true; if(run.Blocked!=null) Correct(run);
                    run.Step(.033f);
                }
                if(run.mode!=Mode.Gate)throw new Exception($"seed {seed} level {i} fast {fast} blocked {run.Blocked?.type} {run.X} {run.Distance}");
                Check(run.mode==Mode.Gate && run.book.cleared==i-1);
                var target=run.Target.Id;
                if(i<=run.pool.Count) Check(!run.book.learned.Contains(target));
                run=new Trail(course,JsonSerializer.Deserialize<Passport>(JsonSerializer.Serialize(run.book,json),json),i);
                Check(run.mode==Mode.Gate && run.Target.Id==target);
                Check(run.Choices.Select(c=>c.prompt).Distinct().Count()==run.Choices.Count);
                Check(!run.Answer(run.Choices.FindIndex(c=>c!=run.Target)));
                run.StartRun();
                Check(run.mode==Mode.Gate && run.book.cleared==i-1);
                Check(run.Answer(run.Choices.IndexOf(run.Target)));
                Check(!run.Answer(0) && run.book.cleared==i);
                verified++;
            }
            run.Camp(); Check(run.Select(1));run.StartRun(); Check(run.Level==1 && run.mode==Mode.Running);
        }
        Console.WriteLine(verified+" gates passed, both languages, both paces, both UI languages, pause, retry, reload and replay.");
    }
}
