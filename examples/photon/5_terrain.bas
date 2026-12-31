'Make a landscape with the mouse, and watch the seasons go over it.
'
'It works like the World Builder of BASV: hills, lakes, roads and rivers are shapes laid over the ground, which can be
'moved and changed at any time. Paint goes on top, and trees and houses stand on it wherever it goes.
'Rain, snow, leaves and ice gather where they would: snow on hills first and not below roofs, leaves below trees.
'
'Start it with the name of a saved world to open that.
OPTION _EXPLICIT
'$INCLUDE:'terrain.bi'

CONST WIDE = 1280, HIGH = 720, PANEL = 280
CONST BROADLEAF = 0, FIR = 1, STONE = 2, HOUSE = 3, LANTERN = 4, CAMPFIRE = 5 'what can stand on the ground
CONST MIDDLE = -1, RIM = -2, TOP = -3 'handles of a shape. The points of a road or a river have their numbers
TYPE plantType
    what AS LONG: x AS SINGLE: y AS SINGLE: turned AS SINGLE: size AS SINGLE
END TYPE
REDIM SHARED plant(255) AS plantType
DIM SHARED AS LONG plants, kit(5, 3), page, chosen, handle, dragging, material, stamp, hidden, walking, yearGoes, weatherChanges, plantsMoved, stroke
DIM SHARED AS SINGLE brush, stampSize, trees, firs, stones, yearSpeed, lastX, lastY, listTop
DIM SHARED AS LONG mx, my, oldMx, oldMy, mouse, mouse2, click, wheel, uiY, undos, redos
DIM SHARED hot$, status$, undo$(40), redo$(40), kindName$(6), paintName$(6), plantName$(5)
DIM SHARED plantsAt AS DOUBLE, plantsTook AS DOUBLE
DIM k AS LONG, i AS LONG

FOR i = 1 TO 6: READ kindName$(i): NEXT
FOR i = 0 TO 6: READ paintName$(i): NEXT
FOR i = 0 TO 5: READ plantName$(i): NEXT
DATA hill,plateau,lake,road,river,paint
DATA take away,grass,dirt,rock,gravel,sand,snow
DATA leafy tree,fir,rock,house,lantern,campfire

SCREEN _NEWIMAGE(WIDE, HIGH, 32)
_TITLE "Photon: terrain"
_GLRENDER _BEHIND
_PRINTMODE _KEEPBACKGROUND

brush = 4: stampSize = 1: material = PH_DIRT: chosen = -1: yearSpeed = 60: yearGoes = -1: weatherChanges = -1
makeKits
IF LEN(COMMAND$(1)) THEN openWorld COMMAND$(1) ELSE firstWorld
ph.x = -8: ph.y = -112: ph.z = phHeight(-8, -112) + 9: ph.yaw = 12: ph.pitch = -7: ph.fov = 60
ph.hour = 14: ph.season = 1: ph.weatherTime = 8: ph.snowTime = 25: ph.scale = .75
$IF MAC THEN
    ph.scale = .5 'its screens have twice as many pixels each way
$END IF

DO
    readMouse
    k = _KEYHIT
    keys k
    phFly 14
    IF mouse2 THEN ph.yaw = ph.yaw + (mx - oldMx) * .2: ph.pitch = _CLAMP(ph.pitch - (my - oldMy) * .2, -89, 89)
    IF walking THEN ph.z = phHeight(ph.x, ph.y) + 1.7 ELSE ph.z = _MAX(ph.z, phHeight(ph.x, ph.y) + .6)
    timeGoesOn
    CLS , 0
    IF hidden = 0 THEN controls
    IF mx >= PANEL OR hidden OR dragging THEN edit
    IF plantsMoved THEN
        IF mouse = 0 OR TIMER(.001) - plantsAt > plantsTook * 5 THEN putPlants
    END IF
    IF hidden = 0 THEN marks
    _DISPLAY
LOOP WHILE phRunning
SYSTEM

'=== The mouse and the keys =====================================================

SUB readMouse
    DIM was AS LONG
    was = mouse: oldMx = mx: oldMy = my: wheel = 0
    DO WHILE _MOUSEINPUT: wheel = wheel + _MOUSEWHEEL: LOOP
    mx = _MOUSEX: my = _MOUSEY: mouse = _MOUSEBUTTON(1): mouse2 = _MOUSEBUTTON(2)
    click = mouse AND NOT was
    IF mouse = 0 THEN hot$ = ""
END SUB

FUNCTION ctrl&
    ctrl& = _KEYDOWN(100306) OR _KEYDOWN(100305) OR _KEYDOWN(100310) OR _KEYDOWN(100309) 'or Cmd on a Mac
END FUNCTION

SUB keys (k AS LONG)
    SELECT CASE k
        CASE 26, 25, ASC("z"), ASC("Z"), ASC("y"), ASC("Y")
            IF k = 26 OR (ctrl& AND (k = ASC("z") OR k = ASC("Z"))) THEN goBack
            IF k = 25 OR (ctrl& AND (k = ASC("y") OR k = ASC("Y"))) THEN goForward
        CASE 21248: removeChosen 'Del
        CASE 15104: hidden = NOT hidden 'F1
        CASE 16128: saveWorld 'F5
        CASE 17152: openWorld "" 'F9
        CASE ASC("g"), ASC("G"): walking = NOT walking
        CASE ASC("p"), ASC("P"): phSavePicture "terrain.png": status$ = "saved terrain.png"
        CASE 32: IF ph.mode = PH_RT THEN ph.mode = PH_PT ELSE ph.mode = PH_RT
    END SELECT
END SUB

'Where the ray through the mouse meets the ground. before: see phPick&.
FUNCTION underMouse& (x AS SINGLE, y AS SINGLE, z AS SINGLE, before AS LONG)
    DIM AS SINGLE u, v, s, c, sp, cp, dx, dy, dz, l
    v = TAN(_D2R(ph.fov) / 2): u = v * WIDE / HIGH * (mx / WIDE * 2 - 1): v = v * (1 - my / HIGH * 2)
    s = SIN(_D2R(ph.yaw)): c = COS(_D2R(ph.yaw)): sp = SIN(_D2R(ph.pitch)): cp = COS(_D2R(ph.pitch))
    dx = s * cp + c * u - s * sp * v: dy = c * cp - s * u - c * sp * v: dz = sp + cp * v
    l = SQR(dx * dx + dy * dy + dz * dz)
    x = ph.x: y = ph.y: z = ph.z
    underMouse& = phPick&(x, y, z, dx / l, dy / l, dz / l, before)
END FUNCTION

