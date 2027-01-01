'Models and characters for Photon: include this in place of photon.bi, and models.bm in place of photon.bm.
'
'Copyright (c) 2026 Matthew A Motsinger. MIT License, see SOURCES.md.
$INCLUDEONCE
$ASSIMP
$LET PH_MODELS = 1
REDIM SHARED phBoneRows(0) AS SINGLE 'where all bones and movers are in the picture

$EMBED:'./shaders/skin.glsl','phSskin'
$EMBED:'./shaders/fill.glsl','phSfill'
$EMBED:'./shaders/refit.glsl','phSrefit'

DECLARE LIBRARY "./models"
    FUNCTION pmLoad& (file AS STRING)
    FUNCTION pmLoadFrom& (BYVAL file AS _OFFSET, BYVAL size AS LONG, kind AS STRING)
    FUNCTION pmError$
    FUNCTION pmCount& (BYVAL model AS LONG, BYVAL what AS LONG)
    FUNCTION pmData%& (BYVAL model AS LONG, BYVAL what AS LONG)
    FUNCTION pmTall! (BYVAL model AS LONG)
    FUNCTION pmLow! (BYVAL model AS LONG)
    FUNCTION pmClipName$ (BYVAL model AS LONG, BYVAL clip AS LONG)
    FUNCTION pmClipLength! (BYVAL model AS LONG, BYVAL clip AS LONG)
    FUNCTION pmMaterial! (BYVAL model AS LONG, BYVAL material AS LONG, BYVAL which AS LONG)
    FUNCTION pmMaterialName$ (BYVAL model AS LONG, BYVAL material AS LONG)
    SUB pmPose (BYVAL model AS LONG, BYVAL clip AS LONG, BYVAL seconds AS DOUBLE, BYVAL clip2 AS LONG, BYVAL seconds2 AS DOUBLE, BYVAL mix AS SINGLE, BYVAL dual AS LONG, BYVAL x AS SINGLE, BYVAL y AS SINGLE, BYVAL z AS SINGLE, BYVAL turned AS SINGLE, BYVAL size AS SINGLE, BYVAL lean AS SINGLE, BYVAL bones AS _OFFSET)
    FUNCTION pmRigid& (BYVAL model AS LONG)
    FUNCTION pmStand& (BYVAL row AS _OFFSET, BYVAL onto AS _OFFSET, BYVAL x AS SINGLE, BYVAL y AS SINGLE, BYVAL z AS SINGLE, BYVAL turned AS SINGLE, BYVAL pitch AS SINGLE, BYVAL roll AS SINGLE, BYVAL size AS SINGLE)
    SUB pmRigidAdd (BYVAL model AS LONG, BYVAL from AS _OFFSET, BYVAL howMany AS LONG, BYVAL row AS _OFFSET, BYVAL target AS _OFFSET, BYVAL firstCorner AS LONG, BYVAL actor AS LONG)
    SUB pmRigidBones (BYVAL rows AS _OFFSET, BYVAL howMany AS LONG, BYVAL dual AS LONG, BYVAL bones AS _OFFSET)
    SUB pmSkin (BYVAL model AS LONG, BYVAL bones AS _OFFSET, BYVAL dual AS LONG, BYVAL skinned AS _OFFSET)
    SUB pmThings (BYVAL model AS LONG, BYVAL target AS _OFFSET, BYVAL firstMaterial AS LONG, BYVAL firstCorner AS LONG, BYVAL actor AS LONG, BYVAL clip AS LONG, BYVAL seconds AS DOUBLE, BYVAL x AS SINGLE, BYVAL y AS SINGLE, BYVAL z AS SINGLE, BYVAL turned AS SINGLE, BYVAL size AS SINGLE)
    SUB pmFill (BYVAL corners AS _OFFSET, BYVAL howMany AS LONG, BYVAL skinned AS _OFFSET, BYVAL things AS _OFFSET, BYVAL before AS _OFFSET)
    SUB pmRefit (BYVAL list AS _OFFSET, BYVAL howMany AS LONG, BYVAL things AS _OFFSET, BYVAL nodes AS _OFFSET)
END DECLARE

'What moves as a whole: see phMover&
REDIM SHARED phRigidRow(767) AS SINGLE 'where each is: three rows of four
DIM SHARED phRigidModel(31) AS LONG, phModelMat(255) AS LONG 'each model's first material, plus 1
DIM SHARED AS LONG phRigids, phRigidGroups, phRigidNew, phRigidLoud, phRigidQuiet, phQuiet

'$INCLUDE:'photon.bi'
