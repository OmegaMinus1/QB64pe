'Photon for QB64-PE: sky, clouds, weather, ray tracing and path tracing.
'Include this at the top of a program, and photon.bm at the very end.
'
'Copyright (c) 2026 Matthew A Motsinger. MIT License, see SOURCES.md.
$INCLUDEONCE
$GLVERSION:3.3

$EMBED:'./shaders/full.glsl','phSfull'
$EMBED:'./shaders/compat.glsl','phScompat'
$EMBED:'./shaders/common.glsl','phScommon'
$EMBED:'./shaders/noise.glsl','phSnoise'
$EMBED:'./shaders/air.glsl','phSair'
$EMBED:'./shaders/atmosphereRead.glsl','phSatmosphereRead'
$EMBED:'./shaders/atmosphereCommon.glsl','phSatmosphereCommon'
$EMBED:'./shaders/atmospherePasses.glsl','phSatmospherePasses'
$EMBED:'./shaders/physicalSky.glsl','phSphysicalSky'
$EMBED:'./shaders/tables.glsl','phStables'
$EMBED:'./shaders/probe.glsl','phSprobe'
$EMBED:'./shaders/cloudsIn.glsl','phScloudsIn'
$EMBED:'./shaders/cloudsDepth.glsl','phScloudsDepth'
$EMBED:'./shaders/cloudsRead.glsl','phScloudsRead'
$EMBED:'./shaders/cloudsCommon.glsl','phScloudsCommon'
$EMBED:'./shaders/cloudsPasses.glsl','phScloudsPasses'
$EMBED:'./shaders/cloudsMain.glsl','phScloudsMain'
$EMBED:'./shaders/weatherMaterial.glsl','phSweatherMaterial'
$EMBED:'./shaders/sky.glsl','phSsky'
$EMBED:'./shaders/sky2.glsl','phSsky2'
$EMBED:'./shaders/trace.glsl','phStrace'
$EMBED:'./shaders/filter.glsl','phSfilter'
$EMBED:'./shaders/final.glsl','phSfinal'

DECLARE LIBRARY "./metaltrace"
    FUNCTION phmStart& (glsl AS STRING)
    FUNCTION phmError$
    FUNCTION phmShare& (BYVAL place AS LONG, BYVAL w AS LONG, BYVAL h AS LONG, BYVAL whole AS LONG)
    SUB phmScene (BYVAL things AS _OFFSET, BYVAL count AS LONG, BYVAL movers AS LONG, BYVAL which AS _OFFSET, BYVAL corners AS LONG, BYVAL influences AS LONG, BYVAL mats AS _OFFSET, BYVAL matCount AS LONG)
    SUB phmActor (BYVAL thing AS LONG, BYVAL things AS LONG, BYVAL corner AS LONG, BYVAL corners AS LONG, BYVAL cornersAt AS _OFFSET, BYVAL influence AS LONG, BYVAL influences AS LONG, BYVAL influencesAt AS _OFFSET, BYVAL bone AS LONG)
    SUB phmMats (BYVAL mats AS _OFFSET, BYVAL matCount AS LONG)
    SUB phmPictures (BYVAL size AS LONG, BYVAL count AS LONG)
    SUB phmPicture (BYVAL which AS LONG, BYVAL pixels AS _OFFSET)
    SUB phmLand (BYVAL numbers AS _OFFSET, BYVAL from AS LONG, BYVAL count AS LONG, BYVAL total AS LONG)
    SUB phmMove (BYVAL bones AS _OFFSET, BYVAL count AS LONG, BYVAL dual AS LONG, BYVAL passes AS LONG)
    SUB phmSet (n AS STRING, BYVAL x AS SINGLE, BYVAL y AS SINGLE, BYVAL z AS SINGLE, BYVAL w AS SINGLE)
    SUB phmSetMany (n AS STRING, BYVAL from AS _OFFSET, BYVAL count AS LONG)
    FUNCTION phmTrace& (BYVAL now AS LONG, BYVAL w AS LONG, BYVAL h AS LONG)
    FUNCTION phmTime#
END DECLARE

CONST PH_SKY = 0 'ph.mode: only the sky and the weather
CONST PH_RT = 1 'ray tracing
CONST PH_PT = 2 'path tracing

CONST PH_SOLID = 0, PH_CUTOUT = 1, PH_BLEND = 2 'how a material is seen through: see phSheer
CONST PH_COLORS = 1, PH_BUMPS = 2, PH_SURFACE = 3, PH_SHADE = 4, PH_GLOW = 5 'what a picture says about it: see phPictureOn
CONST PH_PRESETS = 14 'materials which phPreset knows