'Where a place is in the window. Is 0 if it's behind the camera.
FUNCTION onScreen& (x AS SINGLE, y AS SINGLE, z AS SINGLE, sx AS SINGLE, sy AS SINGLE)
    DIM AS SINGLE s, c, sp, cp, dx, dy, dz, far, f
    s = SIN(_D2R(ph.yaw)): c = COS(_D2R(ph.yaw)): sp = SIN(_D2R(ph.pitch)): cp = COS(_D2R(ph.pitch))
    dx = x - ph.x: dy = y - ph.y: dz = z - ph.z
    far = dx * s * cp + dy * c * cp + dz * sp
    IF far < .3 THEN EXIT FUNCTION
    f = HIGH / 2 / TAN(_D2R(ph.fov) / 2) / far
    sx = WIDE / 2 + (dx * c - dy * s) * f
    sy = HIGH / 2 - (dz * cp - dx * s * sp - dy * c * sp) * f
    onScreen& = -1
END FUNCTION

'=== Changing the land in the view ==============================================

SUB edit
    IF page = 0 THEN editShapes
    IF page = 1 THEN editPaint
    IF page = 2 THEN editPlants
    IF wheel <> 0 AND mx >= PANEL THEN
        IF page = 1 OR page = 2 THEN brush = _CLAMP(brush * 1.15 ^ -wheel, .5, 30) ELSE ph.x = ph.x - SIN(_D2R(ph.yaw)) * wheel * 3: ph.y = ph.y - COS(_D2R(ph.yaw)) * wheel * 3
    END IF
END SUB

'Where a shape's handle is.
SUB handleAt (s AS LONG, h AS LONG, x AS SINGLE, y AS SINGLE, z AS SINGLE)
    x = phShape(s).x: y = phShape(s).y
    IF h >= 0 THEN x = phPoint(phShape(s).first + h).x: y = phPoint(phShape(s).first + h).y
    IF h = RIM THEN x = x + phShape(s).r * COS(_D2R(ph.yaw)): y = y - phShape(s).r * SIN(_D2R(ph.yaw)) 'to the right
    z = phHeight(x, y) + .3
    IF h = TOP THEN z = z + _MAX(4, ph.fov / 60 * SQR((x - ph.x) ^ 2 + (y - ph.y) ^ 2) * .09)
END SUB

SUB editShapes
    DIM AS LONG s, h, best
    DIM AS SINGLE x, y, z, sx, sy, d, near
    IF click THEN
        near = 15: best = -1
        FOR s = 0 TO phShapes - 1
            IF phShape(s).kind = PH_PAINT THEN _CONTINUE
            FOR h = TOP TO phShape(s).count - 1
                IF h < 0 AND phShape(s).kind >= PH_ROAD THEN _CONTINUE
                IF h < MIDDLE AND s <> chosen THEN _CONTINUE
                handleAt s, h, x, y, z
                IF onScreen&(x, y, z, sx, sy) THEN
                    d = SQR((sx - mx) ^ 2 + (sy - my) ^ 2): IF s = chosen THEN d = d - 4
                    IF d < near THEN near = d: best = s: handle = h
                END IF
            NEXT
        NEXT
        IF best >= 0 THEN chosen = best: dragging = -1: remember
    END IF
    IF mouse = 0 THEN dragging = 0
    IF dragging = 0 OR (mx = oldMx AND my = oldMy) THEN EXIT SUB
    IF handle = TOP THEN
        handleAt chosen, TOP, x, y, z
        d = SQR((x - ph.x) ^ 2 + (y - ph.y) ^ 2 + (z - ph.z) ^ 2) * TAN(_D2R(ph.fov) / 2) * 2 / HIGH
        IF phShape(chosen).kind = PH_LAKE THEN d = -d
        phShape(chosen).h = _CLAMP(phShape(chosen).h + (oldMy - my) * d, lowest(phShape(chosen).kind), highest(phShape(chosen).kind))
    ELSE
        IF underMouse&(x, y, z, chosen) = 0 THEN EXIT SUB
        IF handle = RIM THEN
            phShape(chosen).r = _CLAMP(SQR((x - phShape(chosen).x) ^ 2 + (y - phShape(chosen).y) ^ 2), 5, 200)
        ELSEIF handle = MIDDLE THEN
            phShape(chosen).x = x: phShape(chosen).y = y
        ELSE
            phPoint(phShape(chosen).first + handle).x = x: phPoint(phShape(chosen).first + handle).y = y
        END IF
    END IF
    phShapeChanged chosen
    plantsMoved = -1
END SUB

FUNCTION lowest (kind AS LONG)
    SELECT CASE kind
        CASE PH_HILL: lowest = -60
        CASE PH_PLATEAU: lowest = -30
        CASE ELSE: lowest = .5
    END SELECT
END FUNCTION
FUNCTION highest (kind AS LONG)
    SELECT CASE kind
        CASE PH_HILL: highest = 100
        CASE PH_PLATEAU: highest = 60
        CASE PH_LAKE: highest = 30
        CASE ELSE: highest = 15
    END SELECT
END FUNCTION

'A new shape in the middle of the view. Roads and rivers go straight ahead through three points.
SUB newShape (kind AS LONG, r AS SINGLE, h AS SINGLE)
    DIM AS SINGLE x, y, z
    DIM AS LONG i, ok
    remember
    i = mx: ok = my: mx = (PANEL + WIDE) / 2: my = HIGH * .62
    IF underMouse&(x, y, z, -1) = 0 THEN x = ph.x + SIN(_D2R(ph.yaw)) * 40: y = ph.y + COS(_D2R(ph.yaw)) * 40
    mx = i: my = ok
    chosen = phAddShape&(kind, x, y, r, h)
    IF kind >= PH_ROAD THEN
        FOR i = 0 TO 2: phAddPoint chosen, x + SIN(_D2R(ph.yaw)) * i * 30, y + COS(_D2R(ph.yaw)) * i * 30: NEXT
    END IF
    phShapeChanged chosen
    plantsMoved = -1
    status$ = "drag its yellow marks"
END SUB

SUB removeChosen
    IF chosen < 0 OR chosen >= phShapes THEN EXIT SUB
    remember
    phRemoveShape chosen
    chosen = -1: plantsMoved = -1
END SUB

SUB editPaint
    DIM AS SINGLE x, y, z
    IF mouse = 0 THEN
        IF dragging THEN plantsMoved = -1: status$ = "Ctrl+Z takes the stroke back"
        dragging = 0
        EXIT SUB
    END IF
    IF click = 0 AND dragging = 0 THEN EXIT SUB
    IF underMouse&(x, y, z, -1) = 0 THEN EXIT SUB
    IF click THEN
        remember
        dragging = -1
        stroke = phAddShape&(PH_PAINT, x, y, brush, material)
    ELSEIF (x - lastX) ^ 2 + (y - lastY) ^ 2 < (brush * .35) ^ 2 THEN
        EXIT SUB
    END IF
    phAddPoint stroke, x, y
    phPaintGrown stroke
    lastX = x: lastY = y
