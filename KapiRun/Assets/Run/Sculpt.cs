using UnityEngine;
using System.Collections.Generic;
using static UnityEngine.Mathf;
namespace Congolingo.Ituri
{
    // Batch each static region and each moving bone into a single vertex-painted mesh.
    internal sealed class Sculpt
    {
        readonly List<Vector3> uv=new List<Vector3>();
        readonly List<Vector3> v=new List<Vector3>();
        readonly List<int> t=new List<int>();
        readonly List<Color32> c=new List<Color32>();
        public static Transform Node(Transform parent,string name,Vector3 pos=default) {
            var x=new GameObject(name).transform; x.SetParent(parent,false); x.localPosition=pos; return x;
        }
        public static Color32 Paint(int rgb) => new Color32((byte)(rgb>>16),(byte)(rgb>>8),(byte)rgb,255);
        int Put(Vector3 p,int rgb) { v.Add(p); uv.Add(Vector3.zero); c.Add(Paint(rgb)); return v.Count-1; }
        void Face(int a,int b,int d) { t.Add(a); t.Add(b); t.Add(d); }
        public void Triangle(Vector3 a,Vector3 b,Vector3 d,int color) => Face(Put(a,color),Put(b,color),Put(d,color));
        public void Quad(Vector3 a,Vector3 b,Vector3 d,Vector3 e,int col) {
            int j=Put(a,col);Put(b,col);Put(d,col);Put(e,col);Face(j,j+1,j+2);Face(j,j+2,j+3);
        }
        public void Patch(Vector3 a,Vector3 b,Vector3 d,Vector3 e,int col,int layer,float u=0,float v0=0,float w=1,float v1=1) {
            int i=v.Count;Quad(a,b,d,e,col);
            uv[i]=new Vector3(u,v0,layer);uv[i+1]=new Vector3(u,v1,layer);
            uv[i+2]=new Vector3(w,v1,layer);uv[i+3]=new Vector3(w,v0,layer);
        }
        public void Tube(Vector3 a,Vector3 b,float r,float s,int color,int sides=9) {
            Vector3 n=(b-a).normalized, x=Vector3.Cross(n,Abs(n.y)>.9f?Vector3.forward:Vector3.up).normalized, z=Vector3.Cross(n,x);
            for(int i=0;i<sides;i++) {
                float u=2*PI*i/sides, w=2*PI*(i+1)/sides;
                Vector3 p=Cos(u)*x+Sin(u)*z,q=Cos(w)*x+Sin(w)*z;
                Quad(a+r*p,a+r*q,b+s*q,b+s*p,color);
                Triangle(b,b+s*p,b+s*q,color); Triangle(a,a+r*q,a+r*p,color);
            }
        }
        // A smooth sheet with shared vertices. f maps (u,v) in [0,1] to a point. flip reverses the winding.
        public void Sheet(int cols,int rows,System.Func<float,float,Vector3> f,System.Func<float,float,int> col,bool flip=false,int layer=0) {
            int start=v.Count;
            for(int j=0;j<=rows;j++)for(int i=0;i<=cols;i++){
                float a=i/(float)cols,b=j/(float)rows;
                v.Add(f(a,b));uv.Add(new Vector3(a,b,layer));c.Add(Paint(col(a,b)));
            }
            for(int j=0;j<rows;j++)for(int i=0;i<cols;i++){
                int k=start+j*(cols+1)+i;
                if(flip){Face(k,k+1,k+cols+2);Face(k,k+cols+2,k+cols+1);}
                else{Face(k,k+cols+2,k+1);Face(k,k+cols+1,k+cols+2);}
            }
        }
        // A smooth tapered tube with shared ring vertices and capped ends. Rings bend along a quadratic through mid.
        public void Limb(Vector3 a,Vector3 mid,Vector3 b,float r0,float r1,int color,int sides=8,int rings=4,int layer=0,int tipColor=-1,bool planar=false) {
            int start=v.Count;
            for(int k=0;k<=rings;k++){
                float t=k/(float)rings;
                Vector3 p=(1-t)*(1-t)*a+2*t*(1-t)*mid+t*t*b;
                Vector3 d=(2*(1-t)*(mid-a)+2*t*(b-mid)).normalized;
                Vector3 x=Vector3.Cross(d,planar || Abs(d.y)>.9f?Vector3.forward:Vector3.up).normalized, z=Vector3.Cross(d,x);
                float r=Lerp(r0,r1,t);
                for(int i=0;i<sides;i++){
                    float u=2*PI*i/sides;
                    v.Add(p+r*(Cos(u)*x+Sin(u)*z));uv.Add(new Vector3(i/(float)sides,t,layer));
                    c.Add(Paint(tipColor>=0&&t>.6f?tipColor:color));
                }
            }
            for(int k=0;k<rings;k++)for(int i=0;i<sides;i++){
                int p0=start+k*sides+i,p1=start+k*sides+(i+1)%sides;
                Face(p0,p1,p1+sides);Face(p0,p1+sides,p0+sides);
            }
            int end=start+rings*sides;
            v.Add(b);uv.Add(new Vector3(.5f,1,layer));c.Add(Paint(tipColor>=0?tipColor:color));
            for(int i=0;i<sides;i++)Face(end+i,end+(i+1)%sides,v.Count-1);
        }
        public int Count=>v.Count;
        // Ellipsoids can carry curved bands of cream along the flanks and upper legs.
        public void Oval(Vector3 p,Vector3 radius,int col,int sides=12,int rows=8,float tilt=0,bool bands=false,int layer=0) {
            int first=v.Count;
            var rot=Quaternion.Euler(tilt,0,0);
            for(int j=0;j<=rows;j++) {
                float a=PI*(j/(float)rows-.5f);
                for(int i=0;i<sides;i++) {
                    float b=2*PI*i/sides; float y=Sin(a);
                    float x=Cos(a)*Cos(b), z=Cos(a)*Sin(b);
                    if(bands) y+=(.13f*z+.06f*x*x)*Cos(a);
                    var h=Put(p+rot*Vector3.Scale(new Vector3(x,y,z),radius),bands && j>2 && j<rows*.74f && j%4<2 ? 0xffedce:col);
                    if(j==0)continue;
                    int k=(i==0?h+sides-1:h-1);
                    Face(k-sides,k,h); Face(k-sides,h,h-sides);
                }
            }
            if(layer!=0)for(int i=first;i<v.Count;i++)uv[i]=new Vector3(0,0,layer);
        }
        // Vertex alpha is how freely a vertex moves in the wind: rooted at uv.y=0, free at the tip.
        public void Fade(int from,float root=0){
            for(int i=from;i<v.Count;i++){var k=c[i];k.a=(byte)(255*Clamp01(root+uv[i].y*(1-root)));c[i]=k;}
        }
        public void Recenter(int from){for(int i=from;i<v.Count;i++){var q=uv[i];uv[i]=new Vector3(q.x*2-1,q.y,q.z);}}
        public void BubbleCentre(int first,Vector3 centre){
            for(int j=first;j<v.Count;j++)uv[j]=new Vector3(centre.y,centre.z,5);
        }
        public void Rooted(int from){for(int i=from;i<v.Count;i++){var k=c[i];k.a=0;c[i]=k;}}
        public void Shade(int from,float k){for(int i=from;i<v.Count;i++){var q=c[i];c[i]=new Color32((byte)(q.r*k),(byte)(q.g*k),(byte)(q.b*k),q.a);}}
        public Transform Finish(Transform parent,string name,Material mat,Vector3 pos=default) {
            var obj=Node(parent,name,pos);
            var m=new Mesh{name=name};
            if(v.Count>65535) m.indexFormat=UnityEngine.Rendering.IndexFormat.UInt32;
            m.SetVertices(v);m.SetUVs(0,uv);m.SetColors(c);m.SetTriangles(t,0);m.RecalculateNormals();m.RecalculateBounds();
            m.UploadMeshData(!Application.isEditor);
            obj.gameObject.AddComponent<MeshFilter>().sharedMesh=m;
            obj.gameObject.AddComponent<MeshRenderer>().sharedMaterial=mat;
            v.Clear();uv.Clear();c.Clear();t.Clear();return obj;
        }
    }
}
