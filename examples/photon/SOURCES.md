# Where the code comes from

Everything here is Copyright (c) 2026 Matthew A Motsinger and under the MIT License, whose text is at the top of the copied files. "Copied" means from TorquePhoton, commit `3da6681e2`. A file was only copied if both of these are true:

- `git blame` gives every line to Matthew A Motsinger's account (OmegaMinus1), and
- its header names only Matthew A Motsinger, not GarageGames.

## Copied

Paths are below `Templates/BaseGame/game/core/`. The `#include` lines are gone, and `compat.glsl` lets GLSL read the HLSL names.

| Here (`shaders/`) | From | Changed |
|---|---|---|
| `atmosphereRead.glsl`, `atmosphereCommon.glsl`, `atmospherePasses.glsl`, `physicalSky.glsl` | `postFX/scripts/Atmosphere/`, same names | |
| `cloudsRead.glsl` | `postFX/scripts/Clouds/cloudsRead.hlsl` | |
| `cloudsCommon.glsl` | `postFX/scripts/Clouds/cloudsCommon.hlsl` | Without the published noise formula, see below |
| `cloudsPasses.glsl` | `postFX/scripts/Clouds/cloudsPasses.hlsl` | The camera comes without matrices |
| `weatherMaterial.glsl` | `rendering/shaders/weatherMaterial.hlsl` | Only the seasons, the snow and the sea ice, the ice with this library's own random numbers |
| `skin.glsl` | `rendering/shaders/skinBufC.hlsl`, commit `a381ac614` | As GLSL, without tangents and morphed poses |

## Rewritten after the same author's C++ and shaders

These are new, but follow how TorquePhoton does it or use its numbers.

| Here | After |
|---|---|
| The weather, clouds and air in `photon.bm` | `weatherState.cpp`, `volumetricClouds.cpp`, `physicalAtmosphere.cpp` |
| `noise.glsl` | `volumetricClouds.cpp` |
| `trace.glsl` | `RT/rtPathTraceC.hlsl` |
| `filter.glsl` | `RT/rtPathTraceFilterC.hlsl` |
| Dual quaternions in `models.h` | `ts/tsDualQuat.h` |
| Hills, plateaus, lakes, roads, rivers and paint in `terrain.bm`, and the ground's colors in `land.glsl` | BASV's World Builder: `SCULPT.BI`, `TERRAIN.BI`, `PAINT.BI`, `WORLDSCENE.BI` |
| The seasons, snow, wetness and puddles in `terrain.bm` and `land.glsl` | World Builder's `SEASON.BI` and `WET.BI`, TorquePhoton's `weatherMaterial.hlsl`, `snowRoof.hlsl` and `snowCover.hlsl` |
| How the editor `5_terrain.bas` works, and its worlds in `worlds.bm` | World Builder's `SCULPT.BI`, `PAINT.BI`, `STAMP.BI` and `SCATTER.BI` |
| How robots, carts, doors, keys, lifts, birds and fish behave in `life.bm` | World Builder's `ENEMY.BI`, `VEHICLE.BI`, `MOVER.BI`, `PICKUP.BI`, `DANGER.BI`, `WALK.BI` and `LIFE.BI` |
| How the cart, the door, the key and the lift look in `life.bm` | World Builder's `make-cart.py` and `make-assets.py` |
| Footprints and wheel marks in `terrain.bm`, and their shapes in `land.glsl` | World Builder's `FOOT.BI` |
| The material editor on a page of `5_terrain.bas`, the 14 presets in `photon.bm`, and the preview in `preview.bm` with its studio, lamp and shapes | BASV's `ide/material-editor.js`, and World Builder's `MATEDIT.BI` for changing all things of a material together and saving that with the world |
| Fences in `fence.bm` and their wizard in `5_terrain.bas`: their kinds and numbers, posts from point to point, rails up and down the hills | World Builder's `FENCE.BI`, TorquePhoton's `fenceLine.cpp` and its Fences wizard in `terrainShapeTools.ed.tscript` |

All of BASV's World Builder was committed by Matthew A Motsinger, too. `robot.glb` is its robot, copied as it is: its `make-robot.py` made it. It's from BASV's commit `b0f01308e`.

TorquePhoton traces rays with the graphics card's ray tracing hardware through Vulkan. OpenGL has no access to that, so the search tree in `phBuild` and the way rays walk through it in `trace.glsl` were written for this library. So was `metaltrace.h`, which uses the hardware of Macs through Metal. Its shaders are the ones of this folder: `trace.glsl` is translated when the program starts, and the one for bending characters is `skin.glsl` rewritten.

## Written for this library

`photon.bi`, `photon.bm`, things which move in `models.bm`, `life.bi`, `fence.bi`, what posts and rails look like in `fence.bm`, `terrain.bi` and the rest of `terrain.bm` (the noise, the grids, how snow, water and leaves gather and go), how rays walk over the ground in `land.glsl`, `models.bi`, `models.bm`, the rest of `models.h`, `metaltrace.h`, the examples (with how one walks, swims and flies in `6_walk.bas`) and `make_walker.py` with the `walker.glb` it makes, and in `shaders/`: `fill`, `refit`, `air`, `cloudsDepth`, `cloudsIn`, `cloudsMain`, `common`, `compat`, `final` (rain, snow, lightning and the picture's colors), `full`, `probe`, `sky` and `sky2` (stars and moon), `tables`.

Models are read with Assimp, which is not part of this folder and has [its own license](../../licenses/license_assimp.txt).

BASV simplifies far meshes with meshoptimizer, which is by Arseny Kapoulkine. It's not used here: the ground has a coarse grid far away instead.

## Left out on purpose

| In TorquePhoton | Why |
|---|---|
| `scatterSky`, `precipitation`, `lightning`, `basicClouds`, `cloudLayer`, `skyBox` and their shaders | Copyright of GarageGames, or lines by others |
| The water and god ray values in `rtPathTraceC.hlsl` | They come from Q2RTX, which is under the GPL |
| Random numbers (PCG, Owen scrambling, Sobol table), interleaved gradient noise, and some hash and direction formulas | Published by others. `common.glsl` and `trace.glsl` have their own |
