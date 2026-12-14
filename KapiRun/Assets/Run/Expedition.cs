using UnityEngine;
using static UnityEngine.Mathf;
using static UnityEngine.Vector3;
namespace Congolingo.Ituri {
    // One mesh per section, shared geometry for every lap through the district.
    internal sealed partial class Expedition {
        readonly Sculpt s=new Sculpt();
        readonly Transform[] sections;
        readonly Transform[] region=new Transform[5];
        readonly Material surface;
        readonly Transform cart,glider,parrot,rail,line,otherLine,wall;
        int last=-1;
        static Vector3 V(float x,float y,float z)=>new Vector3(x,y,z);
        const int Timber=0x783626, Sand=0xebad56, Jade=0x18bcad;
        void Box(Vector3 p,float w,float h,float d,int color){
            Vector3 a=right*w/2,b=forward*d/2,t=up*h;
            for(int i=0;i<4;i++){
                s.Quad(p-a-b,p-a-b+t,p+a-b+t,p+a-b,color);
                var c=a;a=b;b=-c;
            }
            s.Quad(p-a-b+t,p-a+b+t,p+a+b+t,p+a-b+t,color);
        }
        readonly System.Func<Transform,int,bool,Transform> shore;
        readonly Transform scene;
        Kivu lakebed;
        void Build(int w,int index,bool detailed) {
            if(w==1){Understory(index,detailed);return;}
            if(w==8){Grassland(index,detailed);return;}
            if(w==7){Quay(index,detailed);return;}
            if(w==6){region[index]=shore(sections[index],index,detailed);return;}
            if(w==3){region[index]=riverbank(sections[index],index,detailed);return;}
            if(w==5){Mine(index,detailed);return;}
            if(w==2||w==4){
                RidgeTrack(w==2,index,detailed);
                region[index]=s.Finish(sections[index],w==2?"Nyiragongo rim":"Virunga crossing",surface);
                region[index].GetComponent<Renderer>().shadowCastingMode=UnityEngine.Rendering.ShadowCastingMode.Off;
                return;
            }
            if(w==9)Hamlet(index,detailed);
        }
        public Expedition(Transform[] strips,Transform root,Material mat,System.Func<Transform,int,bool,Transform> banks,System.Func<Transform,int,bool,Transform> lakeShore){
            scene=root;shore=lakeShore;
            riverbank=banks;surface=mat;
            dugout=Carve(root);paddle=Oar(root);
            s.Sheet(52,144,(u,v)=>V(44*u-22,-.14f,72*v-10),(u,v)=>0xffffff);
            var water=s.Finish(root,"Congo current",new Material(Resources.Load<Shader>("Congo")));
            water.GetComponent<Renderer>().shadowCastingMode=UnityEngine.Rendering.ShadowCastingMode.Off;
            river=water.gameObject.AddComponent<RiverMirror>();
            sections=strips;skyline=new Highland(root);
            for(int j=-20;j<32;j++)s.Tube(V(0,0,j),V(0,0,j+1),.045f,.045f,Timber);
            s.Oval(zero,V(.125f,.14f,.19f),Sand,10,7);
            rail=s.Finish(root,"Canopy line",mat);
            s.Tube(zero,up,.024f,.024f,0x42722d);

            line=s.Finish(root,"Liana",mat);otherLine=Object.Instantiate(line,root);
            for(int j=0;j<28;j++)Box(V(3.12f,0,j-14),.29f,3.4f,.98f,j%3==0?Jade:0x25374c);
            wall=s.Finish(root,"Wall run",mat);
            cart=Trolley(root);
            for(int side=-1;side<=1;side+=2){
                var p=V(side*1.46f,.5f,-.1f);
                s.Triangle(zero,p,V(side*.38f,-.44f,-.1f),Jade);
                s.Triangle(zero,p,V(side*.56f,.06f,-.16f),Sand);
                s.Tube(zero,p,.035f,.015f,Timber);
            }
            glider=s.Finish(root,"Canopy wings",mat);
            s.Oval(zero,V(.16f,.26f,.16f),0x74af2d);
            s.Oval(up*.24f,one*.16f,0xffbb22);
            s.Oval(up*.22f+forward*.15f,V(.08f,.08f,.12f),0x252439);
            s.Tube(-up*.1f,-up*.5f-forward*.25f,.11f,.01f,Jade);
            parrot=s.Finish(root,"Echo",mat);
        }
        public void Draw(Trail run,float time,bool still,Mascot kapi,bool detailed) {
            skyline.Draw(run,detailed);
            int w=run.World;
            if(w==6 && lakebed==null)lakebed=new Kivu(scene);
            lakebed?.Update(run,time,detailed);
            Harbour(run,detailed,time);
            Savannah(run,time);
            Ituri(run,time);
            KongoValley(run,detailed,time);
            if(w!=last){
                for(int j=0;j<5;j++){
                    if(region[j]){
                        var mesh=region[j].GetComponent<MeshFilter>().sharedMesh;
                        region[j].gameObject.SetActive(false);
                        if(Application.isPlaying){Object.Destroy(mesh);Object.Destroy(region[j].gameObject);}
                        else {Object.DestroyImmediate(mesh);Object.DestroyImmediate(region[j].gameObject);}
                    }
                    sections[j].GetComponent<Renderer>().enabled=w==0;
                    var shafts=sections[j].Find("Sun shafts");
                    if(shafts)shafts.gameObject.SetActive(w!=5&&w!=6&&w!=7&&w!=8&&w!=9);
                    if(w>=1)Build(w,j,detailed);
                }
                last=w;
            }
            if(w==6){
                bool surfaceVisible=run.Dive<.36f;
                for(int j=0;j<5;j++)if(region[j].gameObject.activeSelf!=surfaceVisible)
                    region[j].gameObject.SetActive(surfaceVisible);
            }
            var moving=run.mode==Mode.Running||run.mode==Mode.Paused;
            float d=run.Distance;
            float phase=d*(.068f+.008f*(run.Local%5))+run.RouteSeed;
            float fork=run.Branch==0?0:SmoothStep(0,1,(d-29)/8f);
            float curve=Lerp(1,run.Branch,fork)*Sin(phase)*(.011f+.002f*(run.Level%5));
            if(w==1)curve*=.295f;else if(w==9)curve*=.23f;else if(w==8)curve*=.36f;else if(w==7)curve=0;else if(w==3)curve*=.65f;else if(w==6)curve*=.14f;
            float hill=Cos(phase*.68f)*(w==4?.008f:.004f);if(run.Canoe||w==7)hill=0;else if(w==2)hill-=.008f*run.Ride;
            Shader.SetGlobalVector("_RoadTurn",moving?new Vector4(curve,hill,w,0):new Vector4(0,0,w,0));
            Shader.SetGlobalVector("_Weather",new Vector4(run.Dive,w!=5&&w!=6&&run.Local%4==0&&!still?1:0,(run.Local-1)%3,w));
            var p=V(run.X*Trail.LaneWidth,run.Height,0);
            bool hanging=run.Ride>0 && (w==1||w==4||w==9);
            rail.gameObject.SetActive(hanging && w==4);
            rail.localPosition=V(p.x,5.6f,0);
            line.gameObject.SetActive(hanging);otherLine.gameObject.SetActive(hanging);
            if(hanging){
                for(int hand=0;hand<2;hand++){
                    var grip=kapi.Grip(hand);
                    var strand=hand==0?line:otherLine;
                    var hook=w==1?limb.position+V(.57f*p.x+(hand==0?-.67f:.67f),9.12f-.064f*Abs(p.x),0):w==9?pulley.position+right*(p.x+(hand==0?-.29f:.29f)):w==4?rail.position:V(p.x,7.2f,4*Cos(PI*run.Span));
                    var axis=hook-grip;
                    strand.position=grip;
                    strand.rotation=Quaternion.FromToRotation(up,axis);
                    strand.localScale=V(1,axis.magnitude,1);
                }
            }
            wall.gameObject.SetActive(w==0&&moving&&run.Remaining<70&&run.Remaining>2);
            wall.localPosition=forward*(run.Remaining-31);
            Navigate(run,kapi,moving,time);
            cart.gameObject.SetActive(w==5&&moving);
            if(w==5){
                cart.localPosition=p+up*run.RailHop;
                var spin=Quaternion.AngleAxis(d/.224f*Rad2Deg,right);
                foreach(var wheel in wheels)wheel.localRotation=spin;
            }
            glider.gameObject.SetActive(moving&&run.Active(2));glider.localPosition=p+up*1.36f;
            parrot.gameObject.SetActive(run.book.power==5);parrot.localPosition=p+V(1.04f,2.3f+.11f*Sin(time*4),0);
        }
    }
}
