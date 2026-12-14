using UnityEngine;
using static UnityEngine.Mathf;
using static UnityEngine.Vector3;
namespace Congolingo.Ituri {
    internal sealed partial class Expedition {
        readonly Material mine=new Material(Resources.Load<Shader>("Katanga"));
        readonly Transform[] wheels=new Transform[4];
        const float Gauge=.515f;
        Transform Trolley(Transform parent){
            const int iron=0x313139, copper=0xc26030, trim=0xeba354;
            Box(V(0,.404f,0),1.35f,.106f,1.72f,iron);
            for(int i=-1;i<=1;i+=2){
                var v=right*i;
                Box(v*.64f+up*.50f,.086f,.44f,1.7f,copper);
                Box(v*.64f+up*.935f,.14f,.075f,1.81f,trim);
                Box(v*.64f+up*.52f,.14f,.085f,1.81f,iron);
                Box(forward*(i*.82f)+up*.50f,1.25f,.37f,.074f,0x994429);
                Box(forward*(i*.82f)+up*.85f,1.39f,.07f,.116f,trim);
                for(int j=-1;j<=1;j++){
                    Box(v*.69f+up*.57f+forward*(j*.775f),.048f,.36f,.092f,iron);
                    Box(V(j*.53f,.5f,i*.867f),.103f,.35f,.045f,iron);
                    for(int k=0;k<2;k++)s.Oval(V(j*.53f,.57f+k*.21f,i*.899f),one*.029f,trim,6,4);
                }
                s.Tube(V(-.65f,.224f,i*.56f),V(.65f,.224f,i*.56f),.067f,.067f,iron);
                Box(V(i*.41f,.36f,-.93f),.23f,.13f,.14f,iron);
                Box(V(i*.41f,.39f,-1.005f),.13f,.07f,.016f,0xff5409);
            }
            Box(V(0,.54f,-.86f),.38f,.28f,.05f,0x342928);
            for(int i=-1;i<=1;i+=2){
                var a=V(i*.14f,.76f,-.897f);
                s.Tube(a,V(0,.60f,-.897f),.027f,.027f,trim,6);
            }
            var trolley=s.Finish(parent,"Katanga ore tram",mine);
            for(int i=0;i<4;i++){
                var dir=right*(i%2==0?1:-1);
                void Disc(float start,float end,float r,int color){
                    s.Tube(dir*start,dir*end,r,r,color,16);
                    for(int j=0;j<16;j++){
                        Vector3 Rim(int k)=>dir*end+r*V(0,Cos(k*PI/8),Sin(k*PI/8));
                        s.Triangle(dir*end,Rim(j),Rim(j+1),color);
                    }
                }
                Disc(-.08f,-.056f,.249f,iron);
                Disc(-.056f,.09f,.224f,0x666365);
                Disc(.09f,.094f,.187f,iron);
                Disc(.094f,.14f,.073f,trim);
                for(int j=0;j<6;j++)s.Tube(dir*.097f,dir*.097f+V(0,.17f*Cos(j*PI/3),.17f*Sin(j*PI/3)),.021f,.016f,0x896248,5);
                wheels[i]=s.Finish(trolley,"Flanged wheel",mine,dir*Gauge+V(0,.224f,i<2?-.56f:.56f));
            }
            return trolley;
        }
        void Mine(int index,bool fine){
            var rng=new System.Random(901+index);
            float R(float a,float b)=>Lerp(a,b,(float)rng.NextDouble());
            const int dark=0x392720, pine=0x995933, steel=0x9c9da0;
            int slices=fine?60:30;
            // Every ring has the same boundary samples as its neighbour, including the 75 m wrap.
            Vector3 Vault(float u,float v){
                float a=Lerp(-.21f,PI+.21f,u),z=v*15,phase=(index+v)*PI*.4f;
                float band=Sin(a*17+2*Sin(phase*4))*.24f+Cos(a*33+phase*9)*.11f;
                float crag=PerlinNoise(14+u*32+Cos(phase)*8,11+Sin(phase)*8);
                float r=4.32f+crag*1.52f+band+1.45f*(1+Cos(phase*2))*Max(0,Sin(a*3+.6f));
                return V(Cos(a)*r,Sin(a)*(r+1.8f+1.36f*Sin(phase*3))+.24f,z);
            }
            s.Sheet(fine?68:36,slices,Vault,(u,v)=>0x82756c,false,1);
            s.Sheet(12,30,(u,v)=>V(u*14-7,-.214f,v*15),(u,v)=>0x706866,false,2);
            for(int lane=-1;lane<=1;lane++){
                float x=lane*Trail.LaneWidth;
                for(int j=0;j<25;j++){
                    float z=.3f+j*.6f;
                    Box(V(x,-.256f,z),1.55f,.128f,.216f,j%3==0?0x744733:0x593b2c);
                    for(int side=-1;side<=1;side+=2){
                        var at=V(x+side*Gauge,-.128f,z);
                        Box(at,.243f,.028f,.165f,0x483534);
                        if(fine)Box(at+right*(side*.094f),.052f,.053f,.054f,steel);
                    }
                }
                if(fine){
                    var gravel=new System.Random(375+index*3+lane);
                    for(int j=0;j<25;j++)for(int k=0;k<12;k++){
                        float gx=x-.82f+.146f*k+(float)gravel.NextDouble()*.06f;
                        float gz=.6f*j+(float)gravel.NextDouble()*.26f-.13f;
                        float r=.034f+.041f*(float)gravel.NextDouble();
                        s.Oval(V(gx,-.22f,gz),V(r,r*.84f,r*1.22f),k%3==0?0x4e4944:0x736457,5,3);
                    }
                }
                for(int side=-1;side<=1;side+=2){
                    float track=x+side*Gauge;
                    for(int j=0;j<30;j++){
                        float z=j*.5f;
                        Box(V(track,-.104f,z+.25f),.046f,.074f,.5f,0x824628);
                        Box(V(track,-.042f,z+.25f),.105f,.042f,.5f,0x615858);
                        var a=V(track-.053f,.001f,z);
                        s.Patch(a,a+forward*.5f,a+forward*.5f+right*.106f,a+right*.106f,0xbebfc3,3);
                    }
                }
            }
            for(int side=-1;side<=1;side+=2){
                Vector3 P(float x,float y,float z)=>V(side*x,y,z);
                // Clip each hanging cable to this section so it never disappears during recycling.
                for(int k=0;k<2;k++){
                    Vector3 Wire(float z){
                        float t=Repeat(z-2.5f,7.5f)/7.5f;
                        return P(3.28f,3.74f+k*.145f-1.72f*t*(1-t),z);
                    }
                    for(int j=0;j<30;j++)s.Tube(Wire(.5f*j),Wire(.5f*j+.5f),.039f,.039f,dark,5);
                }
                for(int j=0;j<2;j++){
                    float z=2.5f+j*7.5f;
                    Box(P(3.56f,-.27f,z),.31f,5.23f,.34f,pine);
                    Box(P(3.56f,-.24f,z),.4f,.7f,.44f,0x413839);
                    Box(P(3.56f,3.41f,z),.34f,.21f,.38f,0x464343);
                    s.Tube(P(3.56f,3.48f,z),P(2.17f,4.93f,z),.182f,.178f,pine,8);
                    if(side==1)Box(V(0,4.84f,z),8.08f,.37f,.39f,pine);
                    Box(P(3.56f,4.74f,z),.46f,.51f,.43f,0x413832);
                    Box(P(3.48f,3.66f,z),.6f,.12f,.27f,0x574643);
                    for(int k=0;k<2;k++)
                        s.Tube(P(3.56f,4.86f+.22f*k,z-.21f),P(3.56f,4.86f+.22f*k,z-.26f),.064f,.064f,steel,6);
                    if(side!=(j==0?1:-1))continue;
                    Box(P(3.33f,3.12f,z),.68f,.079f,.09f,dark);
                    var lamp=P(3.07f,2.72f,z);
                    s.Tube(lamp+up*.19f,lamp+up*.44f,.052f,.052f,dark);
                    s.Tube(lamp+up*.16f,lamp+up*.31f,.244f,.083f,0xb4702f,10);
                    s.Tube(lamp-up*.22f,lamp-up*.16f,.168f,.168f,dark);
                    s.Oval(lamp,V(.124f,.197f,.124f),0xffda82,12,7,0,false,4);
                    for(int k=0;k<6;k++){
                        var b=lamp+V(.148f*Cos(k*PI/3),0,.148f*Sin(k*PI/3));
                        s.Tube(b-up*.18f,b+up*.18f,.012f,.012f,dark,5);
                    }
                }
                for(int j=0;j<(fine?120:54);j++){
                    float z=R(0,15),r=R(.09f,.61f),x=R(3.24f,5.7f);
                    if(j%3==0){r*=.22f;x=R(2.68f,3.22f);}
                    s.Oval(P(x,-.22f,z),V(r,r*R(.63f,2.4f),r*.86f),j%6==1?0x22736b:0x69594c,6,4,R(-23,23),false,1);
                }
                for(int j=0;j<24;j++){
                    float z=R(0,15),x=R(3.97f,4.89f),h=R(.58f,2.3f);
                    s.Limb(P(x,-.39f,z),P(x,.46f*h,z),P(x-.32f,h,z+.21f),R(.26f,.73f),.046f,j%5==0?0x218676:0x847366,7,4,1);
                }
            }
            region[index]=s.Finish(sections[index],"Katanga gallery",mine);
            region[index].GetComponent<Renderer>().shadowCastingMode=UnityEngine.Rendering.ShadowCastingMode.Off;
        }
    }
}
