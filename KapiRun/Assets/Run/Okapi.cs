using UnityEngine;
using System.Collections.Generic;
using System.IO;
using static UnityEngine.Mathf;

namespace Congolingo.Ituri
{
    // All the bind coordinates are shared with Tools/sculpt.py. The visible hide is
    // one continuous surface from the nose to the four pasterns.
    //
    // Skeleton: 0 thorax, 1 cervical spine, 2 poll, 3 loins (pelvis), then three bones
    // per leg in the order front left, front right, hind left, hind right. The loins
    // let the back flex and extend through each stride of the gallop.
    internal sealed class Okapi
    {
        const int Dark=0x251819, Velvet=0x42251f, Horn=0x2b1f1c;
        readonly Transform pivot,body,loins,neck,head,tail,brush;
        readonly Transform[] thighs=new Transform[4], shins=new Transform[4], feet=new Transform[4], ears=new Transform[2], eyes=new Transform[2];
        readonly Vector3[] hip=new Vector3[4], knee=new Vector3[4], ankle=new Vector3[4];
        readonly float[] upper=new float[4], lower=new float[4], restUpper=new float[4], restLower=new float[4];
        readonly List<Transform> skeleton=new List<Transform>();
        static readonly int[] Prints={Shader.PropertyToID("_Print0"),Shader.PropertyToID("_Print1"),Shader.PropertyToID("_Print2"),Shader.PropertyToID("_Print3")};
        static readonly int Hooves=Shader.PropertyToID("_Hooves");
        float cycle,turn,landing,lastHeight,gaitBlend,tailLag,neckLag;
        static Vector3 V(float x,float y,float z)=>new Vector3(x,y,z);
        static float Ramp(float lo,float hi,float x)=>SmoothStep(0,1,InverseLerp(lo,hi,x));
        // Angle of a mostly downward segment in the sagittal plane. Positive swings the lower end backward,
        // which matches a positive rotation about X in Unity.
        static float Sag(Vector3 from,Vector3 to)=>Atan2(-(to.z-from.z),-(to.y-from.y))*Rad2Deg;
        Transform Bone(Transform parent,string name,Vector3 bind){
            var bone=Sculpt.Node(parent,name);
            bone.position=bind;skeleton.Add(bone);return bone;
        }
        static BoneWeight Bind(Vector3 p) {
            float y=p.y,z=p.z,x=Abs(p.x);
            var w=new float[16];
            float trunk=1;
            float neckShare=Ramp(1.35f,1.88f,y+.38f*(z-.48f))*Ramp(.22f,.56f,z);
            float inner=Ramp(.80f,1.05f,z+.34f*(y-1.85f));
            if(y<1.4f) {
                bool rear=z<0;
                int start=4+(rear?6:0)+(p.x>0?3:0);
                // Each leg pulls only the skin around its own shoulder or haunch, never the belly between them.
                float zone=(1-Ramp(.12f,.3f,Abs(z-(rear?-.57f:.47f))))*Ramp(.02f,.13f,x);
                float muscle=1-Ramp(.785f,1.386f,y);
                float leg=Lerp(1,zone*muscle,Ramp(.744f,.99f,y));
                int b=start,c=start+1;
                float lowerShare=1-Ramp(.428f,.684f,y);
                if(y<.32f){b=start+1;c=start+2;lowerShare=1-Ramp(.139f,.25f,y);}
                w[b]+=leg*(1-lowerShare);w[c]+=leg*lowerShare;
                trunk=1-leg;
            } else {
                w[1]+=neckShare*(1-inner);w[2]+=neckShare*inner;
                trunk=1-neckShare;
            }
            // The loins carry the croup, flanks behind the last rib and the hind legs' upper attachment.
            float loinShare=Ramp(-.02f,-.36f,z+.08f*(y-1.2f));
            w[0]+=trunk*(1-loinShare);w[3]+=trunk*loinShare;
            // The mobile renderer can use two skin weights per vertex. Keep the
            // dominant influence first and normalize after dropping the rest.
            int a=0,s=0;
            for(int i=1;i<w.Length;i++)if(w[i]>w[a])a=i;
            s=a==0?1:0;
            for(int i=0;i<w.Length;i++)if(i!=a && w[i]>w[s])s=i;
            float sum=w[a]+w[s];
            if(sum<=0)return new BoneWeight{boneIndex0=0,boneIndex1=0,weight0=1,weight1=0};
            return new BoneWeight{boneIndex0=a,boneIndex1=s,weight0=w[a]/sum,weight1=w[s]/sum};
        }
        void Skin(){
            var file=Resources.Load<TextAsset>("Okapia");
            using(var data=new BinaryReader(new MemoryStream(file.bytes))){
                int count=data.ReadInt32(),indices=data.ReadInt32();
                var weights=new BoneWeight[count];
                var v=new Vector3[count];
                var tris=new int[indices];
                for(int i=0;i<count;i++){
                    v[i]=V(data.ReadSingle(),data.ReadSingle(),data.ReadSingle());weights[i]=Bind(v[i]);
                }
                for(int i=0;i<indices;i++)tris[i]=data.ReadUInt16();
                var mesh=new Mesh{name="Okapia | continuous coat"};
                mesh.vertices=v;mesh.SetUVs(0,new List<Vector3>(v));mesh.triangles=tris;
                mesh.RecalculateNormals();
                // Hair direction for the strand highlight: back along the body, down the legs and neck,
                // from the nose toward the poll on the face.
                var normals=mesh.normals;
                var flow=new Vector4[count];
                for(int i=0;i<count;i++){
                    var p=v[i];
                    float legs=1-Ramp(.78f,1.0f,p.y), face=Ramp(.95f,1.15f,p.z)*Ramp(1.6f,1.8f,p.y), neckHair=Ramp(.35f,.7f,p.z)*Ramp(1.25f,1.5f,p.y)*(1-face);
                    var d=Vector3.Lerp(V(0,-.25f,-1),V(0,-1,-.08f),legs);
                    d=Vector3.Lerp(d,V(0,-.75f,-.35f),neckHair);
                    d=Vector3.Lerp(d,V(0,.32f,-1),face);
                    var n=normals[i];
                    var tn=(d-n*Vector3.Dot(d,n)).normalized;
                    if(tn.sqrMagnitude<.5f)tn=Vector3.Cross(n,Vector3.right).normalized;
                    flow[i]=new Vector4(tn.x,tn.y,tn.z,1);
                }
                mesh.tangents=flow;
                var bind=new Matrix4x4[skeleton.Count];
                for(int i=0;i<bind.Length;i++)bind[i]=skeleton[i].worldToLocalMatrix*pivot.localToWorldMatrix;
                mesh.bindposes=bind;mesh.boneWeights=weights;
                var skin=pivot.gameObject.AddComponent<SkinnedMeshRenderer>();
                skin.sharedMesh=mesh;skin.bones=skeleton.ToArray();skin.rootBone=body;
                skin.localBounds=new Bounds(Vector3.zero,Vector3.one*6);
                skin.quality=SkinQuality.Bone2;
                skin.sharedMaterial=new Material(Resources.Load<Shader>("Velvet"));
                skin.updateWhenOffscreen=true;
                skin.shadowCastingMode=UnityEngine.Rendering.ShadowCastingMode.On;
                skin.receiveShadows=true;
            }
        }
        public Okapi(Transform world,Material mat) {
            var s=new Sculpt();
            pivot=Sculpt.Node(world,"Okapia johnstoni");
            body=Bone(pivot,"Thorax",V(0,1.14f,0));
            neck=Bone(body,"Cervical spine",V(0,1.44f,.522f));
            head=Bone(neck,"Poll",V(0,1.97f,.916f));
            loins=Bone(body,"Loins",V(0,1.31f,-.16f));
            for(int i=0;i<4;i++){
                bool rear=i>=2;
                float side=i%2==0?-1:1;
                hip[i]=V(.193f*side,1.168f,rear?-.53f:.463f);
                knee[i]=V(.193f*side,.54f,rear?-.676f:.504f);
                ankle[i]=V(.193f*side,.184f,rear?-.643f:.484f);
                thighs[i]=Bone(rear?loins:body,rear?"Haunch":"Shoulder",hip[i]);
                shins[i]=Bone(thighs[i],rear?"Hock":"Carpus",knee[i]);
                feet[i]=Bone(shins[i],"Fetlock",ankle[i]);
                upper[i]=Vector3.Distance(hip[i],knee[i]);lower[i]=Vector3.Distance(knee[i],ankle[i]);
                restUpper[i]=Sag(hip[i],knee[i]);restLower[i]=Sag(knee[i],ankle[i]);
                // Paired keratin toes with level soles, a hairline coronet and dew claws behind the fetlock.
                for(int k=-1;k<=1;k+=2){
                    var toe=V(k*.026f,-.179f,.069f);
                    s.Tube(toe,V(k*.019f,-.088f,.036f),.041f,.036f,0x2e211e,12);
                    s.Oval(toe+V(0,.029f,.022f),V(.034f,.029f,.055f),0x372724,12,8);
                    s.Oval(V(k*.03f,-.045f,-.045f),V(.012f,.016f,.014f),Horn,8,5);
                }
                s.Finish(feet[i],"Split hoof",mat);
            }
            Skin();
            for(int i=0;i<2;i++){
                float side=i==0?-1:1;
                // Sclera is mostly concealed. A small light catch and rims give the eye depth.
                s.Oval(Vector3.zero,V(.025f,.028f,.034f),0x201110,20,12);
                s.Oval(V(.014f*side,.002f,.004f),V(.014f,.022f,.027f),0x623421,16,10);
                s.Oval(V(.022f*side,0,.01f),V(.008f,.018f,.022f),0x08070a,16,10);
                s.Oval(V(.03f*side,.011f,.011f),V(.004f,.0045f,.005f),0xf5fbff);
                for(int h=0;h<8;h++){
                    float z=h*.0065f-.025f, y=.033f-z*z*15;
                    s.Tube(V(side*.01f,y,z),V(side*.036f,y+.009f,z-.011f),.0023f,.0004f,Dark,4);
                }
                eyes[i]=s.Finish(head,"Eye",mat,V(.135f*side,.043f,.146f));
                // Short skin-covered ossicones with bare tips. Nostrils are painted in the coat shader.
                s.Limb(V(.064f*side,.11f,.02f),V(.071f*side,.17f,.008f),V(.078f*side,.212f,-.012f),.03f,.018f,Velvet,10,4,0,Dark);
                s.Oval(V(.078f*side,.214f,-.012f),V(.017f,.014f,.017f),0x8f7a63,10,6);
                s.Finish(head,"Ossicone",mat);
                // Large cupped pinna with a rolled dark rim, pale fringe and shaded interior.
                s.Sheet(10,16,(u,t)=>Ear(t,u*2-1),(u,t)=>Abs(u*2-1)>.86f||t>.95f?Dark:t<.2f?0x45221b:Abs(u*2-1)>.68f?0xc7a781:t<.55f?0x875341:0xa57660);
                s.Sheet(10,16,(u,t)=>Ear(t,u*2-1)+EarBack(t,u*2-1),(u,t)=>Abs(u*2-1)>.9f||t>.95f?Dark:0x3c221d,true);
                ears[i]=s.Finish(head,"Pinna",mat,V(.083f*side,.093f,-.016f));
            }
            s.Limb(Vector3.zero,V(0,-.2f,-.04f),V(0,-.4f,-.058f),.034f,.017f,Dark,10,5);
            tail=s.Finish(loins,"Tail",mat,V(0,.025f,-.668f));
            for(int k=0;k<22;k++){
                float a=k*2.4f, l=.82f+.18f*Sin(k*1.7f);
                var tip=V(.043f*Sin(a),(-.238f-.077f*Cos(a*3))*l,-.02f+.025f*Cos(a));
                var mid=V(.033f*Sin(a),-.145f*l,-.04f+.025f*Cos(a));
                s.Limb(Vector3.zero,mid,tip,.012f,.0015f,k%3==0?Velvet:Dark,5,3);
            }
            brush=s.Finish(tail,"Tail brush",mat,V(0,-.389f,-.058f));
        }
        static Vector3 Ear(float t,float u){
            float w=.106f*Pow(Max(0,Sin(PI*Min(t,.985f))),.88f)*(.93f+.18f*t);
            // The pinna is cupped: deepest near the middle, the rim rolls slightly inward.
            return V(u*w,.337f*t,w*(.83f*u*u-.46f)+.041f*t*t-.012f*Pow(Abs(u),6));
        }
        static Vector3 EarBack(float t,float u)=>V(0,0,-.0045f-.004f*(1-u*u)*Sin(PI*t));