END SUB

SUB editPlants
    DIM AS SINGLE x, y, z, a, d
    DIM AS LONG i, k, alone, blocked
    IF mouse = 0 THEN dragging = 0: EXIT SUB
    IF click = 0 AND dragging = 0 THEN EXIT SUB
    IF underMouse&(x, y, z, -1) = 0 THEN EXIT SUB
    IF click THEN remember: dragging = -1: lastX = 1E9
    IF ctrl& THEN 'takes away what is below the brush
        k = 0
        FOR i = 0 TO plants - 1
            IF (plant(i).x - x) ^ 2 + (plant(i).y - y) ^ 2 > brush * brush THEN plant(k) = plant(i): k = k + 1
        NEXT
        IF k < plants THEN plants = k: plantsMoved = -1
        EXIT SUB
    END IF
    alone = stamp >= HOUSE
    IF alone THEN
        IF click = 0 THEN EXIT SUB
        addPlant stamp, x, y, ph.yaw + 180, stampSize
        EXIT SUB
    END IF
    'somewhere below the brush, each time it has gone a little
    IF (x - lastX) ^ 2 + (y - lastY) ^ 2 < 4 THEN EXIT SUB
    a = RND * 6.2831853: d = SQR(RND) * brush: IF click THEN d = 0
    lastX = x: lastY = y
    x = x + COS(a) * d: y = y + SIN(a) * d
    FOR i = 0 TO plants - 1
        IF (plant(i).x - x) ^ 2 + (plant(i).y - y) ^ 2 < 6 THEN blocked = -1
    NEXT
    IF blocked = 0 THEN addPlant stamp, x, y, RND * 360, stampSize * (.8 + RND * .45)
END SUB

SUB addPlant (what AS LONG, x AS SINGLE, y AS SINGLE, turned AS SINGLE, size AS SINGLE)
    IF plants > UBOUND(plant) THEN REDIM _PRESERVE plant(plants * 2) AS plantType
    plant(plants).what = what: plant(plants).x = x: plant(plants).y = y: plant(plants).turned = turned: plant(plants).size = size
    plants = plants + 1
    plantsMoved = -1
END SUB

'=== What stands on the ground ==================================================

'Puts everything where the ground is now. First what was put there by hand, then what grows by itself where it can.
SUB putPlants
    DIM AS LONG i, n, what, k, near
    DIM AS SINGLE x, y, s, steep
    plantsAt = TIMER(.001)
    phPutNone
    FOR i = 0 TO plants - 1
        putOne plant(i).what, plant(i).x, plant(i).y, plant(i).turned, plant(i).size, i
    NEXT
    FOR what = BROADLEAF TO STONE
        SELECT CASE what
            CASE BROADLEAF: n = trees * 26.2: steep = 30 'a hectare is 100 x 100 metres
            CASE FIR: n = firs * 26.2: steep = 38
            CASE STONE: n = stones * 26.2: steep = 60
        END SELECT
        FOR i = 1 TO n 'each has its own place, so others stay when there are more of them
            x = (chance(i, what * 7 + 1) - .5) * 508: y = (chance(i, what * 7 + 2) - .5) * 508
            IF phWaterAt(x, y) > -999 OR phBareAt(x, y) > .3 THEN _CONTINUE
            IF phSteep(x, y) > steep THEN _CONTINUE
            IF land.seaOn THEN IF phHeight(x, y) < land.sea + 1 THEN _CONTINUE
            near = 0
            FOR k = 0 TO plants - 1
                IF ABS(plant(k).x - x) < 6 THEN
                    s = 2: IF plant(k).what >= HOUSE THEN s = 6
                    IF (plant(k).x - x) ^ 2 + (plant(k).y - y) ^ 2 < s * s THEN near = -1: EXIT FOR
                END IF
            NEXT
            IF near THEN _CONTINUE
            s = .7 + .6 * chance(i, what * 7 + 3): IF what = STONE THEN s = .4 + 1.4 * chance(i, 40) ^ 3
            putOne what, x, y, chance(i, what * 7 + 4) * 360, s, i
        NEXT
    NEXT
    phBuild
    plantsMoved = 0
    plantsTook = TIMER(.001) - plantsAt: plantsAt = TIMER(.001)
END SUB

SUB putOne (what AS LONG, x AS SINGLE, y AS SINGLE, turned AS SINGLE, size AS SINGLE, i AS LONG)
    DIM AS LONG form
    IF what = BROADLEAF THEN form = leafLoss&(i) ELSE IF what <= STONE THEN form = i MOD 3
    phPut kit(what, form), x, y, phHeight(x, y), turned, size
END SUB

'How many leaves tree i still has: 0 all to 3 none. They fall in late autumn, not from all trees at once, and come back in spring.
FUNCTION leafLoss& (i AS LONG)
    DIM AS SINGLE s, f
    s = ph.season + (chance(i, 50) - .5) * .3
    IF s < 2 OR s > 3.9 THEN EXIT FUNCTION
    f = (s - 2.1) / .22: IF s > 3 THEN f = (3.9 - s) / .13
    leafLoss& = _CLAMP(INT(f) + 1, 0, 3)
END FUNCTION

FUNCTION chance (i AS LONG, which AS LONG) '0 to 1, always the same for the same numbers
    DIM a AS _UNSIGNED LONG
    a = (i * 1664525 + which * 22695477 + land.seed * 69069) AND &HFFFFFFF
    a = ((a \ 4096) XOR a) * 48271 AND &HFFFFFFF
    a = ((a \ 8192) XOR a) * 69621 AND &HFFFFFFF
    chance = ((a \ 256) AND &HFFFFF) / 1048576
END FUNCTION

