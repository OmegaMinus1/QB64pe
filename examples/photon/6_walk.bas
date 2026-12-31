'Walk through a world which 5_terrain.bas saved, or fly over it.
'
'Start it with the name of the world, for example 6_walk my.world. Without one it asks which to open, and without an
'answer it takes the valley with the village.
'
'Houses, trees and rocks are in the way and can be climbed if they aren't too high. Lakes are for swimming, and once
'they are frozen for sliding over them. Deep snow slows you down.
'
'Robots which see you come after you. Jump onto their heads, or run into them with a cart. Doors go up for you, locked
'ones only when you have found their key, and lifts take you along.
OPTION _EXPLICIT
'$INCLUDE:'worlds.bi'

CONST WIDE = 1280, HIGH = 720
CONST EYES = 1.68, TALL = 1.8, ROUND = .3 'where the eyes are, how tall you are, and half as wide
CONST GRAVITY = 19, LEAP = 7.2 'a jump is 1.4 metres high
CONST SIGHT = 60, CLOSER = 22 'degrees seen from top to bottom, also with the right mouse button
CONST SLOW = 4.5, FAST = 9 'metres a second on foot, and with Shift
CONST FLOATS = 1.42 'how deep the feet are while swimming
CONST TURNS = .08 'degrees for each step of the mouse
CONST NODS = .02 'metres the head goes up and down with each step. 0 for none
DIM SHARED you AS phYouType
DIM SHARED AS SINGLE flySpeed
DIM SHARED AS LONG hidden
DIM SHARED status$
DIM AS DOUBLE now, last
DIM AS SINGLE t

SCREEN _NEWIMAGE(WIDE, HIGH, 32)
_TITLE "Photon: walk"
_GLRENDER _BEHIND
_PRINTMODE _KEEPBACKGROUND

flySpeed = 14: yearSpeed = 90
ph.hour = 14: ph.season = 1: ph.weatherTime = 8: ph.snowTime = 25: ph.scale = .75
$IF MAC THEN
    ph.scale = .5 'its screens have twice as many pixels each way
$END IF
makeKits
openWorld COMMAND$(1)
IF _WINDOWHASFOCUS THEN _MOUSEHIDE _DISABLE

last = TIMER(.001)
DO
    now = TIMER(.001): t = now - last: last = now
    IF t < 0 OR t > .1 THEN t = .1
    keys
    look t
    IF you.drives THEN drive ELSE move t
    timeGoesOn
    phLifeStep t, you, -1
    IF you.drives THEN
        phDriveView you, t
    ELSE
        phYourSteps you, t, ph.yaw
        seeFrom t
    END IF
    IF plantsMoved THEN putPlants
    CLS , 0
    IF hidden = 0 THEN help: yours
    _DISPLAY
LOOP WHILE phRunning
SYSTEM

'=== The mouse and the keys =====================================================

SUB keys
    DIM AS LONG k
    DO
        k = _KEYHIT
        SELECT CASE k
            CASE 0: EXIT SUB
            CASE ASC("f"), ASC("F"): IF you.drives = 0 THEN you.flying = NOT you.flying: status$ = "": IF you.flying THEN you.vz = _MAX(you.vz, 3)
            CASE ASC("e"), ASC("E"): IF you.flying = 0 THEN phUseCart you
            CASE ASC("c"), ASC("C"): switchCycle
            CASE ASC("1") TO ASC("4"): yearGoes = 0: seasonNow k - ASC("1")
            CASE ASC("r"), ASC("R"): weatherChanges = 0: IF ph.weather > .5 THEN ph.weather = 0 ELSE ph.weather = 1
            CASE ASC("t"), ASC("T"): ph.hour = ph.hour + .5: IF ph.hour >= 24 THEN ph.hour = ph.hour - 24
            CASE ASC("m"), ASC("M"): IF ph.mode = PH_RT THEN ph.mode = PH_PT ELSE ph.mode = PH_RT
            CASE ASC("p"), ASC("P"): phSavePicture "walk.png": status$ = "saved walk.png"
            CASE 9: IF _MOUSEDISABLED THEN _MOUSESHOW ELSE _MOUSEHIDE _DISABLE 'Tab
            CASE 15104: hidden = NOT hidden 'F1
            CASE 17152: openWorld "" 'F9
        END SELECT
    LOOP