'Everything a program can set, at any time. Lengths are metres, z is up, y is north, angles are degrees.
TYPE phSettings
    mode AS LONG 'PH_SKY, PH_RT or PH_PT
    x AS SINGLE 'the camera
    y AS SINGLE
    z AS SINGLE
    yaw AS SINGLE '0 north, 90 east
    pitch AS SINGLE 'up is positive
    fov AS SINGLE 'how much is seen from top to bottom
    hour AS SINGLE '0 to 24
    latitude AS SINGLE
    season AS SINGLE '0 spring, 1 summer, 2 autumn, 3 winter, and anything between. 4 is spring again
    weather AS SINGLE '0 clear, 0.45 overcast, 1 rain or snow
    weatherTime AS SINGLE 'seconds the weather takes from clear to rain
    snow AS SINGLE '0 rain, 1 snow. In winter it always snows
    snowLying AS SINGLE 'how much snow lies, 0 to 1. Grows while it snows, and melts
    snowTime AS SINGLE 'seconds of snowfall until everything is white
    wetness AS SINGLE 'how wet things are, 0 to 1. Changes by itself, too
    lightning AS LONG 'on (-1) or off (0) in heavy rain
    clouds AS LONG 'on or off
    cloudCover AS SINGLE '0 to 1, in clear weather
    cloudKind AS SINGLE '0 flat layers to 1 tall heaps
    wind AS SINGLE 'metres a second, moves the clouds and leans the rain
    windYaw AS SINGLE 'where the wind blows to
    haze AS SINGLE '1 is a clear day
    air AS SINGLE 'how much air is in front of far things, 1 as it is
    exposure AS SINGLE '1 is right for most pictures
    scale AS SINGLE 'the size of the traced picture, 0.25 to 1. Smaller is faster
    fps AS LONG 'the most pictures a second. Above the screen's rate they come as fast as they can
    samples AS LONG 'rays for each pixel and frame
    bounces AS LONG 'how often light bounces with path tracing
    denoise AS LONG 'on or off
    hardware AS LONG 'trace with the graphics card's ray tracing hardware, on a Mac which has it (M3 and later)
    compute AS LONG 'move characters on the graphics card, if it has compute shaders
    dualQuat AS LONG 'bend them with dual quaternions: elbows and wrists keep their thickness
    'these are for reading only
    gathered AS LONG 'samples in the picture since something changed
    sunHeight AS SINGLE 'degrees above the horizon
    flash AS SINGLE 'the light of lightning, 0 to 1
    things AS LONG 'triangles and balls in the scene
END TYPE
DIM SHARED ph AS phSettings
DIM SHARED phError$ 'not empty if something went wrong

ph.mode = PH_RT: ph.z = 1.7: ph.fov = 55: ph.hour = 10: ph.latitude = 40: ph.season = 1
ph.weatherTime = 20: ph.snowTime = 60: ph.lightning = -1
ph.clouds = -1: ph.cloudCover = .45: ph.cloudKind = .6: ph.wind = 8: ph.windYaw = 70: ph.haze = 1: ph.air = 1
ph.exposure = 1: ph.scale = 1: ph.fps = 60: ph.samples = 1: ph.bounces = 6: ph.denoise = -1: ph.hardware = -1: ph.compute = -1

'--- From here on it's the library's own ---
TYPE phActorType 'a character, see models.bm
    model AS LONG
    x AS SINGLE: y AS SINGLE: z AS SINGLE: turned AS SINGLE: size AS SINGLE
    clip AS LONG: seconds AS SINGLE: clip2 AS LONG: seconds2 AS SINGLE: mix AS SINGLE
    firstThing AS LONG: things AS LONG 'its triangles in phThing
    firstCorner AS LONG: firstInfluence AS LONG: firstBone AS LONG
    rigid AS LONG 'not 0: a group of movers, the first of which is this one less 1
    lean AS SINGLE 'degrees it has fallen over backward
END TYPE
TYPE phThingType 'a triangle or a ball
    ax AS SINGLE: ay AS SINGLE: az AS SINGLE: mat AS SINGLE
    bx AS SINGLE: by AS SINGLE: bz AS SINGLE: kind AS SINGLE
    cx AS SINGLE: cy AS SINGLE: cz AS SINGLE: smooth AS SINGLE
    nx0 AS SINGLE: ny0 AS SINGLE: nz0 AS SINGLE: pad0 AS SINGLE
    nx1 AS SINGLE: ny1 AS SINGLE: nz1 AS SINGLE: pad1 AS SINGLE
    nx2 AS SINGLE: ny2 AS SINGLE: nz2 AS SINGLE: pad2 AS SINGLE
