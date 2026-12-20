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