SUB makeKits
    DIM AS LONG bark, dark, green(2), needles, gray, wall, i, j, k, form, glass, roof, frame, ember
    DIM AS SINGLE a, h, r, x, y, z, u
    RANDOMIZE USING 11
    bark = phMaterial&(.38, .29, .21, .9, 0): dark = phMaterial&(.27, .2, .15, .9, 0)
    FOR i = 0 TO 2: green(i) = phMaterial&(.22 + i * .04, .42 + i * .04, .12 + i * .02, .8, 0): phLeafy green(i), 1: NEXT
    needles = phMaterial&(.12, .27, .15, .85, 0): gray = phMaterial&(.45, .44, .42, .85, 0)

    FOR form = 0 TO 3 'a leafy tree with all, many, few and no leaves
        RANDOMIZE USING 5
        kit(BROADLEAF, form) = phObject&
        limb 0, 0, -.4, .24, 0, 0, 2.6, .15, 6, bark
        FOR i = 1 TO 7
            a = i * 2.4: h = 1.9 + i * .22: r = 1.7 - i * .1
            x = COS(a) * r: y = SIN(a) * r: z = h + 1.3 + i * .12
            limb 0, 0, h, .09, x, y, z, .04, 4, bark
            IF form THEN
                FOR j = 1 TO 2
                    u = a + j * 1.3 - 2: limb x * .6, y * .6, h + (z - h) * .6, .045, x * .6 + COS(u) * .8, y * .6 + SIN(u) * .8, z + .5, .015, 3, bark
                NEXT
            END IF
        NEXT
        limb 0, 0, 2.6, .15, .1, 0, 5, .03, 5, bark
        FOR i = 1 TO 34
            a = RND * 6.2831853: h = RND: r = SQR(RND) * 2.1 * SQR(1.05 - (h - .35) ^ 2 * 2.1): u = .45 + RND * .45: k = green(INT(RND * 3))
            x = COS(a) * r: y = SIN(a) * r: z = 2.5 + h * 3
            IF form = 0 OR (form = 1 AND i MOD 5 < 3) OR (form = 2 AND i MOD 5 = 0) THEN phBall x, y, z, u * (1 - form * .2), k
        NEXT
        phObjectEnd
    NEXT

    FOR form = 0 TO 2
        kit(FIR, form) = phObject&
        limb 0, 0, -.4, .2, 0, 0, 1.4, .16, 5, dark
        FOR i = 0 TO 5
            limb RND * .1, RND * .1, 1 + i * 1.05, 1.75 - i * .26 + RND * .15, 0, 0, 3.1 + i * 1.02, 0, 9, needles
        NEXT
        phObjectEnd
        kit(STONE, form) = phObject&
        boulder form, gray
        phObjectEnd
    NEXT

    wall = phMaterial&(.84, .77, .66, .9, 0): roof = phMaterial&(.42, .2, .15, .75, 0): frame = phMaterial&(.3, .21, .14, .6, 0)
    glass = phMaterial&(.05, .07, .1, .03, 0): phGlow glass, .4, .27, .11
    kit(HOUSE, 0) = phObject&
    DIM AS SINGLE px(5), py(5), pz(5)
    phBox 0, 0, .6, 6, 5, 5.2, 0, wall
    FOR i = 0 TO 5
        px(i) = 3.6 * (2 * (i \ 3) - 1): py(i) = ((i MOD 3) - 1) * 3.2: pz(i) = 2.95: IF i MOD 3 = 1 THEN pz(i) = 5.6
    NEXT
    phFour px(), py(), pz(), 0, 1, 4, 3, roof
    phFour px(), py(), pz(), 1, 2, 5, 4, roof
    phTriangle -3, -2.5, 3.2, -3, 0, 5.3, -3, 2.5, 3.2, wall
    phTriangle 3, -2.5, 3.2, 3, 2.5, 3.2, 3, 0, 5.3, wall
    FOR i = -1 TO 1
        FOR j = -1 TO 1 STEP 2
            IF i = 0 AND j = 1 THEN
                phBox 0, 2.5, 1.1, 1.1, .16, 2.2, 0, frame
                phBox 0, 3.4, .1, 1.8, 1.8, .16, 0, gray
            ELSE
                phBox i * 1.9, j * 2.5, 1.7, 1.2, .12, 1.2, 0, frame
                phBox i * 1.9, j * 2.53, 1.7, 1, .12, 1, 0, glass
            END IF
        NEXT
    NEXT
    phBox 1.6, .6, 5.1, .7, .7, 1.8, 0, gray
    phObjectEnd

    kit(LANTERN, 0) = phObject&
    limb 0, 0, -.3, .06, 0, 0, 2.9, .05, 6, dark
    phBox 0, 0, 3.42, .5, .5, .05, 0, dark
    phLampBall 0, 0, 3.12, .16, 14, 9, 4.5
    phObjectEnd

    ember = phMaterial&(.1, .03, .01, 1, 0): phGlow ember, 5, 1.3, .15
    kit(CAMPFIRE, 0) = phObject&
    FOR i = 0 TO 8: a = i * .698: phBall COS(a) * .75, SIN(a) * .75, .05, .17 + (i AND 1) * .04, gray: NEXT
    FOR i = 0 TO 4: a = i * 1.2566: limb COS(a) * .55, SIN(a) * .55, .05, .07, -COS(a) * .08, -SIN(a) * .08, .5, .05, 5, dark: NEXT
    FOR i = 0 TO 4: a = i * 1.2566 + .6: phBall COS(a) * .22, SIN(a) * .22, .1, .11, ember: NEXT
    phLampBall 0, 0, .55, .2, 60, 24, 6
    phObjectEnd
END SUB

'A round piece of wood, thinner at one end. With r2 = 0 it's a cone.
SUB limb (x1 AS SINGLE, y1 AS SINGLE, z1 AS SINGLE, r1 AS SINGLE, x2 AS SINGLE, y2 AS SINGLE, z2 AS SINGLE, r2 AS SINGLE, sides AS LONG, m AS LONG)
    DIM AS SINGLE dx, dy, dz, l, ax, ay, az, bx, by, bz, c, s, c2, s2, up, ex, ey, ez, fx, fy, fz
    DIM i AS LONG
    dx = x2 - x1: dy = y2 - y1: dz = z2 - z1: l = SQR(dx * dx + dy * dy + dz * dz): dx = dx / l: dy = dy / l: dz = dz / l
    IF ABS(dz) < .99 THEN ax = -dy: ay = dx: az = 0 ELSE ax = 1: ay = 0: az = 0
    s = SQR(ax * ax + ay * ay): ax = ax / s: ay = ay / s
    bx = dy * az - dz * ay: by = dz * ax - dx * az: bz = dx * ay - dy * ax
    up = (r1 - r2) / l
    FOR i = 0 TO sides - 1
        c = COS(i * 6.2831853 / sides): s = SIN(i * 6.2831853 / sides): c2 = COS((i + 1) * 6.2831853 / sides): s2 = SIN((i + 1) * 6.2831853 / sides)
        ex = ax * c + bx * s: ey = ay * c + by * s: ez = az * c + bz * s: fx = ax * c2 + bx * s2: fy = ay * c2 + by * s2: fz = az * c2 + bz * s2
        phTriangle x1 + ex * r1, y1 + ey * r1, z1 + ez * r1, x1 + fx * r1, y1 + fy * r1, z1 + fz * r1, x2 + fx * r2, y2 + fy * r2, z2 + fz * r2, m
        phSmooth ex + dx * up, ey + dy * up, ez + dz * up, fx + dx * up, fy + dy * up, fz + dz * up, fx + dx * up, fy + dy * up, fz + dz * up
        IF r2 > 0 THEN
            phTriangle x1 + ex * r1, y1 + ey * r1, z1 + ez * r1, x2 + fx * r2, y2 + fy * r2, z2 + fz * r2, x2 + ex * r2, y2 + ey * r2, z2 + ez * r2, m
            phSmooth ex + dx * up, ey + dy * up, ez + dz * up, fx + dx * up, fy + dy * up, fz + dz * up, ex + dx * up, ey + dy * up, ez + dz * up
        END IF
    NEXT
