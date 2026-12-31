'Ground for Photon: hills, lakes, rivers and roads which can be changed at any time, and weather which leaves its marks
'on them. Include this in place of photon.bi, and terrain.bm in place of photon.bm.
'
'Copyright (c) 2026 Matthew A Motsinger. MIT License, see SOURCES.md.
$INCLUDEONCE
$LET PH_LAND = 1

$EMBED:'./shaders/land.glsl','phSland'

'What can be laid over the hills, see phAddShape&
CONST PH_HILL = 1, PH_PLATEAU = 2, PH_LAKE = 3, PH_ROAD = 4, PH_RIVER = 5, PH_PAINT = 6
'Which paint: its h. 0 takes paint away
CONST PH_GRASS = 1, PH_DIRT = 2, PH_ROCK = 3, PH_GRAVEL = 4, PH_SAND = 5, PH_WHITE = 6

TYPE phLandSettings
    height AS SINGLE 'of the hills in metres. After changing one of these five call phTerrain
    size AS SINGLE 'metres from hill to hill, about
    seed AS LONG 'other hills
    seaOn AS LONG 'on or off
    sea AS SINGLE 'its level
    'these count at once
    snowDeep AS SINGLE 'metres of snow when all is white
    meltTime AS SINGLE 'seconds until it's gone at 10 degrees. ph.snowTime is how long it takes to come
    dryTime AS SINGLE 'seconds until wet ground is dry, in the shade
    iceTime AS SINGLE 'seconds until lakes are frozen at -4 degrees
    colder AS SINGLE 'degrees for each metre up, so hills get snow first
    'these are for reading only
    warmth AS SINGLE 'degrees at height 0, by the season
    snow AS SINGLE 'how much there is of each, on average
    wet AS SINGLE
    leaves AS SINGLE
    ice AS SINGLE
END TYPE
DIM SHARED land AS phLandSettings
land.height = 30: land.size = 220: land.seed = 7: land.sea = -6
land.snowDeep = .35: land.meltTime = 25: land.dryTime = 40: land.iceTime = 25: land.colder = .08

TYPE phShapeType
    kind AS LONG 'PH_HILL to PH_PAINT
    x AS SINGLE 'its middle. After changing something of a shape or its points call phShapeChanged
    y AS SINGLE
    r AS SINGLE 'its radius, or half of its width
    h AS SINGLE 'its height, or how deep it is. Of paint which one
    'the library's own:
    z AS SINGLE 'the ground's height there, or a lake's level
    first AS LONG: count AS LONG 'its points in phPoint
    x0 AS SINGLE: y0 AS SINGLE: x1 AS SINGLE: y1 AS SINGLE 'where it was put last
END TYPE
TYPE phPointType
    x AS SINGLE: y AS SINGLE: z AS SINGLE
END TYPE
REDIM SHARED phShape(31) AS phShapeType, phPoint(255) AS phPointType
DIM SHARED AS LONG phShapes, phPoints

'--- From here on it's the library's own. See land.glsl for how the numbers for the graphics card are arranged. ---
CONST PHL_N = 1024, PHL_CELL = .5 'points a side of the near grid, metres between them
CONST PHL_F = 256, PHL_FARCELL = 16 'and of the far one
CONST PHL_C = 512 'the near grid's snow is on every second point
CONST PHL_FAR = 1048576, PHL_TOPS = 1114112, PHL_FARTOPS = 1201493, PHL_COVER = 1206954, PHL_FARCOVER = 1469098, PHL_MARKS = 1534634, PHL_ALL = 1546930
CONST PHL_MARKSIDE = 64, PHL_MARKMOST = 4096 'squares of a metre a side in which marks are looked for, and how many they hold together
REDIM SHARED phLandData(0) AS SINGLE, phLandBase(0) AS SINGLE, phLandH(0) AS SINGLE
REDIM SHARED AS SINGLE phRoof(0), phLeafFall(0), phFire(0) 'what is above the ground, leaves which come down, and warmth
DIM SHARED phLandWhen(PHL_C + PHL_F) AS DOUBLE, phLandClock AS DOUBLE
DIM SHARED phLandDirty(127, 1) AS LONG
DIM SHARED AS LONG phLandOn, phLandDirties, phLandEdited, phLandMoving, phLandRow, phLandBusy
DIM SHARED AS SINGLE phIceSnow, phLandRain, phPickGap
TYPE phMarkType 'a footprint, or a piece of a wheel's rut
    x AS SINGLE: y AS SINGLE: ux AS SINGLE: uy AS SINGLE 'its middle, and the way it points
    w AS SINGLE: l AS SINGLE 'half as wide and half as long, in metres. w is below 0 for a left foot
    shape AS LONG: kind AS LONG '0 a shoe, 1 a rut, 2 a robot's foot; 1 in wet ground, 2 in snow, 3 in dry ground
    along AS SINGLE 'where a rut's pattern goes on
    age AS SINGLE: shown AS SINGLE '0 new to 1 gone, and how much of it was drawn last
END TYPE
DIM SHARED phMark(767) AS phMarkType, phMarkHead(4095) AS LONG
DIM SHARED AS LONG phMarks, phMarkNext, phMarksNew, phRingNext, phMarksUsed
DIM SHARED AS SINGLE phMarksWait, phMarksSeason

'$INCLUDE:'photon.bi'
