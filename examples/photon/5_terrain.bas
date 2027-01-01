'Make a landscape with the mouse, then switch on the weather cycle with C and watch the seasons go over it.
'
'It works like the World Builder of BASV: hills, lakes, roads and rivers are shapes laid over the ground, which can be
'moved and changed at any time. Paint goes on top, and trees and houses stand on it wherever it goes.
'Rain, snow, leaves and ice gather where they would: snow on hills first and not below roofs, leaves below trees.
'On the page Life are robots which guard a place, carts, doors with their keys, and lifts. L lets them live.
'The fence wizard on the page Place draws fences, walls, hedges and rows of trees from point to point.
'M opens the material editor: click anything to change what it's made of.
'
'Start it with the name of a saved world to open that. 6_walk.bas walks around in them.
OPTION _EXPLICIT
'$INCLUDE:'worlds.bi'

CONST WIDE = 1280, HIGH = 720, PANEL = 280
CONST MIDDLE = -1, RIM = -2, TOP = -3 'handles of a shape. The points of a road or a river have their numbers
DIM SHARED AS LONG fence, drawing, fenceTab, escaped 'drawing: clicks add points to the fence
DIM SHARED AS LONG page, chosen, handle, dragging, material, stamp, hidden, walking, stroke, being, bringing, alive, walled
DIM SHARED AS SINGLE brush, stampSize, lastX, lastY, listTop
DIM SHARED AS LONG stuff, stuffs, stuffTop, stuffTab, stuffBelow, stuffOrder(255), shownAs, shownBig, shownSmall 'on the page Materials
DIM SHARED AS SINGLE shownYaw, shownPitch, shownBright
DIM SHARED shownState$, stuffSeen AS DOUBLE
DIM SHARED AS LONG mx, my, oldMx, oldMy, mouse, mouse2, click, wheel, uiY, undos, redos
DIM SHARED hot$, status$, undo$(40), redo$(40), kindName$(6), paintName$(6), plantName$(6), beingName$(4), fenceName$(4), lookName$(11)
DIM k AS LONG, i AS LONG
DIM nobody AS phYouType, now AS DOUBLE, last AS DOUBLE

FOR i = 1 TO 6: READ kindName$(i): NEXT
FOR i = 0 TO 6: READ paintName$(i): NEXT
FOR i = 0 TO 6: READ plantName$(i): NEXT
FOR i = 0 TO 4: READ beingName$(i): NEXT
FOR i = 0 TO 4: READ fenceName$(i): NEXT
FOR i = 0 TO 11: READ lookName$(i): NEXT
DATA hill,plateau,lake,road,river,paint
DATA take away,grass,dirt,rock,gravel,sand,snow
DATA leafy tree,fir,rock,house,lantern,campfire,wall
DATA robot,cart,door,key,lift
DATA wooden,chain,wall,hedge,trees
DATA none,wood,iron,stone,bush,leafy tree,fir,rock,lantern,wood,wire,stone

SCREEN _NEWIMAGE(WIDE, HIGH, 32)
_TITLE "Photon: terrain"
_GLRENDER _BEHIND
_PRINTMODE _KEEPBACKGROUND

brush = 4: stampSize = 1: material = PH_DIRT: chosen = -1: being = -1: bringing = -1: fence = -1
makeKits
listStuff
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
    now = TIMER(.001): phLifeStep _CLAMP(now - last, 0, .1), nobody, alive: last = now
    CLS , 0
    IF hidden = 0 THEN controls
    IF mx >= PANEL OR hidden OR dragging THEN edit
    IF plantsMoved THEN
        IF mouse = 0 OR TIMER(.001) - plantsAt > plantsTook * 5 THEN putPlants
    END IF
    IF hidden = 0 THEN marks
    _DISPLAY
LOOP WHILE goesOn&
SYSTEM

FUNCTION goesOn& 'Esc ends the program, but while a fence is drawn only that
    goesOn& = phRunning
    IF _KEYDOWN(27) THEN
        IF drawing THEN fenceDone: escaped = -1
        IF escaped AND LEN(phError$) = 0 THEN goesOn& = -1
    ELSE
        escaped = 0
    END IF
END FUNCTION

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
        CASE 13: IF drawing THEN fenceDone 'Enter
        CASE 15104: hidden = NOT hidden 'F1
        CASE 16128: saveWorld 'F5
        CASE 17152: openWorld "" 'F9
        CASE ASC("g"), ASC("G"): walking = NOT walking
        CASE ASC("c"), ASC("C"): switchCycle
        CASE ASC("l"), ASC("L"): alive = NOT alive
        CASE ASC("m"), ASC("M"): IF page = 7 THEN toPage 2 ELSE toPage 7
        CASE ASC("p"), ASC("P"): phSavePicture "terrain.png": status$ = "saved terrain.png"
        CASE 32: IF ph.mode = PH_RT THEN ph.mode = PH_PT ELSE ph.mode = PH_RT
    END SELECT
END SUB

'Where the ray through the mouse meets the ground. before: see phPick&.
FUNCTION underMouse& (x AS SINGLE, y AS SINGLE, z AS SINGLE, before AS LONG)
    DIM AS SINGLE dx, dy, dz
    mouseRay dx, dy, dz
    x = ph.x: y = ph.y: z = ph.z
    underMouse& = phPick&(x, y, z, dx, dy, dz, before)
END FUNCTION

SUB mouseRay (dx AS SINGLE, dy AS SINGLE, dz AS SINGLE) 'which way it points from the camera
    DIM AS SINGLE u, v, s, c, sp, cp, l
    v = TAN(_D2R(ph.fov) / 2): u = v * WIDE / HIGH * (mx / WIDE * 2 - 1): v = v * (1 - my / HIGH * 2)
    s = SIN(_D2R(ph.yaw)): c = COS(_D2R(ph.yaw)): sp = SIN(_D2R(ph.pitch)): cp = COS(_D2R(ph.pitch))
    dx = s * cp + c * u - s * sp * v: dy = c * cp - s * u - c * sp * v: dz = sp + cp * v
    l = SQR(dx * dx + dy * dy + dz * dz)
    dx = dx / l: dy = dy / l: dz = dz / l
