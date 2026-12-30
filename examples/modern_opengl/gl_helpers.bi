'Shared by all examples in this folder. Include at the top of a program, and
'gl_helpers.bm at the very end.
'
'SYSTEM and END are not allowed inside SUB _GL. So when something goes wrong the
'reason is stored here, and the main program shows it and quits.
DIM SHARED glError$
DIM SHARED glSource$ 'shader source collected by the glsl SUB