END SUB

'The mouse turns the head as long as the window has it: then there is no pointer which could leave the window.
SUB look (t AS SINGLE)
    DIM AS SINGLE dx, dy, wheel
    DO WHILE _MOUSEINPUT
        dx = dx + _MOUSEMOVEMENTX: dy = dy + _MOUSEMOVEMENTY: wheel = wheel + _MOUSEWHEEL
    LOOP
    IF _MOUSEDISABLED THEN
        ph.yaw = ph.yaw + dx * TURNS * ph.fov / SIGHT: ph.pitch = ph.pitch - dy * TURNS * ph.fov / SIGHT
    ELSEIF _MOUSEBUTTON(1) THEN
        _MOUSEHIDE _DISABLE
    END IF
    ph.yaw = ph.yaw + ((_KEYDOWN(19200) <> 0) - (_KEYDOWN(19712) <> 0)) * t * 90
    ph.pitch = _CLAMP(ph.pitch + ((_KEYDOWN(20480) <> 0) - (_KEYDOWN(18432) <> 0)) * t * 60, -89, 89)
    ph.yaw = ph.yaw - INT(ph.yaw / 360) * 360
    IF wheel <> 0 THEN flySpeed = _CLAMP(flySpeed * 1.2 ^ -wheel, 2, 150)
    'the right button looks closer
    dx = SIGHT: IF _MOUSEBUTTON(2) AND _MOUSEDISABLED THEN dx = CLOSER
    ph.fov = ph.fov + (dx - ph.fov) * (1 - EXP(-t * 14)): IF ABS(dx - ph.fov) < .05 THEN ph.fov = dx
END SUB

'A season, with a minute of its weather already gone by. In winter that is snow.
SUB seasonNow (s AS LONG)
    DIM was AS SINGLE
    ph.season = s: was = ph.weather
    IF s = 3 THEN ph.weather = 1
    phLandWait 45
    ph.weather = was
END SUB

'=== Moving =====================================================================

SUB move (t AS SINGLE)
    DIM AS SINGLE s, c, up, ahead, side, wx, wy, wz, speed, grip, l, h, water, deep, fell
    DIM AS LONG i, n, was, jumps
    ahead = (phKey("s") <> 0) - (phKey("w") <> 0): side = (phKey("a") <> 0) - (phKey("d") <> 0)
    s = SIN(_D2R(ph.yaw)): c = COS(_D2R(ph.yaw))
    jumps = _KEYDOWN(32)

    'where to, and how fast
    IF you.flying THEN 'to where you look
        l = COS(_D2R(ph.pitch)): up = (phKey("q") <> 0) - (phKey("e") <> 0 OR jumps <> 0)
        wx = s * l * ahead + c * side: wy = c * l * ahead - s * side: wz = SIN(_D2R(ph.pitch)) * ahead + up
        speed = flySpeed: IF _KEYDOWN(100304) OR _KEYDOWN(100303) THEN speed = speed * 4
        grip = 6
    ELSE
        wx = s * ahead + c * side: wy = c * ahead - s * side
        speed = SLOW: IF _KEYDOWN(100304) OR _KEYDOWN(100303) THEN speed = FAST
        water = phWaterAt(you.x, you.y)
        deep = _CLAMP((water - you.z) / FLOATS, 0, 1): IF you.onIce THEN deep = 0
        speed = speed * (1 - .6 * deep) * (1 - .3 * _MIN(phSnowAt(you.x, you.y), 1))
        grip = 1.2 'in the air
        IF you.standing THEN grip = 12: IF you.onIce THEN grip = .9
        IF you.swimming THEN grip = 3
    END IF
    l = SQR(wx * wx + wy * wy + wz * wz): IF l > 1 THEN wx = wx / l: wy = wy / l: wz = wz / l
    IF jumps AND you.flying = 0 AND (you.standing OR you.swimming) THEN
        you.vz = LEAP: IF you.swimming THEN you.vz = LEAP * .6
        you.standing = 0: you.swimming = 0
    END IF

    'in steps so short that nothing is jumped over
    l = _MAX(SQR(you.vx * you.vx + you.vy * you.vy + you.vz * you.vz), speed)
    n = _CLAMP(INT(l * t / .12) + 1, 1, 60): h = t / n: l = 1 - EXP(-grip * h)
    fell = you.vz
    FOR i = 1 TO n
        you.vx = you.vx + (wx * speed - you.vx) * l: you.vy = you.vy + (wy * speed - you.vy) * l
        IF you.flying THEN
            you.vz = you.vz + (wz * speed - you.vz) * l
        ELSEIF you.swimming THEN
            you.vz = you.vz + ((water - FLOATS - you.z) * 40 - you.vz * 7) * h
        ELSE
            you.vz = _MAX(you.vz - GRAVITY * h, -60)
        END IF
        you.x = _CLAMP(you.x + you.vx * h, -2000, 2000): you.y = _CLAMP(you.y + you.vy * h, -2000, 2000): you.z = you.z + you.vz * h
        was = you.standing: you.standing = 0
        stayOut
        water = stayAbove(was, h)
    NEXT
    IF you.standing AND was = 0 AND fell < -5 THEN you.eye = you.eye + _MAX(fell * .03, -.5) 'the knees give way