END SUB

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
    IF page = 3 THEN editLife
    IF page = 6 THEN editFence
    IF page = 7 AND click THEN pickStuff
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
    IF page = 3 THEN removeBeing: EXIT SUB
    IF page = 6 THEN removeFence: EXIT SUB
    IF page = 7 THEN EXIT SUB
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
    DIM AS SINGLE x, y, z, a, d, l
    DIM AS LONG i, k, alone, blocked
    IF mouse = 0 THEN
        'a click without dragging makes one piece of wall, across the view
        IF dragging AND walled = 1 THEN addPlant WALL, lastX + COS(_D2R(ph.yaw)) * 2 * stampSize, lastY - SIN(_D2R(ph.yaw)) * 2 * stampSize, ph.yaw, stampSize
        dragging = 0: walled = 0: EXIT SUB
    END IF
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
    IF stamp = WALL THEN 'follows the mouse, piece by piece
        IF click THEN walled = 1: a = 0: wallEnd x, y, a, 1.5: lastX = x: lastY = y: EXIT SUB
        l = 4 * stampSize
        FOR i = 1 TO 20
            d = SQR((x - lastX) ^ 2 + (y - lastY) ^ 2): IF d < l THEN EXIT SUB
            x = lastX + (x - lastX) / d * l: y = lastY + (y - lastY) / d * l
            addPlant WALL, (x + lastX) / 2, (y + lastY) / 2, _R2D(_ATAN2(lastY - y, x - lastX)), stampSize
            lastX = x: lastY = y: walled = 2
            IF underMouse&(x, y, z, -1) = 0 THEN EXIT SUB
        NEXT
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

'The end of a wall, a gate or another fence which is nearer than r: x and y go there, and a becomes the way it leads on,
'turned as ph.yaw is. Then they fit to each other.
SUB wallEnd (x AS SINGLE, y AS SINGLE, a AS SINGLE, r AS SINGLE)
    DIM AS LONG i, k
    DIM AS SINGLE ex, ey, l, d, best, turned, x0, y0, x1, y1, x2, y2
    best = r: x0 = x: y0 = y
    FOR i = 0 TO plants + phBeings - 1
        IF i < plants THEN
            IF plant(i).what <> WALL THEN _CONTINUE
            ex = plant(i).x: ey = plant(i).y: turned = plant(i).turned: l = 2 * plant(i).size
        ELSE
            IF phBeing(i - plants).kind <> PH_DOOR THEN _CONTINUE
            ex = phBeing(i - plants).x: ey = phBeing(i - plants).y: turned = phBeing(i - plants).turned: l = phBeing(i - plants).size
        END IF
        FOR k = -1 TO 1 STEP 2
            d = SQR((ex + COS(_D2R(turned)) * l * k - x0) ^ 2 + (ey - SIN(_D2R(turned)) * l * k - y0) ^ 2)
            IF d < best THEN best = d: x = ex + COS(_D2R(turned)) * l * k: y = ey - SIN(_D2R(turned)) * l * k: a = turned + 90 * k
        NEXT
    NEXT
    FOR i = 0 TO phFences - 1
        IF phFence(i).closed OR phFence(i).points < 2 OR (i = fence AND page = 6) THEN _CONTINUE
        phFenceStretch i, 0, x2, y2, x1, y1
        d = SQR((x2 - x0) ^ 2 + (y2 - y0) ^ 2): IF d < best THEN best = d: x = x2: y = y2: a = _R2D(_ATAN2(x2 - x1, y2 - y1))
        phFenceStretch i, phFence(i).points - 2, x1, y1, x2, y2
        d = SQR((x2 - x0) ^ 2 + (y2 - y0) ^ 2): IF d < best THEN best = d: x = x2: y = y2: a = _R2D(_ATAN2(x2 - x1, y2 - y1))
    NEXT
END SUB

'=== Robots, carts, doors, keys and lifts =======================================

'Where the handle of being i is: h = MIDDLE, or a point of its way.
SUB lifeHandleAt (i AS LONG, h AS LONG, x AS SINGLE, y AS SINGLE, z AS SINGLE)
    x = phBeing(i).x: y = phBeing(i).y
    IF h >= 0 THEN x = phWayX(i * PH_WAY + h): y = phWayY(i * PH_WAY + h)
    z = phHeight(x, y) + .3
END SUB

SUB editLife
    DIM AS LONG i, h, best
    DIM AS SINGLE x, y, z, sx, sy, d, near, a
    IF mouse = 0 THEN
        IF dragging AND being >= 0 AND handle = MIDDLE THEN IF phBeing(being).kind = PH_DOOR THEN plantsMoved = -1
        dragging = 0
    END IF
    IF click AND bringing >= 0 THEN 'a new one
        IF underMouse&(x, y, z, -1) = 0 THEN EXIT SUB
        FOR i = 0 TO phBeings - 1: h = h - (phBeing(i).kind = PH_ROBOT): NEXT
        IF bringing = PH_ROBOT AND h >= PH_ROBOTS THEN bringing = -1: status$ = "no more than" + STR$(PH_ROBOTS) + " robots": EXIT SUB
        remember
        a = ph.yaw + 180
        IF bringing = PH_CART THEN a = ph.yaw
        IF bringing = PH_DOOR THEN 'next to a wall it goes on with it
            d = 1E9: wallEnd x, y, d, 2.5
            IF d < 1E8 THEN x = x + SIN(_D2R(d)): y = y + COS(_D2R(d)): a = d - 90
        END IF
        being = phAddBeing&(bringing, x, y, a - INT(a / 360) * 360, 1)
        bringing = -1: plantsMoved = -1
        EXIT SUB
    END IF
    IF click THEN
        near = 15: best = -1
        FOR i = 0 TO phBeings - 1
            FOR h = MIDDLE TO phBeing(i).points - 1
                IF h >= 0 AND i <> being THEN _CONTINUE
                lifeHandleAt i, h, x, y, z
                IF onScreen&(x, y, z, sx, sy) THEN
                    d = SQR((sx - mx) ^ 2 + (sy - my) ^ 2): IF i = being THEN d = d - 4
                    IF d < near THEN near = d: best = i: handle = h
                END IF
            NEXT
        NEXT
        IF best >= 0 THEN being = best: dragging = -1: remember
    END IF
    IF dragging = 0 OR being < 0 OR (mx = oldMx AND my = oldMy) THEN EXIT SUB
    IF underMouse&(x, y, z, -1) = 0 THEN EXIT SUB
    IF handle >= 0 THEN phWayX(being * PH_WAY + handle) = x: phWayY(being * PH_WAY + handle) = y ELSE phBeing(being).x = x: phBeing(being).y = y
    phLifeReset being
