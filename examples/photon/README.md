# Photon: sky, weather, ray tracing and path tracing

A library for `SUB _GL`. You describe a scene in BASIC with balls, boxes, triangles, lamps, 3D models, moving characters and a landscape, and it draws it with a sky, clouds, weather, soft shadows, reflections and glass. It needs OpenGL 3.3, so it also runs on macOS. No special ray tracing hardware is needed, but on Macs with an M3 or later it is used.

The sky, the clouds, the weather and the way characters bend come from Matthew A Motsinger's TorquePhoton engine. [SOURCES.md](SOURCES.md) lists what came from where.

## Examples

| Program | What you see | Keys |
|---|---|---|
| [1_sky.bas](1_sky.bas) | The sky through a whole day, with sun, moon and stars | Space: stop time, `C`: clouds, `+` `-`: more or fewer clouds, `N`: season |
| [2_weather.bas](2_weather.bas) | A village in rain, snow and lightning | `1` to `4`: clear, overcast, rain, snow, `N`: season, `T`: an hour on, Space: ray or path tracing |
| [3_rays.bas](3_rays.bas) | Glass, metal and lamps | Space: ray or path tracing, `T`: time, `F`: denoiser, `1` `2`: full or half size, `P`: save a picture |
| [4_character.bas](4_character.bas) | Characters which walk, run, wave and dance, moved by compute shaders | `1` to `5`: clip, Space: stop, `M`: ray or path tracing, `C`: graphics card or processor, `B`: matrices or dual quaternions, `H`: ray tracing hardware, `F`: 60 or as many pictures as possible, `T`: time, `P`: save a picture |
| [5_terrain.bas](5_terrain.bas) | An editor for landscapes, and the seasons going over them | The mouse, `C`: weather cycle on or off, `G`: walk, Space: ray or path tracing, Ctrl+Z, Ctrl+Y: undo, redo, F1: hide the controls, F5, F9: save, open, `P`: save a picture |
| [6_walk.bas](6_walk.bas) | A saved landscape from inside: walk, jump, swim, slide over frozen lakes, or fly | The mouse looks around, Tab: free the mouse, Space: jump or fly up, `F`: fly or walk, mouse wheel: how fast to fly, right button: look closer, `C`: weather cycle on or off, `1` to `4`: season, `R`: rain or snow, `T`: half an hour on, `M`: ray or path tracing, F9: open another world, F1: hide the text, `P`: save a picture |

Start `4_character` with the name of a model to see that instead, for example `4_character soldier.glb`, and `5_terrain` or `6_walk` with the name of a saved world. Without a name, `6_walk` asks which world to open; cancel that to see the valley which `5_terrain` starts with.

Both start in calm summer weather which stays that way, so you can build in peace. The weather cycle lets the year go by, with changing weather. When you switch it off, season and weather stay as they are then.

In all of them, the arrow keys look around, `W` `A` `S` `D` move, `Q` and `E` go down and up, Shift is faster and ESC quits.

## A complete program

```vb
'$INCLUDE:'photon.bi'
SCREEN _NEWIMAGE(800, 500, 32)

DIM grass AS LONG, red AS LONG
grass = phMaterial&(.35, .5, .2, .9, 0)
red = phMaterial&(.8, .1, .1, .3, 0)
phGround grass
phBall 0, 8, 1, 1, red
phBuild

DO
    phFly 4
    _DISPLAY
LOOP WHILE phRunning
SYSTEM

SUB _GL
    phDraw
END SUB
'$INCLUDE:'photon.bm'
```

`photon.bi` goes to the top and `photon.bm` to the very end. The shaders become part of your program, so it needs no other files. To show text over the picture, use `_GLRENDER _BEHIND` and `CLS , 0`, as the examples do.

## The scene

Lengths are metres. x is east, y is north and z is up. Colors and roughness go from 0 to 1.