END SUB

'A ball of 9 x 6 corners, dented here and there.
SUB boulder (form AS LONG, m AS LONG)
    DIM AS LONG i, j
    DIM AS SINGLE a, b, r, px(9, 6), py(9, 6), pz(9, 6)
    FOR j = 0 TO 6
        FOR i = 0 TO 8
            a = i * .6981317: b = (j / 6 - .5) * 3.1415927
            r = .8 + .16 * SIN(a * 2 + form * 2.1 + b) + .12 * SIN(a * 3 - b * 4 + form) + .1 * RND: IF j = 0 OR j = 6 THEN r = .75
            px(i, j) = COS(a) * COS(b) * r * 1.15: py(i, j) = SIN(a) * COS(b) * r: pz(i, j) = SIN(b) * r * .75 + .25
        NEXT
        px(9, j) = px(0, j): py(9, j) = py(0, j): pz(9, j) = pz(0, j)
    NEXT
    FOR j = 0 TO 5
        FOR i = 0 TO 8
            IF j > 0 THEN phTriangle px(i, j), py(i, j), pz(i, j), px(i + 1, j), py(i + 1, j), pz(i + 1, j), px(i + 1, j + 1), py(i + 1, j + 1), pz(i + 1, j + 1), m
            IF j < 5 THEN phTriangle px(i, j), py(i, j), pz(i, j), px(i + 1, j + 1), py(i + 1, j + 1), pz(i + 1, j + 1), px(i, j + 1), py(i, j + 1), pz(i, j + 1), m
        NEXT
    NEXT
END SUB

'=== Seasons and weather ========================================================

SUB timeGoesOn
    STATIC last AS DOUBLE, nextWeather AS DOUBLE, looked AS DOUBLE, lookedSeason AS SINGLE
    DIM AS DOUBLE t, dt
    DIM r AS SINGLE
    t = TIMER(.001): dt = t - last: last = t
    IF dt < 0 OR dt > .5 THEN dt = .02
    IF yearGoes THEN ph.season = ph.season + dt / yearSpeed: IF ph.season >= 4 THEN ph.season = ph.season - 4
    IF weatherChanges THEN
        nextWeather = nextWeather - dt
        IF nextWeather < 0 THEN
            nextWeather = 9 + RND * 12: r = RND
            IF r < .4 THEN ph.weather = RND * .15 ELSE IF r < .55 THEN ph.weather = .4 ELSE ph.weather = .75 + RND * .25
        END IF
    END IF
    'trees lose their leaves and get new ones
    IF ABS(ph.season - lookedSeason) > .04 AND (t - looked > .7 OR t < looked) THEN
        IF ph.season > 1.9 OR lookedSeason > 1.9 THEN plantsMoved = -1
        looked = t: lookedSeason = ph.season
    END IF
END SUB

FUNCTION seasonName$
    DIM s AS LONG
    s = INT(ph.season + .5) MOD 4
    seasonName$ = MID$("springsummerautumnwinter", s * 6 + 1, 6)
END FUNCTION

'=== The controls on the left ===================================================

SUB controls
    DIM AS LONG i, x
    DIM s$
    LINE (0, 0)-(PANEL - 1, HIGH - 1), _RGBA32(14, 18, 24, 185), BF
    x = 5
    FOR i = 0 TO 4
        s$ = _TRIM$(MID$("ShapesPaint Place World Weather", i * 6 + 1, 6 - (i = 4)))
        IF button&(x, 6, LEN(s$) * 8 + 7, s$, page = i) THEN page = i: dragging = 0
        x = x + LEN(s$) * 8 + 9
    NEXT
    uiY = 38
    SELECT CASE page
        CASE 0: shapesPage
        CASE 1: paintPage
        CASE 2: plantsPage
        CASE 3: worldPage
        CASE 4: weatherPage
    END SELECT
    COLOR _RGB32(150, 160, 172)
    _PRINTSTRING (10, HIGH - 76), "WASDQE, right mouse: fly and look"
    _PRINTSTRING (10, HIGH - 58), "G: walk   Space: path tracing"
    _PRINTSTRING (10, HIGH - 40), "Ctrl+Z, Ctrl+Y: undo   F1: hide"
    COLOR _RGB32(255, 220, 120)
    _PRINTSTRING (10, HIGH - 20), LEFT$(status$, 34)
END SUB

FUNCTION button& (x AS LONG, y AS LONG, w AS LONG, s$, lit AS LONG)
    DIM over AS LONG, c AS _UNSIGNED LONG
    over = mx >= x AND mx < x + w AND my >= y AND my < y + 22 AND LEN(hot$) = 0
    c = _RGBA32(70, 82, 98, 200)
    IF over THEN c = _RGBA32(96, 112, 134, 230)
    IF lit THEN c = _RGBA32(196, 140, 40, 235)
    LINE (x, y)-(x + w - 1, y + 21), c, BF
    COLOR _RGB32(240)
    _PRINTSTRING (x + (w - LEN(s$) * 8) \ 2, y + 3), s$
    button& = over AND click
END FUNCTION

'Changes v and is true while it's dragged. keep: Ctrl+Z takes it back.
FUNCTION slider& (s$, v AS SINGLE, lo AS SINGLE, hi AS SINGLE, form$, keep AS LONG)
    DIM AS LONG x
    DIM t$, v2 AS SINGLE
    IF click AND mx >= 6 AND mx < PANEL - 6 AND my >= uiY + 16 AND my < uiY + 34 THEN hot$ = s$: IF keep THEN remember
    IF hot$ = s$ THEN
        v2 = lo + (hi - lo) * _CLAMP((mx - 10) / (PANEL - 20), 0, 1)
        IF v2 <> v THEN v = v2: slider& = -1
    END IF
    COLOR _RGB32(215)
    _PRINTSTRING (10, uiY), s$
    t$ = numberText$(v, form$)
    _PRINTSTRING (PANEL - 10 - LEN(t$) * 8, uiY), t$
    LINE (10, uiY + 23)-(PANEL - 11, uiY + 27), _RGBA32(90, 100, 115, 220), BF
    x = 10 + (PANEL - 20) * _CLAMP((v - lo) / (hi - lo), 0, 1)
    LINE (10, uiY + 23)-(x, uiY + 27), _RGB32(196, 140, 40), BF
    LINE (x - 4, uiY + 18)-(x + 4, uiY + 32), _RGB32(235, 200, 130), BF
    uiY = uiY + 40
