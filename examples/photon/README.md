# Photon: sky, weather, ray tracing and path tracing

A library for `SUB _GL`. You describe a scene in BASIC with balls, boxes, triangles, lamps, 3D models, moving characters, a landscape and what lives in it, and it draws it with a sky, clouds, weather, soft shadows, reflections and glass. It needs OpenGL 3.3, so it also runs on macOS. No special ray tracing hardware is needed, but on Macs with an M3 or later it is used.

The sky, the clouds, the weather and the way characters bend come from Matthew A Motsinger's TorquePhoton engine. [SOURCES.md](SOURCES.md) lists what came from where.

## Examples

| Program | What you see | Keys |
|---|---|---|
| [1_sky.bas](1_sky.bas) | The sky through a whole day, with sun, moon and stars | Space: stop time, `C`: clouds, `+` `-`: more or fewer clouds, `N`: season |
| [2_weather.bas](2_weather.bas) | A village in rain, snow and lightning | `1` to `4`: clear, overcast, rain, snow, `N`: season, `T`: an hour on, Space: ray or path tracing |
| [3_rays.bas](3_rays.bas) | Glass, metal and lamps | Space: ray or path tracing, `T`: time, `F`: denoiser, `1` `2`: full or half size, `P`: save a picture |
| [4_character.bas](4_character.bas) | Characters which walk, run, wave and dance, moved by compute shaders | `1` to `5`: clip, Space: stop, `M`: ray or path tracing, `C`: graphics card or processor, `B`: matrices or dual quaternions, `H`: ray tracing hardware, `F`: 60 or as many pictures as possible, `T`: time, `P`: save a picture |
| [5_terrain.bas](5_terrain.bas) | An editor for landscapes, with a wizard for fences, walls and hedges, a material editor, for the robots, carts, doors, keys and lifts in them, and the seasons going over them | The mouse, Enter: end a fence, `M`: materials, `C`: weather cycle on or off, `L`: let the robots and carts live, `G`: walk, Space: ray or path tracing, Ctrl+Z, Ctrl+Y: undo, redo, F1: hide the controls, F5, F9: save, open, `P`: save a picture |
| [6_walk.bas](6_walk.bas) | A saved landscape from inside: walk, jump, swim, slide over frozen lakes, drive a cart, get away from robots, or fly | The mouse looks around, Tab: free the mouse, Space: jump or fly up, `F`: fly or walk, mouse wheel: how fast to fly, right button: look closer, `E`: into a cart and out, `C`: weather cycle on or off, `1` to `4`: season, `R`: rain or snow, `T`: half an hour on, `M`: ray or path tracing, F9: open another world, F1: hide the text, `P`: save a picture |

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
| `m = phNamed&(name$, r, g, b, rough, metal)` | A new material with a name. If there is one with this name already, it's that one as it is |
| `phGround m` | Endless flat ground at height 0 |
| `phBall x, y, z, radius, m` | A ball |
| `phBox x, y, z, w, d, h, turned, m` | A box by its middle and size, turned by degrees |
| `phTriangle x1, y1, z1, x2, y2, z2, x3, y3, z3, m` | A triangle |
| `phSmooth x1, y1, z1, x2, y2, z2, x3, y3, z3` | Directions for the last triangle's corners, so it looks round |
| `phLampBall x, y, z, radius, r, g, b` | A ball which lights the scene, up to 16 |
| `phBuild` | Shows the scene. Nothing changes before this |
| `phClear` | Removes everything, to make a new scene |

`phTouch&(x, y, z, r, nx, ny, nz, deep)` tells if something of the scene is within `r` of a place. Then `nx`, `ny`, `nz` points away from it, and `deep` is how far to go that way until it's only touched. This keeps a camera or a player out of walls, as [6_walk.bas](6_walk.bas) does with three balls, one above the other. Characters, movers and leaves are not in the way.

`phMaterialAt&(x, y, z, dx, dy, dz, far)` tells which material a ray from `x`, `y`, `z` meets first, or -1 if nothing is as near as `far`. Then `far` says how far it is. Characters and movers count, the ground of a landscape doesn't.

## Pictures on materials, and seeing through them

