using System;
using System.Linq;
using System.Collections;
using UnityEngine;
namespace Congolingo.Ituri {
    public sealed partial class KapiRun {
        string[] expected;
        string instruction;
        Card studyCard;
        bool recording;
        Card[] shopping;
        // The items match the two introductory food units in lessons.json.
        Card[] Market(){
            string[] terms=deck.code=="ln"?new[]{"Mai","Mbisi","Nyama","Pondu"}:new[]{"Maji","Samaki","Nyama","Bukari"};
            string[] hints={L("Water","Eau"),L("Fish","Poisson"),L("Meat","Viande"),deck.code=="ln"?L("Cassava leaves","Feuilles de manioc"):L("Stiff porridge","Pâte de farine")};
            return terms.Select((term,i)=>trail.pool.Find(c=>string.Equals(c.answer,term,StringComparison.OrdinalIgnoreCase))??new Card{answer=term,prompt=hints[i]}).OrderBy(c=>trail.rng.Next()).ToArray();
        }
        IEnumerator Echo(){
#if UNITY_IOS && !UNITY_EDITOR
            if(!Application.HasUserAuthorization(UserAuthorization.Microphone))
                yield return Application.RequestUserAuthorization(UserAuthorization.Microphone);
            if(!Application.HasUserAuthorization(UserAuthorization.Microphone)||!trail.Study||trail.Challenge!=7)yield break;
            Stop();
            var clip=Microphone.Start(null,false,3,16000);
            if(!clip)yield break;
            recording=true;
            yield return new WaitForSecondsRealtime(3.15f);
            if(recording && trail.Study)voice.PlayOneShot(clip);
            recording=false;
            Destroy(clip,4);
#else
            yield break;
#endif
        }
        void CancelEcho(){
#if UNITY_IOS && !UNITY_EDITOR
            if(recording)Microphone.End(null);
#endif
            recording=false;
        }
        void Prepare(){
            introduced=true;cursor=amount=0;bad=-1;reveal=false;
            puzzle=trail.Challenge;
            var target=trail.Target;
            if(puzzle==1 && (!target.answer.Contains(" ")||target.answer.Split(' ').Length>6))
                target=trail.pool.Where(c=>c.answer.Contains(" ")&&c.answer.Split(' ').Length<=6).OrderBy(c=>trail.rng.Next()).FirstOrDefault()??target;
            if(puzzle==2 && target.Kind!=2)
                target=trail.pool.Where(c=>c.Kind==2).OrderBy(c=>trail.rng.Next()).FirstOrDefault()??target;
            if(puzzle==2 && target.Kind!=2 && deck.code=="sw"){
                string[] numerals={"moja","mbili","tatu","nne","tano","sita","saba","nane","tisa","kumi"};
                int index=trail.rng.Next(numerals.Length);
                target=new Card{answer=numerals[index],prompt=(index+1).ToString()};
            }
            studyCard=target;instruction=target.prompt;
            pieces=target.answer.Split(new[]{' '},StringSplitOptions.RemoveEmptyEntries);
            if(puzzle==1 && (pieces.Length<2||pieces.Length>6))puzzle=0;
            if(puzzle==2 && (!int.TryParse(target.prompt,out var n)||n<1||n>10))puzzle=0;
            if(puzzle==1)expected=pieces;
            else if(puzzle==6 && (deck.code=="ln"||deck.code=="sw")){
                shopping=Market();expected=shopping.Take(3).Select(c=>c.answer).ToArray();
                pieces=shopping.Select(c=>c.answer).ToArray();reveal=true;
            }
            else if(puzzle==4||puzzle==6){
                puzzle=4;
                expected=trail.Memory;
                pieces=expected;
                reveal=true;
            }else{
                var others=trail.pool.Where(c=>c.Id!=target.Id && !string.Equals(c.prompt.Trim(),target.prompt.Trim(),StringComparison.OrdinalIgnoreCase)).OrderBy(c=>trail.rng.Next()).Take(2);
                pieces=new[]{target.answer}.Concat(others.Select(c=>c.answer)).ToArray();
                expected=new[]{target.answer};
            }
            order=Enumerable.Range(0,pieces.Length).OrderBy(i=>trail.rng.Next()).ToArray();
            if(order.Length>1 && order.SequenceEqual(Enumerable.Range(0,pieces.Length)))Array.Reverse(order);
            used=new bool[pieces.Length];
            if(puzzle==0||puzzle==7)Say(true);
            if(puzzle==2&&!deck.quiet)Listen(target);
        }
        void ContinueRun(){
            CancelEcho();Stop();trail.ChallengeDone=true;dragging=false;resumeAt=time+.85f;Play("coin",.35f);
        }
        // Prepare owns the one shuffle for this mission. Repainting the panel
        // or looking back at the list must never change the shopping basket.
        void PickMarketItem(int k){
            if(reveal || cursor>=expected.Length || used[k])return;
            if(pieces[k]!=expected[cursor]){
                bad=k;Cue("miss");return;
            }
            used[k]=true;bad=-1;cursor++;
            if(cursor==expected.Length)ContinueRun();
            else Play("coin",.32f);
        }
        void MarketPanel(float y){
            if(reveal){
                Line(y+55,L("Learn these 3 words. Then tap each word when asked.",
                            "Retiens ces 3 mots. Puis touche chaque mot demandé."),17,56);
                for(int i=0;i<expected.Length;i++){
                    var card=shopping[i];
                    var row=new Rect(28,y+122+i*73,W-56,60);
                    if(Button(row,(i+1)+"   "+card.answer+"  •  "+card.prompt,
                              i<cursor?leaf:track,cream,18))Listen(card);
                }
                if(Bar(y+378,cursor==0?L("Start shopping","Commencer les courses"):
                       L("Continue shopping","Continuer les courses"),true,56)){
                    Stop();reveal=false;bad=-1;
                }
                return;
            }
            float w=(W-68)/3;
            for(int i=0;i<3;i++)Block(new Rect(28+i*(w+6),y+59,w,7),i<cursor?aqua:i==cursor?gold:track,3);
            Line(y+74,L("Item ","Article ")+(cursor+1)+L(" of 3"," sur 3"),16,26);
            Line(y+100,L("Tap the word for ","Touche le mot pour « ")+shopping[cursor].prompt+
                 L(""," »"),21,54,true);
            for(int i=0;i<order.Length;i++){
                int k=order[i];
                var row=new Rect(28,y+162+54*i,W-56,44);
                if(used[k]){
                    Block(row,leaf,15);
                    Text(row,pieces[k]+"  •  "+shopping[k].prompt,16,cream,true);
                }else if(Button(row,pieces[k],bad==k?Sculpt.Paint(0xa53544):track,cream,19)){
                    PickMarketItem(k);return;
                }
            }
            if(bad>=0)Line(y+374,L("Try ","Essaie « ")+expected[cursor]+L(""," »"),17,35,true);
            if(Bar(y+412,L("Review list","Revoir la liste"),false,44))reveal=true;
        }
        void Lesson(){
            float y=H*.5f-233;
            Block(new Rect(12,y,W-24,478),midnight,26);
            Line(y+12,Local(tasks[puzzle]),24,38,true);
            if(puzzle==6){MarketPanel(y);return;}
            if(puzzle==7){
                Line(y+58,trail.Target.answer,29,75);
                Line(y+135,trail.Target.prompt,20,55,true);
                if(CanHear&&Bar(y+201,L("Listen","Écouter")))Say(false);
#if UNITY_IOS && !UNITY_EDITOR
                if(Bar(y+258,recording?L("Listening…","Enregistrement…"):L("Record & listen  •  3 s","Enregistrer et écouter  •  3 s"))&&!recording)StartCoroutine(Echo());
                Line(y+316,L("Optional. Played on this phone, then discarded.","Facultatif. Écoute locale, puis suppression."),15,48);
#endif
                if(Bar(y+391,L("Continue to the gate","Vers la porte"),true))ContinueRun();
                return;
            }
            if(puzzle==2){
                Line(y+55,studyCard.answer,28,55);
                Line(y+110,L("Tap the right number of gems","Touche le bon nombre de gemmes"),17,55);
                for(int j=0;j<10;j++){
                    float w=(W-50)/5;
                    if(Button(new Rect(28+j%5*w,y+178+j/5*63,w-6,54),j<amount?"•":"+",j<amount?gold:track,j<amount?ink:aqua,24)){amount=j<amount?j:j+1;bad=-1;}
                }
                Line(y+308,bad<0?amount.ToString():studyCard.answer+" = "+instruction,22);
                if(Bar(y+384,L("Check","Vérifier"),true)){
                    if(amount==int.Parse(instruction))ContinueRun();else{bad=1;Cue("miss");}
                }
                return;
            }
            if(reveal){
                Line(y+57,L("Remember the order","Retiens cet ordre"),18);
                for(int i=0;i<expected.Length;i++){
                    var card=trail.pool.Find(c=>c.answer==expected[i]);
                    if(Bar(y+122+i*75,(i+1)+"   "+card.answer+"  •  "+card.prompt,false,62))Listen(card);
                }
                if(Bar(y+390,L("Ready","Prêt"),true))reveal=false;
                return;
            }
            string question=puzzle==4?(cursor+1)+" / "+expected.Length:
                puzzle==5?L("Help Kapi ask for","Aide Kapi à dire")+"\n"+instruction:
                puzzle==0&&CanHear&&!deck.quiet?L("Which word did you hear?","Qu’as-tu entendu ?"):instruction;
            Line(y+52,question,20,72);
            if(puzzle==3)Line(y+119,L("Choose the sign with this meaning","Choisis le bon panneau"),16);
            else if(puzzle==4){if(Bar(y+125,L("Show the list","Revoir la liste"),false,42))reveal=true;}
            else if(puzzle==1)Line(y+120,string.Join(" ",expected.Take(cursor)),17,44,true);
            else if(CanHear && Bar(y+124,L("Listen","Écouter"),false,44))Say(false);
            float step=Mathf.Min(68,264f/pieces.Length);
            for(int i=0;i<order.Length;i++){
                int k=order[i];
                if(used[k])continue;
                if(Button(new Rect(28,y+181+step*i,W-56,step-6),(puzzle==3?(i==0?"<   ":i==order.Length-1?"   ":"^   "):"")+pieces[k]+(puzzle==3&&i==order.Length-1?"   >":""),bad==k?Sculpt.Paint(0xa53544):track,cream,18)){
                    if(pieces[k]!=expected[cursor]){bad=k;Cue("miss");continue;}
                    used[k]=true;cursor++;bad=-1;Play("coin",.32f);
                    if(cursor==expected.Length){
                        ContinueRun();
                        if(puzzle==3)trail.Move(i==0?-1:i==order.Length-1?1:0,0);
                        return;
                    }
                }
            }
            if(bad>=0)Line(y+435,L("Look for ","Cherche ")+expected[cursor],16,35,true);
        }
    }
}