END FUNCTION

FUNCTION numberText$ (v AS SINGLE, form$) 'form$: digits behind the point, and what it's counted in
    DIM n AS LONG, s$
    n = VAL(form$): s$ = LTRIM$(STR$(CLNG(ABS(v) * 10 ^ n)))
    DO WHILE LEN(s$) <= n: s$ = "0" + s$: LOOP
    IF n THEN s$ = LEFT$(s$, LEN(s$) - n) + "." + RIGHT$(s$, n)
    IF v < 0 AND VAL(s$) <> 0 THEN s$ = "-" + s$
    numberText$ = s$ + MID$(form$, 2)
END FUNCTION

SUB words (s$)
    COLOR _RGB32(170, 180, 192)
    _PRINTSTRING (10, uiY), s$
    uiY = uiY + 20
END SUB

SUB shapesPage
    DIM AS LONG i, shown, y, n
    DIM s$
    IF button&(8, uiY, 84, "+ Hill", 0) THEN newShape PH_HILL, 30, 12
    IF button&(98, uiY, 84, "+ Hollow", 0) THEN newShape PH_HILL, 30, -8
    IF button&(188, uiY, 84, "+ Plateau", 0) THEN newShape PH_PLATEAU, 40, 4
    IF button&(8, uiY + 27, 84, "+ Lake", 0) THEN newShape PH_LAKE, 35, 3
    IF button&(98, uiY + 27, 84, "+ River", 0) THEN newShape PH_RIVER, 4, 2.5
    IF button&(188, uiY + 27, 84, "+ Road", 0) THEN newShape PH_ROAD, 3, 0
    uiY = uiY + 62
    'the list, newest first
    y = uiY
    IF mx < PANEL AND my > y AND my < y + 164 THEN listTop = _CLAMP(listTop + wheel, 0, _MAX(phShapes - 9, 0))
    LINE (8, y - 2)-(PANEL - 9, y + 164), _RGBA32(0, 0, 0, 90), BF
    FOR i = phShapes - 1 TO 0 STEP -1
        n = n + 1
        IF n <= listTop OR shown > 8 THEN _CONTINUE
        s$ = kindName$(phShape(i).kind): IF phShape(i).h < 0 THEN s$ = "hollow"
        IF phShape(i).kind = PH_PAINT THEN s$ = "paint: " + paintName$(phShape(i).h)
        IF phShape(i).kind >= PH_ROAD THEN s$ = s$ + "," + STR$(phShape(i).count) + " points"
        IF i = chosen THEN LINE (9, y + shown * 18)-(PANEL - 10, y + shown * 18 + 17), _RGBA32(196, 140, 40, 200), BF
        COLOR _RGB32(230): _PRINTSTRING (14, y + shown * 18 + 1), LTRIM$(STR$(i + 1)) + " " + s$
        IF click AND mx > 8 AND mx < PANEL - 8 AND my >= y + shown * 18 AND my < y + shown * 18 + 18 THEN chosen = i: click = 0
        shown = shown + 1
    NEXT
    uiY = y + 176
    IF chosen < 0 OR chosen >= phShapes THEN chosen = -1: words "Choose one here or in the view.": EXIT SUB
    n = 0
    SELECT CASE phShape(chosen).kind
        CASE PH_HILL
            n = slider&("Radius", phShape(chosen).r, 5, 200, "0 m", -1)
            n = n OR slider&("Height, below 0 a hollow", phShape(chosen).h, -60, 100, "1 m", -1)
        CASE PH_PLATEAU
            n = slider&("Radius", phShape(chosen).r, 5, 200, "0 m", -1)
            n = n OR slider&("Above the ground", phShape(chosen).h, -30, 60, "1 m", -1)
        CASE PH_LAKE
            n = slider&("Radius", phShape(chosen).r, 5, 200, "0 m", -1)
            n = n OR slider&("Depth", phShape(chosen).h, .5, 30, "1 m", -1)
        CASE PH_ROAD, PH_RIVER, PH_PAINT
            n = slider&("Half width", phShape(chosen).r, .5, 30, "1 m", -1)
            IF phShape(chosen).kind = PH_RIVER THEN n = n OR slider&("Depth", phShape(chosen).h, .5, 15, "1 m", -1)
            IF phShape(chosen).kind <> PH_PAINT THEN
                IF button&(8, uiY, 128, "Add a point", 0) THEN remember: addToLine: n = -1
                IF button&(144, uiY, 128, "Drop a point", 0) AND phShape(chosen).count > 2 THEN remember: phDropPoint chosen: n = -1
                uiY = uiY + 28
            END IF
    END SELECT
    IF n THEN phShapeChanged chosen: plantsMoved = -1
    IF button&(8, uiY, PANEL - 16, "Remove it (Del)", 0) THEN removeChosen
END SUB

SUB addToLine 'on from its last two points
    DIM AS LONG a, b
    DIM AS SINGLE x, y
    b = phShape(chosen).first + phShape(chosen).count - 1: a = b - 1
    x = phPoint(b).x * 2 - phPoint(a).x: y = phPoint(b).y * 2 - phPoint(a).y
    phAddPoint chosen, _CLAMP(x, -250, 250), _CLAMP(y, -250, 250)
END SUB

SUB paintPage
    DIM AS LONG i
    words "Drag over the ground:"
    FOR i = 1 TO 6
        IF button&(8 + ((i - 1) MOD 2) * 134, uiY + ((i - 1) \ 2) * 27, 130, paintName$(i), material = i) THEN material = i
    NEXT
    uiY = uiY + 82
    IF button&(8, uiY, PANEL - 16, "take paint away", material = 0) THEN material = 0
    uiY = uiY + 34
    IF slider&("Brush (mouse wheel)", brush, .5, 30, "1 m", 0) THEN dragging = 0
    words "Nothing grows on dirt, rock,"
    words "gravel, sand and snow."
END SUB

SUB plantsPage
    DIM AS LONG i, n
    words "Click or drag over the ground,"
    words "with Ctrl to take away:"
    FOR i = 0 TO 5
        IF button&(8 + (i MOD 2) * 134, uiY + (i \ 2) * 27, 130, plantName$(i), stamp = i) THEN stamp = i
    NEXT
    uiY = uiY + 90
    n = slider&("Size", stampSize, .3, 3, "2", 0)
    n = slider&("Brush (mouse wheel)", brush, .5, 30, "1 m", 0)
    uiY = uiY + 8
    words "Growing by themselves, for each"
    words "100 x 100 metres:"
    n = slider&("Leafy trees", trees, 0, 40, "0", -1)
    n = n OR slider&("Firs", firs, 0, 40, "0", -1)
    n = n OR slider&("Rocks", stones, 0, 40, "0", -1)
    IF n THEN plantsMoved = -1
    words numberText$(ph.things, "0") + " triangles and balls"