END SUB

SUB removeBeing
    IF being < 0 OR being >= phBeings THEN EXIT SUB
    remember
    phRemoveBeing being
    being = -1: plantsMoved = -1
END SUB

SUB lifePage
    DIM AS LONG i, n, kind
    DIM x AS SINGLE, y AS SINGLE
    words "Press one, then click where it"
    words "should be:"
    FOR i = 0 TO 4
        IF button&(8 + (i MOD 3) * 90, uiY + (i \ 3) * 27, 84, beingName$(i), bringing = i) THEN bringing = i: being = -1
    NEXT
    IF button&(188, uiY + 27, 84, "wildlife", phWild) THEN phWild = NOT phWild: phLifeNew = -1: plantsMoved = -1
    uiY = uiY + 62
    IF button&(8, uiY, PANEL - 16, "Let them live (L)", alive) THEN alive = NOT alive
    uiY = uiY + 34
    IF being >= phBeings THEN being = -1
    IF being < 0 THEN
        IF bringing < 0 AND phBeings > 0 THEN words "Or click on the mark of one in": words "the view, to move or change it."
        EXIT SUB
    END IF
    kind = phBeing(being).kind
    words "This " + beingName$(kind) + ":"
    SELECT CASE kind
        CASE PH_ROBOT
            n = slider&("Sees you from", phBeing(being).a, 0, 40, "0 m", -1)
            n = slider&("Runs", phBeing(being).b, 1, 8, "1 m/s", -1)
            n = slider&("Knocked out for, 0 for good", phBeing(being).c, 0, 120, "0 s", -1)
        CASE PH_CART
            n = slider&("Drives", phBeing(being).a, 2, 25, "0 m/s", -1)
        CASE PH_DOOR, PH_KEY
            IF kind = PH_DOOR THEN words "opens" ELSE words "is the"
            i = 0: IF kind = PH_KEY THEN i = 1
            FOR i = i TO 4
                x = 8 + (i MOD 3) * 90: y = uiY + (i \ 3) * 27
                IF i = 0 THEN
                    IF button&(x, y, 84, "to all", phBeing(being).a = 0) THEN remember: phBeing(being).a = 0: n = -1
                ELSEIF button&(x, y, 84, phKeyName$(i) + " key", phBeing(being).a = i) THEN
                    remember: phBeing(being).a = i: n = -1
                END IF
            NEXT
            uiY = uiY + 62
            IF n THEN phLifeNew = -1: plantsMoved = -1
        CASE PH_LIFT
            n = slider&("Goes up", phBeing(being).a, 0, 40, "1 m", -1)
            n = slider&("On its way for", phBeing(being).b, .5, 30, "1 s", -1)
            n = slider&("Waits", phBeing(being).c, 0, 30, "1 s", -1)
    END SELECT
    IF kind <> PH_KEY THEN
        IF slider&("Turned", phBeing(being).turned, 0, 360, "0", -1) THEN phLifeReset being: IF kind = PH_DOOR THEN plantsMoved = -1
    END IF
    IF slider&("Size", phBeing(being).size, .5, 3, "2", -1) THEN phLifeReset being: phLifeNew = -1: plantsMoved = -1
    IF kind = PH_ROBOT OR kind = PH_CART OR kind = PH_LIFT THEN
        i = PH_WAY: IF kind = PH_LIFT THEN i = 1
        IF button&(8, uiY, 128, "Add to its way", 0) AND phBeing(being).points < i THEN remember: addToWay: phLifeReset being
        IF button&(144, uiY, 128, "Drop a point", 0) AND phBeing(being).points > 0 THEN remember: phBeing(being).points = phBeing(being).points - 1: phLifeReset being
        uiY = uiY + 28
    END IF
    IF button&(8, uiY, PANEL - 16, "Remove it (Del)", 0) THEN removeBeing
END SUB

SUB addToWay 'on from its last points
    DIM AS LONG n, k
    DIM AS SINGLE x, y, dx, dy, l
    n = phBeing(being).points: k = being * PH_WAY + n - 1
    x = phBeing(being).x: y = phBeing(being).y
    dx = SIN(_D2R(phBeing(being).turned)): dy = COS(_D2R(phBeing(being).turned))
    IF n = 1 THEN dx = phWayX(k) - x: dy = phWayY(k) - y
    IF n > 1 THEN dx = phWayX(k) - phWayX(k - 1): dy = phWayY(k) - phWayY(k - 1)
    IF n THEN x = phWayX(k): y = phWayY(k)
    l = _MAX(SQR(dx * dx + dy * dy), .01)
    IF phBeing(being).kind = PH_CART AND n > 1 THEN 'a cart goes round, so around the bend
        k = dx: dx = dx * .3 + dy: dy = dy * .3 - k: l = _MAX(SQR(dx * dx + dy * dy), .01)
    END IF
    phAddWay being, _CLAMP(x + dx / l * 12, -250, 250), _CLAMP(y + dy / l * 12, -250, 250)
END SUB

'=== The fence wizard ============================================================

