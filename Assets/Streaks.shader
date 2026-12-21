Shader "VoidStorm/Streaks" {
 Properties {
   _Strength ("Rain density",Range(0,1))=.85
   _Wind ("Wind m/s",Float)=1.85
   _Shutter ("Motion blur seconds",Range(.004,.06))=.022
   _Flash ("Cloud light",Float)=0
   _Brightness ("Rain exposure",Range(0,2))=1
 }
 SubShader {
 Tags { "Queue"="Transparent+20" "RenderType"="Transparent" "DisableBatching"="True" }
 Blend SrcAlpha OneMinusSrcAlpha
 Cull Off ZWrite Off
 Pass {
 CGPROGRAM
 #pragma vertex vert
 #pragma fragment frag
 #pragma target 3.0
 #include "UnityCG.cginc"
 float _Strength,_Wind,_Shutter,_Flash,_Brightness;
 struct v2f {float4 pos:SV_POSITION; half2 uv:TEXCOORD0; half opacity:TEXCOORD1; half light:TEXCOORD2;};
 v2f vert(float4 seed:POSITION,float2 uv:TEXCOORD0,float2 rnd:TEXCOORD1){
   v2f o;
   float t=_Time.y;
   float layer=step(.32,rnd.y);
   float3 span=lerp(float3(10,10,10),float3(31,23,31),layer);
   float size=rnd.x*rnd.x;
   float fall=8.0+8.0*size;
   float phase=seed.y*6.283+seed.x*2;
   float gust=.48*sin(.84*t)+.28*sin(1.73*t+phase);
   float3 velocity=float3(_Wind+gust,-fall,.21*sin(.7*t+phase));
   float3 travel=float3(_Wind*t-.57143*cos(.84*t)-.162*cos(1.73*t+phase),-fall*t,-.3*cos(.7*t+phase));
   float3 rel=(frac(seed.xyz+(travel-_WorldSpaceCameraPos)/span)-.5)*span;
   float d=length(rel);
   float3 right=cross(rel,velocity);
   right*=rsqrt(max(dot(right,right),.00001));
   float width=.0018+.0016*size+d*.00086;
   float3 p=rel+velocity*uv.y*(_Shutter*.5)+right*uv.x*width;
   o.pos=mul(UNITY_MATRIX_VP,float4(_WorldSpaceCameraPos+p,1));
   o.uv=uv;
   float fade=layer>0 ? smoothstep(2.5,5.5,d)*(1-smoothstep(9,15,d)) : smoothstep(.38,1.7,d)*(1-smoothstep(3.3,5,d));
   float visibility=saturate((_Strength-frac(seed.z*27.17)) * 15+0.5)*saturate(_Strength*6);
   o.opacity=fade*visibility*(.13+.34*size)*lerp(.68,1.0,layer);
   o.light=_Brightness*(.76+.23*rnd.y+.54*_Flash);
   return o;
 }
 half4 frag(v2f i):SV_Target{
   half x=i.uv.x,y=i.uv.y;
   half width=saturate(1-abs(x)*(.99-.24*y));
   half a=width*width*(1-y*y)*(.87+.38*y);
   return half4(half3(.70,.79,.90)*i.light,a*i.opacity);
 }
 ENDCG
 }
 }
}