```vb
brick = phNamed&("brick", 1, 1, 1, 1, 0)
phPictureOn brick, PH_COLORS, phPicture&("brick.png")
phPictureOn brick, PH_BUMPS, phPicture&("brick_normal.png")
phPicturesAre brick, 2, 1, 1
phBox 0, 0, 1.5, 6, .3, 3, 0, brick
```

| Command | What it does |
|---|---|
| `p = phPicture&(file$)` | Reads a picture: .png, .jpg, .bmp and more. Is 0 if it can't. The same file has always the same number |
| `phPictureOn m, what, p` | Puts it on a material. With `p` 0 it takes one away. `what` is in the list below |
| `phPicturesAre m, metres, bumps, shades` | How wide and high its pictures are, how deep the bumps and how dark the shade. All are 1 at first |
| `phSheer m, how, alpha, cutoff` | How it's seen through: `PH_SOLID` not at all, `PH_BLEND` by `alpha` from 0 to 1, `PH_CUTOUT` only where there is less than `cutoff` of it, as for a fence of wire on a picture |
| `phPreset m, n` | Makes it one of 14 known ones, as gold, chrome, rubber or wax. It keeps its pictures. `phPresetName$(n)` says which one `n` is, from 1 to `PH_PRESETS` |
| `i = phFindMaterial&(name$)` | The one with this name, or -1 |
| `phRepaint&` | Shows changes of materials at once, without `phBuild` |

| `what` | The picture says |
|---|---|
| `PH_COLORS` | Its color, times the material's own. Its alpha says how much of it is there, for `phSheer` |
| `PH_BUMPS` | Bumps, as a normal map with green up |
| `PH_SURFACE` | Green how rough and blue how metal it is, times the material's own |
| `PH_SHADE` | Red how much of the light around gets there |
| `PH_GLOW` | The color it glows in, times `phGlow`'s |

These are the pictures .gltf files have, too. Up to 32 can be on materials at the same time, and each one becomes 1024 x 1024. They need no coordinates: a picture lies on each side of a thing as seen from there, over and over, upright on walls and with its top to the north on floors. On a ball it goes around. Triangles of a model have the places which its file gives them, if it has no picture or colors of its own.

Everything about a material is in `phMat(m)`, where you can change it at any time: `.r`, `.g`, `.b`, `.rough`, `.metal`, `.er`, `.eg`, `.eb` (its glow) and `.strength` (how strong that is), `.alpha`, `.cutoff`, `.metres`, `.bumps`, `.shades`. Then call `phRepaint&`. It's true if you need `phBuild` after all, because a material got its first picture, lost its last one, or can be seen through now and couldn't before. Movers with such a material must be made again then.

### The material editor

Press `M` or "Materials" in `5_terrain`. Click a thing in the view, or a name in the list, and change what it's made of. All things of the same material change together. The little ball turns when you drag it, and the mouse wheel makes it brighter.

- **Surface**: its color, how metal and how rough it is, and if it's solid, has holes, is a blend with what's behind, or glass
- **Glow**: the color it glows in, and how strong
- **Picture**: the five pictures, how big they are, how deep their bumps and how dark their shade
- **Preset**: the 14 of `phPreset`

"As it was" takes all changes of a material back, and Ctrl+Z one after the other. "Copy as code" puts the lines which make this material onto the clipboard, for your own programs.

Materials are saved with the world. Their pictures are copied into a folder `pictures` beside it, so take that along when you move it. `6_walk` shows them, too. If a picture is missing the world opens without it, and keeps its line for the next time.

[preview.bm](preview.bm) has the ball: `phPreview image, m, shape, yaw, pitch, bright` draws a material on a ball (0), a cube (1) or a plate (2) into any image, without the graphics card. `phMaterialCode$(m)` are the lines.

## Models and characters

