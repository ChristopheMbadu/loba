using UnityEngine;
using System.IO;
using static UnityEngine.Mathf;

namespace Congolingo.Ituri {
    // The Blender Mbote rig, baked by Tools/mascot.py with world-aligned rest axes.
    internal sealed class Mascot {
        const float Unit=.48f;
        readonly Transform pivot;
        readonly Transform scarf;
        readonly Material cloth;
        readonly Transform[] bones;
        readonly Vector3[] rest;
        readonly Vector3[,] offsets;
        readonly Quaternion[,] turns;
        readonly SkinnedMeshRenderer skin;
        readonly int frames; readonly int[] parent;
        static readonly int[] Prints={Shader.PropertyToID("_Print0"),Shader.PropertyToID("_Print1")};
        static readonly int Hooves=Shader.PropertyToID("_Hooves");
        static Vector3 V(float x,float y,float z)=>new Vector3(x,y,z);
        static Quaternion Q(float x,float y,float z)=>Quaternion.Euler(x,y,z);
        static Vector3 Read(BinaryReader reader)=>V(reader.ReadSingle(),reader.ReadSingle(),reader.ReadSingle())*Unit;
        static Vector3 Short(BinaryReader reader)=>V(reader.ReadInt16(),reader.ReadInt16(),reader.ReadInt16())*(Unit/5000);
        readonly Vector4[] tracks=new Vector4[4];
        int track;
        readonly Material[] dry, wet;
        bool reflecting;
        public void Reflect(bool visible){
            if(visible==reflecting)return;
            reflecting=visible;
            skin.sharedMaterials=visible?wet:dry;
        }
        static readonly int Tracks=Shader.PropertyToID("_HoofTracks");
        float stride, facing, blend, lastHeight, compression, previousDistance;
        bool wasCamp;
        public bool Footfall { get; private set; }
        public Vector3 Landing {get;private set;}
        // A planted hoof moves backwards at exactly the scrolling speed.
        const float Sweep=.46f;
        static float Contact(float hz,float speed)=>Sweep*hz/speed;
        public Mascot(Transform world){
            pivot=Sculpt.Node(world,"Kapi • Mbote");
            using(var r=new BinaryReader(new MemoryStream(Resources.Load<TextAsset>("KapiRig").bytes))){
                int nv=r.ReadInt32(),nt=r.ReadInt32(),n=r.ReadInt32();frames=r.ReadInt32();
                parent=new int[n]; bones=new Transform[n];rest=new Vector3[n];
                var bind=new Matrix4x4[n];
                for(int i=0;i<n;i++)parent[i]=r.ReadInt32();
                for(int i=0;i<n;i++){
                    rest[i]=Read(r);
                    bones[i]=Sculpt.Node(parent[i]<0?pivot:bones[parent[i]],"Mbote "+i,rest[i]-(parent[i]<0?Vector3.zero:rest[parent[i]]));
                    bind[i]=Matrix4x4.Translate(-rest[i]);
                }
                offsets=new Vector3[n,frames];turns=new Quaternion[n,frames];
                for(int i=0;i<n;i++)for(int f=0;f<frames;f++){
                    offsets[i,f]=Read(r);
                    turns[i,f]=new Quaternion(r.ReadSingle(),r.ReadSingle(),r.ReadSingle(),r.ReadSingle()).normalized;
                }
                var v=new Vector3[nv];var normals=new Vector3[nv];var colors=new Color32[nv];
                var blink=new Vector3[nv];var weights=new BoneWeight[nv];var tri=new int[nt];
                for(int i=0;i<nv;i++){
                    v[i]=Short(r);normals[i]=V(r.ReadSByte(),r.ReadSByte(),r.ReadSByte()).normalized;
                    colors[i]=new Color32(r.ReadByte(),r.ReadByte(),r.ReadByte(),r.ReadByte());
                    int b=r.ReadByte(),c=r.ReadByte();float w=r.ReadByte()/255f;
                    weights[i]=new BoneWeight{boneIndex0=b,boneIndex1=c,weight0=w,weight1=1-w};
                    blink[i]=Short(r);
                }
                for(int i=0;i<nt;i++)tri[i]=nv<=65535?r.ReadUInt16():(int)r.ReadUInt32();
                var mesh=new Mesh{name="Kapi | Blender splash rig"};
                if(nv>65535)mesh.indexFormat=UnityEngine.Rendering.IndexFormat.UInt32;
                mesh.vertices=v;mesh.SetUVs(0,v);mesh.normals=normals;mesh.colors32=colors;mesh.triangles=tri;
                mesh.bindposes=bind;mesh.boneWeights=weights;mesh.AddBlendShapeFrame("Blink",100,blink,null,null);
                skin=pivot.gameObject.AddComponent<SkinnedMeshRenderer>();
                skin.sharedMesh=mesh;skin.bones=bones;skin.rootBone=pivot;
                skin.sharedMaterial=new Material(Resources.Load<Shader>("Mascot"));
                var weave=new Sculpt();
                weave.Oval(Vector3.zero,V(.25f,.073f,.232f),0xffffff,18,8);
                weave.Limb(V(0,0,-.15f),V(.17f,-.16f,-.26f),V(.28f,-.31f,-.33f),.088f,.035f,0xffffff);
                cloth=new Material(Resources.Load<Shader>("Sunrise"));
                scarf=weave.Finish(bones[4],"Scarf",cloth);
                dry=new[]{skin.sharedMaterial};
                wet=new[]{skin.sharedMaterial,new Material(Resources.Load<Shader>("Puddle"))};
                skin.quality=SkinQuality.Bone2;
                skin.localBounds=new Bounds(Vector3.up,new Vector3(2.4f,3.1f,2.6f));
            }
        }
        void Wave(float t){
            float f=Repeat(t*30,frames-1);int k=(int)f;float u=f-k;
            for(int i=0;i<bones.Length;i++){
                bones[i].localPosition=Vector3.Lerp(offsets[i,k],offsets[i,k+1],u);
                bones[i].localRotation=Quaternion.Slerp(turns[i,k],turns[i,k+1],u);
            }
        }
        // Solve thigh and shin from the planted hoof, keeping the knee pointed forward.
        void Leg(int i,float side,float phase,float g,float air,float down,float crouch,float hz,float speed){
            var thigh=bones[i];var shin=bones[i+1];var hoof=bones[i+2];
            var hip=pivot.InverseTransformPoint(thigh.position);
            float a=(rest[i+1]-rest[i]).magnitude,b=(rest[i+2]-rest[i+1]).magnitude;
            float contact=Contact(hz,speed);
            float u=Clamp01((phase-contact)/(1-contact));
            // Recover heel first, then bring the leg through before the next strike.
            float lift=Sin(PI*u)*SmoothStep(0,1,u*7)*SmoothStep(0,1,(1-u)*7);
            float reach=phase<contact ? .20f-Sweep*phase/contact :
                Lerp(-.26f,.20f,SmoothStep(0,1,u))-
                // Match the contact velocity at both ends of the recovery arc.
                (speed/hz-Sweep)*u*(1-u)*(1-2*u)*Exp(-8*u*(1-u));
            float swing=g*lift;
            float clearance=(.255f+.048f*Cos(PI*u)-.105f*crouch)*swing;
            var goal=V(rest[i+2].x*.92f,rest[i+2].y+clearance,reach*g+.022f);
            goal=Vector3.Lerp(goal,V(rest[i+2].x,.32f+.11f*side*down,.24f*side-.09f),air);
            Vector3 dir=(goal-hip).normalized;
            float d=Clamp((goal-hip).magnitude,Abs(a-b)+.001f,a+b-.001f);
            float along=(a*a-b*b+d*d)/(2*d);
            Vector3 knee=dir*along+Vector3.ProjectOnPlane(Vector3.forward,dir).normalized*Sqrt(Max(0,a*a-along*along));
            thigh.rotation=pivot.rotation*Quaternion.FromToRotation(rest[i+1]-rest[i],knee);
            shin.rotation=pivot.rotation*Quaternion.FromToRotation(rest[i+2]-rest[i+1],dir*d-knee);
            hoof.rotation=pivot.rotation*Q(54*swing*(1-u)-10*swing*u+air*(side>0?-10:36),-side*4,0);
        }
        void Arm(int i,float side,float drive,float air,float crouch){
            var upper=bones[i];var lower=bones[i+1];
            var swing=Q(-drive*46+15*crouch,0,side*(air*41+6));
            // The two shoulders have different bind poses in the original wave.
            var a=Quaternion.FromToRotation(rest[i+1]-rest[i],V(side*.13f,-.2f,-.055f));
            var b=Quaternion.FromToRotation(rest[i+2]-rest[i+1],V(side*.025f,-.023f,.21f));
            upper.localRotation=swing*a;
            lower.localRotation=Quaternion.Inverse(a)*Q(-12*drive,0,0)*b;
            bones[i+2].localRotation=Q(0,0,side*6);
        }
        public static float Heave(float t)=>.032f*Sin(t*3.2f)+.015f*Sin(t*5.1f);
        void Row(int i,bool top,float t,float crouch){
            float phase=t*4.2f;
            var target=top?V(.044f,1.26f-.036f*Cos(phase),.19f-.047f*Sin(phase)):
                           V(.395f,.94f+.102f*Cos(phase),.168f+.158f*Sin(phase));
            target.y-=.24f*crouch;
            Vector3 v=target-pivot.InverseTransformPoint(bones[i].position);
            var a=rest[i+1]-rest[i];var b=rest[i+2]-rest[i+1];
            float d=Clamp(v.magnitude,Abs(a.magnitude-b.magnitude)+.001f,a.magnitude+b.magnitude-.001f);
            var dir=v.normalized;
            float x=(a.sqrMagnitude-b.sqrMagnitude+d*d)/(2*d);
            var joint=dir*x+Vector3.ProjectOnPlane(V(top?-1:1,-1,-.4f),dir).normalized*Sqrt(Max(0,a.sqrMagnitude-x*x));
            bones[i].rotation=pivot.rotation*Quaternion.FromToRotation(a,joint);
            bones[i+1].rotation=pivot.rotation*Quaternion.FromToRotation(b,dir*d-joint);
        }
        public Vector3 Grip(int side)=>bones[side==0?13:16].position;
        public void Pose(float t,float dt,Trail run,bool camp,bool still){
            scarf.gameObject.SetActive(run.book.style>0);
            cloth.SetColor("_Fabric",Sculpt.Paint(KapiRun.Scarves[run.book.style]));
            bool wave=camp||run.mode==Mode.Reward;
            bool moving=run.mode==Mode.Running||run.mode==Mode.Paused;
            float deck=moving&&run.World==7?run.Lift:0;
            float jump=moving?run.Height-deck:0;
            if(wave || run.Distance<previousDistance)System.Array.Clear(tracks,0,tracks.Length);
            float traveled=Max(0,run.Distance-previousDistance);previousDistance=run.Distance;
            if(wasCamp && !wave) {facing=0;stride=0;}
            wasCamp=wave;
            float speed=run.Speed,hz=1.47f+speed*.083f;
            float advance=traveled*hz/speed;
            bool riding=run.World==3||run.World==5||run.World==6||(run.World==7&&run.Lift>.015f);
            Footfall=!riding&&moving && run.Blocked==null && jump==0 && (lastHeight>0 || Repeat(stride,.5f)+advance>=.5f);
            stride=Repeat(stride+advance,1);
            blend=MoveTowards(blend,moving&&!riding?run.Pace:0,dt*5);
            if(lastHeight>0 && jump==0)compression=1;
            lastHeight=jump;compression=MoveTowards(compression,0,dt*4.5f);
            float air=SmoothStep(0,1,jump/.5f),g=blend*(1-air);
            float side=moving?Clamp(run.Lane-run.X,-1,1):0;
            float crouch=moving?run.Crouch:0,phase=2*PI*stride;
            float brace=moving?Sin(PI*run.Impact/.34f):0;
            facing=LerpAngle(facing,wave?194:side*19,still?1:1-Exp(-dt*12));
            pivot.localPosition=V(moving?run.X*Trail.LaneWidth:0,deck+jump+(moving?(run.World==5?.51f+run.RailHop:run.World==3||run.World==6?.25f:0):0),0);
            pivot.localRotation=Q(0,facing,run.World==0?-run.Ride*42:0);
            if(run.Canoe&&moving){
                pivot.localPosition+=Vector3.up*(Heave(t)-.035f);
                pivot.localRotation=Q(1.23f*Sin(t*3.2f),side*10,-3*side+1.42f*Sin(t*4.2f));
            }
            float swim=SmoothStep(0,1,run.Dive*1.75f);
            if(swim>0){
                pivot.localPosition+=Vector3.down*(4.7f*run.Dive)+Vector3.forward*(-.69f*swim);
                pivot.localRotation=Quaternion.Slerp(pivot.localRotation,Q(64+4*Sin(t*4),side*20,9*Sin(t*4.6f)),swim);
            }
            if(run.World==0)pivot.localPosition+=Vector3.right*run.Ride*.69f;
            if(run.World==2)crouch=Max(crouch,run.Ride);
            skin.SetBlendShapeWeight(0,still?0:100*Pow(Max(0,Cos(2.7f*t+1.3f)),110));
            if(wave) Wave(still?0:t);
            else {
                for(int i=0;i<bones.Length;i++){
                    bones[i].localPosition=rest[i]-(i==0?Vector3.zero:rest[parent[i]]);
                    bones[i].localRotation=Quaternion.identity;
                }
                float step=phase-PI*Contact(hz,speed);
                float drive=g*Cos(step+.75f),beat=Cos(2*step);
                float weight=g*Cos(step);
                float drop=.23f*crouch+.06f*brace+.064f*Sin(PI*compression)+g*(.061f+.042f*beat);
                bones[1].localPosition+=V(-.036f*weight,-drop+.004f*Sin(t*3),-.022f*g*Sin(2*step));
                bones[1].localRotation=Q(0,drive*8,-side*9+weight*2);
                bones[2].localRotation=Q(13*g+39*crouch+8*air-8*brace,-17*drive,0);
                bones[3].localRotation=Q(2*g+6*crouch,-6*drive,0);
                bones[4].localRotation=Q(-9*g-9*crouch,9*drive,0);
                bones[5].localRotation=Q(-2*g-5*crouch+4*Sin(t*2)*(.4f-.4f*g),14+5*drive,-5+drive*2+5*side);
                bones[10].localRotation=Q(8*g*Cos(2*step-1.1f),0,0);
                bones[17].localRotation=Q(-14*g+10*Cos(2*step-.9f)*g,31+26*Sin(step-.7f)*g+7*Sin(t*3),-7*g);
                bones[18].localRotation=Q(11*Sin(2*step-1.45f)*g,16*g*Cos(step-.7f),0);
                for(int k=0;k<2;k++){
                    float sign=k==0?-1:1;
                    bones[8+k].localRotation=Q(-22*g-32*crouch-9*air+(9+sign*1.4f)*g*Cos(2*step-1.1f-sign*.15f)-12*Sin(PI*compression),0,sign*(6+3*Sin(t*4+k)));
                    Leg(19+3*k,sign,Repeat(stride+.5f*k,1),g,air,run.Jump,crouch,hz,speed);
                    Arm(11+3*k,sign,deck>0?sign*drive:riding?sign*.36f*Sin(t*4):sign*drive,air+.55f*SmoothStep(0,1,deck),crouch);
                    if(run.Canoe && moving)Row(11+3*k,k==0,t,crouch);
                    if(swim>0){
                        int arm=11+3*k;
                        float sweep=t*4.6f+k*PI;
                        Vector3 a=V(sign*(.19f+.086f*Sin(sweep)),.21f*Cos(sweep),.15f*Sin(sweep));
                        Vector3 b=V(sign*.11f,.25f*Cos(sweep+.43f),.18f*Sin(sweep+.43f));
                        bones[arm].rotation=Quaternion.Slerp(bones[arm].rotation,pivot.rotation*Quaternion.FromToRotation(rest[arm+1]-rest[arm],a),swim);
                        bones[arm+1].rotation=Quaternion.Slerp(bones[arm+1].rotation,pivot.rotation*Quaternion.FromToRotation(rest[arm+2]-rest[arm+1],b),swim);
                        bones[19+k*3].localRotation*=Q(swim*23*Sin(sweep+1.4f),0,sign*swim*7);
                        bones[20+k*3].localRotation*=Q(swim*17*Cos(sweep),0,0);
                    }
                    if((run.World==4||run.World==1||run.World==9)&&run.Ride>0){
                        int arm=11+3*k;
                        float hold=SmoothStep(0,1,run.Ride*5);
                        Quaternion a=pivot.rotation*Quaternion.FromToRotation(rest[arm+1]-rest[arm],V(sign*.155f,.082f,.043f));
                        Quaternion b=pivot.rotation*Quaternion.FromToRotation(rest[arm+2]-rest[arm+1],V(sign*.06f,.20f,.12f));
                        bones[arm].rotation=Quaternion.Slerp(bones[arm].rotation,a,hold);
                        bones[arm+1].rotation=Quaternion.Slerp(bones[arm+1].rotation,b,hold);
                    }
                }
            }
            for(int k=0;k<2;k++){
                Vector3 foot=bones[21+k*3].TransformPoint(V(0,-.131f,.09f));
                Shader.SetGlobalVector(Prints[k],new Vector4(foot.x,foot.z,Clamp01(1-foot.y*6),0));
            }
            for(int j=0;j<tracks.Length;j++)tracks[j].w+=dt;
            if(Footfall && !still) {
                // Store the mark in trail coordinates so it stays on the same patch of mud.
                int leg=stride<.5f?21:24;
                var stamp=Landing=bones[leg].TransformPoint(V(0,-.13f,.09f));
                tracks[track]=new Vector4(stamp.x,stamp.z+run.Distance,1,0);
                track=(track+1)%tracks.Length;
            }
            Shader.SetGlobalVectorArray(Tracks,tracks);
            Shader.SetGlobalVector(Hooves,new Vector4(pivot.localPosition.x,0,1-(deck+jump)*.56f,1));
        }
    }
}