| Command | What it does |
|---|---|
| `m = phMaterial&(r, g, b, rough, metal)` | A new material. `rough` 0 is a mirror, `metal` is 0 or 1 |
| `m = phGlass&(r, g, b, bend)` | Glass. `bend` is 1.33 for water, 1.5 for glass, 2.4 for diamond |
| `phChecker m, r, g, b, size` | Adds squares of a second color |
| `phGlow m, r, g, b` | Makes a material glow |
| `phLeafy m, red` | Lets the seasons change green: 0 for grass, 1 for leaves which turn red |
| `phGround m` | Endless flat ground at height 0 |
| `phBall x, y, z, radius, m` | A ball |
| `phBox x, y, z, w, d, h, turned, m` | A box by its middle and size, turned by degrees |
| `phTriangle x1, y1, z1, x2, y2, z2, x3, y3, z3, m` | A triangle |
| `phSmooth x1, y1, z1, x2, y2, z2, x3, y3, z3` | Directions for the last triangle's corners, so it looks round |
| `phLampBall x, y, z, radius, r, g, b` | A ball which lights the scene, up to 16 |
| `phBuild` | Shows the scene. Nothing changes before this |
| `phClear` | Removes everything, to make a new scene |

`phTouch&(x, y, z, r, nx, ny, nz, deep)` tells if something of the scene is within `r` of a place. Then `nx`, `ny`, `nz` points away from it, and `deep` is how far to go that way until it's only touched. This keeps a camera or a player out of walls, as [6_walk.bas](6_walk.bas) does with three balls, one above the other. Characters and leaves are not in the way.

## Models and characters

