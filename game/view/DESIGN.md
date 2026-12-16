# Landscape — Design

- `landscape.gd` places the camera transform on one Node2D. Its viewport-sized bounds plus overscan cull scenery.
- `land.gdshader` projects the world back into cell space, samples the coast formula shared with `core/grid.gd` and adds small ripples, moving clouds and meadow grain. Keep the shader extent, projection and elevation formula aligned when changing map size.
- `roads.gd` redraws textured segments when topology changes. `life.gd` rebuilds seeded scenery on revision or season changes. Completing a farm invalidates its neighbouring field art. Fields occupy open plots visually, so a player can place a road or building over them.
- `brush.gd` centralizes the atlas contract from [artwork](../../artwork/SPEC.md). Scenery, buildings and residents sort by foot position. Carrier coordinates interpolate between simulation updates. The mill rotor follows actual production progress.

**Decision · 2026-12-16.** Share one draw list for small animated objects. Drawing is camera-dependent and disposable. The simulation owns time and all cargo changes.
