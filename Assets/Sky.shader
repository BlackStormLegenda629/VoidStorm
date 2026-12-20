Shader "VoidStorm/Sky" {
Properties { _Flash ("Light",Float)=0
 _MainTex ("Cloud field", 2D) = "gray" {} }
SubShader {
 Tags { "Queue"="Geometry+501" "RenderType"="Background" "PreviewType"="Skybox" }
 Cull Front ZWrite Off
 Pass {
 CGPROGRAM
 #pragma vertex vert
 #pragma fragment frag
 #include "UnityCG.cginc"
 sampler2D _MainTex;
 float _Flash;
 struct v2f {float4 pos:SV_POSITION; float3 ray:TEXCOORD0;};
 v2f vert(float4 p:POSITION){
   v2f o; o.pos=mul(UNITY_MATRIX_VP,float4(_WorldSpaceCameraPos+p.xyz*20,1)); 
   #if defined(UNITY_REVERSED_Z)
   o.pos.z=0;
   #else
   o.pos.z=o.pos.w;
   #endif
   o.ray=p.xyz; return o;
 }
 half4 frag(v2f i):SV_Target{
   float3 d=normalize(i.ray);
   float2 p=d.xz/(max(d.y,0.)+.17)*.23;
   float _Drift=_Time.y*.007; float2 wind=float2(_Drift,_Drift*.32);
   half n=tex2D(_MainTex,p+wind).r;
   half m=tex2D(_MainTex,p*2.35+wind*1.65+n*.09).r;
   half f=tex2D(_MainTex,p*6+wind*4).r;
   half field=smoothstep(.26,.75,n*.57+m*.33+f*.1);
   half3 cloud=lerp(half3(.105,.12,.16),half3(.64,.67,.73),field);
   cloud+=_Flash*(.3+field*.65)*half3(.78,.86,1);
   half3 c=lerp(half3(.44,.48,.55)+_Flash*.22,cloud,smoothstep(-.03,.19,d.y));
   #ifndef UNITY_COLORSPACE_GAMMA
   c=GammaToLinearSpace(c);
   #endif
   return half4(c,1);
 }
 ENDCG
 }
}
}
