# VoidStorm Map Themes

Unity 6000.3.30f1, Android, Built-in Render Pipeline, perspective camera.
Build with StormBake.PreExport and Asset Bundles enabled. The output mapthemes.bundle is independent from voidstorm.bundle.

Load one prefab and instantiate it once. Use the scene camera with camera.depthTextureMode |= DepthTextureMode.Depth.
Only geometry written to the camera depth texture is included. Sky, most transparent objects and materials without a ShadowCaster pass are excluded.
Upward-facing surfaces include roofs, props and indoor floors. Use _MinHeight and _MaxHeight to limit elevation.
The shader expects Unity world Y up, a non-XR perspective camera and a full viewport.

| Prefab | Optional material for an existing mesh |
| --- | --- |
| assets/baked/snow.prefab | assets/baked/snowsurface.mat |
| assets/baked/puddles.prefab | assets/baked/puddlessurface.mat |
| assets/baked/grass.prefab | assets/baked/grasssurface.mat |

For a camera without depth, use the surface material on a second renderer with the same mesh and transform as the ground. Disable shadows on the duplicate. Keep the original material underneath. Use just one method at a time.
For each renderer set _Opacity and _Coverage in 0–1, _Distance in world units, _Scale for tiling, _Tint for color and _Slope for the minimum upward normal.
Puddles use a reflection probe and animated rings, not screen-space reflections. Grass is textured ground cover. Snow is a coating without changes to geometry or physics.

## Revision 2

The original prefab paths are unchanged. _Direct = 0 projects via depth and falls back to a plane where the depth sample is missing. _Direct = 2 forces that plane. _Direct = 3 disables fallback. _Direct = 1 is for the Surface materials on actual ground meshes only. For a flat floor adjust _EyeHeight to the camera-to-floor distance minus about 0.02 m or set _FixedHeight = 1 and _GroundY to the world floor height plus 0.02 m. A plane cannot follow stairs, jumps or level changes. It can appear over gaps. For accurate placement use valid scene depth or the Surface material.

Storm paths: assets/baked/storm.prefab, assets/rain.wav and assets/thunder.wav. The clips are explicitly addressable, preloaded PCM. One active AudioListener and the Unity audio system are required. Rain and Thunder are 2D child AudioSources. RainField uses _Strength, _Wind, _Shutter and _Brightness. Clouds and RainField share the baked _Flash curve. Keep the bundle loaded until playback and rendering stop.
