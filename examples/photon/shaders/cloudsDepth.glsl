// How far the scene is, as the clouds' passes want it: along the view, over the far distance; 1 for the sky
uniform sampler2D guideTex;
uniform sampler2D marchTex;
uniform sampler2D historyTex;
#define CLOUD_LOAD_MARCH(p) texelFetch(marchTex, ivec2(p), 0)
#define CLOUD_SAMPLE_HISTORY(uv) textureLod(historyTex, uv, 0.0)
float phSceneDepth(vec2 uv)
{
   float d = textureLod(guideTex, uv, 0.0).w;
   return d < 0.0 ? 1.0 : min(d * dot(phRay(uv), camForward.xyz) / camForward.w, 0.9998);
}
#define CLOUD_SCENE_DEPTH(uv) phSceneDepth(uv)