SUB editFence
    DIM AS LONG i, k, n, was
    DIM AS SINGLE x, y, z, sx, sy, tx, ty, d, near, u, a
    IF mouse = 0 THEN dragging = 0
    IF click AND drawing THEN 'the next point
        IF underMouse&(x, y, z, -1) = 0 THEN EXIT SUB
        IF fence >= 0 THEN
            n = phFence(fence).points
            IF n > 1 THEN IF overPoint&(n - 1) THEN fenceDone: EXIT SUB
            IF n > 2 THEN IF overPoint&(0) THEN remember: phFence(fence).closed = -1: plantsMoved = -1: fenceDone: EXIT SUB
        END IF
        remember
        IF fence < 0 THEN fence = phAddFence&(drawing - 1)
        wallEnd x, y, a, 1.2
        phAddFencePoint fence, x, y
        plantsMoved = -1
        status$ = "Enter or its last point ends it"
        IF phFence(fence).points = PH_FENCE_POINTS THEN fenceDone: status$ = "no more than" + STR$(PH_FENCE_POINTS) + " points"
        EXIT SUB
    END IF
    IF click THEN 'one of its points, or another fence
        near = 15
        IF fence >= 0 THEN
            FOR i = 0 TO phFence(fence).points - 1
                IF pointAt&(i, sx, sy) THEN
                    d = SQR((sx - mx) ^ 2 + (sy - my) ^ 2): IF overPoint&(i) THEN d = _MIN(d, 10)
                    IF d < near THEN near = d: handle = i: dragging = -1
                END IF
            NEXT
        END IF
        IF dragging THEN remember: EXIT SUB
        was = fence: fence = -1: near = 12
        FOR i = 0 TO phFences - 1
            FOR k = 0 TO phFenceStretches&(i) - 1
                phFenceStretch i, k, x, y, tx, ty
                n = 1 + INT(SQR((tx - x) ^ 2 + (ty - y) ^ 2) / 1.5)
                FOR n = n TO 0 STEP -1
                    u = n / (1 + INT(SQR((tx - x) ^ 2 + (ty - y) ^ 2) / 1.5))
                    IF onScreen&(x + (tx - x) * u, y + (ty - y) * u, phHeight(x + (tx - x) * u, y + (ty - y) * u) + phFence(i).tall / 2, sx, sy) THEN
                        d = SQR((sx - mx) ^ 2 + (sy - my) ^ 2): IF d < near THEN near = d: fence = i
                    END IF
                NEXT
            NEXT
        NEXT
        IF fence < 0 THEN fence = was
    END IF
    IF dragging = 0 OR fence < 0 OR (mx = oldMx AND my = oldMy) THEN EXIT SUB
    IF underMouse&(x, y, z, -1) = 0 THEN EXIT SUB
    wallEnd x, y, a, 1.2
    phFenceX(fence * PH_FENCE_POINTS + handle) = x: phFenceY(fence * PH_FENCE_POINTS + handle) = y
    plantsMoved = -1
END SUB

'Where point i of the fence is in the window.
FUNCTION pointAt& (i AS LONG, sx AS SINGLE, sy AS SINGLE)
    DIM k AS LONG
    k = fence * PH_FENCE_POINTS + i
    pointAt& = onScreen&(phFenceX(k), phFenceY(k), phHeight(phFenceX(k), phFenceY(k)) + .3, sx, sy)
END FUNCTION

FUNCTION overPoint& (i AS LONG) 'is the mouse on its mark, or on the ground below it?
    DIM AS LONG k
    DIM AS SINGLE sx, sy, gx, gy
    k = fence * PH_FENCE_POINTS + i
    IF pointAt&(i, sx, sy) = 0 THEN EXIT FUNCTION
    IF onScreen&(phFenceX(k), phFenceY(k), phHeight(phFenceX(k), phFenceY(k)), gx, gy) = 0 THEN EXIT FUNCTION
    overPoint& = ABS(sx - mx) < 10 AND my > sy - 10 AND my < gy + 10
END FUNCTION

SUB fenceDone 'no more points. One alone is no fence
    drawing = 0: status$ = ""
    IF fence < 0 THEN EXIT SUB
    IF phFence(fence).points < 2 THEN phRemoveFence fence: fence = -1: plantsMoved = -1: undos = _MAX(undos - 1, 0)
END SUB

SUB removeFence
    drawing = 0
    IF fence < 0 OR fence >= phFences THEN EXIT SUB
    remember
    phRemoveFence fence
    fence = -1: plantsMoved = -1
END SUB

