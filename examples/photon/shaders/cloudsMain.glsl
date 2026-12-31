// Draws one of the clouds' passes, by its define
out vec4 pixel;
void main()
{
   cloudLight();
   pixel = cloudPass(gl_FragCoord.xy, gl_FragCoord.xy * cloudMarchSize.zw);
}
