'Writes the scene of 4_character.bas, with two seconds of movement, to metal-test/scene.bin for raytest.mm.
'Copyright (c) 2026 Matthew A Motsinger. MIT License, see SOURCES.md.
OPTION _EXPLICIT
'$INCLUDE:'models.bi'
$CONSOLE
$SCREENHIDE
_DEST _CONSOLE
CONST FRAMES = 120
DIM AS LONG model, who(2), m, i, f, n
DIM AS SINGLE size, a
DIM s AS STRING, part AS _MEM

model = phModel&("walker.glb")
IF model = 0 THEN PRINT phError$: SYSTEM 1
size = phSizeFor(model, 1.8)
m = phMaterial&(.62, .6, .56, .45, 0): phChecker m, .5, .48, .45, 1
phGround m
phBall -2.6, 1.6, 1, 1, phMaterial&(.95, .95, .96, .02, 1)
phBall 2.9, 1.2, .7, .7, phGlass&(.75, .95, .9, 1.5)
phBox 0, 4.4, 1.3, 8, .3, 2.6, 0, phMaterial&(.8, .74, .64, .9, 0)
phLampBall 3.6, 2.6, 2.4, .2, 16, 11, 6
who(0) = phCharacter&(model, 0, 0, 0, 0, size)
who(1) = phCharacter&(model, -1.6, 2.7, 0, -20, size)
who(2) = phCharacter&(model, 1.7, 2.9, 0, 25, size)
phBuild

REDIM bones(phBones * 12) AS SINGLE, moved(phCorners * 8) AS SINGLE, before(phThings * 12) AS SINGLE
OPEN "metal-test/scene.bin" FOR OUTPUT AS #1: CLOSE #1
OPEN "metal-test/scene.bin" FOR BINARY AS #1
s = MKL$(phThings) + MKL$(phNodes) + MKL$(phMats) + MKL$(phMovers) + MKL$(phCorners) + MKL$(phInfluences) + MKL$(phBones) + MKL$(phActors)
s = s + MKL$(phLamps) + MKL$(phGroundMat) + MKL$(FRAMES) + MKL$(0)
PUT #1, , s
FOR i = 0 TO phActors - 1
    s = MKL$(phActor(i).firstThing) + MKL$(phActor(i).things) + MKL$(phActor(i).firstCorner) + MKL$(pmCount&(model, 0))
    s = s + MKL$(phActor(i).firstInfluence) + MKL$(phActor(i).firstBone) + MKL$(0) + MKL$(0)
    PUT #1, , s
NEXT
FOR f = 0 TO FRAMES
    'the last block is the first frame again, moved into the triangles for the search tree
    a = (f MOD FRAMES) / 60 + .55
    phPlace who(0), SIN(a * 1.32 / 1.7) * 1.7, -.6 - COS(a * 1.32 / 1.7) * 1.7, 0, -90 - _R2D(a * 1.32 / 1.7)
    phPlay who(0), 1, a: phPlay who(1), 4, a: phPlay who(2), 3, a
    FOR i = 0 TO 2
        pmPose model, phActor(i).clip, phActor(i).seconds, -1, 0, 0, 0, phActor(i).x, phActor(i).y, phActor(i).z, phActor(i).turned, size, 0, _OFFSET(bones(phActor(i).firstBone * 12))
        IF f = FRAMES THEN pmSkin model, _OFFSET(bones(phActor(i).firstBone * 12)), 0, _OFFSET(moved(phActor(i).firstCorner * 8))
    NEXT
    IF f < FRAMES THEN part = _MEM(_OFFSET(bones(0)), phBones * 48): GOSUB store
NEXT
pmFill _OFFSET(phWhich(0)), phMovers, _OFFSET(moved(0)), _OFFSET(phSorted(0)), _OFFSET(before(0))
pmRefit _OFFSET(phRefit(0)), phLevel(phLevels), _OFFSET(phSorted(0)), _OFFSET(phNode(0))
part = _MEM(_OFFSET(phSorted(0)), phThings * 96): GOSUB store
part = _MEM(_OFFSET(phNode(0)), phNodes * 32): GOSUB store
part = _MEM(_OFFSET(phMat(0)), phMats * PH_MATBYTES): GOSUB store
part = _MEM(_OFFSET(phWhich(0)), phMovers * 16): GOSUB store
part = _MEM(_OFFSET(phLamp(0)), phLamps * 16): GOSUB store
part = _MEM(_OFFSET(phLampLight(0)), phLamps * 16): GOSUB store
FOR i = 0 TO phActors - 1: part = _MEM(pmData%&(model, 0), pmCount&(model, 0) * 32): GOSUB store: NEXT
FOR i = 0 TO phActors - 1: part = _MEM(pmData%&(model, 3), pmCount&(model, 3) * 8): GOSUB store: NEXT
PRINT "scene.bin:"; phThings; "triangles and balls,"; LOF(1); "bytes"
CLOSE #1
SYSTEM

store:
s = SPACE$(part.SIZE)
_MEMGET part, part.OFFSET, s
PUT #1, , s
RETURN

SUB _GL 'the library needs one
END SUB

'$INCLUDE:'models.bm'
