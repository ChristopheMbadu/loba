using UnityEngine;
using static UnityEngine.Mathf;
namespace Congolingo.Ituri {
    // Pool one batch of rainwater beads. Each hoof impulse throws a fan of
    // droplets in trail coordinates. Retire them at their first floor hit.
    internal sealed class Droplets {
        const int N=36;
        readonly Vector3[] origins=new Vector3[N],velocity=new Vector3[N],points=new Vector3[4*N];
        readonly float[] life=new float[N];
        readonly Mesh mesh;
        readonly MeshRenderer renderer;
        int cursor;
        readonly System.Random rng=new System.Random(541);
        float R()=> (float)rng.NextDouble();
        public Droplets(Transform root,Material mat){
            var node=Sculpt.Node(root,"Spray");
            renderer=node.gameObject.AddComponent<MeshRenderer>();renderer.sharedMaterial=mat;
            renderer.shadowCastingMode=UnityEngine.Rendering.ShadowCastingMode.Off;
            renderer.receiveShadows=false;
            mesh=new Mesh{name="Rain beads"};mesh.MarkDynamic();
            node.gameObject.AddComponent<MeshFilter>().sharedMesh=mesh;
            var colors=new Color32[4*N];var triangles=new int[N*6];
            for(int j=0;j<N;j++){
                int a=j*4,k=j*6;
                for(int i=0;i<4;i++)colors[a+i]=new Color32(132,221,242,2);
                triangles[k]=a;triangles[k+1]=a+1;triangles[k+2]=a+2;
                triangles[k+3]=a+2;triangles[k+4]=a+3;triangles[k+5]=a;
            }
            mesh.vertices=points;mesh.colors32=colors;mesh.triangles=triangles;
            mesh.normals=System.Array.ConvertAll(points,p=>Vector3.up);
            mesh.bounds=new Bounds(Vector3.zero,new Vector3(8,4,18));
        }
        public void Step(float dt,float dist,bool enabled,bool strike,Vector3 hoof,bool river=false){
            if(!enabled){renderer.enabled=false;System.Array.Clear(life,0,N);return;}
            float section=Repeat(dist,75);
            if(strike && (river || section<30 || section>45)){
                for(int i=0;i<9;i++){
                    float a=R()*2*PI;
                    origins[cursor]=new Vector3(hoof.x,.03f,hoof.z+dist);
                    velocity[cursor]=new Vector3(Cos(a)*(.4f+R()),.53f+R()*1.54f,Sin(a)*.83f-.5f);
                    life[cursor]=.001f;cursor=(cursor+1)%N;
                }
            }
            bool alive=false;
            for(int j=0;j<N;j++){
                int k=j*4;
                float t=life[j];
                if(t<=0){points[k]=points[k+1]=points[k+2]=points[k+3]=Vector3.zero;continue;}
                var p=origins[j]+velocity[j]*t-Vector3.up*(4.905f*t*t)-Vector3.forward*dist;
                if(p.y<0){life[j]=0;points[k]=points[k+1]=points[k+2]=points[k+3]=Vector3.zero;continue;}
                life[j]+=dt;alive=true;
                var d=(velocity[j]-Vector3.up*(9.81f*t))*.012f;
                var w=Vector3.right*(.004f+j%3*.002f);
                points[k]=p-d;points[k+1]=p-w;points[k+2]=p+d;points[k+3]=p+w;
            }
            renderer.enabled=alive;
            if(alive)mesh.vertices=points;
        }
    }
}
