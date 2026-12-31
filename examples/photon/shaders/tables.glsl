// Draws one of the atmosphere's tables, by its define
out vec4 pixel;
uniform vec2 passSize;
void main() { pixel = atmoPass(gl_FragCoord.xy / passSize); }
