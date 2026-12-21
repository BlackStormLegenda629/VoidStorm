using UnityEditor;
using UnityEngine;
using UnityEngine.Rendering;
using System;

public static class MapBake {
    const string Dir="Assets/Baked/";
    const string Bundle="mapthemes.bundle";
    static void Label(string path){
        AssetImporter.GetAtPath(path).SetAssetBundleNameAndVariant(Bundle,"");
    }
    static Texture2D Terrain(){
        const int n=512;
        var v=new Color32[n*n];
        var rand=new System.Random(55123);
        float R()=>(float)rand.NextDouble();
        int Id(int x,int y)=>(x&511)+((y&511)<<9);
        byte B(float x)=>(byte)Mathf.Clamp(Mathf.RoundToInt(255*x),0,255);
        float[] band(int cells){
            var grid=new float[cells*cells];
            for(int k=0;k<grid.Length;k++) grid[k]=R();
            float G(int x,int y)=>grid[x%cells+y%cells*cells];
            var data=new float[n*n];
            for(int y=0;y<n;y++)for(int x=0;x<n;x++){
                float u=x*cells/(float)n,w=y*cells/(float)n;
                int a=(int)u,b=(int)w;
                float s=Mathf.SmoothStep(0,1,u-a),t=Mathf.SmoothStep(0,1,w-b);
                data[Id(x,y)]=Mathf.Lerp(Mathf.Lerp(G(a,b),G(a+1,b),s),Mathf.Lerp(G(a,b+1),G(a+1,b+1),s),t);
            }
            return data;
        }
        var a0=band(6);var a1=band(13);var a2=band(32);var a3=band(86);var a4=band(171);
        for(int i=0;i<v.Length;i++){
            v[i]=new Color32(B(.54f*a0[i]+.26f*a1[i]+.14f*a2[i]+.06f*a3[i]),
                B(.44f*a2[i]+.34f*a3[i]+.22f*a4[i]),B(R()),B(.16f*R()));
        }
        for(int i=0;i<36000;i++){
            float x=512*R(),y=512*R(),angle=6.283f*R(),len=4+R()*17,h=.25f+R()*.72f;
            for(int j=0;j<len;j++){
                float f=j/len;
                angle+=.025f;
                int k=Id((int)(x+j*Mathf.Cos(angle)),(int)(y+j*Mathf.Sin(angle)));
                v[k].a=B(h*(.5f+.5f*f));
            }
        }
        var tex=new Texture2D(n,n,TextureFormat.RGBA32,true,true){name="Ground detail",wrapMode=TextureWrapMode.Repeat,anisoLevel=2};
        tex.SetPixels32(v);tex.Apply(true,false);
        return tex;
    }
    public static void Prepare(){
        if(!AssetDatabase.IsValidFolder("Assets/Baked"))AssetDatabase.CreateFolder("Assets","Baked");
        if(AssetDatabase.LoadAssetAtPath<GameObject>(Dir+"Grass.prefab"))return;
        var sh=AssetDatabase.LoadAssetAtPath<Shader>("Assets/MapTheme.shader");
        if(!sh || ShaderUtil.ShaderHasError(sh)) throw new Exception("Check MapTheme.shader");
        var tex=Terrain();
        AssetDatabase.CreateAsset(tex,Dir+"Ground.asset");
        var mesh=new Mesh{name="Screen",vertices=new[]{new Vector3(-1,-1,0),new Vector3(-1,3,0),new Vector3(3,-1,0)},
            normals=new[]{Vector3.up,Vector3.up,Vector3.up},triangles=new[]{0,1,2},bounds=new Bounds(Vector3.zero,Vector3.one*20000)};
        AssetDatabase.CreateAsset(mesh,Dir+"Screen.asset");
        string[] names={"Snow","Puddles","Grass"};
        for(int i=0;i<3;i++){
            string name=names[i];
            var mat=new Material(sh){mainTexture=tex};
            mat.SetFloat("_Mode",i);
            mat.SetFloat("_DepthTest",(int)CompareFunction.LessEqual);
            mat.SetFloat("_Coverage",i==0 ? .83f : i==1 ? .39f : .71f);
            mat.SetFloat("_Slope",i==1 ? .87f : .66f);
            mat.SetFloat("_Opacity",i==1 ? .95f : .87f);
            AssetDatabase.CreateAsset(mat,Dir+name+".mat");
            var direct=new Material(mat);
            direct.SetFloat("_Direct",1);direct.SetFloat("_DepthTest",(int)CompareFunction.LessEqual);
            string mp=Dir+name+"Surface.mat";
            AssetDatabase.CreateAsset(direct,mp);Label(mp);
            var obj=new GameObject(name);
            try{
                obj.AddComponent<MeshFilter>().sharedMesh=mesh;
                var r=obj.AddComponent<MeshRenderer>();
                r.sharedMaterial=mat;r.shadowCastingMode=ShadowCastingMode.Off;
                r.receiveShadows=false;r.allowOcclusionWhenDynamic=false;
                string path=Dir+name+".prefab";
                if(!PrefabUtility.SaveAsPrefabAsset(obj,path))throw new Exception(path);
                Label(path);
            }finally{UnityEngine.Object.DestroyImmediate(obj);}
        }
        AssetDatabase.SaveAssets();
        Debug.Log("Map themes ready: "+Bundle);
    }
}