END TYPE
TYPE phKitType 'something which can be put into the scene many times: its part of phObThing, phObNode and phObLamp
    firstThing AS LONG: things AS LONG: firstNode AS LONG: nodes AS LONG: firstLamp AS LONG: lamps AS LONG
    round AS SINGLE 'the radius of its biggest ball
END TYPE
TYPE phSpotType 'one of these times
    object AS LONG: x AS SINGLE: y AS SINGLE: z AS SINGLE: turned AS SINGLE
    fx AS SINGLE: fy AS SINGLE: fz AS SINGLE: rise AS SINGLE 'see phPutStretched
END TYPE
TYPE phLampType
    x AS SINGLE: y AS SINGLE: z AS SINGLE: radius AS SINGLE: r AS SINGLE: g AS SINGLE: b AS SINGLE: pad AS SINGLE
END TYPE
TYPE phNodeType
    lx AS SINGLE: ly AS SINGLE: lz AS SINGLE: first AS SINGLE
    hx AS SINGLE: hy AS SINGLE: hz AS SINGLE: count AS SINGLE
END TYPE
TYPE phMaterialType
    r AS SINGLE: g AS SINGLE: b AS SINGLE: rough AS SINGLE
    er AS SINGLE: eg AS SINGLE: eb AS SINGLE: metal AS SINGLE
    r2 AS SINGLE: g2 AS SINGLE: b2 AS SINGLE: checker AS SINGLE
    glass AS SINGLE: leafy AS SINGLE: more AS SINGLE: strength AS SINGLE 'more: not 0 if anything of what follows matters
    alpha AS SINGLE: sheer AS SINGLE: cutoff AS SINGLE: bumps AS SINGLE
    colors AS SINGLE: normals AS SINGLE: surface AS SINGLE: shade AS SINGLE 'numbers of its pictures, 0 for none
    glow AS SINGLE: shades AS SINGLE: metres AS SINGLE: pad AS SINGLE
END TYPE
CONST PH_MATBYTES = 112, PH_PICTURE = 1024 'how big a material is, and how many pixels a picture has each way
REDIM SHARED phActor(31) AS phActorType, phWhich(0) AS LONG, phRefit(0) AS LONG, phLevel(0) AS LONG
REDIM SHARED phThing(255) AS phThingType, phSorted(0) AS phThingType, phNode(0) AS phNodeType
REDIM SHARED phObThing(0) AS phThingType, phObNode(0) AS phNodeType, phObLamp(15) AS phLampType, phSpot(63) AS phSpotType
DIM SHARED phKit(63) AS phKitType, phLoose(15) AS phLampType
DIM SHARED AS LONG phObjects, phObThings, phObNodes, phObLamps, phCopies, phLooseLamps, phObFrom, phObFromLamp
REDIM SHARED phLo(0, 2) AS SINGLE, phHi(0, 2) AS SINGLE, phMid(0, 2) AS SINGLE, phOrder(0) AS LONG, phMoves(0) AS LONG, phDeep(0) AS LONG 'for phSplit
DIM SHARED phStack(255) AS LONG, phOrderOf(31) AS LONG
DIM SHARED phMat(255) AS phMaterialType, phMatName(255) AS STRING, phMatKind(255) AS LONG, phLamp(63) AS SINGLE, phLampLight(63) AS SINGLE
DIM SHARED AS LONG phActing 'how many characters the drawn scene has
DIM SHARED AS LONG phPictures 'how many were drawn
DIM SHARED AS LONG phActors, phCorners, phInfluences, phBones, phMovers, phLevels, phThings, phNodes, phMats, phLamps, phGroundMat, phUpload, phSceneSerial, phGrab, phGrabW, phGrabH
DIM SHARED AS SINGLE phLow, phHigh
DIM SHARED AS LONG phMatsNew, phSheers, phImages, phImagesSerial, phImage(32) 'the pictures on materials: images, from 1 on
DIM SHARED phImageName(32) AS STRING, phBitsOf AS _UNSIGNED LONG
DIM SHARED phSeconds AS DOUBLE 'the shaders' clock
REDIM SHARED phGrabbed(0) AS _UNSIGNED LONG
CONST PH_METAL = &HFFFFFFFF~& 'phProgram while Metal traces
DIM SHARED AS _UNSIGNED LONG phProgram
phGroundMat = -1: phObFrom = -1: phImagesSerial = 1
