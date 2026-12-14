using UnityEngine;
using static UnityEngine.Mathf;
using static UnityEngine.Vector3;

namespace Congolingo.Ituri {
    internal sealed partial class Expedition {
        Material village;
        Transform valley, skyway, pulley;
        const int BarkBrown=0x54331f, Fibre=0xc48b46;
        // Split leaflets droop away from the central rib. Each crown has its own lean.
        void Palm(Vector3 root,float height,float phase,bool full){
            var crown=root+V(Sin(phase),height,Cos(phase));
            s.Limb(root,root+V(-Sin(phase),height*.55f,.17f),crown,.24f,.127f,BarkBrown,8,10,2);
            int n=full?12:8;
            for(int i=0;i<n;i++){
                float a=phase+i*2.4f;
                var ray=V(Sin(a),0,Cos(a));
                var lateral=V(-ray.z,0,ray.x);
                float reach=Min(4.7f,.58f*height)*(.82f+.18f*Sin(i*7.4f));
                float rise=1.6f+1.21f*Sin(i*4.3f);
                Vector3 Rib(float u)=>crown+ray*reach*u+up*u*(rise*1.85f-u*3.37f);
                int col=i%3==0?0x789433:i%3==1?0x4c7c34:0x356434;
                int count=full?20:11;
                for(int j=0;j<count;j++){
                    float t=(float)j/count,u=(j+1f)/count;
                    var p=Rib(t);var q=Rib(u);
                    s.Patch(p-up*.035f,p+up*.035f,q+up*.024f,q-up*.024f,0x9a982f,3,t,0,u,1);
                    for(int sign=-1;sign<=1;sign+=2){
                        float len=(.2f+.71f*Sin(PI*t))*(.92f+.12f*Sin(j*15+i));
                        var tip=p+len*(lateral*.7f*sign+ray*.65f+down*(.56f+.28f*t));
                        s.Patch(p,tip,tip+(q-p)*.23f,q,col,3,t,0,u,1);
                    }
                }
            }
        }
        void Grove(Vector3 root,float h,float start,bool fine){
            var fork=root+V(.46f,h*.39f,0);
            s.Limb(root,root+up*h*.21f,fork,.52f,.264f,BarkBrown,9,5,2);
            for(int i=0;i<6;i++){
                float a=start+i*2.4f;
                var dir=V(Cos(a),0,Sin(a));
                var elbow=fork+dir*h*.29f+up*h*.27f;
                s.Limb(fork,fork+up*1.23f+dir*.63f,elbow,.184f,.081f,BarkBrown,6,4,2);
                for(int k=-1;k<=1;k++){
                    var end=elbow+dir*1.27f+V(k*dir.z,1.5f+.72f*Sin(i*5+k),-k*dir.x);
                    s.Limb(elbow,elbow+up*.7f,end,.082f,.019f,BarkBrown,5,3,2);
                    for(int j=0;j<(fine?12:6);j++){
                        float b=j*2.4f+a;
                        var tip=end+V(1.73f*Cos(b),.55f+1.36f*Sin(j*3.7f),1.73f*Sin(b));
                        var w=V(-Sin(b),.6f*Sin(j),Cos(b))*1.48f;
                        s.Patch(end-w,tip-w,tip+w,end+w,j%3==0?0x9da45a:0x657e4b,4);
                    }
                }
            }
        }
        void House(Vector3 p,int side,float length,float height,int clay,bool fine){
            var inward=left*side;
            var wall=p+inward*2.08f;
            Box(p,4.16f,height,length,clay);
            Box(p,4.24f,.35f,length+.09f,0x874429);
            Box(wall+inward*.62f,1.6f,.19f,length+.25f,0x966141);
            Box(wall+inward*.052f-forward*.75f, .095f,2.12f,1.17f,0x381e14);
            Box(wall+inward*.108f-forward*.75f+up*.19f,.043f,1.78f,.91f,0x180f0c);
            for(int i=-1;i<=1;i+=2){
                var pane=wall+inward*.071f+forward*(i*(length*.5f-.96f))+up*.99f;
                Box(pane,.11f,.83f,.95f,0x291d16);
                for(int k=-2;k<=2;k++)Box(pane+forward*k*.187f+inward*.065f,.04f,.83f,.045f,BarkBrown);
                Box(pane+down*.082f,.25f,.091f,1.13f,0x743920);
            }
            for(int i=-1;i<=1;i++){
                var b=wall+inward*1.18f+forward*i*(length*.5f-.19f);
                s.Tube(b,b+up*height,.088f,.066f,BarkBrown,7);
                s.Tube(b+up*(height-.72f),b+up*height+inward*(-.72f),.043f,.04f,BarkBrown,6);
            }
            // Four pitched planes with overlapping irregular thatch skirts.
            var ridge=p+up*(height+1.62f);
            float span=length*.5f+.51f;
            Vector3 Eave(int j)=>p+V((j==0||j==3)?-3.59f:3.59f,height-.19f,j<2?-span:span);
            Vector3 Peak(int j)=>ridge+forward*(j<2?-1:1)*(span-2.07f);
            for(int j=0;j<4;j++){
                int next=(j+1)%4;
                var a=Eave(j);var b=Eave(next);var c=Peak(j);var d=Peak(next);
                int bundles=fine?54:25;
                for(int l=0;l<bundles;l++){
                    float u=(float)l/bundles,v=(l+1f)/bundles;
                    var lo=Lerp(a,b,u);var hi=Lerp(a,b,v);
                    float drop=.065f+.091f*Sin(l*31.9f+j);
                    s.Patch(lo,Lerp(c,d,u),Lerp(c,d,v),hi,0xb68041,5,u,0,v,1);
                    s.Patch(lo-up*drop,lo,hi,hi-up*(drop+.044f),0x80512c,5,u,0,v,.07f);
                }
            }
            s.Tube(Peak(0),Peak(2),.116f,.116f,Fibre,7);
        }
        void Basket(Vector3 root,float r,int fruit){
            s.Sheet(16,10,(u,v)=>root+V(Sin(u*PI*2)*(.57f+.48f*v),1.28f*v,Cos(u*PI*2)*(.57f+.48f*v))*r,(u,v)=>Fibre,false,6);
            for(int i=0;i<12;i++){
                float a=i*2.4f,radius=i<8?.72f:.34f;
                var basePoint=root+r*V(radius*Sin(a),i<8?1.26f:1.55f,radius*Cos(a));
                s.Oval(basePoint,r*V(.32f,.32f,.32f),fruit,7,5);
            }
        }
        void Weaver(Vector3 root,int side,int motif){
            int[] dyes={0xaa432a,0x205c51,0x44304d,0x1e475d,0x733128};
            var cross=right*side;
            for(int i=0;i<2;i++){
                var foot=root+cross*i*2.74f;
                s.Tube(foot,foot+up*2.95f,.072f,.053f,BarkBrown,7);
            }
            s.Tube(root+up*2.66f-cross*.15f,root+up*2.66f+cross*2.92f,.066f,.063f,BarkBrown,7);
            for(int j=0;j<2;j++){
                var p=root+cross*(.12f+j*1.32f)+up*2.66f;
                s.Sheet(16,10,(u,v)=>p+cross*u*1.17f+down*(v*(1.57f+.13f*j))+
                    forward*(.06f*Sin(u*16+v*2)+.04f*v),(u,v)=>dyes[(motif+2*j)%5],false,7+(motif+j)%2);
            }
            Basket(root+back*.42f+cross*.37f,.36f,0xe49117);
            Basket(root+back*.53f+cross*1.24f,.45f,0x94a329);
            Basket(root+back*.43f+cross*2.17f,.305f,0xb63819);
        }
        void Hamlet(int index,bool fine){
            var rand=new System.Random(3415+index);
            float R(float a,float b)=>Lerp(a,b,(float)rand.NextDouble());
            s.Sheet(38,30,(u,v)=>V(46*u-23,0,15*v),(u,v)=>0xffffff,false,1);
            int[] walls={0xb95d37,0xd49058,0xe2bc82,0xb56e4c,0xc8884c};
            for(int side=-1;side<=1;side+=2){
                bool open=(index==2&&side>0)||(index==4&&side<0);
                float z=side==1?8.8f:6.19f;
                if(!open)House(V(side*R(7.77f,8.91f),0,z),side,R(6.3f,7.8f),R(2.58f,3.06f),walls[rand.Next(5)],fine);
                if(open||(index==0&&side>0)||(index==3&&side<0))Weaver(V(side*3.68f,0,z-3.35f),side,index);
                if(open)Grove(V(side*6.36f,0,10),8.22f,index,fine);
                for(int j=0;j<3;j++){
                    var pos=V(side*(j==0?R(5.4f,7.5f):R(10,18)),0,j==0?(side==1?1.73f:12.96f):R(1,14));
                    Palm(pos,R(6.1f,10.7f),R(0,6.28f),fine&&j==0);
                }
                Grove(V(side*R(12,17),0,R(1,14)),R(7.2f,12),R(0,6),false);
                for(int j=0;j<(fine?190:99);j++){
                    float x=R(3.05f,13),a=R(0,15);
                    if(x<9&&Abs(a-z)<4.4f&&x>3.42f)continue;
                    var p=V(x*side,-.05f,a);
                    float h=R(.21f,1.47f)*Min(1,x-2.72f);
                    for(int k=0;k<6;k++){
                        float angle=k*2.4f+j;
                        var w=V(-Sin(angle),0,Cos(angle))*h*.127f;
                        var end=p+V(Cos(angle)*.54f,R(.47f,1.23f),Sin(angle)*.54f)*h;
                        var mid=Lerp(p,end,.55f)+up*.17f*h;
                        int color=k%2==0?0x628135:0x327033;
                        s.Patch(p,mid-w,mid+w,p,color,3,0,0,1,.5f);
                        s.Patch(mid-w,end,end,mid+w,color,3,0,.5f,1,1);
                    }
                }
                for(int k=0;k<7;k++){
                    var stem=V(side*R(3.38f,4.62f),0,(side>0?1.05f:12.91f)+R(-.84f,.84f));
                    var head=stem+V(R(-.21f,.21f),R(.63f,1.37f),.11f);
                    s.Tube(stem,head,.024f,.014f,0x658932,5);
                    for(int l=0;l<6;l++){
                        var bud=head+up*.054f*l;
                        s.Limb(bud,bud+up*.047f,bud+V(l%2==0?.085f:-.085f,.16f,.04f),.059f,.004f,l<4?0xd63211:0xff9016,5,2);
                    }
                }
                for(int k=0;k<80;k++){
                    float r=R(.018f,.109f);
                    s.Oval(V(R(2.46f,4.3f)*side,0,R(0,15)),V(r,r*.52f,r*.72f),0x855031,5,3);
                }
            }
            region[index]=s.Finish(sections[index],"Kongo courtyard",village);
            if(!fine)region[index].GetComponent<Renderer>().shadowCastingMode=UnityEngine.Rendering.ShadowCastingMode.Off;
        }
        readonly Transform[] flock=new Transform[4];
        readonly Transform[,] feet=new Transform[4,2];
        void Fowl(int i){
            bool hen=i==0;
            int feather=hen?0x99421e:0xfac459;
            s.Oval(up*.295f,V(.154f,.168f,.225f),feather,12,8,13);
            s.Limb(V(0,.322f,.105f),V(0,.45f,.171f),V(0,.52f,.162f),.115f,.073f,feather);
            s.Oval(V(0,.527f,.174f),V(.082f,.095f,.094f),feather);
            s.Tube(V(0,.5f,.23f),V(0,.484f,.323f),.039f,.003f,0xe4a135,6);
            for(int k=-1;k<=1;k+=2){
                s.Oval(V(k*.073f,.544f,.204f),one*.014f,0x1a1716,6,4);
                s.Oval(V(k*.115f,.31f,-.034f),V(.057f,.107f,.17f),hen?0x75321b:0xe69c30,9,6,18);
            }
            if(hen)for(int j=-2;j<=2;j++){
                s.Oval(V(0,.616f,.17f+.03f*j),V(.021f,.045f,.028f),0xc62012,6,4);
                s.Limb(V(0,.32f,-.15f),V(.035f*j,.45f,-.31f),V(.044f*j,.532f-.042f*Abs(j),-.405f),.049f,.008f,0x35262a,6,4);
            }
            var bird=flock[i]=s.Finish(valley,hen?"Hen":"Chick",village);
            bird.localScale=one*(hen?1.22f:.57f);
            for(int k=0;k<2;k++){
                s.Tube(zero,down*.2f,.018f,.013f,0xd68a22,5);
                s.Tube(down*.19f,down*.19f+forward*.064f,.014f,.006f,0xd68a22,5);
                feet[i,k]=s.Finish(bird,"Foot",village,V((k*2-1)*.052f,.2f,0));
            }
        }
        void Courtyard(float time){
            for(int i=0;i<flock.Length;i++){
                float z=sections[2].localPosition.z+6.3f+i*.44f;
                float away=SmoothStep(0,1,(15-z-i*.43f)/11);
                float walk=4*away*(1-away);
                float step=19*away+i;
                var bird=flock[i];
                bird.localPosition=V(3.24f+.23f*Sin(i*4.5f)+away*2.63f,Abs(Sin(step))*.04f*walk,z+away*.78f);
                bird.localRotation=Quaternion.Euler((1-walk)*8*Sin(time*4+i),Lerp(-155,-286,Min(1,away*4)),0);
                for(int k=0;k<2;k++)feet[i,k].localRotation=Quaternion.Euler(36*(k*2-1)*Sin(step)*walk,0,0);
            }
        }
        void Treetop(Vector3 foot,int side){
            var start=foot+up*5.8f;
            for(int l=0;l<6;l++){
                float a=l*2.4f;
                var dir=V(Sin(a),0,Cos(a));
                var end=start+V(side*1.61f,2.3f+Sin(7*a),0)+dir*2.14f;
                s.Limb(start,start+dir*.5f+up*1.66f,end,.141f,.034f,BarkBrown,6,5,2);
                for(int b=0;b<19;b++){
                    float f=b*2.4f+a;
                    var w=V(-Sin(f),Sin(b)*.49f,Cos(f))*1.56f;
                    var tip=end+V(1.89f*Cos(f),.74f+1.36f*Sin(7*f),1.89f*Sin(f));
                    s.Patch(end-w,tip-w,tip+w,end+w,b%2==0?0x869555:0x546e42,4);
                }
            }
        }
        void KongoValley(Trail run,bool fine,float time){
            if(run.World!=9){
                if(valley)valley.gameObject.SetActive(false);
                return;
            }
            if(!valley){
                village=new Material(Resources.Load<Shader>("Kongo"));
                valley=Sculpt.Node(scene,"Kongo valley");
                for(int i=0;i<4;i++)Fowl(i);
                for(int i=0;i<3;i++){
                    int row=i;
                    s.Sheet(144,32,(u,v)=>{
                        float x=(u-.5f)*156;
                        float rise=8+row*7+Sin(u*19+row*7)*4+PerlinNoise(u*9,3+row)*10;
                        return V(x,Lerp(-2,rise,v)+1.51f*PerlinNoise(u*57,v*6),47+row*21+26*v*v+Sin(26*u+row)*6);
                    },(u,v)=>row==0?0x355e29:0x345e50,false,9);
                }
                var ridge=s.Finish(valley,"Forested ridges",village);
                ridge.GetComponent<Renderer>().shadowCastingMode=UnityEngine.Rendering.ShadowCastingMode.Off;
                for(int j=-1;j<=1;j+=2){
                    float z=j*13.4f;
                    for(int k=-1;k<=1;k+=2){
                        var foot=V(k*3.5f,0,z);
                        Treetop(foot,k);
                        s.Limb(foot,V(k*3.6f,4,z),V(k*3.08f,8.45f,z),.29f,.19f,BarkBrown,10,6,2);
                        s.Tube(V(k*3.26f,5.95f,z),V(k*1.33f,7.94f,z),.14f,.11f,BarkBrown,7);
                        for(int l=0;l<5;l++)s.Tube(foot+up*(1+l*.136f),foot+up*(1.12f+l*.136f),.31f,.31f,l%2==0?Fibre:0x863620,10);
                    }
                    s.Tube(V(-3.94f,8,z),V(3.94f,8,z),.23f,.23f,BarkBrown,10);
                    s.Tube(V(j*3,8,13.4f),V(j*3,8,-13.4f),.081f,.081f,BarkBrown,7);
                }
                skyway=s.Finish(valley,"Treetop traverse",village);
                s.Tube(left*3.16f,right*3.16f,.066f,.066f,BarkBrown,9);
                for(int side=-1;side<=1;side+=2){
                    for(int i=0;i<6;i++){
                        var anchor=right*side*(2.34f+i*.114f);
                        s.Tube(anchor,anchor+right*side*.096f,.094f,.094f,i%2==0?Fibre:0x853619,8);
                    }
                }
                pulley=s.Finish(valley,"Sliding crossbar",village);
            }
            valley.gameObject.SetActive(true);
            Courtyard(time);
            village.SetFloat("_VillageTime",time);
            float offset=run.Remaining-31;
            bool close=!run.Scouting&&offset<69&&offset> -25;
            skyway.gameObject.SetActive(close);pulley.gameObject.SetActive(close);
            skyway.localPosition=forward*offset;
            pulley.localPosition=V(0,7.9f,Clamp(2.5f*Cos(PI*run.Span),offset-13.4f,offset+13.4f));
        }
    }
}
