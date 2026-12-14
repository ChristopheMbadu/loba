using UnityEngine;
using static UnityEngine.Mathf;
using static UnityEngine.Vector3;

namespace Congolingo.Ituri {
    internal sealed partial class Expedition {
        const int Iron=0x323943, Orange=0xd95719, Zinc=0xa8aeaa, Night=0x18242d, Ochre=0xe6a02c;
        readonly int[] paints={0x246d78,0xa44025,0xd68d25,0x3e637f,0x91614c,0x206462,0xb4b4ac};
        Material port;
        Transform harbour,freighter,bridge,lift,spreader,hoist,loads;
        readonly Transform[] ropes=new Transform[4];
        Transform Batch(Transform parent,string name){
            var node=s.Finish(parent,name,port);
            node.GetComponent<Renderer>().shadowCastingMode=UnityEngine.Rendering.ShadowCastingMode.Off;
            return node;
        }
        void Beam(Vector3 a,Vector3 b,float radius,int color){
            s.Tube(a,b,radius,radius,color,6);
        }
        void Container(Vector3 p,float w,float h,float length,int paint,bool detail){
            Box(p,w,h,length,paint);
            if(!detail)return;
            var front=p+back*(length*.5f+.02f);
            for(int side=-1;side<=1;side+=2){
                var v=right*(w*.5f*side);
                var end=p+forward*side*length*.5f;
                for(int i=0;i<2;i++){
                    var y=up*(i*(h-.083f));
                    Box(end+y,w+.08f,.094f,.096f,paint);
                    Box(p+v+y,.095f,.09f,length,paint);
                    Box(end+v+y,.158f,.114f,.17f,Iron);
                }
                Box(front+v,.115f,h,.084f,paint);
                foreach(float u in new[]{.14f,.77f}){
                    Vector3 lockBar=front+v*u-forward*.046f;
                    Beam(lockBar+up*.08f,lockBar+up*(h-.08f),.025f,Zinc);
                    for(int j=0;j<4;j++)Box(lockBar+up*h*(.12f+.25f*j),.099f,.055f,.084f,Iron);
                    Box(lockBar+up*.64f-right*.11f,.28f,.044f,.064f,Zinc);
                }
                for(int j=0;j<3;j++)Box(front+v*.96f+up*(.37f+j*h*.34f),.18f,.08f,.115f,Zinc);
            }
            Box(front,.035f,h,.056f,Night);
            Box(front+V(.56f,h*.63f,-.032f),.34f,.24f,.015f,0xe3dbc7);
            for(int i=0;i<4;i++)Box(front+V(.56f,h*.645f+i*.048f,-.045f),.25f,.016f,.012f,Iron);
            var leftFace=p+left*(w*.5f+.009f);
            for(int j=0;j<22;j++)Box(leftFace+forward*(length*((j+.5f)/22-.5f))+up*.11f,.076f,h-.22f,length/48,paint);
        }
        void Boom(Vector3 p,bool fine){
            Box(p,3.1f,.62f,4.8f,Iron);
            for(int k=-1;k<=1;k+=2){
                for(int j=-1;j<=1;j+=2){
                    var foot=p+V(k*1.77f,0,j*1.87f);
                    Beam(foot,foot+up*1.13f,.155f,Iron);
                    Box(foot,.68f,.19f,.68f,Night);
                    Beam(foot+up*.61f,p+V(k*1.02f,.61f,j*1.87f),.23f,Orange);
                }
            }
            s.Tube(p+up*.56f,p+up*5.2f,1.21f,.86f,Orange,14);
            Box(p+up*5,3.2f,1.14f,3.29f,Orange);
            Box(p+V(1.74f,5.43f,0),2.32f,1.34f,3.46f,Iron);
            Box(p+V(-.86f,6,-1.22f),1.37f,1.88f,1.47f,Orange);
            Box(p+V(-.89f,6.73f,-1.25f),1.43f,.95f,1.52f,0x234358);
            Box(p+V(-.88f,7.79f,-1.25f),1.63f,.11f,1.69f,0xe3dbbe);
            var peak=p+V(1.04f,13.8f,0);
            var root=p+V(-1.21f,5.97f,.46f);
            var end=p+V(-16.4f,17,.46f);
            for(int side=-1;side<=1;side+=2){
                var width=forward*side*.57f;
                Beam(p+up*5.8f+width,peak+width,.153f,Orange);
                Beam(p+V(2.48f,6.71f,0)+width,peak+width,.11f,Orange);
                Beam(peak+width,end+width,.038f,Night);
                Beam(peak+width,Lerp(root,end,.71f)+width,.031f,Iron);
                var raised=V(.64f,.87f,0);
                Beam(root+width,end+width,.108f,Orange);
                Beam(root+width+raised,end+width+raised,.094f,Orange);
                for(int j=0;j<18;j++){
                    var a=Lerp(root,end,j/18f)+width;
                    var b=Lerp(root,end,(j+1)/18f)+width;
                    Beam(a+raised*(j%2),b+raised*(1-j%2),.058f,Orange);
                    if(fine&&side==1)Beam(a,a-2*width,.054f,Orange);
                }
                Beam(end+width,end+width+down*9,.031f,Night);
            }
            Box(end+down*9.21f,1.19f,.38f,1.6f,Ochre);
            Box(end+up*.5f,.65f,.65f,1.64f,Iron);
            if(fine)for(int i=0;i<14;i++)Box(p+V(-.98f,1.14f+i*.27f,-.43f),.56f,.044f,.09f,Zinc);
        }
        void Quay(int index,bool fine){
            var rng=new System.Random(1983+index);
            int Paint()=>paints[rng.Next(paints.Length)];
            for(int i=0;i<30;i++){
                float z=i*.5f;
                s.Patch(V(-3.46f,0,z),V(-3.46f,0,z+.5f),V(22,0,z+.5f),V(22,0,z),0x89857b,1);
                s.Patch(V(-3.46f,-2,z),V(-3.46f,-2,z+.5f),V(-3.46f,0,z+.5f),V(-3.46f,0,z),0x57524b,2);
            }
            for(int i=0;i<5;i++){
                float z=.61f+i*3;
                Vector3 b=V(-3.16f,0,z);
                Box(b,.43f,.084f,.51f,Iron);
                s.Tube(b,b+up*.5f,.144f,.12f,Ochre,10);
                s.Tube(b+up*.44f,b+up*.56f,.19f,.195f,Iron,10);
                if(i%2==0){
                    var centre=b+V(-.46f,-.38f,0);
                    s.Sheet(16,8,(u,v)=>centre+right*.135f*Sin(2*PI*v)+V(0,Cos(2*PI*u),Sin(2*PI*u))*(.39f+.145f*Cos(2*PI*v)),(u,v)=>Night);
                }
                Box(V(3.46f,0,z),.32f,.57f,2.75f,0x787974);
                for(int j=0;j<6;j++)Box(V(3.46f,.57f,z-1.14f+j*.45f),.33f,.084f,.45f,j%2==0?Night:Ochre);
            }
            bool crane=index==1||index==4;
            if(crane)Boom(V(5.81f,0,7.4f),fine);
            for(int row=0;row<4;row++)for(int k=0;k<2;k++){
                int high=row==0?(crane?0:1+rng.Next(2)):1+rng.Next(3);
                for(int h=0;h<high;h++){
                    var p=V(5.58f+3.18f*row,h*2.54f,3.4f+7.5f*k);
                    Container(p,2.5f,2.5f,6.19f,Paint(),row==0||fine&&row==1);
                }
            }
            var pole=V(3.93f,0,1.76f);
            Beam(pole,pole+up*7.84f,.075f,Iron);
            Beam(pole+up*7.74f,pole+V(-1.4f,8.2f,0),.061f,Iron);
            Box(pole+V(-1.41f,8.14f,0),.67f,.16f,.51f,Iron);
            Box(pole+V(-1.41f,8.1f,0),.57f,.042f,.42f,0xffe6a0);
            region[index]=Batch(sections[index],"Matadi quay");
            if(fine)region[index].GetComponent<Renderer>().shadowCastingMode=UnityEngine.Rendering.ShadowCastingMode.On;
        }
        void Vessel(){
            // Rounded stern, rising bow and a red band at the waterline.
            for(int k=-1;k<=1;k+=2){
                Vector3 Edge(float f,float y)=>V(k*3.1f*Pow(Max(0,1-Pow(Abs(f),4)),.56f),y+.79f*Pow(f,4),f*15.3f);
                for(int j=0;j<48;j++){
                    float a=j/24f-1,b=(j+1)/24f-1;
                    s.Quad(Edge(a,-2.4f),Edge(a,-.51f),Edge(b,-.51f),Edge(b,-2.4f),0x943729);
                    s.Quad(Edge(a,-.51f),Edge(a,.45f),Edge(b,.45f),Edge(b,-.51f),0x213343);
                    s.Quad(Edge(a,.45f),Edge(a,.45f)-right*Edge(a,.45f).x,Edge(b,.45f)-right*Edge(b,.45f).x,Edge(b,.45f),0x545954);
                    Beam(Edge(a,.45f),Edge(b,.45f),.072f,Zinc);
                    Beam(Edge(a,1.06f),Edge(b,1.06f),.031f,Zinc);
                    Beam(Edge(a,.45f),Edge(a,1.06f),.027f,Zinc);
                }
                for(int j=0;j<3;j++)Container(V(k*1.27f,.47f,-2+j*6.2f),2.37f,2.43f,5.89f,paints[j+1],k==1);
            }
            Box(V(0,.55f,-9),4.87f,3.4f,5.9f,0xe7d9b6);
            Box(V(0,3.89f,-8),5.42f,1.6f,3.21f,0xe5dbc7);
            for(int i=0;i<7;i++)Box(V(-2.27f+i*.75f,4.49f,-9.64f),.61f,.73f,.092f,0x243b47);
            for(int i=0;i<4;i++)Box(V(2.742f,4.49f,-9.12f+i*.74f),.09f,.73f,.59f,Night);
            Box(V(0,5.46f,-8),5.72f,.16f,3.41f,Iron);
            Box(V(0,3.97f,-11),1.88f,2.35f,1.48f,0xa03422);
            Box(V(0,6.27f,-11),1.9f,.4f,1.5f,Iron);
            Beam(V(0,5.5f,-8),V(0,8.46f,-8),.091f,Zinc);
            Beam(V(-1.61f,7.66f,-8),V(1.61f,7.66f,-8),.063f,Zinc);
            freighter=Batch(harbour,"River freighter");
        }
        void Span(bool fine){
            const int frame=0xa9442b;
            for(int side=-1;side<=1;side+=2){
                float x=side*16;
                for(int j=-1;j<=1;j+=2){
                    var basePt=V(x,-1,j*2.48f);
                    Box(basePt,2.54f,5,2.81f,0x736759);
                    Box(basePt+up*5,1.21f,25.4f,1.33f,frame);
                    for(int k=0;k<4;k++){
                        float y=6+k*5.36f;
                        Beam(V(x,y,2.48f*j),V(x,y+5.36f,-2.48f*j),.26f,frame);
                        Box(V(x,y,0),1.13f,.61f,5.17f,frame);
                    }
                }
                Box(V(x,28,0),1.21f,.94f,5.8f,frame);
            }
            for(int j=-1;j<=1;j+=2){
                Vector3 Cable(float x){
                    float a=Abs(x);
                    return V(x,a<=16?13.25f+15.8f*Pow(a/16,2):29.05f-1.23f*(a-16)+.024f*Pow(a-16,2),j*2.4f);
                }
                for(int k=-39;k<39;k++){
                    Beam(Cable(k),Cable(k+1),.127f,frame);
                    if(fine||k%2==0)Beam(V(k,10.1f,j*2.4f),Cable(k),.041f,Iron);
                    Beam(V(k,9.31f,j*2.4f),V(k+1,10.51f,j*2.4f),.097f,Iron);
                }
            }
            Box(V(0,9.05f,0),104,.34f,5.46f,Iron);
            Box(V(0,10.32f,0),104,.54f,5.48f,frame);
            bridge=Batch(harbour,"Matadi suspension bridge");
            // Terraced homes and the two banks of the estuary.
            var rand=new System.Random(777);
            float R(float a,float b)=>Lerp(a,b,(float)rand.NextDouble());
            int[] roofs={0xb95a3b,0x456a72,0xa9a097,0x743f2b,0x9c8866};
            for(int side=-1;side<=1;side+=2){
                Vector3 Hills(float u,float v){
                    float x=14+u*87+7*Sin(9*v+side)+12*(1-v);
                    float y=-1.8f+u*(28+13*Sin(5*v+side)+6*Sin(v*20+u*11))+PerlinNoise(u*17,v*21)*3;
                    return V(x*side,y,v*126-11);
                }
                s.Sheet(80,92,Hills,(u,v)=>R(0,1)>.5?0x65713a:0x405d39,side<0,3);
                for(int j=0;j<(fine?420:195);j++){
                    var p=Hills(R(.12f,.89f),R(.14f,.97f));
                    float w=R(1.4f,3.43f),h=R(1.21f,3.46f);
                    Box(p+down*1.56f,w,h+1.56f,2.38f,rand.Next(2)==0?0xd9bc8c:0x987c62);
                    Box(p+up*h,w+.25f,.26f,2.61f,roofs[rand.Next(roofs.Length)]);
                    Box(p+V(.17f,.54f*h,-1.2f),.48f,.49f,.044f,Night);
                }
            }
            // Receding ridgelines leave a narrow opening downriver.
            for(int j=0;j<3;j++){
                int row=j;
                s.Sheet(100,8,(u,v)=>{
                    float x=(u-.5f)*155;
                    float h=6+row*4+Sin(u*15+row)*3+PerlinNoise(u*18,row+.2f)*6;
                    return V(x,Lerp(-3,h,v),89+row*13+v*8);
                },(u,v)=>row==0?0x405f42:0x4e6773,false,3);
            }
            Batch(harbour,"Terraced hillside");
        }
        void Rig(){
            Box(V(0,-.21f,0),1.68f,.21f,2.26f,Iron);
            for(int j=0;j<10;j++){
                Box(V(0,-.032f,(j-4.5f)*.218f),1.51f,.034f,.207f,0x79828a);
                Box(V((j-4.5f)*.165f,-.198f,-1.146f),.166f,.176f,.054f,j%2==0?Night:Ochre);
            }
            for(int k=-1;k<=1;k+=2){
                Box(V(.811f*k,-.08f,0),.088f,.154f,2.26f,Ochre);
                for(int j=-1;j<=1;j+=2)Box(V(.796f*k,-.07f,j*1.07f),.15f,.21f,.16f,Orange);
            }
            lift=Batch(harbour,"Steel cargo lift");
            for(int i=0;i<4;i++){
                Beam(zero,up,.021f,Iron);
                ropes[i]=Batch(harbour,"Lift cable");
            }
            Box(V(0,0,0),1.81f,.33f,2.44f,Orange);
            Box(V(0,.32f,0),1.11f,.56f,1.52f,Iron);
            spreader=Batch(harbour,"Crosshead");
            for(int j=-1;j<=1;j+=2){
                var a=V(3.95f,0,j*12.65f);
                Box(a,.39f,9.51f,.46f,Orange);
                Box(V(0,8.2f,a.z),8.33f,.41f,.53f,Orange);
                Box(V(-3.95f,-1.4f,a.z),.39f,10.91f,.46f,Orange);
                for(int k=-1;k<=1;k+=2)
                    Beam(V(k*3.95f,6.04f,a.z),V(k*2.15f,8.27f,a.z),.177f,Orange);
                Box(V(j*3.94f,9.07f,0),.36f,.48f,26.6f,Iron);
            }
            hoist=Batch(harbour,"Transfer gantry");
            Box(V(0,0,0),8.16f,.34f,2.16f,Orange);
            loads=Batch(harbour,"Traversing girder");
        }
        void Harbour(Trail run,bool fine,float time){
            if(run.World!=7){
                if(harbour)harbour.gameObject.SetActive(false);
                return;
            }
            if(!harbour){
                port=new Material(Resources.Load<Shader>("Matadi"));
                harbour=Sculpt.Node(scene,"Matadi river port");
                Span(fine);Vessel();Rig();
            }
            harbour.gameObject.SetActive(true);
            bridge.localPosition=V(-6,0,80-8*Clamp01(run.Distance/run.Length));
            bridge.localRotation=Quaternion.Euler(0,-18,0);
            float track=Repeat(55-run.Distance+time*.74f,92)-27;
            float approach=SmoothStep(0,1,InverseLerp(41,65,track));
            freighter.localPosition=V(-9.62f-approach*16,.056f*Sin(time*1.16f),track);
            freighter.localRotation=Quaternion.Euler(.42f*Sin(time),0,.72f*Cos(time*.85f));
            float z=run.Remaining-31;
            bool overhead=!run.Scouting&&z<85&&z> -25;
            hoist.gameObject.SetActive(overhead);
            hoist.localPosition=forward*z;
            bool active=run.InCrossing&&run.Traversing;
            lift.gameObject.SetActive(active);spreader.gameObject.SetActive(overhead);loads.gameObject.SetActive(overhead);
            var p=V(run.X*Trail.LaneWidth,run.Lift,0);
            float trolley=Clamp(0,z-12.65f,z+12.65f);
            lift.localPosition=p;spreader.localPosition=V(p.x,7.81f,trolley);
            loads.localPosition=V(0,8.68f,trolley);
            for(int i=0;i<4;i++){
                var rope=ropes[i];
                rope.gameObject.SetActive(active);
                rope.localPosition=p+V(i%2==0?-.796f:.796f,0,i<2?-1.07f:1.07f);
                rope.localScale=V(1,7.78f-p.y,1);
            }
        }
    }

