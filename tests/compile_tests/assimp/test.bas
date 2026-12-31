$ASSIMP
$CONSOLE:ONLY
OPTION _EXPLICIT

DECLARE LIBRARY "./test"
    FUNCTION load_model& (model AS STRING, BYVAL size AS LONG, kind AS STRING)
    FUNCTION count_corners&
    FUNCTION get_corner! (BYVAL corner AS LONG, BYVAL axis AS LONG)
    FUNCTION load_error$
END DECLARE

DIM lf AS STRING, model AS STRING, i AS LONG, total AS SINGLE
lf = CHR$(10)

'a square, which becomes two triangles
model = "v 0 0 0" + lf + "v 2 0 0" + lf + "v 2 3 0" + lf + "v 0 3 0" + lf + "f 1 2 3 4" + lf
PRINT "obj triangles:"; load_model&(model, LEN(model), "obj" + CHR$(0))
PRINT "corners:"; count_corners&
FOR i = 0 TO count_corners& - 1: total = total + get_corner!(i, 0) * 10 + get_corner!(i, 1): NEXT
PRINT "sum:"; total

model = "ply" + lf + "format ascii 1.0" + lf + "element vertex 3" + lf + "property float x" + lf + "property float y" + lf + "property float z" + lf
model = model + "element face 1" + lf + "property list uchar int vertex_indices" + lf + "end_header" + lf + "0 0 0" + lf + "1 0 0" + lf + "0 1 0" + lf + "3 0 1 2" + lf
PRINT "ply triangles:"; load_model&(model, LEN(model), "ply" + CHR$(0))

model = "not a model"
PRINT "broken:"; load_model&(model, LEN(model), "glb" + CHR$(0))
PRINT "has a message: "; _IIF(LEN(load_error$) > 0, "yes", "no")
SYSTEM