        // Two-bone leg in the sagittal plane, solved from the hip's current position.
        void Reach(int i,Vector3 target,float parentPitch,float hoof){
            bool rear=i>1;
            Vector3 h=pivot.InverseTransformPoint(thighs[i].position);
            Vector3 d=target-h; d.x=0;
            float len=Max(.05f,Min(d.magnitude,(upper[i]+lower[i])*.995f));
            float aim=Atan2(-d.z,-d.y)*Rad2Deg;
            float bend=Acos(Clamp((upper[i]*upper[i]+len*len-lower[i]*lower[i])/(2*upper[i]*len),-1,1))*Rad2Deg;
            // The carpus folds with the knee forward. The hock folds with the point of hock behind.
            float first=rear?aim+bend:aim-bend;
            Vector3 k=h+V(0,-Cos(first*Deg2Rad),-Sin(first*Deg2Rad))*upper[i];
            Vector3 f=h+d.normalized*len;
            float second=Sag(k,f);
            float dThigh=first-restUpper[i], dShin=second-restLower[i];
            thighs[i].localRotation=Quaternion.Euler(dThigh-parentPitch,0,0);
            shins[i].localRotation=Quaternion.Euler(dShin-dThigh,0,0);
            feet[i].localRotation=Quaternion.Euler(hoof-dShin,0,0);
        }
        public void Pose(float t,float dt,Trail run,bool camp,bool still) {
            bool gait=run.mode==Mode.Running || run.mode==Mode.Paused;
            if(still&&!gait)t=0;
            float j=gait?run.Height:0;
            float air=Ramp(.02f,.35f,j);
            float crouch=gait?run.Crouch:0;
            // Blend into and out of the gallop so the camp idle and the run never pop.
            gaitBlend=MoveTowards(gaitBlend,gait?run.Pace:0,still?1:dt*3.2f);
            float g=gaitBlend*(1-air);
            float speed=Max(1f,run.Speed*run.Pace);
            if(!gait)speed=6.6f;
            float hz=1.3f+speed*.112f;
            if(run.mode!=Mode.Paused)cycle=Repeat(cycle+dt*hz*Max(g,.0001f),1);
            // Landing compression after a jump, felt through the legs and the neck.
            if(lastHeight>.05f && j<=.001f)landing=1;
            lastHeight=j;
            landing=MoveTowards(landing,0,dt*3.6f);
            float brace=gait?Sin(PI*run.Impact/.34f):0;
            float land=Sin(PI*landing)*landing+brace;
            float c=cycle, tau=2*PI;
            // Transverse gallop: right hind, left hind, right fore, left fore, then a gathered suspension.
            // The body rides highest in suspension, pitches nose-down as the forelegs land and the back
            // rounds as the hind legs swing under it.
            float rise=g*(.052f*Cos(tau*(c-.3f))+.012f*Cos(2*tau*(c-.12f)));
            float pitch=-6*brace+g*5.5f*Cos(tau*(c-.87f))-15*air*(run.Jump-.5f)*2;
            float flex=g*8.5f*Cos(tau*(c-.8f))+air*Lerp(-7,6,Ramp(.4f,.6f,run.Jump));
            turn=LerpAngle(turn,camp?119:gait?(run.Lane-run.X)*18:0,1-Exp(-dt*9));
            pivot.localEulerAngles=V(0,turn,0);
            pivot.localPosition=V(camp?-.083f:run.X*Trail.LaneWidth,j,0);
            float breathe=.005f*Sin(2.65f*t);
            body.localPosition=V(0,1.14f-.022f*g+rise+breathe-.21f*crouch-.07f*land,0);
            float lean=gait?Clamp((run.Lane-run.X)*-6,-6,6):0;
            body.localEulerAngles=V(pitch+5*land,0,g*1.4f*Sin(tau*c)+lean);
            loins.localEulerAngles=V(flex,0,-g*1.1f*Sin(tau*c));
            // The neck pumps against the forehand and the head counter-rotates to keep the eyes level.
            float pump=g*7.5f*Cos(tau*(c-.93f));
            neckLag=Lerp(neckLag,pump,1-Exp(-dt*14));
            neck.localEulerAngles=V(2+g*15+neckLag+32*crouch-6*air+9*land+1.7f*Sin(2.2f*t),camp?7+5*Sin(t*1.41f):0,0);
            head.localEulerAngles=V(2-10*g-.75f*neckLag-pitch*.6f-15*crouch+4*air-5*land+.94f*Sin(t*2.95f),camp?22+7*Sin(1.34f*t+.76f):0,0);
            // The tail streams back with speed and trails the hindquarters by a fraction of a stride.
            tailLag=Lerp(tailLag,flex,1-Exp(-dt*6));
            tail.localEulerAngles=V(4+g*30+18*air+6*Sin(tau*c-1.2f)*g-.6f*tailLag,0,8*Sin(3*t)*(1-g)+7*g*Sin(tau*c));
            brush.localEulerAngles=V(-6+12*g*Sin(tau*c-1.9f)+10*air,0,12*Sin(t*3-.84f));
            for(int i=0;i<2;i++) {
                float side=i==0?1:-1, flick=Pow(Max(0,Cos(t*2.7f+i*3.6f)),23)*(1-g);
                ears[i].localEulerAngles=V(-12-31*g-10*air+5*Sin(t*5+i),-side*(12+24*flick+8*g),side*(36+5*Cos(t*4+i)+11*flick-6*g));
                eyes[i].localScale=V(1,1-.92f*Pow(Max(0,Cos(t*1.55f+1)),340),1);
            }
            float bodyPitch=pitch+5*land, pitchRear=bodyPitch+flex;
            for(int i=0;i<4;i++) {
                bool rear=i>1;
                // Footfall offsets: right hind leads the hind pair, right fore leads the forelegs.
                float offset=rear?(i==3?.65f:.515f):(i==1?.135f:0);
                float u=Repeat(c+offset,1);
                float stance=Clamp(.86f*hz/speed,.2f,.42f);
                float stride=speed*.5f*stance/hz;
                float f=Clamp01((u-stance)/(1-stance));
                float lift=Sin(PI*Pow(f,.8f));
                // Stance sweeps the hoof back under the body. Swing folds the limb and carries it forward fast.
                float reach=u<stance?Lerp(stride,-stride,u/stance):-stride*Cos(PI*SmoothStep(0,1,f));
                float up=g*(1-.45f*crouch)*(rear?.24f*Sin(PI*Pow(f,1.25f)):.4f*lift*(1+.25f*(f<.5f?1:0)));
                Vector3 ground=V(ankle[i].x,.184f+up,ankle[i].z+g*reach*(rear?.9f:1.05f)+(rear?.1f:.03f)*g+(rear?-1:1)*crouch*.14f);
                // In the air the forelegs tuck under the chest and the hind legs push out then fold.
                Vector3 h=pivot.InverseTransformPoint(thighs[i].position);
                float rising=Ramp(.4f,.6f,run.Jump);
                Vector3 tuck=h+(rear?V(0,-.66f+.12f*rising,-.05f-.32f*rising):V(0,-.5f-.18f*(1-rising),.16f+.14f*(1-rising)));
                tuck.x=ankle[i].x;
                Vector3 target=Vector3.Lerp(ground,tuck,air);
                if(!gait){target=ground;target.y=.184f;}
                // Hooves stay flat in stance and flip back as the fetlock flexes in swing.
                float hoof=g*(u<stance?-8*Sin(PI*u/stance):lift*(rear?55:75)*(1-f*.6f))+air*(rear?40:70);
                Reach(i,target,rear?pitchRear:bodyPitch,hoof);
                var p=feet[i].position;
                Shader.SetGlobalVector(Prints[i],new Vector4(p.x,p.z,Clamp01(1-(p.y-.181f)*4),0));
            }
            Shader.SetGlobalVector(Hooves,new Vector4(pivot.localPosition.x,0,1-j*.36f,camp?1:0));
        }
    }
}