END SUB

SUB drive 'the cart you are in
    you.ahead = (phKey("s") <> 0) - (phKey("w") <> 0): you.aside = (phKey("a") <> 0) - (phKey("d") <> 0)
END SUB

'Puts the camera where the eyes are.
SUB seeFrom (t AS SINGLE)
    STATIC AS SINGLE steps
    DIM AS SINGLE l, c
    ph.x = you.x: ph.y = you.y
    l = SQR(you.vx * you.vx + you.vy * you.vy)
    IF you.standing AND you.onIce = 0 AND l > 1 THEN steps = steps + t * (8.5 + l) ELSE steps = 0
    c = you.z + EYES: IF you.standing THEN c = c - ABS(SIN(steps * .5)) * NODS
    IF you.standing AND ABS(c - you.eye) < 1.2 THEN you.eye = you.eye + (c - you.eye) * (1 - EXP(-t * 22)) ELSE you.eye = c
    ph.z = _MAX(you.eye, phWaterAt(you.x, you.y) + .15)
END SUB

'Out of houses, trees, rocks, carts and doors. Three balls, one above the other, are as big as you are.
SUB stayOut
    DIM AS LONG again, i, hit
    DIM AS SINGLE nx, ny, nz, deep, v, before, z
    FOR again = 1 TO 3
        hit = 0
        FOR i = 0 TO 5
            z = you.z + ROUND + (i \ 2) * (TALL / 2 - ROUND)
            IF i AND 1 THEN 'what stands still, and what moves
                IF phBlocked&(you.x, you.y, z, ROUND, nx, ny, nz, deep, -1) = 0 THEN _CONTINUE
            ELSE
                IF phTouch&(you.x, you.y, z, ROUND, nx, ny, nz, deep) = 0 THEN _CONTINUE
            END IF
            hit = -1
            IF nz > .6 AND you.flying = 0 THEN 'one can stand on this
                you.z = you.z + deep / nz: you.vz = _MAX(you.vz, 0): you.standing = -1: you.onIce = 0
            ELSE
                you.x = you.x + nx * deep: you.y = you.y + ny * deep: you.z = you.z + nz * deep
                v = you.vx * nx + you.vy * ny + you.vz * nz: before = you.vz
                IF v < 0 THEN you.vx = you.vx - nx * v: you.vy = you.vy - ny * v: you.vz = you.vz - nz * v
                IF you.flying = 0 AND you.vz > before THEN you.vz = _MIN(you.vz, _MAX(before, 2)) 'over a step, but not up into the air
            END IF
        NEXT
        IF hit = 0 THEN EXIT FOR
    NEXT
END SUB

