'Fences, walls, hedges and rows of trees along points on the ground. Include this in place of terrain.bi, and fence.bm in
'place of terrain.bm. See "Fences" in README.md.
'
'A fence is a line of points and some numbers. From them come its posts, one every so many metres and one at each corner,
'and its rails, from post to post up and down the hills.
'
'After the fences of World Builder and the Fences wizard of TorquePhoton, see SOURCES.md.
'
'Copyright (c) 2026 Matthew A Motsinger. MIT License, see SOURCES.md.
$INCLUDEONCE

CONST PH_WOODEN = 0, PH_CHAIN = 1, PH_WALL = 2, PH_HEDGE = 3, PH_TREES = 4 'the kinds to start from
CONST PH_FENCE_POINTS = 40 'the most points one can have
CONST PH_FENCE_PIECES = 6000 'the most posts and rails of all of them
'What posts and rails can look like. See phFenceModel for others
CONST PH_NOPOST = 0, PH_POST = 1, PH_IRON = 2, PH_PIER = 3, PH_BUSH = 4, PH_LEAFTREE = 5, PH_FIRTREE = 6, PH_BOULDER = 7, PH_LIGHT = 8
CONST PH_BEAM = 9, PH_MESH = 10, PH_MASONRY = 11

TYPE phFenceType
    kind AS LONG 'PH_WOODEN and so on, what it started as
    points AS LONG 'how many, in phFenceX and phFenceY from number * PH_FENCE_POINTS on
    closed AS LONG 'not 0: it goes on from the last point to the first
    every AS SINGLE 'metres from post to post, at most
    post AS LONG: across AS SINGLE: along AS SINGLE: tall AS SINGLE 'what a post looks like, and how big it is
    turns AS SINGLE: varies AS SINGLE 'by chance: turned by up to so many degrees, and .2 up to 20 % bigger or smaller
    rails AS LONG: rail AS LONG 'how many, one above the other, and what they look like
    low AS SINGLE: high AS SINGLE 'how high the middle of the lowest one and of the highest one are
    railTall AS SINGLE: railThick AS SINGLE
    seed AS LONG
END TYPE
REDIM SHARED phFence(15) AS phFenceType, phFenceX(16 * PH_FENCE_POINTS) AS SINGLE, phFenceY(16 * PH_FENCE_POINTS) AS SINGLE
DIM SHARED AS LONG phFences, phFencePieces

'--- From here on it's the library's own ---
DIM SHARED phFenceLook(11, 3) AS LONG, phFencePosts AS LONG 'the objects + 1
REDIM SHARED AS SINGLE phPostX(0), phPostY(0), phPostZ(0), phPostTurned(0)

'$INCLUDE:'terrain.bi'
