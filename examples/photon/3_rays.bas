'Glass, metal and lamps. Space switches between ray tracing, which is a new picture each
'frame, and path tracing, where light bounces on and the picture gets cleaner by itself.
OPTION _EXPLICIT
'$INCLUDE:'photon.bi'
DIM AS LONG k
DIM names$(2)
names$(1) = "Ray tracing": names$(2) = "Path tracing"

SCREEN _NEWIMAGE(1000, 600, 32)
_TITLE "Photon: rays"
_GLRENDER _BEHIND

makeTable
ph.x = 0: ph.y = -9: ph.z = 2.4: ph.pitch = -7: ph.fov = 42
ph.hour = 16.5
ph.cloudCover = .35

DO
    k = _KEYHIT
    SELECT CASE k
        CASE 32: IF ph.mode = PH_RT THEN ph.mode = PH_PT ELSE ph.mode = PH_RT
        CASE ASC("t"), ASC("T"): ph.hour = (ph.hour + .5) - 24 * INT((ph.hour + .5) / 24)
        CASE ASC("f"), ASC("F"): ph.denoise = NOT ph.denoise
        CASE ASC("1"): ph.scale = 1
        CASE ASC("2"): ph.scale = .5
        CASE ASC("p"), ASC("P"): phSavePicture "photon.png"
    END SELECT
    phFly 3

    CLS , 0
    _PRINTMODE _KEEPBACKGROUND
    PRINT names$(ph.mode); ","; ph.gathered; "samples,"; ph.things; "things"
    PRINT "Space: ray or path tracing  T: half an hour on  F: denoiser  1 2: full or half size  P: save a picture"
    PRINT "W A S D, Q E and the arrows: move"
    _DISPLAY
LOOP WHILE phRunning
SYSTEM

SUB makeTable
    DIM AS LONG floor1, red, gold, chrome, glass, green, white, i
    DIM AS SINGLE a
    phClear
    floor1 = phMaterial&(.82, .8, .76, .25, 0): phChecker floor1, .16, .2, .26, 1
    red = phMaterial&(.8, .12, .08, .35, 0)
    gold = phMaterial&(.95, .74, .36, .22, 1)
    chrome = phMaterial&(.95, .95, .96, .02, 1)
    white = phMaterial&(.88, .87, .84, .9, 0)
    green = phGlass&(.72, .95, .82, 1.5)
    glass = phGlass&(1, 1, 1, 1.5)
    phGround floor1

    phBall -2.6, .6, 1, 1, chrome
    phBall 0, 0, 1, 1, glass
    phBall 2.6, .6, 1, 1, gold
    phBall -1.3, -1.7, .45, .45, red
    phBox 1.35, -1.6, .45, .9, .9, .9, 25, green
    phBox 0, 4.2, 1.4, 9, .4, 2.8, 0, white
    FOR i = 0 TO 11 'a ring of small balls behind
        a = i * .5235988
        phBall COS(a) * 1.1, 2.9, 1.5 + SIN(a) * 1.1, .2, phMaterial&(.5 + .45 * COS(a), .5 + .45 * COS(a - 2.1), .5 + .45 * COS(a + 2.1), .3, 0)
    NEXT
    ring 2.75, -1.75, .5, .42, .14, chrome
    phLampBall -3.7, -1.2, .35, .35, 9, 4, 1.4
    phLampBall 3.9, 1.8, 2.2, .22, 5, 9, 18
    phBuild
END SUB

'A ring of triangles, which looks round by giving each corner its own direction.
SUB ring (x AS SINGLE, y AS SINGLE, z AS SINGLE, big AS SINGLE, small AS SINGLE, m AS LONG)
    DIM AS LONG i, j, k, ii, jj
    DIM AS SINGLE px(3), py(3), pz(3), nx(3), ny(3), nz(3), a, b
    FOR i = 0 TO 35
        FOR j = 0 TO 17
            FOR k = 0 TO 3
                ii = i + (k AND 1): jj = j + k \ 2
                a = ii * .17453293: b = jj * .34906585
                nx(k) = COS(a) * COS(b): ny(k) = SIN(b): nz(k) = SIN(a) * COS(b)
                px(k) = x + COS(a) * big + nx(k) * small: py(k) = y + ny(k) * small: pz(k) = z + SIN(a) * big + nz(k) * small
            NEXT
            phTriangle px(0), py(0), pz(0), px(1), py(1), pz(1), px(3), py(3), pz(3), m
            phSmooth nx(0), ny(0), nz(0), nx(1), ny(1), nz(1), nx(3), ny(3), nz(3)
            phTriangle px(0), py(0), pz(0), px(3), py(3), pz(3), px(2), py(2), pz(2), m
            phSmooth nx(0), ny(0), nz(0), nx(3), ny(3), nz(3), nx(2), ny(2), nz(2)
        NEXT
    NEXT
END SUB

SUB _GL
    phDraw
END SUB

'$INCLUDE:'photon.bm'
