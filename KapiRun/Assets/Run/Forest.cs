using UnityEngine;
using UnityEngine.Rendering;
using static UnityEngine.Mathf;
using static UnityEngine.Vector3;
namespace Congolingo.Ituri
{
    internal sealed partial class Forest
    {
        // Surface codes understood by Sunrise.shader (uv.z).
        const int Trail=1, Frond=2, Card=3, Planks=4, Litter=5, Disc=6, Bark=7, Leaf=8, Bank=9, Water=10, Rock=11, Sky=12, Undergrowth=13;
        readonly Transform[] strips=new Transform[5], doors=new Transform[2], spots=new Transform[22];
        readonly Transform[] prototypes=new Transform[4], pickups=new Transform[100];
        readonly Transform gate,world,dome;
        readonly Material mat, beams;
        readonly Sculpt s=new Sculpt();
        readonly System.Random rand=new System.Random(814);
        public readonly Camera lens;
        public readonly Atmos air;
        readonly Kin city;
        readonly Expedition expedition;
        readonly Droplets spray;
        readonly Mascot kapi;
        public bool Footfall=>kapi.Footfall;
        readonly ForestLens focus;
        float open, elapsed, chaseX, chaseSpeed, bankAngle, cameraLift;
        readonly int[] foliage={0x264e2e,0x55792e,0x467526,0x9cab36,0x357344,0x29613c,0x517e38};
        readonly int[] marant={0x2f6a2a,0x3b7a2c,0x2a5f2c,0x46842f,0x356f33};
        float R(float a,float b)=>Lerp(a,b,(float)rand.NextDouble());
        int Green()=>foliage[rand.Next(foliage.Length)];
        static Vector3 V(float x,float y,float z)=>new Vector3(x,y,z);
        static void MaterialMap(string key,string name,TextureWrapMode wrap) {
            var tex=new Texture2D(512,512,TextureFormat.RGBA32,true,true) {
                wrapMode=wrap,filterMode=FilterMode.Trilinear,anisoLevel=2
            };
            tex.SetPixelData(Resources.Load<TextAsset>(name).bytes,0);tex.Apply(true,true);
            Shader.SetGlobalTexture(key,tex);
        }
        // Ground height beside the trail. The trail itself (|x|<3.18) stays flat at 0 for gameplay.
        // Every term is periodic over a 15 m section or vanishes at its ends, so sections tile.
        static float Ground(float x,float z,int section) {
            float a=Abs(x), side=Sign(x);
            float rise=SmoothStep(0,1,(a-3.1f)/1.6f)*.42f+SmoothStep(0,1,(a-6)/5)*.55f;
            float roll=.16f*Sin(2*PI*z/15*2+a*.7f+side)+.09f*Sin(2*PI*z/15*3-a*1.3f)+.05f*Sin(2*PI*z/15*7+a*2.1f);
            float h=-.06f+rise+roll*SmoothStep(0,1,(a-3.3f)/1.7f);
            if(section==2){
                // The river: banks shelve down under the water in the middle of the bridge section.
                float dip=SmoothStep(0,1.5f,z)*SmoothStep(0,1.5f,15-z);
                h=Lerp(h,-1.1f,dip*SmoothStep(0,1,(a-3.02f)/.3f)*(1-SmoothStep(0,1,(a-9)/5)*.6f));
            }
            return h;
        }
        void Crown(Vector3 p,float radius,int n=6) {
            for(int j=0;j<n;j++){
                float angle=j*2.4f+R(-.3f,.3f);
                var d=V(Sin(angle),R(-.11f,.62f),Cos(angle)).normalized;
                var axis=(d+up*R(-.46f,.83f)).normalized*radius*R(.74f,1.18f);
                var span=Cross(d,up).normalized*radius*.63f+up*R(-.31f,.31f)*radius;
                if(j%3==0)span=(right*.77f+up*.31f)*radius;
                Vector3 Clear(Vector3 b){
                    if(Abs(p.x)>2.6f)b.x=Sign(p.x)*Max(b.y<4.7f?2.89f:5.25f,Abs(b.x));
                    return b;
                }
                s.Patch(Clear(p-span),Clear(p+axis-span),Clear(p+axis+span),Clear(p+span),j%2==0?0x65925d:0x90ae64,Card);
            }
        }
        void Palm(Vector3 p,float h,int fronds=7) {
            float offset=R(0,6);
            int from=s.Count;
            for(int j=0;j<fronds;j++){
                float a=j*2.4f+offset;
                Vector3 d=V(Cos(a),0,Sin(a)), across=Cross(d,up);
                float size=R(.49f,.98f)*h, height=R(.47f,1.31f)*h;
                if(j<2){size*=.4f;height*=1.12f;}
                float width=R(.071f,.154f)*h,bow=R(.22f,.62f)*h;
                int col=Green();
                var prev=p;var prevEdge=zero;var prevFold=zero;
                for(int k=1;k<=6;k++){
                    float t=k/6f,spread=Pow(Max(0,Sin(PI*t)),.77f);
                    var mid=p+t*size*d+(t*height+4*t*(1-t)*bow)*up;
                    var edge=width*spread*across;
                    var fold=up*width*spread*(.46f-.91f*t);
                    float q=(k-1)/6f;
                    s.Patch(prev,mid,mid+edge+fold,prev+prevEdge+prevFold,col,Frond,0,q,1,t);
                    s.Patch(prev-prevEdge+prevFold,mid-edge+fold,mid,prev,col,Frond,-1,q,0,t);
                    prev=mid;prevEdge=edge;prevFold=fold;
                }
            }
            s.Fade(from);
        }
        // Megaphrynium and Sarcophrynium: the broad paddle leaves okapis browse in the Ituri understory.
        // Each leaf rises on a long petiole, tilts toward the light and folds slightly along the midrib.
        void Marant(Vector3 p,float scale) {
            int leaves=rand.Next(4,8);
            float spin=R(0,6.3f);
            for(int j=0;j<leaves;j++){
                float a=spin+j*2.39f+R(-.3f,.3f);
                Vector3 d=V(Cos(a),0,Sin(a));
                float stalk=R(.45f,1.45f)*scale, length=R(.32f,.56f)*scale, width=length*R(.36f,.46f);
                var top=p+d*stalk*R(.08f,.3f)+up*stalk;
                s.Limb(p,Lerp(p,top,.5f)+d*.03f,top,.009f*scale+.004f,.006f,0x47702e,4,2,0);
                var dir=(d*R(.75f,1.05f)+up*R(-.35f,.25f)).normalized;
                var side=Cross(dir,up).normalized;
                var lift=Cross(side,dir).normalized;
                float droop=R(.05f,.22f)*length, fold=R(.08f,.2f);
                int col=marant[rand.Next(marant.Length)];
                int from=s.Count;
                s.Sheet(4,7,(u,t)=>{
                    float x=u*2-1;
                    float w=width*Pow(Max(0,Sin(PI*Lerp(.03f,1,t))),.62f)*(1-.25f*t);
                    return top+dir*length*t+side*x*w+lift*(Abs(x)*w*fold-droop*t*t);
                },(u,t)=>col,false,Leaf);
                // Sheet uv runs 0..1 across; the leaf shader wants -1..1 with the midrib at 0.
                s.Recenter(from);
                s.Fade(from,.25f);
            }
        }
        // Low-resolution blades from Kapi-Ituri, batched into the bank mesh.
        readonly byte[] dawn=Resources.Load<TextAsset>("Dawn").bytes;
        static readonly int[] dawnColors={0x20613e,0x448237,0x245338,0x699735,0x307358};
        void Clearing(Vector3 p,int cluster) {
            int start=s.Count;
            using(var stream=new System.IO.BinaryReader(new System.IO.MemoryStream(dawn))){
                for(int j=0;j<cluster;j++){
                    int leaves=stream.ReadByte();
                    stream.BaseStream.Position+=leaves*(1+24*12);
                }
                int count=stream.ReadByte();
                var points=new Vector3[24];
                for(int j=0;j<count;j++){
                    int color=dawnColors[stream.ReadByte()];
                    for(int k=0;k<24;k++){
                        var v=p+V(stream.ReadSingle()*Sign(p.x),stream.ReadSingle(),stream.ReadSingle());
                        v.x=Sign(p.x)*Max(2.93f,Abs(v.x));
                        points[k]=v;
                    }
                    int first=s.Count;
                    s.Sheet(2,7,(u,v)=>points[RoundToInt(v*7)*3+RoundToInt(u*2)],(u,v)=>color,p.x<0,Leaf);
                    s.Recenter(first);
                }
            }
            s.Fade(start);
        }
        void Fern(Vector3 p,float h){Palm(p,h,rand.Next(8,12));}
        void Cover(Vector3 edge,int blades){
            int from=s.Count;
            for(int r=0;r<blades;r++){
                var b=edge+V(R(-.34f,.34f),0,R(-.6f,.6f));
                var dir=V(R(-.15f,.15f),R(.16f,.42f),R(-.11f,.11f));
                s.Patch(b,b+dir*.5f+V(.02f,0,.012f),b+dir,b+dir*.5f-V(.02f,0,.012f),Green(),Undergrowth,0,0,1,1);
            }
            s.Fade(from);
        }
        // A trunk with bark texture, flared buttress roots and a little moss.
        void Trunk(Vector3 p,float r,float h,int col,int buttress) {
            s.Limb(p+down*.3f,p+up*h*.5f+V(R(-.3f,.3f),0,R(-.3f,.3f)),p+up*h,r,r*.45f,col,10,6,Bark);
            for(int k=0;k<buttress;k++){
                float a=k*2*PI/buttress+R(-.3f,.3f);
                var d=V(Cos(a),0,Sin(a));
                float reach=r*R(1.8f,3.1f), tall=r*R(2.2f,3.6f);
                if(d.x*p.x<0)reach=Min(reach,(Abs(p.x)-3.34f)/Max(.01f,Abs(d.x))-r*.6f);
                var side=Cross(d,up)*r*.16f;
                var root=p+d*(r*.6f)+up*tall;
                var foot=p+d*(r*.6f+reach)+down*.08f;
                var knee=p+d*(r*.6f+reach*.35f)+up*tall*.25f;
                s.Patch(root-side,knee-side*.8f,foot-side*.3f,p+d*r*.7f+down*.2f-side,col,Bark,0,0,.2f,1);
                s.Patch(p+d*r*.7f+down*.2f+side,foot+side*.3f,knee+side*.8f,root+side,col,Bark,.2f,0,0,1);
                s.Patch(root-side,root+side,knee+side*.8f,knee-side*.8f,col,Bark,0,0,.1f,.1f);
                s.Patch(knee-side*.8f,knee+side*.8f,foot+side*.3f,foot-side*.3f,col,Bark,0,0,.1f,.1f);
            }
        }
        void Fig(Vector3 p,float r,float h) {
            Vector3 bend=p+V(R(-1,1),h*.61f,R(-1,1));
            Trunk(p,r,h*.62f,0x5a4434,5);
            for(int j=0;j<5;j++){
                Vector3 d=V(Cos(j*2.51f),0,Sin(j*2.51f));
                Vector3 end=bend+d*R(1.3f,2.4f)+up*R(1.8f,3.9f);
                s.Limb(bend,Lerp(bend,end,.5f)+up*.4f,end,r*.46f,.095f,0x49342c,6,3,Bark);
                Crown(end,R(2.9f,4.65f),5);
                if(j<2) Crown(Lerp(end,bend,.4f)-up*.74f,3.35f,4);
                if(j==1) Vine(end,8);
            }
        }
        void Vine(Vector3 from,int links){
            var vine=from;
            for(int k=1;k<=links;k++) {
                var to=from+V(.3f*Sin(k*.77f),-k*.68f,.25f*Cos(k*.75f));
                s.Limb(vine,Lerp(vine,to,.5f)+V(.04f,0,0),to,.04f,.038f,0x335031,5,2,Bark);
                if(k%2==1)Crown(to,.67f,2);
                vine=to;
            }
        }
        // A woody liana slung between two crowns, high over the trail.
        void Liana(Vector3 a,Vector3 b,float sag){
            int n=7;Vector3 prev=a;
            for(int k=1;k<=n;k++){
                float t=k/(float)n;
                var p=Lerp(a,b,t)+down*sag*4*t*(1-t);
                s.Limb(prev,Lerp(prev,p,.5f)+V(0,-.05f,0),p,.055f,.05f,0x4a3a2a,5,2,Bark);
                prev=p;
            }
        }
        void Stone(Vector3 p,float r){
            s.Oval(p+up*r*.25f,V(r*R(1,1.5f),r*R(.55f,.8f),r*R(.9f,1.3f)),0x6b6556,10,6,R(-12,12),false,Rock);
        }
        void Log(Vector3 p,float r,float len,float yaw){
            var d=V(Cos(yaw),0,Sin(yaw));
            s.Limb(p-d*len*.5f+up*r*.8f,p+up*r*.95f,p+d*len*.5f+up*r*.7f,r,r*.8f,0x5d4a37,9,3,Bark);
            for(int k=0;k<3;k++)Fern(p+d*R(-.4f,.4f)*len+up*r*1.5f,R(.25f,.45f));
        }
        static Vector3 Tip(Vector3 p,int i)=>p+V(i%2==0?.34f:-.34f,.21f,.06f);
        Vector3 On(float x,float z,int n)=>V(x,Ground(x,z,n),z);
        // Raised banks either side of the trail as one smooth surface.
        void Banks(int n) {
            float[] xs={3.05f,3.3f,3.65f,4.05f,4.55f,5.15f,5.85f,6.7f,7.7f,9f,10.6f,12.5f,14.8f,17.4f,20.5f};
            int rows=20;
            for(int side=-1;side<=1;side+=2){
                int from=s.Count;
                s.Sheet(xs.Length-1,rows,(u,t)=>{
                    float x=side*xs[RoundToInt(u*(xs.Length-1))],z=t*15;
                    return V(x,Ground(x,z,n),z);
                },(u,t)=>{
                    float x=xs[RoundToInt(u*(xs.Length-1))];
                    return x<3.4f?0x9a6a42:x<5?0x8a6a3c:0x6d6a36;
                },side<0,Bank);
                s.Rooted(from);
            }
        }
        // Two buttressed trees meet over the course. Keep all roots outside
        // the three lanes and suspended stems above the highest jump.
        void Bower(float z) {
            for(int side=-1;side<=1;side+=2){
                Vector3 P(float x,float y,float dz=0)=>V(side*x,y,z+dz);
                s.Limb(P(4.5f,-.55f),P(4.2f,7.9f),P(-.48f,6.6f,.34f*side),1.06f,.38f,0x634532,12,18,Bark,planar:true);
                for(int j=-2;j<=2;j++){
                    float dz=j*.48f;
                    s.Limb(P(3.66f,-.18f,dz*2.6f),P(3.56f,2.8f,dz),P(3.48f,4.35f,dz*.35f),.42f,.14f,0x553426,7,7,Bark);
                }
                for(int j=0;j<13;j++){
                    float x=.24f+j*.249f;
                    var a=P(x,6.72f-.1f*x*x,-.21f);
                    var b=P(x+.09f,5.6f+.47f*Sin(j*4.7f+side)-.36f*Max(0,x-1.6f),-.25f);
                    s.Limb(a,Lerp(a,b,.5f)+right*.12f,b,.037f,.013f,0x34572b,4,4,Bark);
                    for(int k=0;k<6;k++){
                        var h=Lerp(a,b,k/6f);
                        s.Oval(h+right*(k%2==0?.1f:-.1f),V(.09f,.2f,.055f),k%3==0?0x83ab46:0x287044,5,3,k%2==0?38:-38);
                    }
                    if(j%3==1)for(int k=0;k<5;k++)
                        s.Oval(b+down*k*.068f,V(.098f-k*.012f,.108f,.08f),k<3?0xe63c14:0xffa52a,6,4,k%2==0?25:-25);
                }
                for(int j=0;j<7;j++){
                    var p=P(3.15f+.16f*Sin(j),0,j*.42f-1.3f);
                    var q=p+up*(.62f+.37f*Cos(4*j)+j*.109f);
                    s.Tube(p,q,.027f,.02f,0x38764e,5);
                    for(int k=0;k<7;k++)
                        s.Oval(q+up*.092f*k+right*(k%2==0?.07f:-.07f),V(.086f,.173f,.07f),k<4?0xf34015:0xffac28,6,4,k%2==0?-46:46);
                }
            }
        }
        Transform Section(int n) {
            // 5 seamless 15 m sections. The third crosses a forest river on a plank bridge.
            bool bridge=n==2;
            int start=s.Count;
            Banks(n);
            if(n==3) Bower(9f);
            // Hanging gardens on the aqueduct shelves. Independent seed keeps the bank layout stable.
            for(int side=-1;side<=1;side+=2){
                float z=n==2?10:n==0?11:6;
                for(int level=1;level<=2;level++){
                    float shelf=3.8f*level;
                    float x=side*(n==2?8.6f:6.6f);
                    for(int j=0;j<10;j++){
                        var basePt=V(x-side*1.57f,shelf+.22f,z-2.32f+.5f*j);
                        var end=basePt+V(-side*.48f,-.85f-.73f*(1+Sin(4*j+level+n)),.12f);
                        s.Limb(basePt,basePt+V(-side*.69f,0,0),end,.034f,.014f,0x254326,4,5,Bark);
                        for(int w=0;w<5;w++){
                            float u=w*.21f;
                            Vector3 ctr=Lerp(basePt,end,u)+V(-side*.22f,0,0);
                            s.Patch(ctr-V(.28f,0,.44f),ctr+V(.04f,.52f,-.39f),ctr+V(.4f,.52f,.39f),ctr+V(.25f,0,.44f),w%2==0?0x55943a:0x25824b,Card);
                        }
                    }
                }
            }
            if(bridge) {
                s.Patch(V(-20.5f,-.3f,0),V(-20.5f,-.3f,15),V(20.5f,-.3f,15),V(20.5f,-.3f,0),0x2f4a3c,Water);
                for(int j=0;j<30;j++) s.Patch(V(-3.08f,.01f,j*.5f),V(-3.08f,.01f,j*.5f+.483f),V(3.08f,.01f,j*.5f+.483f),V(3.08f,.01f,j*.5f),j%3==0?0x80543b:0x906043,Planks);
                // Beams under the deck and the trestle legs standing in the water.
                for(int k=-1;k<=1;k+=2){
                    s.Limb(V(2.7f*k,-.08f,0),V(2.7f*k,-.08f,7.5f),V(2.7f*k,-.08f,15),.11f,.11f,0x4b2e1c,6,2,Bark);
                    for(int j=1;j<5;j++)s.Limb(V(2.7f*k,-.08f,j*3),V(2.7f*k,-.6f,j*3),V(2.75f*k,-1.2f,j*3+.05f),.1f,.1f,0x4b2e1c,6,2,Bark);
                }
            } else {
                for(int j=0;j<15;j++)s.Patch(V(-3.18f,0,j),V(-3.18f,0,j+1),V(3.18f,0,j+1),V(3.18f,0,j),0xb37d51,Trail);
                for(int j=0;j<220;j++){
                    Vector3 p=V(R(-2.92f,2.92f),.012f,R(0,14.8f));
                    var d=V(R(-.056f,.056f),.001f,R(-.08f,.08f));
                    // Keep the packed centre smooth. Gather stones in small clusters.
                    float sideEdge=Sign(p.x);
                    p.x=sideEdge*(1.04f+1.92f*Sqrt(Abs(p.x)/2.93f));
                    if(j%3==0){
                        float radius=.026f+.92f*d.magnitude;
                        p.y=.006f;
                        s.Oval(p,V(radius,radius*.44f,radius*.78f),j%2==0?0xa0714e:0x716653,6,3);
                        s.Oval(p+d*2,V(.46f*radius,.24f*radius,.36f*radius),0x605247,5,3);
                    } else if(d.sqrMagnitude>.00055f) {
                        var span=Cross(d,up)*.49f;
                        p.y=.009f;
                        int color=j%5==0?0xc18735:j%2==0?0x82552a:0x887231;
                        s.Patch(p-d,p-span+up*.016f,p+d,p,color,Litter);
                        s.Patch(p-d,p,p+d,p+span+up*.023f,color,Litter);
                    }
                }
                // Flat surface roots crossing the trail edges; low enough never to read as obstacles.
                for(int j=0;j<3;j++){
                    float z=R(1,14), side=rand.Next(2)==0?-1:1;
                    s.Limb(V(side*4.2f,-.02f,z),V(side*3.1f,.03f,z+R(-.4f,.4f)),V(side*2.4f,-.01f,z+R(-.6f,.6f)),.05f,.015f,0x5b3d29,5,3,Bark);
                }
            }
            for(int a=-1;a<=1;a+=2) {
                if(bridge) {
                    for(int j=0;j<=5;j++){
                        var x=V(3*a,0,j*3);
                        s.Limb(x,x+up*.5f,x+up,.108f,.104f,0x66391c,7,2,Bark);
                        s.Tube(x+.74f*up,x+.85f*up,.115f,.115f,0xf0bd52);
                        if(j<5) s.Tube(x+.7f*up,x+.7f*up+3*forward,.052f,.052f,0xa55d29);
                    }
                    // Reeds and ferns on the far shores.
                    for(int j=0;j<14;j++){
                        float z=j<7?R(0,3.5f):R(11.5f,15), x=a*R(3.4f,9);
                        Fern(On(x,z,n),R(.4f,.9f));
                    }
                    for(int j=0;j<6;j++)Marant(On(a*R(4,8),j<3?R(0,3):R(12,15),n),R(.8f,1.1f));
                }
                // Emergent trunks fading into the mist behind the understory.
                for(int j=0;j<5;j++){
                    var basePoint=On(15*a+R(-1.2f,1.2f),3*j+R(0,1.5f),n);
                    Crown(basePoint+up*2.9f,5.3f);
                    Trunk(basePoint,R(.45f,.75f),R(11,15),0x473129,j%2==0?4:0);
                }
                for(int j=0;j<3;j++){
                    var back=On(a*R(17.5f,20),R(0,15),n);
                    Trunk(back,R(.5f,.9f),16,0x3b2b26,0);
                }
                for(int j=0;j<(bridge?0:3);j++){
                    float x=j%2==0&&!bridge?R(5.5f,7.2f):R(8.7f,12);
                    var p=On(a*x,5.1f*j+R(.1f,2),n);
                    Fig(p,R(.86f,1.55f),R(15,23));
                    Crown(p+up*.43f,3.3f);
                    Crown(p+up*3.22f,2.9f);
                    if(n==3 && j%2==0) Crown(p+up*5.76f+right*(-a*2.9f),3.5f);
                    Palm(p+up*2,R(1.4f,2.2f));
                    // Epiphyte rosettes clinging to the trunk.
                    if(j%2==1) Palm(p+up*R(3.5f,5)+right*(-a*.5f),R(.35f,.55f),6);
                }
                if(bridge || n==1 && a==1)continue;
                // Dense understory: marantaceae thickets, ferns, ground cover and gingers along the banks.
                for(int j=0;j<14;j++){
                    float z=R(.1f,14.9f);
                    Marant(On(a*R(3.45f,6.8f),z,n),R(.85f,1.25f));
                }
                for(int j=0;j<16;j++){
                    float z=R(.1f,14.9f);
                    var p=On(a*R(3.28f,4.95f),z,n);
                    if(j%2==0)Clearing(On(a*3.56f,z,n),(n*5+j/2+(a<0?3:0))%12);
                    else Fern(p,R(.35f,.7f));
                    var edge=V(a*R(2.98f,3.5f),-.03f,z);
                    Crown(edge+up*.04f,R(.55f,.9f),3);
                    Cover(edge,15);
                    if(j%3==0){
                        Vector3 q=p+up*.94f;
                        s.Tube(p,q,.021f,.019f,0x23754a,4);
                        for(int k=0;k<4;k++){
                            q+=up*.1f;
                            s.Oval(q,V(.09f,.16f,.088f),k==3?0xffbf27:0xfd571e,5,4,k%2==0?37:-37);
                        }
                    }
                }
                for(int j=0;j<2;j++)Stone(On(a*R(3.6f,6),R(0,15),n),R(.18f,.42f));
                if((n+(a>0?1:0))%2==0)Log(On(a*R(5.5f,8),R(3,12),n),R(.22f,.34f),R(2.5f,4),R(-.4f,.4f));
            }
            // Brighter leaves catch the light just above the bank.
            if(!bridge)for(int side=-1;side<=1;side+=2)
                for(int group=0;group<8;group++){
                    float z=.78f+group*1.85f;
                    var root=V(side*3.12f,.035f,z);
                    for(int j=0;j<7;j++){
                        float angle=group*2.1f+j*2.4f+n+side;
                        float size=.64f+.27f*Cos(j*4.9f+n);
                        int blade=s.Count;
                        s.Sheet(4,8,(u,t)=>{
                            float w=(u*2-1)*Sin(PI*t);
                            float outwards=.6f*t;
                            return root+size*V(outwards*Cos(angle)-.23f*w*Sin(angle),
                                (.55f+.26f*Sin(angle))*t+.43f*Sin(t*PI)+.093f*Abs(w),
                                outwards*Sin(angle)+.23f*w*Cos(angle));
                        },(u,t)=>j%3==0?0x73a535:j%3==1?0x297055:0x428431,false,Leaf);
                        s.Recenter(blade);s.Fade(blade);
                    }
                }
            // Lianas across the canopy frame the run without ever reaching lane height.
            for(int j=0;j<(n==3?2:0);j++){
                float z=R(1,14);
                Liana(V(-R(5,9),R(7,10),z),V(R(5,9),R(7,10),z+R(-2,2)),R(1.2f,2.6f));
            }
            var strip=s.Finish(world,"Ituri "+n,mat);
            // The forest receives the sun's shadows but never casts into the shadow map: only the okapi,
            // obstacles and the gate do, which keeps the shadow pass tiny on phones.
            var r=strip.GetComponent<MeshRenderer>();
            r.shadowCastingMode=ShadowCastingMode.Off;r.receiveShadows=true;
            // A few shafts of sun slanting through the canopy gaps.
            var slant=V(-.58f,.64f,.44f).normalized;
            for(int j=0;j<3;j++){
                var top=V(R(-7,7),R(9,12),R(0,15));
                var foot=top-slant*(top.y/slant.y+R(-.5f,.5f));
                var across=Cross(slant,forward).normalized;
                float w=R(.7f,1.8f);
                s.Patch(top-across*w,foot-across*w*1.5f,foot+across*w*1.5f,top+across*w,0xffffff,j,0,0,1,1);
            }
            // Patch stores (u,v); the beam shader reads u across and v along the shaft.
            var shafts=s.Finish(strip,"Sun shafts",beams);
            var sr=shafts.GetComponent<MeshRenderer>();sr.shadowCastingMode=ShadowCastingMode.Off;sr.receiveShadows=false;
            return strip;
        }
        void Diamond(Vector3 p,float size,int col) {
            var q=up*size; var r=right*size*.78f;
            s.Quad(p-q,p-r,p+q,p+r,col);
        }
        Transform Arch(){
            Transform frame=Sculpt.Node(world,"The word gate");
            for(int i=0;i<2;i++){
                float side=2*i-1;
                for(int j=0;j<7;j++) {
                    var p=right*side*(.2f+.4f*j);
                    s.Tube(p,p+up*4.6f,.237f,.237f,j%2==0?0x184f45:0x176359,6);
                }
                for(int j=0;j<3;j++){
                    Vector3 p=V(1.4f*side,1+j*1.25f,-.28f);
                    Diamond(p,.64f,0xf5b636);Diamond(p-back*-.025f,.43f,0xb64c26);Diamond(p+back*.04f,.24f,0xffdc68);
                }
                doors[i]=s.Finish(frame,"Carved door",mat);
            }
            for(int side=-1;side<=1;side+=2){
                var p=right*side*2.98f;
                s.Limb(p,p+2.75f*up,p+5.5f*up,.398f,.35f,0x5d3628,12,3,Bark);
                for(int j=0;j<7;j++)s.Tube(p+up*(j*.75f),p+up*(j*.75f+.14f),.419f,.418f,0xe7922e,12);
            }
            s.Limb(V(-3.78f,4.86f,0),V(0,4.86f,0),V(3.78f,4.86f,0),.45f,.45f,0x764128,12,3,Bark);
            for(int j=-5;j<=5;j++) Diamond(V(j*.6f,4.86f,-.47f),.37f,j%2==0?0xfbb72a:0xffebbb);
            s.Finish(frame,"Woven lintel",mat);
            return frame;
        }
        void Shapes(){
            for(int i=0;i<6;i++){
                Vector3 a=V(Cos(i*PI/3)*.29f,0,Sin(i*PI/3)*.29f),b=V(Cos((i+1)*PI/3)*.29f,0,Sin((i+1)*PI/3)*.29f);
                s.Triangle(a,up*.382f,b,i%2==0?0xfff39a:0xffbf0e);
                s.Triangle(b,down*.344f,a,i%2==0?0xe97703:0xffbd0b);
            }
            prototypes[0]=s.Finish(world,"Gold",mat);
            s.Oval(V(0,.52f,0),V(.79f,.863f,.65f),0x6a5d4f,14,10,0,false,Rock);
            s.Oval(V(-.133f,1.09f,0),V(.512f,.534f,.49f),0x75675a,12,8,0,false,Rock);
            s.Oval(V(.586f,.28f,0),V(.365f,.487f,.516f),0x5f584b,12,8,0,false,Rock);
            for(int i=-1;i<=1;i+=2) s.Tube(V(0,.61f,-.69f),V(.4f*i,1.02f,-.68f),.078f,.078f,0xffbd4b,5);
            prototypes[1]=s.Finish(world,"Boulder",mat);
            s.Limb(V(-3,.35f,0),V(0,.37f,0),V(3,.35f,0),.345f,.345f,0x73371d,14,4,Bark);
            for(int i=-3;i<=3;i++) s.Tube(V(i-.09f,.35f,0),V(i+.09f,.35f,0),.362f,.362f,0xf4ac49,14);
            prototypes[2]=s.Finish(world,"Fallen tree",mat);
            s.Limb(V(-3.6f,2.33f,0),V(0,2.25f,0),V(3.6f,2.33f,0),.23f,.26f,0x533021,10,4,Bark);
            for(int i=-2;i<=2;i++){
                Crown(V(i,2.52f,0),1.12f);
                s.Triangle(V(i-.25f,2.37f,-.37f),V(i+.25f,2.37f,-.37f),V(i,1.91f,-.4f),0xffbf23);
            }
            prototypes[3]=s.Finish(world,"Low branch",mat);
            foreach(var p in prototypes)p.gameObject.SetActive(false);
        }
        Transform Dome(){
            // Sky glimpsed through the canopy. Drawn as part of the forest material, never shadowed.
            int rows=8,cols=24;
            s.Sheet(cols,rows,(u,t)=>{
                float a=u*2*PI, e=Lerp(-.12f,1.45f,t);
                return V(Cos(a)*Cos(e),Sin(e),Sin(a)*Cos(e))*171;
            },(u,t)=>0xffffff,true,Sky);
            var d=s.Finish(world,"Sky",mat);
            var r=d.GetComponent<MeshRenderer>();r.shadowCastingMode=ShadowCastingMode.Off;r.receiveShadows=false;
            return d;
        }
        public Forest(Transform root) {
            MaterialMap("_Weave","Grain",TextureWrapMode.Repeat);
            MaterialMap("_Bough","Bough",TextureWrapMode.Clamp);
            world=root;mat=new Material(Resources.Load<Shader>("Sunrise"));
            beams=new Material(Resources.Load<Shader>("Shafts"));
            lens=Sculpt.Node(root,"Chase camera").gameObject.AddComponent<Camera>();
            lens.clearFlags=CameraClearFlags.SolidColor;
            lens.nearClipPlane=.12f;lens.farClipPlane=184;
            lens.gameObject.AddComponent<AudioListener>();
            air=new Atmos(root,lens);
            focus=lens.gameObject.AddComponent<ForestLens>();
            kapi=new Mascot(root);
            for(int i=0;i<strips.Length;i++) strips[i]=Section(i);
            city=new Kin(world,strips);expedition=new Expedition(strips,world,mat,Riverbank,Shore);
            spray=new Droplets(world,city.Surface);
            dome=Dome();
            gate=Arch();Shapes();RiverHazards();
            s.Oval(zero,one*.029f,0xffec8a,4,2);
            spots[0]=s.Finish(root,"Sun motes",mat);
            spots[0].GetComponent<MeshRenderer>().shadowCastingMode=ShadowCastingMode.Off;
            for(int i=1;i<spots.Length;i++)spots[i]=Object.Instantiate(spots[0],world);
        }
        int stagedBranch;
        public void Stage(Trail run) {
            stagedBranch=run.Branch;
            for(int i=0;i<pickups.Length;i++){
                if(i>=run.markers.Count) { if(pickups[i]) pickups[i].gameObject.SetActive(false); continue; }
                int type=(int)run.markers[i].type;
                if(run.World==7 && !cargo[1])PortHazards();
                var prefab=run.World==7 && cargo[type]?cargo[type]:run.Canoe && riverHazards[type]?riverHazards[type]:prototypes[type];
                if(!pickups[i]) pickups[i]=Object.Instantiate(prefab,world);
                pickups[i].GetComponent<MeshFilter>().sharedMesh=prefab.GetComponent<MeshFilter>().sharedMesh;
                pickups[i].localRotation=Quaternion.identity;
            }
            open=0;
            air.Mission(1+(run.Level-1)%10);
        }
#if UNITY_EDITOR
        [UnityEditor.MenuItem("Congolingo/Test Kinshasa route meshes")]
        static void CheckFork(){
            var root=new GameObject("Route test"){hideFlags=HideFlags.HideAndDontSave};
            try{
                var forest=new Forest(root.transform);
                var course=JsonUtility.FromJson<Course>(Resources.Load<TextAsset>("ln").text);
                int logs=0,changed=0;
                foreach(int direction in new[]{-1,1}){
                    var run=new Congolingo.Ituri.Trail(course,new Passport{cleared=19},333);
                    if(!run.Select(2))throw new System.Exception("Mission unavailable");
                    run.StartRun();forest.Stage(run);
                    run.Distance=29;
                    run.Turn(direction);
                    for(int i=0;i<run.markers.Count;i++){
                        var slot=forest.pickups[i];
                        if(slot && slot.GetComponent<MeshFilter>().sharedMesh!=forest.prototypes[(int)run.markers[i].type].GetComponent<MeshFilter>().sharedMesh)changed++;
                    }
                    forest.Draw(run,0,false);
                    for(int i=0;i<run.markers.Count;i++){
                        var item=run.markers[i];
                        if(item.type==Item.Log)logs++;
                        var slot=forest.pickups[i];
                        if(!slot || slot.GetComponent<MeshFilter>().sharedMesh!=forest.prototypes[(int)item.type].GetComponent<MeshFilter>().sharedMesh)
                            throw new System.Exception("Wrong model at "+item.z);
                    }
                }
                if(logs==0 || changed==0)throw new System.Exception("Missing fork coverage");
                Debug.Log("Kinshasa mesh test passed: "+changed+" rebound slots, "+logs+" logs");
            }finally{Object.DestroyImmediate(root);}
        }
#endif
        public void Watch(float dt,bool running)=>air.Watch(dt,running);
        static bool crossSection(float d)=>Abs(Repeat(d,75)-37.5f)>4.5f;
        public void Draw(Trail run,float dt,bool still) {
            // Turn rewrites and sorts the route. Rebind the pool before any
            // newly assigned gem can animate an old obstacle mesh.
            if(run.mode==Mode.Running && stagedBranch!=run.Branch)Stage(run);
            bool camp=run.mode==Mode.Camp;
            bool prize=run.mode==Mode.Reward;
            if(run.mode!=Mode.Paused)elapsed+=dt;
            air.Mission(1+(run.Level-1)%10);
            focus.enabled=air.FullQuality;
            Shader.SetGlobalFloat("_CampFocus",camp?1:0);
            Shader.SetGlobalFloat("_FocusPass",focus.enabled?1:0);
            float t=elapsed, dist=run.Distance;
            Shader.SetGlobalFloat("_TrailOffset",dist);
            Shader.SetGlobalFloat("_RunnerX",run.X*Congolingo.Ituri.Trail.LaneWidth);
            for(int i=0;i<strips.Length;i++)
                strips[i].localPosition=forward*(Repeat(i*15-dist+22,75)-22);
            gate.gameObject.SetActive(!camp && !run.Scouting && run.Length-dist<46);
            gate.localPosition=forward*(run.Length-dist+3.4f)-(run.Canoe?up*.21f:zero);
            open=prize?MoveTowards(open,1,still?1:dt*1.37f):0;
            for(int i=0;i<2;i++)doors[i].localPosition=right*((i*2-1)*SmoothStep(0,3,open));
            for(int i=0;i<pickups.Length && pickups[i];i++){
                if(i>=run.markers.Count){pickups[i].gameObject.SetActive(false);continue;}
                var m=run.markers[i];float z=m.z-dist;
                bool gem=m.type==Item.Gem;
                bool visible=(!m.passed||!gem && z<0) && z<49 && z>(gem?0:-2.2f);
                var p=pickups[i];
                p.gameObject.SetActive(visible);
                if(!visible)continue;
                p.localPosition=V(m.lane*Congolingo.Ituri.Trail.LaneWidth,gem?1+run.Lift-run.Dive*5.06f+.105f*Sin(4*t+i):0,z);
                if(gem)p.localRotation=Quaternion.Euler(0,t*148,0);
            }
            for(int i=0;i<spots.Length;i++){
                float a=i*2.4f+t*.49f;
                spots[i].localPosition=prize?V(3*Sin(a)*open,Repeat(i*.59f+t*2,5),1+Cos(a)):V(2.6f*Sin(a),1.68f+1.33f*Cos(i+t),Repeat(i*2.21f-dist*.7f,20)-2);
            }
            city.Show(run.World);city.Draw(t,dist,still);
            kapi.Reflect(air.FullQuality && run.World==0 && !camp && crossSection(dist));
            kapi.Pose(t,dt,run,camp,still);
            expedition.Draw(run,still?0:t,still,kapi,air.FullQuality);
            spray.Step(dt,dist,!still && air.FullQuality && (run.World==0||run.Canoe||run.World==6) && run.mode==Mode.Running,run.Canoe?expedition.Splash:kapi.Footfall,run.Canoe?expedition.BladePoint:kapi.Landing,run.Canoe);
            float aspect=lens.aspect;
            float fov=Clamp(2*Rad2Deg*Atan(.39f/aspect),43,84);
            float cross=Repeat(dist,75);
            float crossing=(still||camp)?0:SmoothStep(0,1,(cross-20)/12)*SmoothStep(0,1,(51-cross)/10);
            float x=(prize||run.mode==Mode.Gate)?0:run.X*1.28f+(run.World==0?run.Ride*1.05f:0);
            bool active=run.mode==Mode.Running && !still;
            if(camp || still || dt>=.5f) {
                chaseX=x;chaseSpeed=bankAngle=cameraLift=0;
            } else if(dt>0) {
                chaseX=SmoothDamp(chaseX,x,ref chaseSpeed,.105f,25,dt);
                bankAngle=Lerp(bankAngle,active?Clamp(-chaseSpeed*.16f,-1.45f,1.45f):0,1-Exp(-dt*10));
                cameraLift=Lerp(cameraLift,active?.22f*run.Height:0,1-Exp(-dt*9));
            }
            float velocity=active?Clamp01((run.Speed-5)/7)*run.Pace:0;
            float impact=still?0:Sin(PI*run.Impact/.34f);
            lens.fieldOfView=fov+(active&&run.Finale?5*SmoothStep(0,1,(28-run.Remaining)/24):0)+4*crossing+velocity*2.4f;
            // Widen the view gradually as the clearing comes alongside the player.
            float clearing=run.World==8&&!camp&&!prize?SmoothStep(0,1,1-Abs(Repeat(dist+25,75)-37.5f)/12):0;
            float glance=0;
            if(run.World==1&&!camp&&!prize){
                float okapi=SmoothStep(0,1,1-Abs(Repeat(dist+32,75)-37.5f)/10);
                float herd=SmoothStep(0,1,1-Abs(Repeat(dist+22,75)-37.5f)/10);
                lens.fieldOfView+=5*(okapi+herd);
                glance=(herd-okapi)*(run.Scouting?.96f:.37f);
            }
            lens.fieldOfView+=clearing*5;
            float bob=active?run.Pace*.016f*Sin(4*PI*dist*(1.47f/run.Speed+.083f)):0;
            float fit=Tan(31*Deg2Rad)/Tan(.5f*fov*Deg2Rad);
            lens.transform.position=camp?V(.25f,1.18f,-4.82f*fit):
                V(chaseX,2.87f+bob+.87f*crossing+cameraLift-.056f*impact,-(5.25f+.76f*crossing+(run.Canoe?.31f:0))*fit-.18f*impact);
            lens.transform.LookAt(camp?V(.037f,1.171f,0):V(x*.87f+.43f*clearing+glance,1.295f+cameraLift*.66f,3.55f*fit));
            if(!camp)lens.transform.Rotate(0,0,bankAngle,Space.Self);
            if(!camp)lens.transform.position+=up*run.Lift*.85f;
            if(prize && run.Finale && !still){
                float a=SmoothStep(-.58f,.1f,open);
                lens.transform.position=V(Sin(a)*4,1.36f+open,-4.8f*Cos(a)*fit);
                lens.transform.LookAt(V(0,.75f,0));
            }
            dome.position=new Vector3(lens.transform.position.x,0,lens.transform.position.z);
            if(run.Dive>0){
                float depth=run.Dive;
                var aim=V(x*.87f+.43f*clearing+glance,1.295f-5.1f*depth,3.55f*fit);
                float follow=depth+1.76f*depth*(1-depth)*(1-depth);
                lens.transform.position=Lerp(lens.transform.position,V(chaseX,-3.18f,-4.82f*fit),follow);
                lens.transform.LookAt(aim);
                lens.transform.Rotate(0,0,bankAngle,Space.Self);
            }
            if(run.Canoe||run.World==7)expedition.ReflectRiver(lens,air.FullQuality&&lens.transform.position.y>.06f);
        }
    }
}