'Above the ground, the water and the ice. Returns the level of the water, or -1000. was: you were standing before.
FUNCTION stayAbove (was AS LONG, h AS SINGLE)
    DIM AS SINGLE ground, water, a, b, steep, v
    ground = phFloor(you.x, you.y) - .4 * land.snowDeep * _MIN(phSnowAt(you.x, you.y), 1) 'the feet sink into snow
    water = phWaterAt(you.x, you.y)
    stayAbove = water
    IF you.flying THEN
        you.swimming = 0: you.onIce = 0
        ground = _MAX(ground, water - EYES + .3)
        IF you.z < ground THEN you.z = ground: you.vz = _MAX(you.vz, 0)
        EXIT FUNCTION
    END IF
    IF water > ground AND land.ice > .5 THEN 'it carries you
        IF you.z < water + .02 THEN you.z = water: you.vz = _MAX(you.vz, 0): you.standing = -1: you.onIce = -1: you.swimming = 0
        IF you.z > water + .3 THEN you.onIce = 0
        EXIT FUNCTION
    END IF
    'down a slope the feet stay on the ground
    IF you.z <= ground OR (was AND you.standing = 0 AND you.vz <= 0 AND you.z - ground < .3) THEN
        you.z = ground: you.vz = _MAX(you.vz, 0): you.standing = -1: you.onIce = 0
        a = (phFloor(you.x + .4, you.y) - phFloor(you.x - .4, you.y)) / .8: b = (phFloor(you.x, you.y + .4) - phFloor(you.x, you.y - .4)) / .8
        steep = SQR(a * a + b * b)
        IF steep > 1.2 THEN 'more than 50 degrees: down again
            v = _MAX(you.vx * a + you.vy * b, 0) / steep + 14 * h
            you.vx = you.vx - a / steep * v: you.vy = you.vy - b / steep * v
            you.standing = 0
        END IF
    END IF
    you.swimming = water - you.z > FLOATS - .1 AND water - ground > FLOATS
    IF you.swimming THEN you.standing = 0
END FUNCTION

'=== Worlds =====================================================================

