using UnityEngine;
using static UnityEngine.Mathf;
using static UnityEngine.Vector3;

namespace Congolingo.Ituri {
    internal sealed partial class Expedition {
        Material plain, spray;
        Transform park, dust;
        // The terrain tiles meet at zero elevation along both ends and through the play lanes.
        void Grassland(int index,bool fine){
            var rng=new System.Random(6019+index);
            float R(float a,float b)=>Lerp(a,b,(float)rng.NextDouble());
            float Ground(float x,float z)=>index==1 && x>0 ? 0 :SmoothStep(0,1,InverseLerp(3,13,Abs(x)))*
                (1.2f+.74f*Sin(x*.43f+index))*Pow(Sin(PI*z/15),2);
            s.Sheet(64,30,(u,v)=>V(64*u-32,Ground(64*u-32,15*v),v*15),(u,v)=>0xffffff,false,1);
            int[] stems={0xc59b48,0xa5a243,0xd6b658,0x88903e,0xbc792f,0x899b4a};
            for(int side=-1;side<=1;side+=2){
                for(int j=0;j<(fine?700:345);j++){
                    float x=side*(3.03f+Pow(R(0,1),1.75f)*11),z=R(0,15);
                    var root=V(x,Ground(x,z)-.055f,z);
                    float size=R(.35f,1.3f)*Min(1,Abs(x)-2.56f);
                    if(index==1&&side>0&&x<8.8f&&z>2.6f&&z<13.5f)size*=.21f;
                    int col=stems[rng.Next(stems.Length)];
                    for(int i=0;i<(fine?6:4);i++){
                        float a=R(0,PI*2);
                        var axis=V(Cos(a),0,Sin(a));
                        var b=root+axis*R(.02f,.19f);
                        var w=V(-axis.z,0,axis.x)*R(.019f,.062f);
                        var tip=b+size*(axis*R(.14f,.56f)+up*R(.5f,1.18f));
                        var mid=Lerp(b,tip,.54f)+up*.09f*size;
                        s.Patch(b-w,mid-w*.69f,mid+w*.69f,b+w,col,2,0,0,1,.5f);
                        s.Patch(mid-w*.69f,tip,tip+w*.012f,mid+w*.69f,col,2,0,.5f,1,1);
                    }
                }
                for(int i=0;i<65;i++){
                    float x=side*R(.35f,5.2f),z=R(0,15),r=R(.025f,.113f);
                    s.Oval(V(x,Ground(x,z),z),V(r,.42f*r,r*.73f),i%2==0?0x886041:0xc4986b,5,3,0,false,3);
                }
                for(int i=0;i<6;i++){
                    float x=side*R(5.6f,16),z=R(0,15);
                    if(index==1&&side>0)x+=6;
                    s.Oval(V(x,Ground(x,z)-.19f,z),V(R(.7f,2.2f),R(.68f,1.9f),R(.68f,1.68f)),0x8d6344,9,6,R(-17,17),false,3);
                }
                // A forked trunk carries spreading crowns of overlapping, windblown sprays.
                for(int i=0;i<3;i++){
                    float x=side*(i==0?R(5.5f,9.1f):R(12,22)),z=R(2,13);
                    if(index==1&&side>0)x+=6;
                    float h=R(4.4f,8.2f),spread=R(.42f,.77f)*h;
                    var p=V(x,Ground(x,z)-.22f,z);
                    var fork=p+V(R(-.66f,.66f),h*R(.32f,.49f),R(-.5f,.5f));
                    s.Limb(p,p+V(R(-.42f,.42f),h*.24f,.19f),fork,.34f,.17f,0x503526,9,5,3);
                    for(int j=0;j<6;j++){
                        float a=j*2.4f+R(-.18f,.18f);
                        var dir=V(Cos(a),0,Sin(a));
                        float radius=R(.39f,.91f)*spread;
                        var elbow=fork+dir*radius*.63f+up*h*R(.15f,.32f);
                        s.Limb(fork,fork+dir*.42f+up*.83f,elbow,.128f,.061f,0x4a3326,6,4,3);
                        for(int k=-1;k<=1;k++){
                            var tip=elbow+dir*radius*R(.15f,.52f)+V(-dir.z*k,R(.46f,1.53f),dir.x*k);
                            s.Limb(elbow,elbow+dir*.47f+up*.29f,tip,.066f,.018f,0x492b1a,5,3,3);
                            for(int l=0;l<(fine&&i==0?13:7);l++){
                                float angle=l*2.4f+R(-.14f,.14f);
                                var axis=V(Cos(angle),R(-.28f,.87f),Sin(angle)).normalized;
                                var width=V(-axis.z,R(-.68f,.68f),axis.x).normalized*R(.92f,1.57f);
                                var end=tip+axis*R(1.35f,2.28f);
                                int tint=axis.y>.42f?0xb2be86:axis.y>0?0x8a975c:0x525f3b;
                                s.Patch(tip-width,end-width,end+width,tip+width,tint,4);
                            }
                        }
                    }
                }
            }
            region[index]=s.Finish(sections[index],"Kundelungu grassland",plain);
            if(!fine)region[index].GetComponent<Renderer>().shadowCastingMode=UnityEngine.Rendering.ShadowCastingMode.Off;
        }
        void Lofoi(){
            // Stepped escarpment and a recessed gorge behind the spray.
            for(int j=0;j<3;j++){
                int row=j;
                s.Sheet(352,74,(u,v)=>{
                    float x=156*u-78;
                    float top=17+7*row+6*Sin(x*.088f+row*3)+3*PerlinNoise(u*21,row+.1f);
                    if(row==0)top=21+4*Sin((x-9)*.105f)+5*PerlinNoise(u*15,.8f);
                    float cut=SmoothStep(0,1,InverseLerp(2.4f,7,Abs(x-8.4f)));
                    float lip=2.8f*PerlinNoise(x*.51f+81,v*3)+.13f*Sin(v*72+x*.08f);
                    lip-=cut*(10*PerlinNoise(51+x*.18f,v*2)+3.4f*PerlinNoise(30+x*.8f,v*9));
                    top+=cut*(3*PerlinNoise(59+x*.38f,row+.1f)-2.8f);
                    float z=78+row*21-12*Cos(.123f*x+1.9f)+lip-29*Pow(1-v,3);
                    return V(x,Lerp(-3,top,v),z);
                },(u,v)=>row==0?0x9d6648:0x526359,false,5);
            }
            // Separate channels break apart into narrow white ribbons as they drop.
            for(int j=0;j<11;j++){
                int ribbon=j;
                s.Sheet(6,50,(u,v)=>{
                    float x=6.3f+ribbon*.39f+(u-.5f)*(.46f+.71f*v*v)+1.12f*v*Sin(ribbon)+2.25f*v*v+.41f*v*Sin(15*v+ribbon);
                    float y=21.05f+4*Sin((x-9)*.105f)+5*PerlinNoise((x+78)/156*15,.8f);
                    return V(x,y-v*y,89.2f-10.8f*Sqrt(v)-18*Pow(v,3)-.31f*Sin(ribbon));
                },(u,v)=>0xffffff,false,6);
            }
            var trees=new System.Random(804);
            for(int j=0;j<510;j++){
                float x=(float)trees.NextDouble()*88-44;
                float z=49+(float)trees.NextDouble()*11;
                float h=.85f+4.7f*PerlinNoise(9+x*.19f,z*.09f)+Min(8,.28f*Abs(x-8));
                var p=V(x,h*(float)trees.NextDouble()-.71f,z);
                s.Oval(p,V(2.35f,1.32f,2.1f),j%2==0?0x304e2c:0x586d28,7,5,0,false,7);
                for(int k=-1;k<=1;k++){
                    var crown=p+V(k*1.92f,3.1f+.6f*Sin(j*5+k),.37f*k);
                    var w=V(2.95f,.34f*k,1.15f*Sin(j));
                    s.Patch(p-w,crown-w,crown+w,p+w,j%2==0?0x758057:0x666c46,13);
                }
            }
            var ridge=s.Finish(park,"Lofoi escarpment",plain);
            ridge.GetComponent<Renderer>().shadowCastingMode=UnityEngine.Rendering.ShadowCastingMode.Off;
            for(int j=0;j<16;j++){
                var p=V(9+Sin(3.7f*j)*5,5.6f+Cos(j)*2,58+j*.27f);
                s.Patch(p-right*6-up*3,p-right*6+up*5,p+right*6+up*5,p+right*6-up*3,0xe5f2ef,1);
            }
            s.Finish(park,"Drifting waterfall mist",spray);
            for(int j=0;j<24;j++){
                int side=j%2==0?1:-1;
                var p=V(side*(1.24f+.68f*Sin(j*4)),.42f+.27f*Cos(j),1.3f*Sin(j*.78f));
                s.Patch(p-right*1.56f-up,p-right*1.56f+up,p+right*1.56f+up,p+right*1.56f-up,0xdb9656,2);
            }
            dust=s.Finish(park,"Windblown dust",spray);
        }
        readonly Transform[] herd=new Transform[2];
        readonly Transform[,] thigh=new Transform[2,4],shin=new Transform[2,4];
        void Antelope(int id){
            const int coat=0xb3622f, dark=0x35211a, cream=0xffe1ae;
            s.Oval(zero,V(.26f,.32f,.73f),coat,14,9);
            s.Oval(V(0,-.15f,-.1f),V(.222f,.193f,.57f),cream);
            s.Oval(V(0,.015f,-.56f),V(.205f,.237f,.2f),cream);
            s.Limb(V(0,.14f,-.57f),V(0,.21f,-.86f),V(0,-.13f,-.86f),.052f,.032f,dark);
            s.Limb(V(0,.02f,.41f),V(0,.21f,.63f),V(0,.66f,.86f),.235f,.122f,coat);
            s.Oval(V(0,.68f,.93f),V(.151f,.158f,.27f),coat,10,7,18);
            s.Oval(V(0,.593f,1.15f),V(.092f,.076f,.084f),dark);
            for(int k=-1;k<=1;k+=2){
                s.Oval(V(k*.127f,.721f,.992f),one*.034f,dark,6,4);
                s.Limb(V(.071f*k,.77f,.87f),V(k*.18f,.94f,.84f),V(k*.32f,1,.8f),.063f,.009f,coat);
                s.Limb(V(.064f*k,.77f,.95f),V(.17f*k,1.21f,.82f),V(.21f*k,1.32f,.5f),.048f,.004f,dark);
            }
            var body=herd[id]=s.Finish(park,"Antelope",plain);
            for(int j=0;j<4;j++){
                float dir=j<2?1:-1;
                s.Limb(zero,V(0,-.21f,-.04f*dir),down*.47f,.135f,.047f,coat,6,3);
                thigh[id,j]=s.Finish(body,"Upper leg",plain,V(j%2==0?.149f:-.149f,0,.425f*dir));
                s.Limb(zero,down*.26f,down*.49f,.053f,.029f,coat,6,3);
                s.Oval(down*.496f,V(.05f,.067f,.065f),dark,6,4);
                shin[id,j]=s.Finish(thigh[id,j],"Lower leg",plain,down*.47f);
            }
        }
        void Gallop(Trail run){
            // A rolling start before the chase keeps the herd in the verges, outside all hit boxes.
            for(int i=0;i<herd.Length;i++){
                var body=herd[i];
                bool show=!run.Scouting&&run.Remaining<71&&run.Remaining>6;
                body.gameObject.SetActive(show);
                if(!show)continue;
                float d=run.Distance;
                float a=d*1.49f+2.1f*i;
                float z=7.1f+2.4f*i+.134f*(run.Remaining-31)+Max(0,run.Remaining-46)*1.75f;
                float side=i==0?-1:1;
                float x=side*(3.07f+.12f*Sin(.6f*d+i)+Max(0,21-run.Remaining)*.89f);
                body.localPosition=V(x,.986f+.088f*Cos(a)+.044f*Cos(2*a),z);
                body.localRotation=Quaternion.Euler(6*Sin(a),side*SmoothStep(0,49,(21-run.Remaining)/7),0);
                for(int j=0;j<4;j++){
                    float sign=j<2?1:-1,phase=a+(j%2)*.79f+(j<2?0:PI*.93f);
                    float bend=sign*(13+47*Max(0,Sin(phase)));
                    thigh[i,j].localRotation=Quaternion.Euler(37*Cos(phase)-bend*.48f,0,0);
                    shin[i,j].localRotation=Quaternion.Euler(bend,0,0);
                }
            }
        }
        void Savannah(Trail run,float t){
            if(run.World!=8){
                if(park)park.gameObject.SetActive(false);
                return;
            }
            if(!park){
                park=Sculpt.Node(scene,"Kundelungu");
                plain=new Material(Resources.Load<Shader>("Kundelungu"));
                spray=new Material(Resources.Load<Shader>("LofoiMist"));
                Lofoi();Elephant(false);Elephant(true);Antelope(0);Antelope(1);
            }
            park.gameObject.SetActive(true);
            plain.SetFloat("_HerdZ",sections[1].localPosition.z);
            elephants[0].localPosition=V(5.61f,-.012f,sections[1].localPosition.z+6.9f);
            elephants[1].localPosition=V(3.89f,-.008f,sections[1].localPosition.z+11.72f);
            Gallop(run);
            plain.SetFloat("_SeasonTime",t);
            spray.SetFloat("_SeasonTime",t);
            spray.SetFloat("_Gust",run.Envelope);
            dust.gameObject.SetActive(run.InCrossing);
            dust.localPosition=V(run.X*.94f,0,-2.53f+run.Envelope*1.31f);
        }
    }
}