END SUB

SUB worldPage
    DIM n AS LONG
    n = slider&("Hills' height", land.height, 0, 100, "0 m", -1)
    n = n OR slider&("From hill to hill", land.size, 60, 600, "0 m", -1)
    IF button&(8, uiY, PANEL - 16, "Other hills", 0) THEN remember: land.seed = land.seed + 1: n = -1
    uiY = uiY + 34
    IF button&(8, uiY, PANEL - 16, "Sea", land.seaOn) THEN remember: land.seaOn = NOT land.seaOn: n = -1
    uiY = uiY + 28
    IF land.seaOn THEN n = n OR slider&("Its level", land.sea, -30, 30, "1 m", -1)
    IF n THEN phTerrain: plantsMoved = -1
    uiY = uiY + 10
    IF button&(8, uiY, 84, "Save (F5)", 0) THEN saveWorld
    IF button&(98, uiY, 84, "Open (F9)", 0) THEN openWorld ""
    IF button&(188, uiY, 84, "Empty", 0) THEN remember: worldFrom "": plantsMoved = -1
END SUB

SUB weatherPage
    DIM AS LONG n
    DIM snows AS LONG
    IF slider&("Season: " + seasonName$, ph.season, 0, 3.99, "2", 0) THEN yearGoes = 0
    IF button&(8, uiY, PANEL - 16, "The year goes by", yearGoes) THEN yearGoes = NOT yearGoes
    uiY = uiY + 28
    n = slider&("Each season takes", yearSpeed, 10, 300, "0 s", 0)
    snows = phWarmth(ph.season) - land.colder * ph.z < 1.2
    IF button&(8, uiY, 84, "Clear", ph.weather < .3) THEN ph.weather = 0: weatherChanges = 0
    IF button&(98, uiY, 84, "Overcast", ph.weather >= .3 AND ph.weather < .6) THEN ph.weather = .45: weatherChanges = 0
    IF button&(188, uiY, 84, MID$("RainSnow", 1 - 4 * snows, 4), ph.weather >= .6) THEN ph.weather = 1: weatherChanges = 0
    uiY = uiY + 28
    IF button&(8, uiY, PANEL - 16, "It changes by itself", weatherChanges) THEN weatherChanges = NOT weatherChanges
    uiY = uiY + 34
    n = slider&("Hour", ph.hour, 0, 23.99, "1", 0)
    n = slider&("Wind", ph.wind, 0, 25, "0 m/s", 0)
    n = slider&("Wind blows toward", ph.windYaw, 0, 360, "0", 0)
    n = slider&("Snow until all is white", ph.snowTime, 5, 200, "0 s", 0)
    IF button&(8, uiY, PANEL - 16, "Skip a minute of this weather", 0) THEN phLandWait 60
    uiY = uiY + 32
    words numberText$(phWarmth(ph.season) - land.colder * ph.z, "0") + " degrees here"
    words "snow" + STR$(CLNG(land.snow * 100)) + "%  wet" + STR$(CLNG(land.wet * 100)) + "%  ice" + STR$(CLNG(land.ice * 100)) + "%"
END SUB

'=== Marks in the view ==========================================================

SUB marks
    DIM AS LONG s, h, i
    DIM AS SINGLE x, y, z, sx, sy, r, tx, ty
    DIM c AS _UNSIGNED LONG
    SELECT CASE page
        CASE 0
            FOR s = 0 TO phShapes - 1
                IF phShape(s).kind = PH_PAINT AND s <> chosen THEN _CONTINUE
                c = _RGBA32(255, 215, 70, 200): IF s = chosen THEN c = _RGB32(255, 215, 50)
                IF s = chosen THEN
                    IF phShape(s).kind <= PH_LAKE THEN ring phShape(s).x, phShape(s).y, phShape(s).r, c
                    FOR i = phShape(s).first TO phShape(s).first + phShape(s).count - 2
                        groundLine phPoint(i).x, phPoint(i).y, phPoint(i + 1).x, phPoint(i + 1).y, c
                    NEXT
                END IF
                IF phShape(s).kind = PH_PAINT THEN _CONTINUE
                FOR h = TOP TO phShape(s).count - 1
                    IF h < 0 AND phShape(s).kind >= PH_ROAD THEN _CONTINUE
                    IF h < MIDDLE AND s <> chosen THEN _CONTINUE
                    handleAt s, h, x, y, z
                    IF onScreen&(x, y, z, sx, sy) THEN
                        IF h = TOP THEN
                            handleAt s, MIDDLE, x, y, z
                            IF onScreen&(x, y, z, tx, ty) THEN LINE (sx, sy)-(tx, ty), c
                            LINE (sx - 5, sy + 4)-(sx, sy - 5), c: LINE -(sx + 5, sy + 4), c: LINE -(sx - 5, sy + 4), c
                        ELSE
                            LINE (sx - 5, sy - 5)-(sx + 5, sy + 5), c, B
                            IF s = chosen THEN LINE (sx - 4, sy - 4)-(sx + 4, sy + 4), _RGBA32(255, 215, 50, 110), BF
                        END IF
                    END IF
                NEXT
            NEXT
        CASE 1, 2
            IF mx < PANEL THEN EXIT SUB
            IF underMouse&(x, y, z, -1) THEN
                c = _RGB32(255, 215, 50): IF page = 2 AND ctrl& THEN c = _RGB32(255, 90, 70)
                r = brush: IF page = 2 AND stamp >= HOUSE AND ctrl& = 0 THEN r = 3
                ring x, y, r, c
            END IF
    END SELECT
END SUB

SUB ring (x AS SINGLE, y AS SINGLE, r AS SINGLE, c AS _UNSIGNED LONG)
    DIM i AS LONG
    FOR i = 0 TO 47
        groundLine x + COS(i * .1308997) * r, y + SIN(i * .1308997) * r, x + COS((i + 1) * .1308997) * r, y + SIN((i + 1) * .1308997) * r, c
    NEXT
END SUB

SUB groundLine (x1 AS SINGLE, y1 AS SINGLE, x2 AS SINGLE, y2 AS SINGLE, c AS _UNSIGNED LONG)
    DIM AS SINGLE x, y, ax, ay, bx, by, f
    DIM AS LONG i, n, was, seen
    n = 1 + INT(SQR((x2 - x1) ^ 2 + (y2 - y1) ^ 2) / 4)
    FOR i = 0 TO n
        f = i / n: x = x1 + (x2 - x1) * f: y = y1 + (y2 - y1) * f
        seen = onScreen&(x, y, phHeight(x, y) + .3, bx, by)
        IF seen AND was THEN LINE (ax, ay)-(bx, by), c
        ax = bx: ay = by: was = seen
    NEXT