SUB fencePage
    DIM AS LONG i, k, n, a
    DIM AS SINGLE v, dx, dy, l
    words "Press one, then click from point"
    words "to point over the ground:"
    FOR i = 0 TO 4
        k = drawing = i + 1: IF drawing < 0 THEN k = 0
        IF button&(8 + (i MOD 3) * 90, uiY + (i \ 3) * 27, 84, fenceName$(i), k) THEN
            IF drawing THEN fenceDone
            fence = -1: drawing = i + 1: status$ = "click where it begins"
        END IF
    NEXT
    IF drawing THEN IF button&(188, uiY + 27, 84, "Done", 0) THEN fenceDone
    uiY = uiY + 62
    IF fence >= phFences THEN fence = -1
    IF fence < 0 THEN
        IF drawing THEN
            words "Enter, Esc or a click on its last": words "point ends it, one on its first": words "point makes it a ring."
        ELSEIF phFences THEN
            words "Or click on a fence in the view,": words "to move or change it."
        END IF
        EXIT SUB
    END IF
    k = phFence(fence).kind
    words "This one," + STR$(phFence(fence).points) + " points:"
    IF button&(8, uiY, 84, "Line", fenceTab = 0) THEN fenceTab = 0
    IF button&(98, uiY, 84, "Posts", fenceTab = 1) THEN fenceTab = 1
    IF button&(188, uiY, 84, "Rails", fenceTab = 2) THEN fenceTab = 2
    uiY = uiY + 32
    SELECT CASE fenceTab
        CASE 0
            IF button&(8, uiY, 128, "Add points", drawing < 0) AND drawing = 0 THEN
                IF phFence(fence).closed THEN remember: phFence(fence).closed = 0: n = -1
                drawing = -1: status$ = "click where it goes on"
            END IF
            IF button&(144, uiY, 128, "Drop a point", 0) AND phFence(fence).points > 2 THEN remember: phDropFencePoint fence: n = -1
            IF button&(8, uiY + 27, PANEL - 16, "Joins its start", phFence(fence).closed) AND phFence(fence).points > 2 THEN remember: phFence(fence).closed = NOT phFence(fence).closed: n = -1
            IF button&(8, uiY + 54, 128, "Copy it", 0) THEN 'two metres to the side
                IF drawing THEN fenceDone
                IF fence >= 0 THEN
                    remember
                    phFenceStretch fence, 0, dx, dy, v, l: dx = v - dx: dy = l - dy: l = _MAX(SQR(dx * dx + dy * dy), .01)
                    k = fence: fence = phAddFence&(phFence(k).kind)
                    a = phFence(fence).seed: phFence(fence) = phFence(k): phFence(fence).seed = a: phFence(fence).points = 0
                    FOR i = k * PH_FENCE_POINTS TO k * PH_FENCE_POINTS + phFence(k).points - 1: phAddFencePoint fence, phFenceX(i) + dy / l * 2, phFenceY(i) - dx / l * 2: NEXT
                    n = -1
                END IF
            END IF
            IF button&(144, uiY + 54, 128, "Remove it (Del)", 0) THEN removeFence: EXIT SUB
            uiY = uiY + 90
            words "Drag its points in the view."
            words "Make it start again as:"
            FOR i = 0 TO 4
                IF button&(8 + (i MOD 3) * 90, uiY + (i \ 3) * 27, 84, fenceName$(i), phFence(fence).kind = i) THEN remember: phFenceKind fence, i: n = -1
            NEXT
        CASE 1
            FOR i = 0 TO PH_LIGHT
                IF button&(8 + (i MOD 3) * 90, uiY + (i \ 3) * 27, 84, lookName$(i), phFence(fence).post = i) THEN remember: phFencePost fence, i: n = -1
            NEXT
            uiY = uiY + 88
            n = n OR slider&("One every", phFence(fence).every, .3, 20, "1 m", -1)
            IF phFence(fence).post THEN
                n = n OR slider&("Width", phFence(fence).across, .05, 8, "2 m", -1)
                n = n OR slider&("Length", phFence(fence).along, .05, 8, "2 m", -1)
                n = n OR slider&("Height", phFence(fence).tall, .2, 12, "2 m", -1)
                n = n OR slider&("Turned by chance", phFence(fence).turns, 0, 180, "0", -1)
                v = phFence(fence).varies * 100
                IF slider&("Bigger or smaller by chance", v, 0, 50, "0 %", -1) THEN phFence(fence).varies = v / 100: n = -1
            END IF
        CASE 2
            FOR i = PH_BEAM TO PH_MASONRY
                IF button&(8 + (i - PH_BEAM) * 90, uiY, 84, lookName$(i), phFence(fence).rail = i AND phFence(fence).rails > 0) THEN
                    remember: phFenceRail fence, i: n = -1
                END IF
            NEXT
            uiY = uiY + 34
            v = phFence(fence).rails
            IF slider&("How many", v, 0, 4, "0", -1) THEN IF CLNG(v) <> phFence(fence).rails THEN phFence(fence).rails = CLNG(v): n = -1
            IF phFence(fence).rails THEN
                IF slider&("Middle of the highest", phFence(fence).high, 0, 6, "2 m", -1) THEN phFence(fence).low = _MIN(phFence(fence).low, phFence(fence).high): n = -1
                IF phFence(fence).rails > 1 THEN IF slider&("Middle of the lowest", phFence(fence).low, 0, 6, "2 m", -1) THEN phFence(fence).high = _MAX(phFence(fence).low, phFence(fence).high): n = -1
                n = n OR slider&("Their height", phFence(fence).railTall, .03, 6, "2 m", -1)
                n = n OR slider&("Their thickness", phFence(fence).railThick, .02, 2, "2 m", -1)
            END IF
    END SELECT
    IF n THEN plantsMoved = -1
END SUB

'=== What everything is made of =================================================

SUB listStuff 'all materials with names, sorted by them
    DIM AS LONG i, k
    stuffs = 0: stuffBelow = -1: shownBright = 1: shownYaw = 25: shownPitch = 14
    FOR i = 0 TO phMats - 1
        IF LEN(phMatName(i)) = 0 THEN _CONTINUE
        FOR k = stuffs TO 1 STEP -1
            IF phMatName(stuffOrder(k - 1)) <= phMatName(i) THEN EXIT FOR
            stuffOrder(k) = stuffOrder(k - 1)
        NEXT
        stuffOrder(k) = i: stuffs = stuffs + 1
    NEXT
    stuff = stuffOrder(0)
END SUB

FUNCTION stuffAtMouse& 'the material below the mouse, or -1
    DIM AS SINGLE x, y, z, dx, dy, dz, far
    far = 600: IF underMouse&(x, y, z, -1) THEN far = SQR((x - ph.x) ^ 2 + (y - ph.y) ^ 2 + (z - ph.z) ^ 2)
    mouseRay dx, dy, dz
    stuffAtMouse& = phMaterialAt&(ph.x, ph.y, ph.z, dx, dy, dz, far)
END FUNCTION

SUB pickStuff
    DIM AS LONG i, k
    i = stuffAtMouse&
    FOR k = 0 TO stuffs - 1
        IF stuffOrder(k) = i THEN stuff = i: stuffTop = _CLAMP(k - 2, 0, stuffs - 5): status$ = "made of: " + phMatName(i): EXIT SUB
    NEXT
    status$ = "that's the land: see Paint": IF i >= 0 THEN status$ = "that's a lamp"
END SUB

SUB stuffChanged
    IF phRepaint& THEN plantsMoved = -1: phLifeNew = -1 'its things have to be made again
END SUB

