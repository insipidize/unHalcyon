// Voxy LOD terrain, solid blocks. Shaded with the same lighting and fog as
// regular chunks so the two blend together. LODs sit beyond the shadow
// distance, so they use skylight instead of the shadow map.

#include "/lib/settings.glsl"
#include "/lib/sky.glsl"
#include "/lib/lighting.glsl"
#include "/lib/fog.glsl"
#include "/lib/voxy.glsl"

layout(location = 0) out vec4 fragColor;

void voxy_emitFragment(VoxyFragmentParameters parameters) {
    vec3 albedo = parameters.sampledColour.rgb * parameters.tinting.rgb;
    vec3 color = albedo * albedo;

    vec3 playerPos = vxPlayerPos();
    vec3 N = vxNormal(parameters.face);
    vec2 lm = clamp(parameters.lightMap, 0.0, 1.0);

    vec3 lightCol, ambientCol, lightDir;
    getLightColors(lightCol, ambientCol, lightDir);

    float foliage = parameters.customId == uint(MAT_LEAVES) ? 1.0 : 0.0;
    float sunVis;
    vec3 light = surfaceLight(N, lm, playerPos, vec3(0.0), lightCol, ambientCol, lightDir, foliage, sunVis);
#ifdef EMISSIVE_BLOCKS
    if (parameters.customId == uint(MAT_EMISSIVE)) light += 1.0 + 2.5 * luma(color);
#endif

    color = applyFog(color * light, playerPos);
    fragColor = vec4(max(color, vec3(0.0)), 1.0);
}
