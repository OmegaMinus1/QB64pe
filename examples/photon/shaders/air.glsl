// The atmosphere's tables, as the passes read them
uniform sampler2D transmittanceTex;
uniform sampler2D multiScatterTex;
uniform sampler2D skyViewTex;
#define ATMO_SAMPLE_TRANSMITTANCE(uv) textureLod(transmittanceTex, uv, 0.0)
#define ATMO_SAMPLE_MULTISCATTER(uv) textureLod(multiScatterTex, uv, 0.0)
#define SKY_VIEW(uv) textureLod(skyViewTex, uv, 0.0)