SUB stuffPage
    DIM AS LONG i, k, y
    y = uiY
    IF mx < PANEL AND my > y AND my < y + 90 THEN stuffTop = _CLAMP(stuffTop + wheel, 0, stuffs - 5)
    LINE (8, y - 2)-(PANEL - 9, y + 91), _RGBA32(0, 0, 0, 90), BF
    FOR i = 0 TO 4
        k = stuffOrder(stuffTop + i)
        IF k = stuff THEN LINE (9, y + i * 18)-(PANEL - 10, y + i * 18 + 17), _RGBA32(196, 140, 40, 200), BF
        LINE (13, y + i * 18 + 3)-(28, y + i * 18 + 14), stuffColor~&(k), BF
        COLOR _RGB32(230): _PRINTSTRING (36, y + i * 18 + 1), phMatName(k)
        IF materialText$(k) <> asMade$(k) THEN _PRINTSTRING (PANEL - 74, y + i * 18 + 1), "changed"
        IF click AND mx > 8 AND mx < PANEL - 8 AND my >= y + i * 18 AND my < y + i * 18 + 18 THEN stuff = k: click = 0
    NEXT
    i = y + stuffTop * 80 \ (stuffs - 5) 'where in the list
    LINE (PANEL - 12, i)-(PANEL - 10, i + 9), _RGB32(196, 140, 40), BF

    showStuff y + 98
    FOR i = 0 TO 2
        IF button&(146 + i * 43, y + 98, 41, _TRIM$(MID$("ball cube plate", i * 5 + 1, 5)), shownAs = i) THEN shownAs = i
    NEXT
    IF button&(146, y + 124, 127, "  Its color...", 0) THEN chooseColor 0
    LINE (150, y + 128)-(161, y + 141), stuffColor~&(stuff), BF
    IF button&(146, y + 150, 127, "As it was", 0) THEN
        remember
        phMat(stuff) = asMade(stuff): forgetLost stuff, 0
        stuffChanged: status$ = phMatName(stuff) + ", as it was"
    END IF
    IF button&(146, y + 176, 127, "Copy as code", 0) THEN _CLIPBOARD$ = phMaterialCode$(stuff): status$ = "paste it into your program"
    COLOR _RGB32(170, 180, 192)
    _PRINTSTRING (146, y + 206), "or click a thing"

    y = y + 236
    FOR i = 0 TO 3
        IF button&(8 + i * 67, y, 64, _TRIM$(MID$("SurfaceGlow   PicturePreset ", i * 7 + 1, 7)), stuffTab = i) THEN stuffTab = i: click = 0
    NEXT
    uiY = y + 30
    SELECT CASE stuffTab
        CASE 0: surfaceTab
        CASE 1: glowTab
        CASE 2: picturesTab
        CASE 3: presetsTab
    END SELECT
END SUB

'The preview: drag to turn it, the wheel makes it brighter. A smaller one is enough while something is dragged.
SUB showStuff (y AS LONG)
    DIM image AS LONG, s$, m AS _MEM
    IF shownBig = 0 THEN shownBig = _NEWIMAGE(130, 130, 32): shownSmall = _NEWIMAGE(65, 65, 32)
    IF mx >= 8 AND mx < 138 AND my >= y AND my < y + 130 THEN
        IF click THEN hot$ = "preview"
        shownBright = _CLAMP(shownBright * 1.1 ^ -wheel, .25, 3)
    END IF
    IF hot$ = "preview" THEN shownYaw = shownYaw + (mx - oldMx) * .6: shownPitch = _CLAMP(shownPitch + (my - oldMy) * .6, -80, 80)
    image = shownBig: IF LEN(hot$) THEN image = shownSmall
    m = _MEM(phMat(stuff)): s$ = SPACE$(PH_MATBYTES): _MEMGET m, m.OFFSET, s$: _MEMFREE m
    s$ = s$ + _MK$(SINGLE, shownYaw) + _MK$(SINGLE, shownPitch) + _MK$(SINGLE, shownBright) + MKL$(shownAs) + MKL$(image) + MKL$(phImagesSerial)
    IF s$ <> shownState$ THEN phPreview image, stuff, shownAs, shownYaw, shownPitch, shownBright: shownState$ = s$
    _PUTIMAGE (8, y)-(137, y + 129), image
END SUB

FUNCTION stuffColor~& (m AS LONG)
    stuffColor~& = _RGB32(phMat(m).r * 255, phMat(m).g * 255, phMat(m).b * 255)
END FUNCTION

SUB chooseColor (glows AS LONG)
    DIM c AS _UNSIGNED LONG
    c = stuffColor~&(stuff): IF glows THEN c = _RGB32(phMat(stuff).er ^ .4545455 * 255, phMat(stuff).eg ^ .4545455 * 255, phMat(stuff).eb ^ .4545455 * 255)
    c = _COLORCHOOSERDIALOG(phMatName(stuff), c): IF c = 0 THEN EXIT SUB
    remember
    IF glows THEN
        phMat(stuff).er = (_RED32(c) / 255) ^ 2.2: phMat(stuff).eg = (_GREEN32(c) / 255) ^ 2.2: phMat(stuff).eb = (_BLUE32(c) / 255) ^ 2.2
    ELSE
        phMat(stuff).r = _RED32(c) / 255: phMat(stuff).g = _GREEN32(c) / 255: phMat(stuff).b = _BLUE32(c) / 255
    END IF
    stuffChanged
END SUB

SUB surfaceTab
    DIM AS LONG i, n, form
    n = slider&("Red", phMat(stuff).r, 0, 1, "2", -1)
    n = n OR slider&("Green", phMat(stuff).g, 0, 1, "2", -1)
    n = n OR slider&("Blue", phMat(stuff).b, 0, 1, "2", -1)
    n = n OR slider&("Metal", phMat(stuff).metal, 0, 1, "2", -1)
    n = n OR slider&("Rough", phMat(stuff).rough, 0, 1, "2", -1)
    form = phMat(stuff).sheer: IF phMat(stuff).glass > 0 THEN form = 3
    FOR i = 0 TO 3
        IF button&(8 + i * 67, uiY, 64, _TRIM$(MID$("solid holes blend glass ", i * 6 + 1, 6)), form = i) AND form <> i THEN
            remember: form = i: n = -1
            phMat(stuff).glass = 0: phMat(stuff).sheer = 0
            IF i = 3 THEN phMat(stuff).glass = 1.5 ELSE phMat(stuff).sheer = i
            IF i = PH_BLEND AND phMat(stuff).alpha > .99 THEN phMat(stuff).alpha = .5
        END IF
    NEXT
    uiY = uiY + 28
    IF form = 3 THEN n = n OR slider&("It bends light", phMat(stuff).glass, 1, 2.5, "2", -1)
    IF form = PH_CUTOUT OR form = PH_BLEND THEN n = n OR slider&("Alpha, how much is there", phMat(stuff).alpha, 0, 1, "2", -1)
    IF form = PH_CUTOUT THEN n = n OR slider&("Holes where it's less than", phMat(stuff).cutoff, 0, 1, "2", -1)
    IF n THEN stuffChanged