Include `models.bi` in place of `photon.bi`, and `models.bm` in place of `photon.bm`. This adds [Assimp](https://github.com/assimp/assimp) to your program, which makes it about 3 MB bigger. It reads .glb, .gltf, .fbx, .obj, .dae, .ply, .stl and .3ds.

| Command | What it does |
|---|---|
| `model = phModel&(file$)` | Reads a model. Is 0 if it can't, and `phError$` says why |
| `model = phModelFrom&(data$, kind$)` | The same from memory, for example `phModelFrom&(_EMBEDDED$("hero"), "glb")` |
| `phSizeFor(model, metres)` | The size which makes it that many metres tall |
| `phMesh model, x, y, z, turned, size` | Puts it into the scene, where it stands still |
| `who = phCharacter&(model, x, y, z, turned, size)` | Puts it into the scene as a character which can move, up to 32 |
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
| `phPutStretched o, x, y, z, turned, fx, fy, fz, rise` | The same, but `fx` times as wide, `fy` times as long and `fz` times as high. With `rise` it leans along its y: up by so many metres for each metre, while its sides stay upright. Its balls stay round |
| `phPutNone` | Takes all copies away, but not the objects |

They show with the next `phBuild`. Copies are quick to change: `phBuild` takes about 0.05 seconds for 700 copies with 35,000 triangles and balls.

## Things which move

With `models.bi`, an object can also move without a new `phBuild`. A cart is five of them, its body and four wheels:

| Command | What it does |
|---|---|
| `m = phMover&(o, x, y, z, turned, size)` | Puts an object into the scene as something which can move. It can't have balls in it |
| `phMoveTo m, x, y, z, turned, pitch, roll, size` | Moves it. `turned` 0 looks north, 90 east; `pitch` lifts its front, `roll` lowers its right side |
| `phMoveOn m, other, x, y, z, turned, pitch, roll, size` | The same, but on another one: a wheel on its cart, a wing on its bird. Move that one first |
| `phMoversApart` | The next ones get a box of their own to be found by. For those which are always far from the others |
| `phActorsNone` | Takes all movers and characters away, to put others in. What stands still remains |

```vb
red = phMaterial&(.8, .1, .1, .3, 0)
door = phObject&
phBox 0, 0, 1, 1, .1, 2, 0, red
phObjectEnd
m = phMover&(door, 0, 6, 0, 0, 1)
phBuild
DO
    phMoveTo m, 0, 6, 1 + SIN(TIMER(.001)), 0, 0, 0, 1
    _DISPLAY
LOOP WHILE phRunning
```

All movers between two characters count as one of the 32, however many they are.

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

[worlds.bi](worlds.bi) and [worlds.bm](worlds.bm) have what `5_terrain.bas` and `6_walk.bas` share: the trees, rocks and houses, the fences, the weather cycle, and worlds as text. A program which includes them can open a saved world with `makeKits` and then `readWorld "my.world"`.

### Footprints, wheel marks and rings

| Command | What it does |
|---|---|
| `phFootprint x, y, turned, side, size, robot` | A foot comes down. `side` is -1 for the left and 1 for the right one, `size` 1 a person's, `robot` not 0 a robot's |
| `phWheelMark x0, y0, x1, y1, wide, rolled` | A wheel rolled from one place to the next. `rolled` is how far it had come before |
| `phRing x, y, strong` | A ring spreads on the water |
| `phMarksIn&(x, y)` | What marks would be in there: 0 nothing, 1 wet ground, 2 snow, 3 dry ground |
| `phMarksNone` | Takes all marks away |

In snow they are dents which last four minutes, or half a minute while it snows. On wet roads and beaches they go as the ground dries, on dry ones they are faint, and grass takes none. There can be 768, then the oldest go.

### What the weather leaves behind

Each square metre has its own snow, wetness and leaves, and they come and go with `ph.weather` and `ph.season`:

- **Snow** falls where it's cold enough, so hills get it first (`land.colder` degrees for each metre up). It gathers on what faces up, more behind the wind and in hollows, and not on cliffs or below roofs. Trees, roofs and rocks get it on top. It lifts the ground by up to `land.snowDeep` metres.
- **It melts** with the warmth, sooner in the sun and in the rain, and around lamps and fires.
- **Rain and melting snow** make the ground dark and wet, with puddles in the hollows. The sun dries it.
- **Leaves** fall below leafy trees in autumn and are gone by the next summer. Each tree has its own color in autumn.
- **Water** freezes from its shores, and then snow lies on the ice.

`ph.snowTime`, `land.meltTime`, `land.dryTime` and `land.iceTime` are how many seconds these take. `land.warmth`, `land.snow`, `land.wet`, `land.leaves` and `land.ice` tell how things are. The trees of [5_terrain.bas](5_terrain.bas) lose their leaves by being put again as an object with fewer.

## Fences

Fences, walls, hedges and rows of trees go along points and follow the ground. Include `fence.bi` in place of `terrain.bi`, and `fence.bm` in place of `terrain.bm`, or beside `life.bi` and `life.bm`. `worlds.bi` includes all of them.

```vb
phTerrain
phFenceKits
f = phAddFence&(PH_WOODEN)
phAddFencePoint f, -8, 12: phAddFencePoint f, 6, 14: phAddFencePoint f, 9, 30
f = phAddFence&(PH_WALL)
phAddFencePoint f, -8, 16: phAddFencePoint f, 0, 17: phAddFencePoint f, -2, 26
phFence(f).closed = -1
phFence(f).tall = 2.2
phPutFences
phBuild
```

| Command | What it does |
|---|---|
| `phFenceKits` | Makes the posts and rails. Once, or again after `phClear` |
| `f = phAddFence&(kind)` | A new one: `PH_WOODEN`, `PH_CHAIN`, `PH_WALL`, `PH_HEDGE` or `PH_TREES` |
| `phAddFencePoint f, x, y`, `phDropFencePoint f` | Adds a point, up to 40, or takes the last one away |
| `phRemoveFence f` | Takes it away. The ones after it move down by one |
| `phFenceKind f, kind` | Lets it start again as another kind, on the same points |
| `phFencePost f, look` | Other posts: `PH_NOPOST`, `PH_POST`, `PH_IRON`, `PH_PIER`, `PH_BUSH`, or one of your own |
| `phFenceRail f, look` | Other rails: `PH_BEAM`, `PH_MESH` or `PH_MASONRY` |
| `phFenceModel look, form, o` | Gives a look your own object `o`, made between `phObject&` and `phObjectEnd` |
| `phPutFences` | Puts all of them into the scene. Before `phBuild`, and after `phPutNone` if you call that |
| `phFenceAway(x, y)` | How far it is to the nearest one |

`PH_TREES` and the looks `PH_LEAFTREE`, `PH_FIRTREE`, `PH_BOULDER` and `PH_LIGHT` have no objects until you give them some with `phFenceModel`, as `worlds.bm` does with its trees, rocks and lanterns. A look can have up to four, with `form` from 0 to 3, which take turns by chance. For `PH_LEAFTREE` they are the tree with all, many, few and no leaves, and the season chooses.

After you change something in `phFence(f)`, put them again:

- `.every`: metres from post to post, at most. Each point gets a post, too, and the ones between are spread evenly
- `.across`, `.along`, `.tall`: how wide, long and high a post is
- `.turns`, `.varies`: by chance turned by up to so many degrees, and bigger or smaller, .2 for up to 20 %
- `.rails`: how many, one above the other. `.high` and `.low` are how high the middle of the highest and lowest one are, `.railTall` and `.railThick` how big each is
- `.closed`: not 0 if it goes on from its last point to its first

People, robots and carts can't get through, except between trees. Snow lies on them like on everything else.

In `5_terrain`, press "Fence wizard" on the page Place and choose a kind. Then click from point to point over the ground. Enter, Esc, "Done" or a click on the last point ends it, and a click on the first point makes it a ring. Ctrl+Z takes back one point at a time. Near a door or the end of another fence, a point goes exactly there, and doors go to the ends of fences in the same way. Click on a fence to change it: drag its points, or press Line, Posts or Rails.

## Robots, carts, doors, keys, lifts, birds and fish

Include `life.bi` in place of `terrain.bi`, and `life.bm` in place of `terrain.bm`. This has the models and the terrain, too. `worlds.bi` includes it.

```vb
DIM SHARED you AS phYouType
phTerrain
phLifeKits
i = phAddBeing&(PH_ROBOT, 10, 40, 180, 1): phAddWay i, 30, 40
i = phAddBeing&(PH_CART, 0, 5, 0, 1)
phPutLife
phBuild
phLifeStart you
last = TIMER(.001)
DO
    now = TIMER(.001)
    phLifeStep now - last, you, -1
    last = now
    _DISPLAY
LOOP WHILE phRunning
```

| Command | What it does |
|---|---|
| `phLifeKits` | Makes what they look like. Once, or again after `phClear` |
| `i = phAddBeing&(kind, x, y, turned, size)` | Adds one: `PH_ROBOT`, `PH_CART`, `PH_DOOR`, `PH_KEY` or `PH_LIFT` |
| `phAddWay i, x, y` | Adds a point to its way, up to 12 |
| `phRemoveBeing i` | Takes it away. The ones after it move down by one |
| `phPutLife` | Puts them into the scene. Before `phBuild`, and after `phPutNone` if you call that |
| `phLifeStart you` | All begin where they were put, and you have five hearts and no keys |
| `phLifeStep seconds, you, going` | Lets them live on. For each picture. With `going` 0 only birds and fish do |
| `phUseCart you`, `phDriveView you, seconds` | Into the nearest cart or out, and the camera behind it |
| `phYourSteps you, seconds, looks` | Leaves your footprints |
| `phBlocked&(x, y, z, r, nx, ny, nz, deep, but)` | As `phTouch&`, for doors, lifts and carts |

`you` is a `phYouType`: where you are, how fast, your hearts and keys. Set `you.here` to -1, or nobody is there for them. [6_walk.bas](6_walk.bas) shows all of it together. `phBeing(i)` has what each one is like, and `phLive(i)` where it is and what it does now. `phWild` turns birds and fish on and off.

- **Robots** (up to 30) stand guard or walk their way there and back. One which sees you within `.a` metres comes after you with `.b` metres a second and goes around what's in the way. It goes back when you got away or it has come too far, and doesn't look until it's there. Within reach it takes a heart. Jump onto its head to knock it out, or run into it with a cart. After `.c` seconds it's back, with 0 never.
- **Carts** drive their way round and round with up to `.a` metres a second. They brake for you, for each other and for deep water, and wait where you leave them. Without a way they are parked. They steer like a car, lean with the ground, and are slower in water.
- **Doors** go up while you are near them. With `.a` from 1 to 4 they need the brass, red, blue or green key.
- **Keys** have the same numbers. You keep a key, and it opens all of its doors.
- **Lifts** go up `.a` metres in `.b` seconds, wait `.c` seconds and come back. With a point as their way they go there, too. They take you along.
- **Birds** circle in flocks by day, fewer of them in winter and below clouds, and none in rain and by night. **Fish** jump out of deep water near the camera, but not when it's frozen.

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

`5_terrain.bas` as it starts, about 44,000 triangles and balls, `ph.fps` at 200. The PC traces 960x540, the MacBook 1280x720:

| | Summer | Deep snow | Snow, path tracing |
|---|---|---|---|
| PC, a shader | 102 | 69 | 55 |
| M5 MacBook, ray tracing hardware | 66 | 63 | 58 |

With ray tracing hardware the ground is triangles in the hardware's tree, too. The graphics card makes them from the heights, in 64 pieces, and fits only those pieces again which you or the weather have changed. That takes about 230 MB more memory. In a shader, rays go over the heights themselves.

## Limits

- The sun shines straight through glass, without its color or bright spots. The light of lamps is bent by glass, but only with path tracing.
- Things which glow through `phGlow` light others only with bounces, which is noisy when they are small. Use `phLampBall` for lamps.
- Only characters and movers move by themselves. Copies can be put again, and moving anything else means `phClear` and a new scene. `phBuild` takes about 0.02 seconds for 1,000 things and 2 seconds for 100,000.
- Rain and snow are drawn in front of the scene, so mirrors don't show them, and they also fall below roofs.
- A model takes its colors from its own picture at each corner, so fine patterns get lost. Pictures of materials don't show on such a model.
- The ground of a landscape isn't made of materials, so it can't have pictures.
- Bumps are only light and shade: outlines stay flat. Pictures on round things made of triangles have seams where their sides change. A ball with holes casts the shadow of a whole one.
- After about six faces which can be seen through, one behind the other, the picture ends. A pane has two.
- All fences together have at most 6,000 posts and rails. They stay upright on slopes, and have no gates of their own: leave a gap and put a door there.
- There is one landscape, without caves or overhangs. Only its middle, 512 x 512 metres, can be changed, and the snow outside of it is coarse.
- Rain which runs off the hills doesn't fill rivers or lakes.
- Faces which change shape (morph targets) are not read, and a model's see-through parts are solid until you call `phSheer` for their material. `phMatName(m)` is its name in the file.
- Robots find their way around a tree or a corner by trying, so walls can keep them out for good. They make no sounds, and neither does anything else.
- While characters or movers move within 50 metres of the camera, path tracing can't gather light for long, so it's rougher than for a still scene.
