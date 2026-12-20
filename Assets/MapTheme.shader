Shader "VoidStorm/MapTheme" {
 Properties {
  _MainTex ("Terrain noise",2D)="gray"{}
  _Mode ("Snow 0 / Puddles 1 / Grass 2",Float)=0
  _Direct ("Use mesh surface",Float)=0
  [HideInInspector] _DepthTest ("Depth test",Float)=8
  _Coverage ("Coverage",Range(0,1))=.77
  _Opacity ("Opacity",Range(0,1))=.88
  _Scale ("World scale",Float)=1
  _Slope ("Minimum up normal",Range(0,1))=.72
  _Distance ("Fade distance",Float)=65
  _MinHeight ("Min height",Float)=-10000
  _MaxHeight ("Max height",Float)=10000
  _Tint ("Tint",Color)=(1,1,1,1)
 }
 SubShader {
 Tags {"Queue"="Transparent-100" "IgnoreProjector"="True" "RenderType"="Transparent" "DisableBatching"="True"}
 Pass {
 Cull Off ZTest [_DepthTest] Offset -1,-1 ZWrite Off Blend SrcAlpha OneMinusSrcAlpha
 CGPROGRAM
 #pragma target 3.0
 #pragma vertex vert
 #pragma fragment frag
 #include "UnityCG.cginc"
 UNITY_DECLARE_DEPTH_TEXTURE(_CameraDepthTexture);
 sampler2D _MainTex;
 float _Direct,_Mode,_Coverage,_Opacity,_Scale,_Slope,_Distance,_MinHeight,_MaxHeight;
 half4 _Tint;
 struct v2f { float4 pos:SV_POSITION; float4 sp:TEXCOORD0; float3 ray:TEXCOORD1; float3 norm:TEXCOORD2; };
 v2f vert(appdata_base v){
   v2f o;
   if(_Direct>.5){
     o.pos=UnityObjectToClipPos(v.vertex);
     o.ray=mul(unity_ObjectToWorld,v.vertex).xyz-_WorldSpaceCameraPos;
     o.norm=UnityObjectToWorldNormal(v.normal);
   } else {
     o.pos=float4(v.vertex.xy,.5,1);
     float2 xy=(v.vertex.xy+float2(UNITY_MATRIX_P._m02,UNITY_MATRIX_P._m12))/float2(UNITY_MATRIX_P._m00,UNITY_MATRIX_P._m11);
     o.ray=mul((float3x3)unity_CameraToWorld,float3(xy,-1));
     o.norm=float3(0,1,0);
   }
   o.sp=ComputeScreenPos(o.pos);
   return o;
 }
 float2 hash2(float2 p){
   float3 h=frac(p.xyx*float3(.1031,.1030,.0973));
   h+=dot(h,h.yzx+33.33);
   return frac((h.xx+h.yz)*h.zy);
 }
 float2 ring(float2 p,float t){
   float2 rnd=hash2(floor(p));
   float2 q=frac(p)-.5-(rnd-.5)*.32;
   float r=length(q);
   float a=frac(t+rnd.x);
   float k=r-a*.31;
   return q/max(.015,r)*sin(k*126)*saturate(1-abs(k)*16)*(1-a)*smoothstep(0,.08,a);
 }
 half4 frag(v2f i):SV_Target{
   float3 rel=i.ray;
   float3 normal=normalize(i.norm);
   if(_Direct<.5){
     float z=SAMPLE_DEPTH_TEXTURE(_CameraDepthTexture,i.sp.xy/i.sp.w);
     float depth=LinearEyeDepth(z);
     rel*=depth;
     float3 n=cross(ddy(rel),ddx(rel));
     n*=rsqrt(max(1e-18,dot(n,n)));
     normal=dot(n,rel)>0?-n:n;
     clip(min(depth-.65,_ProjectionParams.z*.998-depth));
   }
   float3 w=rel+_WorldSpaceCameraPos;
   float d=length(rel);
   clip(min(min(w.y-_MinHeight,_MaxHeight-w.y),min(normal.y-_Slope,_Distance-d)));
   float fade=smoothstep(_Slope,min(.999,_Slope+.11),normal.y)*(1-smoothstep(.72*_Distance,_Distance,d));
   float2 p=w.xz*_Scale;
   half4 broad=tex2D(_MainTex,p*.048);
   half4 grain=tex2D(_MainTex,p*.43);
   half field=broad.r*.74+broad.g*.2+grain.r*.06;
   half mask=smoothstep(.66-_Coverage*.58,.70-_Coverage*.58,field);
   half3 col;
   float3 eye=-rel/max(.01,d);
   if(_Mode<.5){
     half4 crystal=tex2D(_MainTex,p*1.72);
     half drift=saturate(.35+field*.59+grain.g*.22);
     half glint=smoothstep(.93,.995,crystal.b)*pow(saturate(dot(eye,normalize(float3(.36,.68,.47)))),6);
     col=lerp(half3(.47,.60,.75),half3(.98,.995,1),drift)*(.92+.12*crystal.g)+glint*.25;
     mask*=.8+.2*grain.b;
   } else if(_Mode<1.5){
     float t=_Time.y;
     float2 ripples=ring(p*1.44,t*1.31)+ring(p*1.85+17.7,t*1.58);
     float2 wave=tex2D(_MainTex,p*.22+float2(.018,.013)*t).gb-.5;
     float3 N=normalize(float3(wave.x*.05+ripples.x*.17,1,wave.y*.05+ripples.y*.17));
     float3 refl=reflect(-eye,N);
     half f=pow(1-saturate(dot(eye,N)),3);
     half3 sky=lerp(half3(.25,.33,.42),half3(.72,.79,.88),tex2D(_MainTex,refl.xz*.56+t*.004).r);
     half4 env=UNITY_SAMPLE_TEXCUBE_LOD(unity_SpecCube0,refl,1.2);
     half3 probe=DecodeHDR(env,unity_SpecCube0_HDR);
     #ifndef UNITY_COLORSPACE_GAMMA
     probe=LinearToGammaSpace(probe);
     #endif
     col=lerp(half3(.08,.13,.17),lerp(sky,saturate(probe),.45),.36+.63*f)+length(ripples)*.18;
     mask*=.66+.32*f;
   } else {
     half4 turf=tex2D(_MainTex,p*.58+float2(.0008,0)*sin(_Time.y*1.5+p.y*2));
     half4 second=tex2D(_MainTex,float2(p.y,-p.x)*.31);
     col=lerp(half3(.09,.18,.065),half3(.49,.58,.24),saturate(turf.a*.85+second.a*.37));
     col*=.62+.53*broad.g+.27*grain.r;
     mask*=.78+.22*turf.a;
   }
   #ifndef UNITY_COLORSPACE_GAMMA
   col=GammaToLinearSpace(col);
   #endif
   return half4(col*_Tint.rgb,mask*fade*_Opacity*_Tint.a*step(.001,_Coverage));
 }
 ENDCG
 }
 }
}