Include `models.bi` in place of `photon.bi`, and `models.bm` in place of `photon.bm`. This adds [Assimp](https://github.com/assimp/assimp) to your program, which makes it about 3 MB bigger. It reads .glb, .gltf, .fbx, .obj, .dae, .ply, .stl and .3ds.

| Command | What it does |
|---|---|
| `model = phModel&(file$)` | Reads a model. Is 0 if it can't, and `phError$` says why |
| `phSizeFor(model, tall)` | The size which makes it that many metres tall |
| `phMesh model, x, y, z, turned, size` | Puts it into the scene, where it stands still |
| `who = phCharacter&(model, x, y, z, turned, size)` | Puts it into the scene as a character which can move, up to 16 |
| `phPlace who, x, y, z, turned` | Moves a character. `turned` 0 looks south, 90 west |
| `phPlay who, clip, seconds` | Shows it at a moment of a clip, which starts over at its end. -1 is how it was made |
| `phMixIn who, clip, seconds, share` | After `phPlay`: mixes a second clip in, to go softly from one to the next |
| `phClips&(model)`, `phClipName$(model, clip)`, `phClipLength(model, clip)` | What clips there are. The first is 0 |

```vb
hero = phModel&("walker.glb")
who = phCharacter&(hero, 0, 5, 0, 0, phSizeFor(hero, 1.8))
phBuild
DO
    phPlay who, 1, TIMER(.001)
    _DISPLAY
LOOP WHILE phRunning
```

`phPlace`, `phPlay` and `phMixIn` need no new `phBuild`. For each picture, three compute shaders move the corners with the bones ([skin.glsl](shaders/skin.glsl)), put them into the triangles ([fill.glsl](shaders/fill.glsl)) and fit the search tree around them ([refit.glsl](shaders/refit.glsl)), so shadows, reflections and glass all see the character move. On Macs with ray tracing hardware, Metal does the same work. Elsewhere without OpenGL 4.3, the processor does. `ph.compute` chooses between the two, and `ph.dualQuat` between matrices and dual quaternions.

`walker.glb` was made by [make_walker.py](make_walker.py), so you may use it freely.

You can also use Assimp without Photon: write `$ASSIMP` into your program, and the C++ headers you use with `DECLARE LIBRARY` can include `<assimp/Importer.hpp>`. [models.h](models.h) shows how.

## Many copies of a thing

Make a tree once and put it into the scene a thousand times:

| Command | What it does |
|---|---|
| `o = phObject&` | What you make from here on goes into an object, around 0, 0, 0 |
| `phObjectEnd` | Until here |
| `phPut o, x, y, z, turned, size` | Puts a copy into the scene, its 0, 0, 0 at this place |
| `phPutNone` | Takes all copies away, but not the objects |

They show with the next `phBuild`. Copies are quick to change: `phBuild` takes about 0.05 seconds for 700 copies with 35,000 triangles and balls.

## Terrain

Include `terrain.bi` in place of `photon.bi`, and `terrain.bm` in place of `photon.bm`. The ground is made of hills from noise, with shapes laid over them. It has a point every half metre in a square of 512 x 512 metres around 0, 0, which you can change. Around it are coarse hills to the horizon.

```vb
hill = phAddShape&(PH_HILL, 60, 90, 70, 22)
road = phAddShape&(PH_ROAD, 0, 0, 2.5, 0)
phAddPoint road, 0, -60: phAddPoint road, 10, -10: phAddPoint road, 90, 60
phTerrain
phPut tree, 5, 8, phHeight(5, 8), 0, 1
phBuild
```

| Command | What it does |
|---|---|
| `phTerrain` | Makes the whole ground, about 0.2 seconds, or 0.6 with new noise |
| `s = phAddShape&(kind, x, y, r, h)` | Adds a shape: `PH_HILL` (a hollow with `h` below 0), `PH_PLATEAU`, `PH_LAKE`, `PH_ROAD`, `PH_RIVER` or `PH_PAINT`. `r` is its radius or half its width, `h` its height or depth. For paint, `h` is `PH_GRASS`, `PH_DIRT`, `PH_ROCK`, `PH_GRAVEL`, `PH_SAND`, `PH_WHITE`, or 0 to take paint away |
| `phAddPoint s, x, y`, `phDropPoint s` | Roads, rivers and paint go along points |
| `phShapeChanged s` | Call it after you add a shape or change `phShape(s).x`, `.y`, `.r`, `.h` or a point. Only what it touches is made again, so it can follow the mouse |
| `phPaintGrown s` | Quicker, for paint which got one more point |
| `phRemoveShape s` | Takes it away. The ones after it move down by one |
| `phHeight(x, y)`, `phWaterAt(x, y)`, `phSnowAt(x, y)` | The ground's height without snow, the water's (-1000: none), and how much snow lies there, 0 to 1 and a little more in drifts |
| `phFloor(x, y)` | The height to stand on: the ground with its snow as it's drawn, also outside of the square which can be changed |
| `phSteep(x, y)`, `phBareAt(x, y)` | How steep it is in degrees, and how much of it is a road or paint on which nothing grows |
| `phPick&(x, y, z, dx, dy, dz, before)` | Where a ray from x, y, z meets the ground, which goes into x, y, z. With `before` it's the ground without that shape and later ones, for dragging; -1 for all |
| `phLandWait seconds` | Lets the weather go on for that long at once |

After changing `land.height`, `land.size` (metres from hill to hill), `land.seed`, `land.seaOn` or `land.sea` (its level) call `phTerrain`.

[worlds.bi](worlds.bi) and [worlds.bm](worlds.bm) have what `5_terrain.bas` and `6_walk.bas` share: the trees, rocks and houses, the weather cycle, and worlds as text. A program which includes them can open a saved world with `makeKits` and then `worldFrom _READFILE$("my.world")`.

### What the weather leaves behind

Each square metre has its own snow, wetness and leaves, and they come and go with `ph.weather` and `ph.season`:

- **Snow** falls where it's cold enough, so hills get it first (`land.colder` degrees for each metre up). It gathers on what faces up, more behind the wind and in hollows, and not on cliffs or below roofs. Trees, roofs and rocks get it on top. It lifts the ground by up to `land.snowDeep` metres.
- **It melts** with the warmth, sooner in the sun and in the rain, and around lamps and fires.
- **Rain and melting snow** make the ground dark and wet, with puddles in the hollows. The sun dries it.
- **Leaves** fall below leafy trees in autumn and are gone by the next summer. Each tree has its own color in autumn.
- **Water** freezes from its shores, and then snow lies on the ice.

`ph.snowTime`, `land.meltTime`, `land.dryTime` and `land.iceTime` are how many seconds these take. `land.warmth`, `land.snow`, `land.wet`, `land.leaves` and `land.ice` tell how things are. The trees of [5_terrain.bas](5_terrain.bas) lose their leaves by being put again as an object with fewer.

## Settings

Change these at any time. [photon.bi](photon.bi) has all of them, with what they start with.

| Setting | Meaning |
|---|---|
| `ph.mode` | `PH_SKY` only the sky, `PH_RT` ray tracing, `PH_PT` path tracing |
| `ph.x`, `ph.y`, `ph.z`, `ph.yaw`, `ph.pitch`, `ph.fov` | The camera |
| `ph.hour`, `ph.season`, `ph.latitude` | Where the sun is. Seasons go from 0 (spring) to 3 (winter), and on to 4, which is spring again |
| `ph.weather` | 0 clear, 0.45 overcast, 1 rain or snow. Changes over `ph.weatherTime` seconds |
| `ph.snow` | 0 rain, 1 snow |
| `ph.wetness`, `ph.snowLying` | How wet and how white things are. They change with the weather, but you can set them |
| `ph.clouds`, `ph.cloudCover`, `ph.cloudKind`, `ph.wind`, `ph.windYaw` | The clouds |
| `ph.scale` | Size of the traced picture, 0.25 to 1. The first thing to lower if it's slow |
| `ph.samples`, `ph.bounces`, `ph.denoise` | Quality of the light |
| `ph.fps` | The most pictures a second, up to 200. Starts with 60. Above your screen's rate they no longer wait for the screen, so the picture may tear |
| `ph.hardware` | Trace with the ray tracing hardware. Stays 0 where there is none, or where it can't be used |

`ph.gathered`, `ph.sunHeight`, `ph.flash` and `ph.things` are for reading. `phRunning` waits for the next picture, so a loop with it goes round once for each. `phFly speed` moves the camera with the keys, `phSavePicture "file.png"` saves the picture, and `phError$` says what went wrong.

## Ray tracing or path tracing?

**Ray tracing** follows light from the sun, the sky and the lamps, with soft shadows, one bounce and reflections. It settles within a few frames, so it's right for things that move.

**Path tracing** follows light as it bounces from thing to thing, up to `ph.bounces` times. The picture starts rough and gets cleaner as long as nothing moves.

One path traced picture takes `ph.samples` paths for each pixel, and earlier pictures are added to it. 1 is right while things move, 16 or more for a single good picture.

## Speed

Pictures a second on an M5 MacBook with `4_character.bas`, 48,279 triangles and balls, characters walking, `ph.fps` at 200:

| Picture | Ray tracing | Path tracing |
|---|---|---|
| 1000x600 (`ph.scale` 0.5) | 105 | 97 |
| 2000x1200 | 48 | 41 |
| 2000x1200, 4 samples | | 20 |
| 2000x1200, 16 samples | | 7 |

Of each full size picture, tracing takes 6 ms with ray tracing and 12 ms with path tracing. The sky, the clouds, the denoiser and the last pass take the rest, whatever the mode.

`5_terrain.bas` as it starts, about 35,000 triangles and balls, `ph.fps` at 200. The PC traces 960x540, the MacBook 1280x720:

| | Summer | Deep snow | Snow, path tracing |
|---|---|---|---|
| PC, a shader | 110 | 69 | 58 |
| M5 MacBook, ray tracing hardware | 69 | 64 | 59 |

With ray tracing hardware the ground is triangles in the hardware's tree, too. The graphics card makes them from the heights, in 64 pieces, and fits only those pieces again which you or the weather have changed. That takes about 230 MB more memory. In a shader, rays go over the heights themselves.

## Limits

- The sun shines straight through glass, without its color or bright spots. The light of lamps is bent by glass, but only with path tracing.
- Things which glow through `phGlow` light others only with bounces, which is noisy when they are small. Use `phLampBall` for lamps.
- Only characters move by themselves. Copies can be put again, and moving anything else means `phClear` and a new scene. `phBuild` takes about 0.02 seconds for 1,000 things and 2 seconds for 100,000.
- Rain and snow are drawn in front of the scene, so mirrors don't show them, and they also fall below roofs.
- There are no textures on materials, only the checkerboard. A model takes its colors from its picture at each corner, so fine patterns get lost.
- There is one landscape, without caves or overhangs. Only its middle, 512 x 512 metres, can be changed, and the snow outside of it is coarse.
- Rain which runs off the hills doesn't fill rivers or lakes.
- Faces which change shape (morph targets) are not read, and a model's see-through parts are solid.
- While characters move, path tracing can't gather light for long, so it's rougher than for a still scene.
