'A small village in rain, snow and lightning, and through the seasons.
OPTION _EXPLICIT
'$INCLUDE:'photon.bi'
DIM AS LONG k
DIM words$(3)
words$(0) = "spring": words$(1) = "summer": words$(2) = "autumn": words$(3) = "winter"

SCREEN _NEWIMAGE(1000, 600, 32)
_TITLE "Photon: weather"
_GLRENDER _BEHIND

makeVillage
ph.x = -1.5: ph.y = -15: ph.z = 2.6: ph.yaw = 5: ph.pitch = 1
ph.hour = 15: ph.scale = .75
ph.weatherTime = 12

DO
    k = _KEYHIT
    SELECT CASE k
        CASE ASC("1"): ph.weather = 0
        CASE ASC("2"): ph.weather = .45
        CASE ASC("3"): ph.weather = 1: ph.snow = 0
        CASE ASC("4"): ph.weather = 1: ph.snow = 1
        CASE ASC("n"), ASC("N"): ph.season = (INT(ph.season) + 1) MOD 4
        CASE ASC("t"), ASC("T"): ph.hour = (ph.hour + 1) - 24 * INT((ph.hour + 1) / 24)
        CASE 32: IF ph.mode = PH_RT THEN ph.mode = PH_PT ELSE ph.mode = PH_RT
    END SELECT
    phFly 4

    CLS , 0
    _PRINTMODE _KEEPBACKGROUND
    PRINT USING "\    \  ##:00   wet ###%   snow lying ###%"; words$(ph.season); INT(ph.hour); ph.wetness * 100; ph.snowLying * 100
    PRINT "1: clear  2: overcast  3: rain  4: snow  N: season  T: an hour on  Space: ray or path tracing"
    PRINT "W A S D, Q E and the arrows: move"
    _DISPLAY
LOOP WHILE phRunning
SYSTEM

SUB makeVillage
    DIM AS LONG grass, leaves, bark, path, i
    DIM AS SINGLE x, y
    phClear
    RANDOMIZE USING 7
    grass = phMaterial&(.36, .5, .2, .9, 0): phLeafy grass, 0
    leaves = phMaterial&(.24, .44, .13, .8, 0): phLeafy leaves, 1
    bark = phMaterial&(.38, .28, .2, .9, 0)
    path = phMaterial&(.62, .57, .5, .8, 0)
    phGround grass
    phBox 0, 0, .02, 2.6, 60, .04, 0, path
    house -6, 0, 100, .86, .8, .68
    house 6.5, 3, 262, .72, .38, .3
    house -7, 12, 80, .55, .66, .72
    house 6, 15, 275, .9, .82, .6
    FOR i = 1 TO 26
        x = 11 + RND * 26: IF RND < .5 THEN x = -x
        y = RND * 60 - 8
        tree x, y, 1.6 + RND * 1.2, bark, leaves
    NEXT
    FOR i = 0 TO 3 'street lamps
        phBox 2 - (i AND 1) * 4, i * 7 - 4, 1.5, .09, .09, 3, 0, bark
        phLampBall 2 - (i AND 1) * 4, i * 7 - 4, 3.15, .16, 14, 9, 4.5
    NEXT
    phBuild
END SUB

SUB house (x AS SINGLE, y AS SINGLE, turned AS SINGLE, r AS SINGLE, g AS SINGLE, b AS SINGLE)
    DIM AS LONG wall, roof, frame, pane, i
    DIM AS SINGLE px(5), py(5), pz(5), s, c, u, v
    wall = phMaterial&(r, g, b, .9, 0)
    roof = phMaterial&(.45, .2, .15, .7, 0)
    frame = phMaterial&(.3, .2, .13, .6, 0)
    pane = phMaterial&(.05, .07, .1, .03, 0): phGlow pane, .35, .24, .1
    phBox x, y, 1.6, 6, 5, 3.2, turned, wall
    s = SIN(_D2R(turned)): c = COS(_D2R(turned))
    FOR i = 0 TO 5 'the roof: two ends with a low corner at both sides and one on top
        u = 3.4 * (2 * (i \ 3) - 1): v = ((i MOD 3) - 1) * 3
        px(i) = x + u * c + v * s: py(i) = y - u * s + v * c: pz(i) = 3: IF i MOD 3 = 1 THEN pz(i) = 5.4
    NEXT
    phFour px(), py(), pz(), 0, 1, 4, 3, roof
    phFour px(), py(), pz(), 1, 2, 5, 4, roof
    phTriangle px(0), py(0), pz(0), px(1), py(1), pz(1), px(2), py(2), pz(2), wall
    phTriangle px(3), py(3), pz(3), px(5), py(5), pz(5), px(4), py(4), pz(4), wall
    FOR i = -1 TO 1
        u = i * 1.9
        IF i THEN
            phBox x + u * c + 2.5 * s, y - u * s + 2.5 * c, 1.7, 1.2, .12, 1.2, turned, frame
            phBox x + u * c + 2.53 * s, y - u * s + 2.53 * c, 1.7, 1, .12, 1, turned, pane
        ELSE
            phBox x + 2.5 * s, y + 2.5 * c, 1.1, 1.1, .16, 2.2, turned, frame
        END IF
    NEXT
    phBox x + 1.5 * c, y - 1.5 * s, 5, .7, .7, 1.8, turned, wall
END SUB

SUB tree (x AS SINGLE, y AS SINGLE, size AS SINGLE, bark AS LONG, leaves AS LONG)
    DIM AS LONG i
    DIM AS SINGLE a, r, h
    phBox x, y, size * .7, size * .16, size * .16, size * 1.4, RND * 90, bark
    FOR i = 1 TO 46
        a = RND * 6.2831853: h = RND: r = SQR(RND) * size * (1.02 - h * .75) * .8
        phBall x + COS(a) * r, y + SIN(a) * r, size * (1.05 + h * 1.5), size * (.16 + RND * .16), leaves
    NEXT
END SUB

SUB _GL
    phDraw
END SUB

'$INCLUDE:'photon.bm'
