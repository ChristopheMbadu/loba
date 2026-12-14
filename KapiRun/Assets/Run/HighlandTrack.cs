using UnityEngine;
using static UnityEngine.Mathf;
using static UnityEngine.Vector3;
namespace Congolingo.Ituri {
    internal sealed partial class Expedition {
        readonly Highland skyline;
        // Cliffs and shelves use the same periodic profile on both sides of each 15 m seam.
        static float Waves(float z,int sign){
            float a=2*PI*z/75;
            return .49f*Sin(2*a+sign*1.1f)+.27f*Sin(5*a+sign*3)+.18f*Cos(9*a)+.06f*Sin(19*a);
        }
        void RidgeTrack(bool hot,int index,bool detailed){
            var rng=new System.Random(410+index*8+(hot?57:0));
            float R(float a,float b)=>Lerp(a,b,(float)rng.NextDouble());
            float origin=index*15;
            int count=detailed?60:36;
            void Basalt(Vector3 p,float radius,float rise,int color){
                float skew=R(-.27f,.27f),angle=R(0,PI);
                s.Sheet(8,4,(u,v)=>{
                    float a=angle+u*2*PI;
                    float width=radius*(1-.4f*v+.18f*Sin(3*a)+.12f*Sin(a*5+v*4));
                    if(v>=1)width=0;
                    return p+V(width*Cos(a)+skew*radius*v,rise*(v+.16f*Sin(2*a+1)*Sin(v*PI)),width*Sin(a));
                },(u,v)=>color,false,11);
            }
            // The playable surface stays level across the entire three-lane collision envelope.
            for(int j=0;j<(hot?30:48);j++){
                float step=15f/(hot?30:48),z=step*j;
                float r=hot?3.35f:3.01f+R(0,.17f);
                float end=z+step-(hot?0:.012f);
                s.Patch(V(-r,0,z),V(-r,0,end),V(r,0,end),V(r,0,z),hot?0x51474a:j%4==0?0x935535:0x794129,hot?1:4);
                if(!hot){
                    s.Quad(V(-r,-.096f,end),V(-r,0,end),V(r,0,end),V(r,-.096f,end),0x301912);
                    s.Quad(V(-r,-.097f,z),V(-r,-.097f,z+step),V(r,-.097f,z+step),V(r,-.097f,z),0x261915);
                    for(int k=-1;k<=1;k+=2){
                        s.Tube(V(k*2.9f,-.12f,z),V(k*2.9f,-.12f,z+step),.12f,.12f,Timber,6);
                        if(j%3==0)s.Oval(V(k*2.78f,.009f,z+.15f),V(.046f,.017f,.046f),0x35231b,5,3);
                    }
                }
            }
            for(int sign=-1;sign<=1;sign+=2){
                Vector3 P(float x,float y,float z)=>V(x*sign,y,z);
                float Gap(float z)=>Waves(z+origin,sign);
                float edge=hot?3.28f:3.05f;
                // Lava pools and river far below the suspension bridge.
                s.Sheet(6,count,(u,v)=>P(Lerp(edge,24,u),hot?-.34f:-5.2f,v*15),(u,v)=>hot?0xff5922:0x145664,false,10);
                s.Sheet(1,count,(u,v)=>P(edge+.04f*u,-.01f-u*(hot?.55f:.17f),15*v),(u,v)=>hot?0x321f28:0x542412,false,11);
                Vector3 Bluff(float u,float v){
                    float z=v*15,a=z+origin,b=Gap(z);
                    float h=(hot?3.9f:5.8f)+b*(hot?5.2f:6.8f);
                    float r=(hot?5.2f:6.7f)+2*(1-b)+u*u*10;
                    float phase=2*PI*a/75;
                    float shelf=PerlinNoise(Cos(phase)*6+11+u*5,Sin(phase)*6+12+sign+u*2)-.5f;
                    float rib=Abs(Sin(phase*21+Sin(phase*5)+u*2.5f));
                    return P(r+rib*.62f+shelf*.91f,(hot?-1.4f:-6)+h*(1-Exp(-u*6))+u*(hot?4:7)+shelf*2.3f+rib*.5f,z);
                }
                s.Sheet(detailed?24:12,count,Bluff,(u,v)=>hot?0x51414c:0x3d5836,sign<0,11);
                for(int j=0;j<(detailed?48:20);j++){
                    float z=R(0,15),x=R(3.6f,6.8f);
                    if(hot){
                        Basalt(P(x,-.56f,z),R(.18f,.79f),R(.35f,1.4f),j%2==0?0x432832:0x2a2433);
                        Basalt(P(R(2.94f,3.31f),-.094f,z),R(.075f,.24f),R(.12f,.36f),0x493038);
                    }
                    var pt=Bluff(R(.07f,.45f),z/15);
                    Basalt(pt-up*.55f,R(.46f,1.36f),R(.92f,3.1f),hot?0x593a3a:0x3e5735);
                }
                if(hot)continue;
                // Lashed timber pylons, compact hand ropes, hanging cable and vertical stays.
                for(int j=0;j<6;j++){
                    float z=j*2.5f;
                    var basePt=P(3.03f,0,z);
                    bool tower=j==0&&(index==0||index==2||index==4);
                    float high=tower?6.21f:1.09f;
                    s.Limb(basePt-up*.6f,basePt+up*high*.5f,basePt+up*high,tower?.17f:.082f,tower?.15f:.07f,0x59341c,9,3,7);
                    for(int a=0;a<4;a++)s.Tube(basePt+up*(.83f+a*.048f),basePt+up*(.86f+a*.048f),tower?.18f:.096f,tower?.18f:.096f,0xb48953,8);
                    s.Limb(basePt+up*.91f,basePt+up*.69f+forward*1.25f,basePt+up*.91f+forward*2.5f,.052f,.052f,0xb38550);
                    if(tower){
                        var tip=basePt+up*5.99f;
                        s.Tube(tip-up*1.12f,tip+P(-.85f,0,0),.11f,.1f,Timber);
                        if(sign>0)s.Tube(tip,tip+left*6.06f,.16f,.16f,Timber);
                    }
                    if(j==0){
                        float span=index==4?15:30;
                        Vector3 Cable(int k){
                            float t=(k+15*(index%2))/span;
                            return basePt+forward*k+up*(5.99f-14.6f*t*(1-t));
                        }
                        for(int a=0;a<15;a++){
                            s.Tube(Cable(a),Cable(a+1),.046f,.046f,0x795439,6);
                            if(a%2==0)s.Tube(Cable(a),basePt+forward*a,.021f,.021f,0x675034,5);
                        }
                    }
                }
                for(int j=0;j<(detailed?24:11);j++){
                    float z=R(0,15);
                    Vector3 p=Bluff(R(.15f,.54f),z/15);
                    float height=R(1.7f,5f);
                    var crown=p+up*height;
                    s.Limb(p-up*1.4f,p+up*height*.65f,crown,.18f,.04f,0x513822,6,3,7);
                    for(int k=0;k<7;k++){
                        float a=k*2.39f;
                        var tip=crown+V(Cos(a)*1.17f,R(-1.5f,.5f),Sin(a)*1.17f);
                        s.Tube(crown-up*1.65f,tip,.058f,.017f,0x443329,5);
                        var b=right*1.75f+forward*R(-1.2f,1.2f);
                        var h=up*1.53f;
                        s.Patch(tip-b-h,tip-b+h,tip+b+h,tip+b-h,k%2==0?0x7bb847:0x41834a,3);
                        s.Patch(tip-forward-h,tip-forward+h,tip+forward+h,tip+forward-h,0x8aaa4b,3);
                    }
                }
            }
        }
    }
}
