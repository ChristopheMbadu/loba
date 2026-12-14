using UnityEngine;
using static UnityEngine.Mathf;
using static UnityEngine.Vector3;

namespace Congolingo.Ituri {
    internal sealed partial class Expedition {
        Transform reserve,okapi,neck,ears,tail,forestCow,forestCalf,limb;
        Material rainforest,forestHide;
        // Bark, leaf clusters and vines share one draw per trail tile.
        void SprayLeaves(Vector3 p,float reach,float phase,int count){
            for(int i=0;i<count;i++){
                float a=phase+2.4f*i;
                var w=V(-Sin(a),.47f*Sin(i*7),Cos(a))*reach*.69f;
                var end=p+V(Cos(a),.27f+.66f*Sin(i*4.3f),Sin(a))*reach;
                s.Patch(p-w,end-w,end+w,p+w,i%3==0?0x9ea967:0x6c9055,3);
            }
        }
        void Strangler(Vector3 p,float r,float h,float phase,bool near){
            Vector3 Axis(float v)=>p+up*(h*v)+V(.66f*Sin(v*3+phase)*v,0,.83f*Sin(phase+v)*v);
            Vector3 Skin(float a,float v){
                float flute=.11f*Sin(5*a+phase+v*2)+.063f*Sin(9*a-v*4)+.04f*Cos(15*a+v);
                float foot=Pow(Max(0,1-v*3.5f),3)*(.32f+.89f*Pow(.5f+.5f*Sin(5*a+phase),3));
                return Axis(v)+V(Cos(a),0,Sin(a))*(r*(1+flute-.54f*v+foot));
            }
            s.Sheet(near?46:14,near?19:6,(u,v)=>Skin(2*PI*u,v),(u,v)=>0x6a4933,false,2);
            if(near){
                for(int j=0;j<6;j++){
                    float a=phase+1.047f*j;
                    var dir=V(Cos(a),0,Sin(a));
                    var side=Cross(up,dir);
                    float len=Min(3.5f*r,Abs(p.x)-3.22f);
                    s.Sheet(10,11,(u,v)=>{
                        float x=2*u-1;
                        return p+dir*Lerp(.52f*r,len,v)+side*(x*.35f*r*(1-.61f*v)+.22f*Sin(v*6+a))+
                            up*(r*(3.9f-.73f*Sin(a))*Pow(1-v,2.35f)*(1-x*x)-.03f);
                    },(u,v)=>0x725035,false,2);
                    s.Limb(p+dir*r+up*.45f,p+dir*len*.84f+side*.36f,p+dir*len+side*.49f,.24f,.02f,0x65472f,7,6,2);
                }
                for(int j=0;j<3;j++){
                    Vector3 Coil(float v)=>Skin(phase+2.1f*j+6*v,.09f+.76f*v);
                    for(int b=0;b<16;b++){
                        var v=Coil(b/16f);
                        s.Limb(v,Coil((b+.5f)/16),Coil((b+1)/16f),.062f,.062f,0x374b23,5,2,2);
                        if(b%4==1)SprayLeaves(v,.87f,phase+b,6);
                    }
                }
            }
            for(int j=0;j<(near?6:4);j++){
                float a=phase+2.39f*j;
                var dir=V(Cos(a),0,Sin(a));
                var origin=Axis(1-.064f*j);
                var end=origin+dir*(2.9f+Sin(j*7))+up*(1.2f+Cos(j));
                s.Limb(origin,origin+dir*1.3f+up*.21f,end,r*.44f,.084f,0x59432c,7,4,2);
                SprayLeaves(end,3.6f,a,near?13:7);
                if(near){
                    var fork=end+Cross(dir,up)*1.7f+up*.77f;
                    s.Limb(end-dir*.54f,end+up*.31f,fork,.108f,.033f,0x543925,5,3,2);
                    SprayLeaves(fork,2.74f,a+1,9);
                    if(j%2==0){
                        var tip=end+down*Min(4.8f,end.y-4.8f)+dir*.23f;
                        s.Limb(end,Lerp(end,tip,.5f)+right*.37f,tip,.046f,.016f,0x38572e,5,9,2);
                        SprayLeaves(tip,.59f,a,4);
                    }
                }
            }
        }
        void Paddle(Vector3 root,float length,float a,int col){
            var dir=V(Cos(a),0,Sin(a));var side=Cross(dir,up);
            s.Sheet(4,8,(u,v)=>{
                float w=(2*u-1)*Pow(Max(0,Sin(v*PI)),.73f);
                return root+length*(dir*(.62f*v+.17f*v*v)+side*w*.202f+
                    up*(1.36f*v-.81f*v*v+.071f*Abs(w)+.024f*w*Sin(v*16)));
            },(u,v)=>col,false,4);
        }
        void RiverWalk(){
            s.Sheet(58,32,(u,v)=>V(54*u-27,-.84f,15*v),(u,v)=>0xffffff,false,5);
            // Banks meet the trail at both ends, including when the bridge tile wraps.
            for(int k=-1;k<=1;k+=2){
                s.Sheet(80,9,(u,v)=>{
                    float x=u*48-24;
                    float z=(k==1?15:0)-k*v*(.72f+.56f*Sin(x*1.81f)+.26f*Cos(x*4));
                    return V(x,-1.18f*v,z);
                },(u,v)=>0x57442a,false,8);
                for(int j=0;j<23;j++){
                    float x=(j%2==0?-1:1)*(3.42f+j*.47f);
                    var p=V(x,-.48f,(k==1?15:0)-k*.61f);
                    s.Oval(p,V(.78f,.62f,.83f),0x42513a,9,5,0,false,8);
                    SprayLeaves(p+up*.42f,.83f,j,5);
                }
            }
            for(int j=0;j<42;j++){
                float z=j*15f/42;
                for(int k=0;k<3;k++){
                    float x=-3.11f+2.075f*k;
                    s.Patch(V(x,0,z),V(x,0,z+.347f),V(x+2.065f,0,z+.347f),V(x+2.065f,0,z),j%3==0?0x996740:0x825839,6);
                }
                if(j%3==0)for(int k=-1;k<=1;k+=2)
                    s.Tube(V(2.86f*k,0,z+.17f),V(2.86f*k,.018f,z+.17f),.048f,.048f,0x413630,7);
            }
            for(int k=-1;k<=1;k+=2){
                Box(V(k*2.9f,-.35f,7.5f),.44f,.34f,15,0x54392b);
                for(int j=0;j<=5;j++){
                    var p=V(k*3.05f,0,j*3);
                    s.Tube(p+down*1.6f,p+up*1.14f,.149f,.105f,0x573622,9);
                    for(int i=0;i<4;i++)s.Tube(p+up*(.79f+.052f*i),p+up*(.84f+.052f*i),.13f,.13f,0xd8ac69,9);
                    if(j<5)for(int i=0;i<2;i++){
                        var b=p+up*(.52f+.43f*i);
                        s.Limb(b,b+forward*1.5f+down*.32f,b+forward*3,.045f,.045f,0xb08a54,6,9,2);
                    }
                }
            }
        }
        void Understory(int index,bool fine){
            var rng=new System.Random(7308+index);
            float R(float a,float b)=>Lerp(a,b,(float)rng.NextDouble());
            bool bridge=index==2;
            if(bridge)RiverWalk();
            else{
                s.Sheet(44,30,(u,v)=>V(48*u-24,0,v*15),(u,v)=>0xffffff,false,1);
                for(int j=0;j<290;j++){
                    var p=V((j%2==0?-1:1)*R(.87f,4.4f),.012f,R(0,15));
                    var d=V(R(-.13f,.13f),0,R(-.13f,.13f));
                    var w=Cross(up,d)*.48f;
                    if(j%6==0)s.Oval(p,V(.068f,.027f,.057f),0x725744,6,3);
                    else s.Quad(p-d,p-w+up*.019f,p+d,p+w+up*.012f,j%3==0?0xad682c:0x775727);
                }
            }
            for(int k=-1;k<=1;k+=2){
                bool clearing=index==0&&k<0||index==1&&k>0;
                for(int j=0;j<(fine?11:7);j++){
                    float z=R(.3f,14.7f),x=R(9,22);
                    Strangler(V(k*x,bridge?-1.4f:-.32f,z),R(.28f,.79f),R(9,21),R(0,6.28f),false);
                    for(int m=0;m<3;m++)SprayLeaves(V(k*x,m*2.51f+.34f,z),R(2.28f,4.5f),j+m,7);
                }
                for(int j=0;j<2;j++){
                    float x=clearing?9.8f:bridge?7.6f:R(5.75f,7.45f);
                    float z=j*8+R(1.14f,5.68f);
                    Strangler(V(k*x,bridge?-1.7f:-.29f,z),R(.76f,1.19f),R(10.1f,14.7f),R(0,6.28f),true);
                    if(!clearing&&!bridge)SprayLeaves(V(k*x,2.22f,z),2.54f,z,10);
                }
                if(bridge){
                    for(int j=0;j<13;j++){
                        var p=V(k*R(5,15),-1.07f,R(0,15));
                        s.Oval(p,V(R(.54f,1.86f),R(.39f,1.23f),R(.58f,1.55f)),0x405244,10,7,0,false,8);
                        if(j%2==0)SprayLeaves(p+up*.84f,1.4f,j,7);
                    }
                    continue;
                }
                for(int j=0;j<(fine?102:61);j++){
                    float z=R(0,15),x=R(3.39f,10);
                    float h=R(.73f,2.96f)*Min(1,(x-2.86f)*.63f);
                    if(clearing&&x<7.7f&&z>2&&z<13.7f)h*=.16f;
                    for(int l=0;l<5;l++)Paddle(V(x*k,-.039f,z),R(.61f,1.21f)*h,j+l*2.4f,l%3==0?0x668b31:l%3==1?0x226037:0x348048);
                }
                for(int j=0;j<8;j++){
                    float z=R(.2f,14.8f);
                    var root=V(k*R(3.16f,3.74f),0,z);
                    if(clearing&&z>3&&z<13)continue;
                    var top=root+V(.19f,R(.5f,1.32f),.2f);
                    s.Tube(root,top,.018f,.012f,0x728437,5);
                    for(int l=0;l<7;l++){
                        var b=top+up*l*.046f;
                        s.Limb(b,b+up*.043f,b+V(l%2==0?.11f:-.11f,.14f,.029f),.051f,.003f,l<5?0xe33114:0xffae24,6,2);
                    }
                }
            }
            region[index]=s.Finish(sections[index],"Ituri rainforest",rainforest);
            if(!fine)region[index].GetComponent<Renderer>().shadowCastingMode=UnityEngine.Rendering.ShadowCastingMode.Off;
        }
        void WildOkapi(){
            const int coat=0x683625,black=0x241c1c,white=0xe6d7b9;
            // Rounded haunches and a higher shoulder line. Bands follow each thigh.
            var body=new[]{Row(-1.1f,1.23f,.014f,.022f),Row(-.89f,1.24f,.304f,.36f),
                Row(-.58f,1.22f,.371f,.406f),Row(-.09f,1.19f,.36f,.39f),
                Row(.39f,1.26f,.33f,.432f),Row(.61f,1.36f,.248f,.33f),Row(.78f,1.46f,.026f,.037f)};
            s.Sheet(32,39,(u,v)=>{
                var q=Station(body,v);
                return V(q.z*Sin(u*PI*2),q.y+q.w*Cos(u*PI*2),q.x);
            },(u,v)=>coat,false,10);
            for(int k=-1;k<=1;k+=2)for(int j=-1;j<=1;j+=2){
                float z=j==1?.456f:-.72f;
                var leg=new[]{Row(0,.069f,.081f,.04f),Row(.094f,.064f,.071f,.04f),Row(.18f,.042f,.046f,0),
                    Row(.494f,.053f,.056f,.034f*j),Row(.63f,.069f,.071f,.057f*j),Row(.818f,.096f,.118f,-.042f*j),
                    Row(1.035f,.144f,.189f,-.056f*j),Row(1.29f,.164f,.237f,.018f*j),Row(1.52f,.063f,.114f,0)};
                s.Sheet(16,36,(u,v)=>{
                    var q=Station(leg,v);
                    return V(k*(.205f+.024f*v)+Sin(2*PI*u)*q.y,q.x,z+q.w+Cos(2*PI*u)*q.z+k*.073f);
                },(u,v)=>coat,false,11);
            }
            okapi=s.Finish(reserve,"Wild okapi",rainforest);
            s.Limb(zero,V(0,.37f,.22f),V(0,.72f,.34f),.253f,.133f,0x432724,16,10);
            s.Limb(V(0,.74f,.31f),V(0,.71f,.49f),V(0,.589f,.746f),.166f,.095f,0xb89877,16,9);
            s.Oval(V(0,.598f,.73f),V(.102f,.096f,.129f),black,14,8,18);
            for(int k=-1;k<=1;k+=2){
                s.Oval(V(k*.131f,.727f,.463f),V(.046f,.046f,.078f),black,10,7);
                s.Oval(V(k*.169f,.744f,.485f),one*.008f,white,6,4);
                s.Limb(V(k*.129f,.657f,.406f),V(k*.15f,.683f,.5f),V(k*.094f,.612f,.674f),.032f,.013f,white);
            }
            neck=s.Finish(okapi,"Browsing",rainforest,V(0,1.39f,.47f));
            for(int k=-1;k<=1;k+=2){
                s.Limb(V(.067f*k,0,0),V(.15f*k,.24f,0),V(.302f*k,.308f,-.092f),.094f,.005f,0x42241a,10,8);
                s.Limb(V(.081f*k,.014f,.039f),V(.16f*k,.23f,.049f),V(.286f*k,.302f,-.07f),.067f,.002f,0xc58668,10,8);
            }
            ears=s.Finish(neck,"Listening",rainforest,V(0,.818f,.31f));
            s.Limb(zero,V(0,-.3f,-.16f),V(.07f,-.81f,-.078f),.023f,.017f,coat);
            s.Limb(V(.07f,-.8f,-.078f),V(.09f,-.94f,-.08f),V(.12f,-1,-.084f),.044f,.009f,black);
            tail=s.Finish(okapi,"Tail",rainforest,V(0,1.43f,-.962f));
        }
        readonly Transform[] hornbills=new Transform[3], pinions=new Transform[6];
        void Hornbill(int i){
            const int dark=0x192232,ivory=0xf3e8ce;
            s.Oval(zero,V(.096f,.123f,.234f),dark,12,9);
            s.Oval(V(0,-.066f,-.051f),V(.082f,.073f,.17f),ivory,10,6);
            s.Oval(V(0,.101f,.165f),V(.082f,.095f,.115f),dark,12,8);
            s.Limb(V(0,.11f,.231f),V(0,.13f,.37f),V(0,.036f,.461f),.058f,.004f,0xe5bd73,10,8);
            s.Limb(V(0,.153f,.208f),V(0,.196f,.294f),V(0,.136f,.37f),.047f,.01f,0xbd803d,9,7);
            for(int k=-1;k<=1;k+=2){
                s.Oval(V(.079f*k,.12f,.189f),one*.014f,0xf2c465,7,4);
                s.Oval(V(.089f*k,.12f,.189f),one*.008f,0x100b07,6,4);
            }
            for(int j=-3;j<=3;j++){
                var p=V(j*.026f,.024f,-.471f+.013f*Abs(j));
                s.Limb(back*.14f,p*.75f,p,.035f,.011f,Abs(j)>1?ivory:dark,5,4);
            }
            var body=hornbills[i]=s.Finish(reserve,"Hornbill",rainforest);
            body.localScale=one*1.38f;
            for(int k=0;k<2;k++){
                float sign=k*2-1;
                for(int j=0;j<14;j++){
                    float a=j/13f;
                    var p=V(sign*(.19f+.48f*a),.084f,.092f-.092f*a);
                    var tip=p+V(sign*.214f*a,-.096f,-.31f+.156f*a*a);
                    var w=V(.036f,0,.017f*sign);
                    var band=Lerp(p,tip,.65f);
                    s.Quad(p-w,p+w,band+w,band-w,dark);
                    s.Quad(band-w,band+w,tip+w*.42f,tip-w*.42f,j<6?ivory:0x293347);
                }
                s.Limb(zero,V(.31f*sign,.113f,.046f),V(.66f*sign,.082f,0),.095f,.032f,dark,8,5);
                pinions[i*2+k]=s.Finish(body,"Flight feathers",rainforest,V(0,.048f,0));
            }
        }
        void Fly(float t,float distance){
            for(int i=0;i<3;i++){
                float side=i==1?-1:1;
                float z=Repeat(33+6*i-distance+8,75)-8;
                float f=SmoothStep(0,1,(25-z)/22);
                var bird=hornbills[i];
                bird.localPosition=V(side*(4.12f-9.4f*f),2.12f+i*.53f+3.8f*f+.133f*Sin(t*9+i),z);
                bird.localRotation=Quaternion.Euler(-18*Sin(PI*f),-side*98,side*16*Cos(PI*f));
                float beat=8+47*Sin(t*13+i*3)*SmoothStep(0,1,.64f+.62f*Cos(t*2+i));
                for(int k=0;k<2;k++)pinions[i*2+k].localRotation=Quaternion.Euler(0,0,(k*2-1)*beat);
            }
        }
        void Ituri(Trail run,float time){
            if(run.World!=1){
                if(reserve)reserve.gameObject.SetActive(false);
                return;
            }
            if(!reserve){
                reserve=Sculpt.Node(scene,"Ituri glade");
                rainforest=new Material(Resources.Load<Shader>("Rainforest"));
                forestHide=new Material(Resources.Load<Shader>("Kundelungu"));
                forestCow=MakeElephant(false,reserve,forestHide,true);
                forestCalf=MakeElephant(true,reserve,forestHide,true);
                WildOkapi();
                for(int i=0;i<3;i++)Hornbill(i);
                // Layered tree line beyond the rolling section pool.
                for(int i=0;i<47;i++){
                    float x=Sin(i*2.4f)*33,z=59+i%8*3;
                    s.Limb(V(x,-2,z),V(x+.7f,9,z),V(x,21,z),.66f,.23f,0x375341,6,4,2);
                    for(int j=0;j<4;j++)SprayLeaves(V(x,5*j,z),5.2f,i+j,9);
                }
                s.Sheet(46,16,(u,v)=>V(u*112-56,v*(26+8*Sin(17*u)+7*PerlinNoise(u*40,1))-5,85+8*Sin(12*u)),(u,v)=>0x365843,false,9);
                s.Finish(reserve,"Distant evergreen canopy",rainforest).GetComponent<Renderer>().shadowCastingMode=UnityEngine.Rendering.ShadowCastingMode.Off;
                for(int k=-1;k<=1;k+=2){
                    var p=V(5.4f*k,0,0);
                    s.Limb(p+down*1.6f,p+up*6,V(3.1f*k,10.2f,0),.73f,.37f,0x503422,12,10,2);
                    s.Limb(V(4.65f*k,6.37f,0),V(2.8f*k,9.5f,0),V(0,9.12f,0),.35f,.22f,0x573d24,10,8,2);
                    for(int j=0;j<5;j++)SprayLeaves(V(k*j,9.46f+.39f*Sin(j),0),2.53f,j,12);
                }
                limb=s.Finish(reserve,"Swing bough",rainforest);
            }
            reserve.gameObject.SetActive(true);
            Fly(time,run.Distance);
            limb.gameObject.SetActive(!run.Scouting&&run.Remaining<96&&run.Remaining>17);
            limb.localPosition=forward*(run.Remaining-31);
            float a=sections[0].localPosition.z,b=sections[1].localPosition.z;
            forestHide.SetFloat("_SeasonTime",time);
            forestCow.localPosition=V(5.09f,0,b+6.34f);
            forestCalf.localPosition=V(3.94f,0,b+11.4f);
            okapi.localPosition=V(-4.09f,0,a+12.48f);
            okapi.localRotation=Quaternion.Euler(0,113,0);
            float alert=SmoothStep(0,1,(12-okapi.localPosition.z)/6);
            neck.localRotation=Quaternion.Euler(Lerp(66+7*Sin(time*2.45f),-4,alert),alert*39,0);
            ears.localRotation=Quaternion.Euler(7*Sin(time*4),18*Sin(time*3.2f),0);
            tail.localRotation=Quaternion.Euler(0,0,23*Sin(time*2.76f));
            rainforest.SetVector("_Glade",new Vector4(a+12.48f,b+6.34f,b+11.4f,time));
        }
    }
}
