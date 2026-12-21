using UnityEngine;
using UnityEditor;
using UnityEngine.Rendering;
using System.IO;

public static class StormBake {
    const string D="Assets/Baked/";
    const string Bundle="voidstorm.bundle";
    static T Load<T>(string name) where T:Object {
        var a=AssetDatabase.LoadAssetAtPath<T>("Assets/"+name);
        if(!a) throw new FileNotFoundException(name);
        return a;
    }
    static GameObject Child(GameObject parent,string name){
        var o=new GameObject(name);
        o.transform.SetParent(parent.transform,false);
        return o;
    }
    static void Draw(GameObject obj,Mesh mesh, Material material){
        obj.AddComponent<MeshFilter>().sharedMesh=mesh;
        var r=obj.AddComponent<MeshRenderer>();
        r.sharedMaterial=material; r.shadowCastingMode=ShadowCastingMode.Off;
        r.allowOcclusionWhenDynamic=false; r.receiveShadows=false; r.lightProbeUsage=LightProbeUsage.Off;
        r.reflectionProbeUsage=ReflectionProbeUsage.Off;
    }
    static Mesh RainMesh(){
        const int count=12500;
        var rng=new System.Random(71);
        float R() => (float)rng.NextDouble();
        var v=new Vector3[count*4]; var uv=new Vector2[v.Length];
        var random=new Vector2[v.Length]; var indices=new int[count*6];
        for(int i=0;i<count;i++){
            int a=i*4,b=i*6;
            var seed=new Vector3(R(),R(),R()); var pair=new Vector2(R(),R());
            for(int k=0;k<4;k++){
                v[a+k]=seed; random[a+k]=pair;
                uv[a+k]=new Vector2((k&1)*2-1,(k>>1)*2-1);
            }
            indices[b]=a; indices[b+1]=a+1; indices[b+2]=a+2;
            indices[b+3]=a+2; indices[b+4]=a+1; indices[b+5]=a+3;
        }
        return new Mesh {vertices=v,uv=uv,uv2=random,triangles=indices,
            bounds=new Bounds(Vector3.zero,Vector3.one*20000)};
    }
    static void Sound(GameObject parent,string name,float volume){
        var path="Assets/"+name+".wav";
        var importer=(AudioImporter)AssetImporter.GetAtPath(path);
        var format=importer.defaultSampleSettings;
        format.loadType=AudioClipLoadType.DecompressOnLoad;
        format.compressionFormat=AudioCompressionFormat.PCM;
        format.preloadAudioData=true;
        importer.loadInBackground=false;
        importer.defaultSampleSettings=format;
        importer.SetOverrideSampleSettings("Android",format);
        importer.SaveAndReimport();
        AssetImporter.GetAtPath(path).SetAssetBundleNameAndVariant(Bundle,"");
        var a=Child(parent,name).AddComponent<AudioSource>();
        a.priority=48; a.dopplerLevel=0; a.reverbZoneMix=0;
        a.spatialize=false; a.mute=false;
        a.clip=Load<AudioClip>(name+".wav"); a.loop=true;
        a.volume=volume; a.spatialBlend=0; a.playOnAwake=true;
    }
    [InitializeOnLoadMethod]
    static void Init(){
        if(Application.isBatchMode) EditorApplication.delayCall+=Prepare;
    }
    [MenuItem("Tools/Storm/Prepare")]
    public static void Prepare(){
        MapBake.Prepare();
        if(AssetDatabase.LoadAssetAtPath<GameObject>(D+"Storm.prefab")) return;
        if(!AssetDatabase.IsValidFolder("Assets/Baked")) AssetDatabase.CreateFolder("Assets","Baked");
        var root=new GameObject("Storm");
        try{
            var tex=new Texture2D(512,512,TextureFormat.R8,true,true);
            tex.SetPixelData(Load<TextAsset>("Clouds.bytes").bytes,0); tex.Apply(true,true);
            AssetDatabase.CreateAsset(tex,D+"Noise.asset");
            var sky=new Material(Load<Shader>("Sky.shader")){mainTexture=tex};
            var rain=new Material(Load<Shader>("Streaks.shader"));
            AssetDatabase.CreateAsset(sky,D+"Sky.mat");
            AssetDatabase.CreateAsset(rain,D+"Rain.mat");
            var mesh=RainMesh();
            AssetDatabase.CreateAsset(mesh,D+"Drops.asset");
            Draw(Child(root,"RainField"),mesh,rain);
            var sphere=GameObject.CreatePrimitive(PrimitiveType.Sphere);
            var dome=Object.Instantiate(sphere.GetComponent<MeshFilter>().sharedMesh);
            Object.DestroyImmediate(sphere);
            dome.bounds=mesh.bounds;
            AssetDatabase.CreateAsset(dome,D+"Dome.asset");
            Draw(Child(root,"Clouds"),dome,sky);
            var light=Child(root,"Flash").AddComponent<Light>();
            light.type=LightType.Directional; light.intensity=0; light.shadows=LightShadows.None;
            light.color=new Color(.77f,.86f,1); light.transform.rotation=Quaternion.Euler(55,30,0);
            var clip=new AnimationClip{legacy=true,wrapMode=WrapMode.Loop,name="Thunderstorm"};
            var pulse=new AnimationCurve();
            pulse.AddKey(0,0);
            foreach(float t in new[]{2.7f,14.15f}){
                pulse.AddKey(t-.16f,0); pulse.AddKey(t,.44f); pulse.AddKey(t+.13f,.21f);
                pulse.AddKey(t+.24f,.69f); pulse.AddKey(t+.52f,.18f); pulse.AddKey(t+1.16f,0);
            }
            pulse.AddKey(24,0);
            var softLight=AnimationCurve.Linear(0,0,24,0);
            foreach(float t in new[]{2.7f,14.15f}){
                softLight.AddKey(t-.15f,0); softLight.AddKey(t+.23f,.16f); softLight.AddKey(t+1,0);
            }
            clip.SetCurve("Flash",typeof(Light),"m_Intensity",softLight);
            clip.SetCurve("RainField",typeof(MeshRenderer),"material._Flash",pulse);
            clip.SetCurve("Clouds",typeof(MeshRenderer),"material._Flash",pulse);
            AssetDatabase.CreateAsset(clip,D+"Storm.anim");
            var anim=root.AddComponent<Animation>();
            anim.AddClip(clip,clip.name); anim.clip=clip; anim.playAutomatically=true;
            anim.cullingType=AnimationCullingType.AlwaysAnimate;
            Sound(root,"Rain",.82f); Sound(root,"Thunder",.78f);
            if(!PrefabUtility.SaveAsPrefabAsset(root,D+"Storm.prefab")) throw new IOException("Storm prefab");
            AssetImporter.GetAtPath(D+"Storm.prefab").SetAssetBundleNameAndVariant(Bundle,"");
            AssetDatabase.SaveAssets();
            Debug.Log("Storm ready: "+Bundle);
        }finally{ Object.DestroyImmediate(root); }
    }
    public static void PreExport(){
        Prepare();
        var scene=UnityEditor.SceneManagement.EditorSceneManager.NewScene(
            UnityEditor.SceneManagement.NewSceneSetup.DefaultGameObjects);
        PrefabUtility.InstantiatePrefab(Load<GameObject>("Baked/Storm.prefab"));
        const string demo="Assets/Baked/Preview.unity";
        if(!UnityEditor.SceneManagement.EditorSceneManager.SaveScene(scene,demo)) throw new IOException(demo);
        EditorBuildSettings.scenes=new[]{new EditorBuildSettingsScene(demo,true)};
    }
    [MenuItem("Tools/Storm/Build Android")]
    public static void Build(){
        Prepare();
        Directory.CreateDirectory("Bundles");
        if(!BuildPipeline.BuildAssetBundles("Bundles",BuildAssetBundleOptions.StrictMode |
            BuildAssetBundleOptions.ChunkBasedCompression,BuildTarget.Android)) throw new IOException("Bundle build failed");
    }
}