    internal sealed partial class Forest {
        readonly Transform[] cargo=new Transform[4];
        void PortHazards(){
            const int black=0x22252b,gold=0xffb522;
            void Block(Vector3 p,float w,float h,float d,int c){
                Vector3 a=right*w*.5f,b=forward*d*.5f,t=up*h;
                for(int i=0;i<4;i++){
                    s.Quad(p-a-b,p-a-b+t,p+a-b+t,p+a-b,c);
                    var tmp=a;a=b;b=-tmp;
                }
                s.Quad(p-a-b+t,p-a+b+t,p+a+b+t,p+a-b+t,c);
                s.Quad(p-a-b,p+a-b,p+a+b,p-a+b,c);
            }
            for(int i=0;i<8;i++)
                Block(V(0,.1f+.185f*i,0),1.52f,.182f,1.22f,i%2==0?0xae7540:0xba824d);
            for(int i=-1;i<=1;i+=2){
                Block(V(i*.61f,0,0),.17f,1.61f,1.29f,0xd29e68);
                Block(V(i*.42f,.09f,0),.069f,1.51f,1.32f,black);
                Block(V(0,.77f+i*.65f,0),1.56f,.13f,1.35f,0xcb9056);
            }
            Block(V(0,.83f,-.622f),.52f,.37f,.03f,0xffefce);
            for(int i=-5;i<=5;i++)Block(V(.04f*i,.94f,-.642f),i%2==0?.017f:.032f,.19f,.01f,black);
            cargo[1]=s.Finish(world,"Banded freight",mat);
            for(int j=0;j<2;j++){
                float y=j==0?.16f:2.04f;
                Block(V(0,y,0),6.48f,.54f,.57f,black);
                for(int i=-6;i<=6;i++){
                    Vector3 a=V(i*.47f-.22f,y,-.29f);
                    s.Quad(a,a+V(.21f,.54f,0),a+V(.44f,.54f,0),a+right*.23f,gold);
                }
                for(int i=-1;i<=1;i+=2){
                    Block(V(3.04f*i,0,0),.24f,y+.65f,.66f,0xc54816);
                    Block(V(3.04f*i,y+.65f,0),.17f,.12f,.17f,gold);
                }
                if(j==1)for(int i=-1;i<=1;i++){
                    float x=i*1.81f;
                    Block(V(x,2,-.31f),.61f,.58f,.066f,black);
                    for(int k=-1;k<=1;k+=2)s.Tube(V(x,2.1f,-.37f),V(x+k*.21f,2.37f,-.37f),.066f,.066f,gold,6);
                }
                cargo[j+2]=s.Finish(world,j==0?"Quay barrier":"Clearance beam",mat);
            }
            for(int i=1;i<4;i++)cargo[i].gameObject.SetActive(false);
        }
    }
}
