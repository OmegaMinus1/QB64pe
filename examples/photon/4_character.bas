'Characters which move: a model read with Assimp, bent by its bones in a compute shader, and seen by every ray.
'Give the name of your own model after the program's name to see that: 4_character soldier.glb
OPTION _EXPLICIT
'$INCLUDE:'models.bi'
DIM AS LONG model, walker, dancer, guest, k, clip, before, walkClip, danceClip, stopped, own
DIM AS DOUBLE last, now, counted
DIM SHARED drawn AS LONG
DIM perSecond AS LONG
DIM AS SINGLE dt, clock, since, size, a, way
DIM file AS STRING

SCREEN _NEWIMAGE(1000, 600, 32)
_TITLE "Photon: characters"
_GLRENDER _BEHIND

file = COMMAND$: own = LEN(file) > 0
IF own = 0 THEN file = "walker.glb"
IF own AND NOT _FILEEXISTS(file) THEN file = _STARTDIR$ + "/" + file
model = phModel&(file)
IF model = 0 AND own = 0 THEN phError$ = "": model = phModel&("examples/photon/walker.glb")

IF model THEN
    size = phSizeFor(model, 1.8)
    phGround paving&
    phBall -2.6, 1.6, 1, 1, phMaterial&(.95, .95, .96, .02, 1)
    phBall 2.9, 1.2, .7, .7, phGlass&(.75, .95, .9, 1.5)
    phBox 0, 4.4, 1.3, 8, .3, 2.6, 0, phMaterial&(.8, .74, .64, .9, 0)
    phLampBall 3.6, 2.6, 2.4, .2, 16, 11, 6
    walker = phCharacter&(model, 0, 0, 0, 0, size)
    IF own = 0 THEN
        dancer = phCharacter&(model, -1.6, 2.7, 0, -20, size)
        guest = phCharacter&(model, 1.7, 2.9, 0, 25, size)
    ELSE
        dancer = -1: guest = -1
    END IF
    phBuild
END IF
walkClip = 1: danceClip = 4: IF own THEN walkClip = -9
clip = walkClip: IF own THEN clip = 0
before = clip: since = 9

ph.x = 0: ph.y = -6.2: ph.z = 1.8: ph.pitch = -6: ph.fov = 45
ph.hour = 16.5: ph.cloudCover = .35
last = TIMER(.001)

DO
    k = _KEYHIT
    SELECT CASE k
        CASE 32: stopped = NOT stopped
        CASE ASC("1") TO ASC("9")
            IF k - ASC("1") < phClips&(model) THEN before = clip: clip = k - ASC("1"): since = 0
        CASE ASC("m"), ASC("M"): IF ph.mode = PH_RT THEN ph.mode = PH_PT ELSE ph.mode = PH_RT
        CASE ASC("b"), ASC("B"): ph.dualQuat = NOT ph.dualQuat
        CASE ASC("c"), ASC("C"): ph.compute = NOT ph.compute
        CASE ASC("h"), ASC("H"): ph.hardware = NOT ph.hardware
        CASE ASC("f"), ASC("F"): IF ph.fps = 60 THEN ph.fps = 200 ELSE ph.fps = 60
        CASE ASC("t"), ASC("T"): ph.hour = (ph.hour + .5) - 24 * INT((ph.hour + .5) / 24)
        CASE ASC("p"), ASC("P"): phSavePicture "photon.png"
    END SELECT

    now = TIMER(.001): dt = now - last: last = now
    IF dt < 0 OR dt > .2 THEN dt = .02
    IF stopped THEN dt = 0
    IF now < counted OR now >= counted + 1 THEN counted = now: perSecond = drawn: drawn = 0
    clock = clock + dt: since = since + dt

    'one goes round in a circle while its clip walks or runs
    way = 0
    IF own = 0 THEN
        IF clip = 1 THEN way = 1.32
        IF clip = 2 THEN way = 3.1
    END IF
    a = a + dt * way / 1.7
    phPlace walker, SIN(a) * 1.7, -.6 - COS(a) * 1.7, 0, -90 - _R2D(a)
    IF own THEN phPlace walker, 0, -1, 0, 0
    phPlay walker, clip, clock
    IF since < .3 THEN phMixIn walker, before, clock, 1 - since / .3 'softly from the last clip to this one
    phPlay dancer, danceClip, clock
    phPlay guest, 3, clock
    phFly 3

    CLS , 0
    _PRINTMODE _KEEPBACKGROUND
    PRINT "Clip: "; phClipName$(model, clip); "  "; ph.things; "triangles and balls, moved by the ";
    IF ph.compute THEN PRINT "graphics card"; ELSE PRINT "processor";
    IF ph.dualQuat THEN PRINT ", dual quaternions" ELSE PRINT ", matrices"
    PRINT "1 to"; phClips&(model); ": clip  Space: stop  M: ray or path tracing  T: half an hour on  P: save a picture"
    PRINT perSecond; "pictures a second, rays traced by ";
    IF ph.hardware THEN PRINT "ray tracing hardware" ELSE PRINT "a shader"
    PRINT "F: 60 or as many as possible  H: ray tracing hardware, on Macs with an M3 or later"
    PRINT "C: graphics card or processor  B: how joints bend  W A S D, Q E and the arrows: move"
    _DISPLAY
LOOP WHILE phRunning
SYSTEM

FUNCTION paving&
    DIM m AS LONG
    m = phMaterial&(.62, .6, .56, .45, 0)
    phChecker m, .5, .48, .45, 1
    paving& = m
END FUNCTION

SUB _GL
    phDraw
    drawn = drawn + 1
END SUB

'$INCLUDE:'models.bm'
