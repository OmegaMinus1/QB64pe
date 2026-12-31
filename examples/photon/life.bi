'What lives and moves in a world: robots which guard it, carts to drive, doors, keys, lifts, birds and fish. Include this
'in place of terrain.bi, and life.bm in place of terrain.bm.
'
'They follow the BASV World Builder's ENEMY.BI, VEHICLE.BI, MOVER.BI, PICKUP.BI, DANGER.BI and LIFE.BI, and robot.glb is
'its robot (Copyright (c) 2026 Omega / Matthew Adam Motsinger). Copyright (c) 2026 Matthew A Motsinger. MIT License, see
'SOURCES.md.
$INCLUDEONCE
$EMBED:'./robot.glb','phRobot'

CONST PH_ROBOT = 0, PH_CART = 1, PH_DOOR = 2, PH_KEY = 3, PH_LIFT = 4 'kinds of beings
CONST PH_WAY = 12 'the most points a way can have
CONST PH_WATCHES = 0, PH_CHASES = 1, PH_RETURNS = 2, PH_LIES = 3 'what a robot does: phLive(i).state
CONST PH_HEARTS = 5, PH_ROBOTS = 30 'how many hearts you have, and the most robots which can be in a world

TYPE phBeingType 'where and how each one begins. After changing something of it call phLifeReset
    kind AS LONG
    x AS SINGLE: y AS SINGLE: turned AS SINGLE: size AS SINGLE
    a AS SINGLE '  a robot: metres it sees      a cart: its speed      a door, a key: the key's number, 0 none      a lift: metres up
    b AS SINGLE '  a robot: its speed           a lift: seconds until it's there
    c AS SINGLE '  a robot: seconds until it's back after it was knocked out, 0 never           a lift: seconds it waits
    points AS LONG 'of its way in phWayX and phWayY: where a robot patrols, a cart drives, a lift goes
END TYPE
TYPE phLiveType 'and as it is now
    x AS SINGLE: y AS SINGLE: z AS SINGLE: turned AS SINGLE: pitch AS SINGLE: roll AS SINGLE
    vx AS SINGLE: vy AS SINGLE: vz AS SINGLE
    state AS LONG: t AS SINGLE 'seconds in it
    leftX AS SINGLE: leftY AS SINGLE 'where a robot was when it began to chase
    goal AS LONG: back AS LONG 'the point of its way it goes to
    stuck AS SINGLE: dodge AS SINGLE: dodges AS SINGLE
    thrown AS LONG: spin AS SINGLE
    clip AS LONG: clipT AS SINGLE: wasClip AS LONG: wasT AS SINGLE: blend AS SINGLE
    stepped AS SINGLE: side AS LONG
    v AS SINGLE: steer AS SINGLE: rolled AS SINGLE: at AS SINGLE: twist AS SINGLE: waits AS LONG 'of a cart
    lx AS SINGLE: ly AS SINGLE: rx AS SINGLE: ry AS SINGLE: rutAt AS SINGLE 'where its rear wheels made their last marks
    way AS SINGLE 'how far a door is open or a lift has gone, 0 to 1
    first AS LONG 'its character or its first mover, -1 none
END TYPE
TYPE phYouType 'who walks through the world
    x AS SINGLE: y AS SINGLE: z AS SINGLE 'where the feet are
    vx AS SINGLE: vy AS SINGLE: vz AS SINGLE 'metres a second
    eye AS SINGLE 'the height of the eyes
    flying AS LONG: standing AS LONG: swimming AS LONG: onIce AS LONG
    here AS LONG 'not 0: doors open for you and robots see you
    hearts AS LONG: points AS LONG: keys AS LONG 'a bit for each key
    drives AS LONG: rides AS LONG 'the number of the cart or of the lift, plus 1
    ahead AS SINGLE: aside AS SINGLE 'the cart's pedal and wheel, -1 to 1
    safe AS SINGLE 'seconds nothing hurts any more
    stepped AS SINGLE: side AS LONG
    backX AS SINGLE: backY AS SINGLE: backYaw AS SINGLE 'where you go after the last heart
END TYPE
REDIM SHARED phBeing(31) AS phBeingType, phLive(31) AS phLiveType, phWayX(32 * PH_WAY - 1) AS SINGLE, phWayY(32 * PH_WAY - 1) AS SINGLE
DIM SHARED AS LONG phBeings, phLifeNew 'phLifeNew: there are others now, so phPutLife has to put them in
DIM SHARED phWild AS LONG 'birds and fish or not
DIM SHARED phSays$, phSaysFor AS SINGLE 'what just happened, and for how many seconds to show it
phWild = -1: phLifeNew = -1

'--- From here on it's the library's own ---
CONST PH_FLOCK = 7
DIM SHARED AS LONG phCartKit, phWheelKit(1), phGateKit, phDoorKit(4), phKeyKit(4), phLiftKit, phBirdKit(2), phFishKit, phRobotModel, phRobotClip(4)
DIM SHARED AS LONG phBird(188), phFish(3), phLifeOn, phBirdsShown
DIM SHARED AS SINGLE phFishAt(3, 5), phFishNext
DIM SHARED AS DOUBLE phLifeTime
DIM SHARED AS SINGLE phHitX, phHitY

'$INCLUDE:'models.bi'
'$INCLUDE:'terrain.bi'