END SUB

'=== Worlds as text: for files, and for undo ====================================

FUNCTION worldText$
    DIM AS LONG i, k
    DIM t$, n$
    n$ = CHR$(10)
    t$ = "terrain" + num$(land.height) + num$(land.size) + num$(land.seed) + num$(land.seaOn) + num$(land.sea) + n$
    t$ = t$ + "grow" + num$(trees) + num$(firs) + num$(stones) + n$
    FOR i = 0 TO phShapes - 1
        t$ = t$ + "shape" + num$(phShape(i).kind) + num$(phShape(i).x) + num$(phShape(i).y) + num$(phShape(i).r) + num$(phShape(i).h)
        FOR k = phShape(i).first TO phShape(i).first + phShape(i).count - 1
            t$ = t$ + num$(phPoint(k).x) + num$(phPoint(k).y)
        NEXT
        t$ = t$ + n$
    NEXT
    FOR i = 0 TO plants - 1
        t$ = t$ + "put" + num$(plant(i).what) + num$(plant(i).x) + num$(plant(i).y) + num$(plant(i).turned) + num$(plant(i).size) + n$
    NEXT
    worldText$ = t$
END FUNCTION

FUNCTION num$ (v AS SINGLE)
    num$ = " " + LTRIM$(STR$(CLNG(v * 100) / 100))
END FUNCTION

SUB worldFrom (t$)
    DIM AS LONG at, e, n, i, s
    DIM l$, word$, v(4000) AS SINGLE
    phShapes = 0: phPoints = 0: plants = 0: chosen = -1: dragging = 0
    trees = 0: firs = 0: stones = 0
    at = 1
    DO WHILE at <= LEN(t$)
        e = INSTR(at, t$, CHR$(10)): IF e = 0 THEN e = LEN(t$) + 1
        l$ = _TRIM$(MID$(t$, at, e - at)) + " ": at = e + 1
        IF RIGHT$(l$, 2) = CHR$(13) + " " THEN l$ = LEFT$(l$, LEN(l$) - 2) + " "
        i = INSTR(l$, " "): word$ = LEFT$(l$, i - 1): n = 0
        DO
            e = INSTR(i + 1, l$, " "): IF e = 0 OR n > 3999 THEN EXIT DO
            v(n) = VAL(MID$(l$, i + 1, e - i - 1)): n = n + 1: i = e
        LOOP
        SELECT CASE word$
            CASE "terrain": IF n >= 5 THEN land.height = v(0): land.size = v(1): land.seed = v(2): land.seaOn = v(3): land.sea = v(4)
            CASE "grow": IF n >= 3 THEN trees = v(0): firs = v(1): stones = v(2)
            CASE "shape"
                IF n >= 5 AND v(0) >= PH_HILL AND v(0) <= PH_PAINT THEN
                    s = phAddShape&(v(0), v(1), v(2), v(3), v(4))
                    FOR i = 5 TO n - 2 STEP 2: phAddPoint s, v(i), v(i + 1): NEXT
                END IF
            CASE "put": IF n >= 5 AND v(0) >= 0 AND v(0) <= CAMPFIRE THEN addPlant v(0), v(1), v(2), v(3), v(4)
        END SELECT
    LOOP
    phTerrain
    putPlants
END SUB

SUB remember
    DIM i AS LONG
    IF undos > 40 THEN
        FOR i = 0 TO 39: undo$(i) = undo$(i + 1): NEXT
        undos = 40
    END IF
    undo$(undos) = worldText$: undos = undos + 1: redos = 0
END SUB

SUB goBack
    IF undos = 0 THEN status$ = "nothing to undo": EXIT SUB
    IF redos <= 40 THEN redo$(redos) = worldText$: redos = redos + 1
    undos = undos - 1: worldFrom undo$(undos): status$ = "undone"
END SUB

SUB goForward
    IF redos = 0 THEN status$ = "nothing to redo": EXIT SUB
    IF undos <= 40 THEN undo$(undos) = worldText$: undos = undos + 1
    redos = redos - 1: worldFrom redo$(redos): status$ = "done again"
END SUB

SUB saveWorld
    DIM f$
    f$ = _SAVEFILEDIALOG$("Save the world", "my.world", "*.world", "Worlds")
    IF LEN(f$) = 0 THEN EXIT SUB
    IF INSTR(_INSTRREV(f$, ".") + 1, LCASE$(f$), "world") = 0 THEN f$ = f$ + ".world"
    _WRITEFILE f$, worldText$
    status$ = "saved"
END SUB

SUB openWorld (name$)
    DIM f$
    f$ = name$
    IF LEN(f$) = 0 THEN f$ = _OPENFILEDIALOG$("Open a world", "", "*.world", "Worlds")
    IF LEN(f$) = 0 THEN EXIT SUB
    IF _FILEEXISTS(f$) = 0 THEN status$ = "can't find it": IF phLandOn THEN EXIT SUB ELSE firstWorld: EXIT SUB
    IF phLandOn THEN remember
    worldFrom _READFILE$(f$)
    status$ = "opened"
END SUB

'A valley with a village at a lake.
SUB firstWorld
    DIM t$, n$
    n$ = CHR$(10)
    t$ = "terrain 30 220 7 0 -6" + n$ + "grow 7 6 3" + n$
    t$ = t$ + "shape 1 90 110 80 30" + n$ + "shape 1 -150 90 60 18" + n$
    t$ = t$ + "shape 3 -30 40 44 4" + n$
    t$ = t$ + "shape 2 38 -8 34 2.5" + n$
    t$ = t$ + "shape 5 0 0 4 2.5 -70 28 -100 -10 -96 -70 -120 -140 -110 -250" + n$
    t$ = t$ + "shape 4 0 0 2.4 0 -10 -130 6 -70 30 -28 38 6 70 40 120 60 200 40" + n$
    t$ = t$ + "put 3 24 -14 80 1" + n$ + "put 3 50 -22 280 1" + n$ + "put 3 27 12 100 1.1" + n$ + "put 3 54 6 262 .95" + n$
    t$ = t$ + "put 4 33 -20 0 1" + n$ + "put 4 41 0 0 1" + n$ + "put 5 6 -8 0 1.2" + n$
    t$ = t$ + "put 0 14 -20 40 1.3" + n$ + "put 0 60 -8 10 1.2" + n$ + "put 1 18 22 0 1.2" + n$
    worldFrom t$
END SUB

SUB _GL
    phDraw
END SUB

'$INCLUDE:'terrain.bm'