SUB openWorld (name$)
    DIM f$, caught AS LONG
    f$ = worldFile$(name$)
    IF LEN(f$) = 0 THEN
        caught = _MOUSEDISABLED: IF caught THEN _MOUSESHOW
        f$ = _OPENFILEDIALOG$("Open a world of 5_terrain", "", "*.world", "Worlds")
        IF caught THEN _MOUSEHIDE _DISABLE
    END IF
    IF LEN(f$) THEN
        worldFrom _READFILE$(f$)
        status$ = MID$(f$, _MAX(_INSTRREV(f$, "/"), _INSTRREV(f$, "\")) + 1)
    ELSEIF phLandOn = 0 THEN
        firstWorld
        status$ = "the valley with the village"
    ELSE
        EXIT SUB
    END IF
    begin
END SUB

'Puts you where the first road begins, or into the middle: at the nearest place which is dry, flat and free.
SUB begin
    DIM AS LONG i, p
    DIM AS SINGLE x, y, x0, y0, a, b, c, d
    FOR i = 0 TO phShapes - 1
        IF phShape(i).kind = PH_ROAD AND phShape(i).count > 1 THEN
            p = phShape(i).first: x0 = _CLAMP(phPoint(p).x, -240, 240): y0 = _CLAMP(phPoint(p).y, -240, 240)
            ph.yaw = _R2D(_ATAN2(phPoint(p + 1).x - phPoint(p).x, phPoint(p + 1).y - phPoint(p).y))
            EXIT FOR
        END IF
    NEXT
    FOR i = 0 TO 20000
        x = x0 + COS(i * 2.4) * SQR(i) * 1.5: y = y0 + SIN(i * 2.4) * SQR(i) * 1.5
        IF ABS(x) > 250 OR ABS(y) > 250 THEN _CONTINUE
        IF phWaterAt(x, y) < -999 AND phSteep(x, y) < 30 THEN
            IF phTouch&(x, y, phFloor(x, y) + 1.2, 1, a, b, c, d) = 0 THEN EXIT FOR
        END IF
    NEXT
    you.x = x: you.y = y: you.z = phFloor(x, y): you.vx = 0: you.vy = 0: you.vz = 0: you.eye = you.z + EYES
    you.standing = -1: you.swimming = 0: you.onIce = 0
    ph.x = x: ph.y = y: ph.z = you.eye: ph.pitch = 0: ph.fov = SIGHT
    you.here = -1: you.flying = 0
    phLifeStart you
END SUB

'=== What is written over the picture ===========================================

SUB help
    DIM s$, clock$
    IF _MOUSEDISABLED THEN s$ = "Mouse: look   Tab: free the mouse" ELSE s$ = "Click into the picture to look around"
    say 12, 10, s$
    say 12, 28, "W A S D: move   Shift: faster   Space: jump, or fly up   F: fly or walk   E: into a cart and out"
    s$ = "C: weather cycle, now off": IF cycleOn& THEN s$ = "C: weather cycle, now on"
    say 12, 46, s$ + "   1 to 4: season   R: rain or snow   T: half an hour on"
    say 12, 64, "M: path tracing   F9: another world   P: picture   F1: hide this   Esc: end"
    s$ = "walking"
    IF you.standing = 0 THEN s$ = "in the air"
    IF you.onIce THEN s$ = "on the ice"
    IF you.swimming THEN s$ = "swimming"
    IF you.rides THEN s$ = "on a lift"
    IF you.flying THEN s$ = "flying, mouse wheel:" + STR$(CLNG(flySpeed)) + " m/s"
    IF you.drives THEN s$ = "driving," + STR$(CLNG(ABS(phLive(you.drives - 1).v) * 3.6)) + " km/h"
    clock$ = LTRIM$(STR$(INT(ph.hour))) + ":" + RIGHT$("0" + LTRIM$(STR$(INT(ph.hour * 60) MOD 60)), 2)
    say 12, HIGH - 28, s$ + "    " + clock$ + "    " + seasonName$ + "   " + STR$(CLNG(phWarmth(ph.season) - land.colder * you.z)) + " degrees    " + status$
    IF you.drives = 0 THEN LINE (WIDE \ 2 - 1, HIGH \ 2 - 1)-(WIDE \ 2, HIGH \ 2), _RGBA32(255, 255, 255, 150), BF
END SUB

'The hearts, the keys, and what just happened.
SUB yours
    DIM AS LONG i, x
    DIM s$, c AS _UNSIGNED LONG
    FOR i = 0 TO PH_HEARTS - 1
        c = _RGBA32(0, 0, 0, 110): IF i < you.hearts THEN c = _RGB32(225, 45, 50)
        IF you.safe > 0 AND i < you.hearts AND you.safe * 6 - INT(you.safe * 6) > .5 THEN c = _RGB32(255, 190, 190)
        heart WIDE - 30 - i * 26, 24, c
    NEXT
    x = WIDE - 34
    FOR i = 1 TO 4
        IF you.keys AND _SHL(1, i) THEN
            c = _RGB32(224, 168, 60): IF i = 2 THEN c = _RGB32(216, 50, 40) ELSE IF i = 3 THEN c = _RGB32(60, 110, 230) ELSE IF i = 4 THEN c = _RGB32(50, 170, 70)
            LINE (x, 44)-(x + 8, 52), c, B: LINE (x + 1, 45)-(x + 7, 51), c, B: LINE (x + 9, 47)-(x + 20, 49), c, BF: LINE (x + 14, 50)-(x + 15, 53), c, BF: LINE (x + 18, 50)-(x + 19, 54), c, BF
            x = x - 30
        END IF
    NEXT
    IF you.points THEN s$ = LTRIM$(STR$(you.points)) + " robots": IF you.points = 1 THEN s$ = "1 robot"
    IF you.points THEN say WIDE - 20 - LEN(s$) * 8, 62, s$
    s$ = "": IF phSaysFor > 0 THEN s$ = phSays$
    IF LEN(s$) = 0 THEN IF phCartNear&(you) >= 0 THEN s$ = "E: get into the cart"
    IF LEN(s$) THEN say WIDE \ 2 - LEN(s$) * 4, HIGH - 110, s$
END SUB

SUB heart (x AS LONG, y AS LONG, c AS _UNSIGNED LONG)
    DIM AS LONG i, w
    FOR i = -6 TO 9
        w = 9 - i: IF i < 1 THEN w = 9
        IF i < -2 THEN 'two round tops
            w = SQR(20 - (i + 2) ^ 2)
            LINE (x - 5 - w, y + i)-(x - 5 + w, y + i), c: LINE (x + 5 - w, y + i)-(x + 5 + w, y + i), c
        ELSE
            LINE (x - w, y + i)-(x + w, y + i), c
        END IF
    NEXT
END SUB

SUB say (x AS LONG, y AS LONG, s$)
    COLOR _RGBA32(0, 0, 0, 170): _PRINTSTRING (x + 1, y + 1), s$
    COLOR _RGB32(240): _PRINTSTRING (x, y), s$
END SUB

SUB _GL
    phDraw
END SUB

'$INCLUDE:'worlds.bm'
