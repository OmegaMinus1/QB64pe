// What the clouds read: their noise, and their light from the probe
#define CLOUD_CONSTS_DECLARED
uniform vec4 cloudLayer;
uniform vec4 cloudShape;
uniform vec4 cloudCover;
uniform vec4 cloudWind;
uniform vec4 cloudWind2;
uniform vec4 cloudMarch;
uniform vec4 cloudShadowMap;
uniform vec4 cloudLook;      // x silver lining, y the wind's direction, z how much light the weather leaves
#define cloudSunDir lightDir
vec4 cloudSunColor, cloudAmbient, cloudAmbientLow, cloudHaze;

uniform sampler2D shapeTex;
uniform sampler2D detailTex;
uniform sampler2D weatherTex;
#define CLOUD_SAMPLE_SHAPE(uv) textureLod(shapeTex, uv, 0.0)
#define CLOUD_SAMPLE_DETAIL(uv) textureLod(detailTex, uv, 0.0)
#define CLOUD_SAMPLE_WEATHER(uv) textureLod(weatherTex, uv, 0.0)

void cloudLight()
{
   cloudSunColor = vec4(phSunLight() * lightDir.w, cloudLook.x);
   cloudAmbient = vec4(phSkyLight() * 0.55 * cloudLook.z, cloudLook.y);
   cloudAmbientLow = vec4(cloudAmbient.rgb * vec3(0.3, 0.3, 0.35), 0.0);
   cloudHaze = vec4(phHorizon(), cloudLayer.w / 3.0);
}