END SUB

SUB glowTab
    DIM n AS LONG
    n = slider&("Red", phMat(stuff).er, 0, 1, "2", -1)
    n = n OR slider&("Green", phMat(stuff).eg, 0, 1, "2", -1)
    n = n OR slider&("Blue", phMat(stuff).eb, 0, 1, "2", -1)
    n = n OR slider&("How strong", phMat(stuff).strength, 0, 10, "2", -1)
    IF button&(8, uiY, PANEL - 16, "Its glow's color...", 0) THEN chooseColor -1
    uiY = uiY + 32
    words "It lights others only in path"
    words "tracing (Space)."
    IF n THEN stuffChanged
END SUB

SUB picturesTab
    DIM AS LONG k, p, n
    DIM s$, f$
    FOR k = PH_COLORS TO PH_GLOW
        COLOR _RGB32(215): _PRINTSTRING (10, uiY + 3), _TRIM$(MID$("color  bumps  surfaceshade  glow   ", k * 7 - 6, 7))
        p = phPictureOf&(stuff, k)
        s$ = "none": IF p THEN s$ = MID$(phImageName(p), LEN(folderOf$(phImageName(p))) + 1)
        IF LEN(s$) > 19 THEN s$ = LEFT$(s$, 17) + ".."
        IF button&(72, uiY, 172, s$, p) THEN
            f$ = _OPENFILEDIALOG$("A picture", "", "*.png|*.jpg|*.jpeg|*.bmp|*.tga", "Pictures", 0)
            IF LEN(f$) THEN
                p = phPicture&(f$)
                IF p THEN remember: phPictureOn stuff, k, p: forgetLost stuff, k: n = -1: status$ = "pictured" ELSE status$ = "can't read it, or too many"
            END IF
        END IF
        IF p THEN IF button&(248, uiY, 24, "x", 0) THEN remember: phPictureOn stuff, k, 0: forgetLost stuff, k: n = -1
        uiY = uiY + 27
    NEXT
    uiY = uiY + 6
    n = n OR slider&("Metres for each picture", phMat(stuff).metres, .1, 10, "2", -1)
    n = n OR slider&("Depth of bumps", phMat(stuff).bumps, 0, 2, "2", -1)
    n = n OR slider&("Darkness of shade", phMat(stuff).shades, 0, 1, "2", -1)
    IF n THEN stuffChanged
END SUB

SUB presetsTab
    DIM i AS LONG
    FOR i = 1 TO PH_PRESETS
        IF button&(8 + ((i - 1) MOD 2) * 134, uiY + ((i - 1) \ 2) * 27, 130, phPresetName$(i), 0) THEN
            remember: phPreset stuff, i: stuffChanged: status$ = phMatName(stuff) + ": " + phPresetName$(i)
        END IF
    NEXT
    uiY = uiY + 196
    words "Its pictures stay as they are."
END SUB

'=== The controls on the left ===================================================

SUB controls
    DIM AS LONG i, x
    DIM s$
    LINE (0, 0)-(PANEL - 1, HIGH - 1), _RGBA32(14, 18, 24, 185), BF
    x = 5
    FOR i = 0 TO 5
        s$ = _TRIM$(MID$("Land   Paint  Place  Life   World  Weather", i * 7 + 1, 7))
        IF button&(x, 6, LEN(s$) * 8 + 3, s$, page = i OR (page = 6 AND i = 2)) THEN toPage i
        x = x + LEN(s$) * 8 + 5
    NEXT
    uiY = 38
    SELECT CASE page
        CASE 0: shapesPage
        CASE 1: paintPage
        CASE 2: plantsPage
        CASE 3: lifePage
        CASE 4: worldPage
        CASE 5: weatherPage
        CASE 6: fencePage
        CASE 7: stuffPage
    END SELECT
    s$ = "Weather cycle (C): off": IF cycleOn& THEN s$ = "Weather cycle (C): on"
    IF button&(8, HIGH - 106, 182, s$, cycleOn&) THEN switchCycle
    IF button&(193, HIGH - 106, 79, "Materials", page = 7) THEN toPage 7
    COLOR _RGB32(150, 160, 172)
    _PRINTSTRING (10, HIGH - 76), "WASDQE, right mouse: fly and look"
    _PRINTSTRING (10, HIGH - 58), "G: walk L: life M: made of what?"
    _PRINTSTRING (10, HIGH - 40), "Ctrl+Z/Y: undo F1: hide Space: PT"
    COLOR _RGB32(255, 220, 120)
    _PRINTSTRING (10, HIGH - 20), LEFT$(status$, 34)
END SUB

