Shader "VoidStorm/Streaks" {
Properties { _Strength ("Rain", Range(0,1))=.88 }
SubShader {
 Tags { "Queue"="Transparent+20" "RenderType"="Transparent" "DisableBatching"="True" }
 Blend SrcAlpha OneMinusSrcAlpha
 Cull Off ZWrite Off
 Pass {
 CGPROGRAM
 #pragma vertex vert
 #pragma fragment frag
 #include "UnityCG.cginc"
 
 float _Strength;
 struct v2f {float4 pos:SV_POSITION; half2 uv:TEXCOORD0; half opacity:TEXCOORD1;};
 v2f vert(float4 seed:POSITION,float2 uv:TEXCOORD0,float2 rnd:TEXCOORD1){
   v2f o;
   float _Lean=.13; float3 _Travel=float3(2.34,-18,0)*_Time.y; float3 span=float3(28,20,28);
   float3 rel=(frac(seed.xyz+(_Travel-_WorldSpaceCameraPos)/span)-.5)*span;
   float dist=length(rel);
   float3 axis=float3(_Lean,-1,0);
   float3 right=cross(rel,axis);
   right*=rsqrt(max(dot(right,right),.001));
   float3 p=rel+axis*uv.y*(.18+.29*rnd.x)+right*uv.x*(.003+dist*.00085);
   o.pos=mul(UNITY_MATRIX_VP,float4(_WorldSpaceCameraPos+p,1));
   o.uv=uv;
   o.opacity=_Strength*(.19+.39*rnd.y)*smoothstep(.55,1.8,dist)*(1-smoothstep(7.,14.,dist))*(1-smoothstep(8.,10.,abs(rel.y)));
   return o;
 }
 half4 frag(v2f i):SV_Target{
   half a=saturate(1-abs(i.uv.x))*(1-i.uv.y*i.uv.y)*i.opacity;
   return half4(.69,.76,.88,a);
 }
 ENDCG
 }
}
}
