'The worlds which 5_terrain.bas makes and saves and 6_walk.bas opens: a landscape, and what stands on it. Include this in
'place of life.bi, and worlds.bm in place of life.bm.
'
'A world is a text of lines, which begin with
'  terrain  the hills' height, from hill to hill, which hills, sea or not, its level
'  grow     how many leafy trees, firs and rocks grow by themselves for each 100 x 100 metres
'  shape    its kind, x, y, r and h, and then x and y of each point. See phShapeType in terrain.bi
'  put      what, x, y, how it's turned, its size
'  being    its kind, x, y, how it's turned, its size, its a, b and c, and x and y of each point of its way. See
'           phBeingType in life.bi
'  fence    its kind, closed or not, metres from post to post, a post's look, width, length and height, how much it's turned
'           and varies by chance, how many rails, their look, how high the lowest and the highest are, their height and
'           thickness, its seed, and x and y of each point. See phFenceType in fence.bi
'  material one which looks different from how makeKits made it: its name, with _ for spaces, r, g, b, how rough and metal,
'           how it's seen through (see phSheer), its alpha and cutoff, its glow's r, g, b and how strong that is, how much it
'           bends light (0: no glass), how many metres its pictures are, how deep their bumps and how dark their shade
'  picture  a material's name, what the picture says about it (see phPictureOn), and its file, from the world's folder on
'
'Copyright (c) 2026 Matthew A Motsinger. MIT License, see SOURCES.md.
$INCLUDEONCE
'$INCLUDE:'life.bi'
'$INCLUDE:'fence.bi'

CONST BROADLEAF = 0, FIR = 1, STONE = 2, HOUSE = 3, LANTERN = 4, CAMPFIRE = 5, WALL = 6 'what can stand on the ground
TYPE plantType
    what AS LONG: x AS SINGLE: y AS SINGLE: turned AS SINGLE: size AS SINGLE
END TYPE
REDIM SHARED plant(255) AS plantType 'what was put there by hand
DIM SHARED AS LONG plants, kit(6, 3), plantsMoved 'plantsMoved: they have to be put again, by putPlants
DIM SHARED AS SINGLE trees, firs, stones
DIM SHARED AS LONG yearGoes, weatherChanges 'by themselves, see switchCycle
DIM SHARED yearSpeed AS SINGLE 'seconds for each season
yearSpeed = 60
DIM SHARED asMade(255) AS phMaterialType, asMade$(255) 'the materials as makeKits made them
DIM SHARED worldFolder$, lostPictures$, savedAs$(32) 'where the world's file is, and lines of it whose pictures aren't there
DIM SHARED plantsAt AS DOUBLE, plantsTook AS DOUBLE 'when they were put last, and how long that took