SUB toPage (i AS LONG)
    IF drawing THEN fenceDone
    page = i: dragging = 0: bringing = -1: click = 0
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
    FOR i = 0 TO 6
        IF button&(8 + (i MOD 3) * 90, uiY + (i \ 3) * 27, 84, plantName$(i), stamp = i) THEN stamp = i
    NEXT
    IF button&(98, uiY + 54, 174, "Fence wizard", 0) THEN toPage 6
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
    IF button&(188, uiY, 84, "Empty", 0) THEN remember: toWorld "": plantsMoved = -1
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
        CASE 6
            FOR s = 0 TO phFences - 1
                IF phFence(s).points = 0 THEN _CONTINUE
                c = _RGBA32(255, 215, 70, 200): IF s = fence THEN c = _RGB32(255, 215, 50)
                IF s = fence THEN
                    FOR i = 0 TO phFenceStretches&(s) - 1: phFenceStretch s, i, x, y, tx, ty: groundLine x, y, tx, ty, c: NEXT
                END IF
                FOR h = 0 TO phFence(s).points - 1
                    IF h > 0 AND s <> fence THEN EXIT FOR
                    i = s * PH_FENCE_POINTS + h: x = phFenceX(i): y = phFenceY(i)
                    IF onScreen&(x, y, phHeight(x, y) + .3, sx, sy) THEN
                        IF sx > PANEL + 5 THEN
                            LINE (sx - 5, sy - 5)-(sx + 5, sy + 5), c, B
                            IF s = fence THEN LINE (sx - 4, sy - 4)-(sx + 4, sy + 4), _RGBA32(255, 215, 50, 110), BF
                            IF s <> fence THEN COLOR c: _PRINTSTRING (sx + 10, sy - 8), fenceName$(phFence(s).kind)
                        END IF
                    END IF
                NEXT
            NEXT
            IF drawing <> 0 AND mx >= PANEL THEN
                IF underMouse&(x, y, z, -1) THEN
                    ring x, y, .5, _RGB32(255, 215, 50)
                    IF fence >= 0 THEN i = fence * PH_FENCE_POINTS + phFence(fence).points - 1: groundLine phFenceX(i), phFenceY(i), x, y, _RGB32(255, 215, 50)
                END IF
            END IF
        CASE 3
            FOR s = 0 TO phBeings - 1
                c = _RGBA32(120, 220, 255, 200): IF s = being THEN c = _RGB32(90, 215, 255)
                FOR h = MIDDLE TO phBeing(s).points - 1
                    IF h >= 0 AND s <> being THEN EXIT FOR
                    lifeHandleAt s, h, x, y, z
                    IF h >= 0 THEN
                        lifeHandleAt s, h - 1, tx, ty, z
                        groundLine tx, ty, x, y, c
                        IF phBeing(s).kind = PH_CART AND h = phBeing(s).points - 1 THEN groundLine x, y, phBeing(s).x, phBeing(s).y, c 'round and round
                    END IF
                    IF onScreen&(x, y, phHeight(x, y) + .3, sx, sy) = 0 THEN _CONTINUE
                    IF sx > PANEL + 5 THEN
                        LINE (sx - 5, sy - 5)-(sx + 5, sy + 5), c, B
                        IF s = being THEN LINE (sx - 4, sy - 4)-(sx + 4, sy + 4), _RGBA32(90, 215, 255, 110), BF
                        IF h = MIDDLE THEN COLOR c: _PRINTSTRING (sx + 10, sy - 8), beingName$(phBeing(s).kind)
                    END IF
                NEXT
            NEXT
            IF being >= 0 THEN
                IF phBeing(being).kind = PH_ROBOT THEN ring phBeing(being).x, phBeing(being).y, phBeing(being).a, _RGBA32(255, 90, 70, 200) 'how far it sees
            END IF
            IF bringing >= 0 AND mx >= PANEL THEN IF underMouse&(x, y, z, -1) THEN ring x, y, 1.5, _RGB32(90, 215, 255)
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
        CASE 7
            IF mx < PANEL OR mouse2 <> 0 THEN EXIT SUB
            IF TIMER(.001) - stuffSeen > .15 OR click <> 0 THEN stuffSeen = TIMER(.001): stuffBelow = stuffAtMouse&
            i = 0: IF stuffBelow >= 0 THEN i = LEN(phMatName(stuffBelow))
            IF i THEN
                h = _MIN(mx + 14, WIDE - i * 8 - 10)
                LINE (h, my - 2)-(h + 9 + i * 8, my + 17), _RGBA32(14, 18, 24, 200), BF
                COLOR _RGB32(255, 215, 50): _PRINTSTRING (h + 5, my), phMatName(stuffBelow)
            END IF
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

'=== Undo, and files ============================================================

SUB toWorld (t$) 'to another world, or this one as it was
    chosen = -1: being = -1: dragging = 0: fence = -1: drawing = 0
    worldFrom t$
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
    DIM AS LONG f, d
    IF undos = 0 THEN status$ = "nothing to undo": EXIT SUB
    f = fence: d = drawing
    IF redos <= 40 THEN redo$(redos) = worldText$: redos = redos + 1
    undos = undos - 1: toWorld undo$(undos): status$ = "undone"
    IF page = 6 THEN 'on with the same fence, without its last point
        IF f < phFences THEN fence = f
        drawing = d: IF drawing < 0 AND fence < 0 THEN drawing = 0
    END IF
END SUB

SUB goForward
    IF redos = 0 THEN status$ = "nothing to redo": EXIT SUB
    IF undos <= 40 THEN undo$(undos) = worldText$: undos = undos + 1
    redos = redos - 1: toWorld redo$(redos): status$ = "done again"
END SUB

SUB saveWorld
    DIM f$
    f$ = _SAVEFILEDIALOG$("Save the world", "my.world", "*.world", "Worlds")
    IF LEN(f$) = 0 THEN EXIT SUB
    IF INSTR(_INSTRREV(f$, ".") + 1, LCASE$(f$), "world") = 0 THEN f$ = f$ + ".world"
    writeWorld f$
    status$ = "saved"
END SUB

SUB openWorld (name$)
    DIM f$
    f$ = worldFile$(name$)
    IF LEN(name$) = 0 THEN f$ = _OPENFILEDIALOG$("Open a world", "", "*.world", "Worlds"): IF LEN(f$) = 0 THEN EXIT SUB
    IF LEN(f$) = 0 THEN status$ = "can't find it": IF phLandOn THEN EXIT SUB ELSE firstWorld: EXIT SUB
    IF phLandOn THEN remember
    worldFolder$ = folderOf$(_FULLPATH$(f$))
    toWorld _READFILE$(f$)
    status$ = "opened": IF LEN(lostPictures$) THEN status$ = "opened, without some pictures"
END SUB

SUB _GL
    phDraw
END SUB

'$INCLUDE:'preview.bm'
'$INCLUDE:'worlds.bm'
