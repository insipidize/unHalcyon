// Voxy LOD terrain, translucent blocks. Distant water gets the same sky
// reflection and sun glint as nearby water, just without ripples.

#include "/lib/settings.glsl"
#include "/lib/sky.glsl"
#include "/lib/lighting.glsl"
#include "/lib/fog.glsl"
#include "/lib/voxy.glsl"

layout(location = 0) out vec4 fragColor;

void voxy_emitFragment(VoxyFragmentParameters parameters) {
    vec4 albedo = parameters.sampledColour * parameters.tinting;

    vec3 playerPos = vxPlayerPos();
    float dist = length(playerPos);
    vec3 V = playerPos / max(dist, 1e-4);
    vec3 N = vxNormal(parameters.face);
    vec2 lm = clamp(parameters.lightMap, 0.0, 1.0);

    vec3 lightCol, ambientCol, lightDir;
    getLightColors(lightCol, ambientCol, lightDir);

    bool isWater = parameters.customId == uint(MAT_WATER);
    vec3 base = albedo.rgb * albedo.rgb;
    float alpha = albedo.a;
    if (isWater) {
        vec3 t = parameters.tinting.rgb;
        base  = mix(t * t, vec3(0.03, 0.20, 0.30), 0.3) * 0.55;
        alpha = WATER_ALPHA;
    }

    float sunVis;
    vec3 color = base * surfaceLight(N, lm, playerPos, vec3(0.0), lightCol, ambientCol, lightDir, 0.0, sunVis);

    if (isWater) {
        float f = 1.0 - abs(dot(N, V));
        float f2 = f * f;
        float fresnel = 0.03 + 0.97 * f2 * f2 * f;

        vec3 R = reflect(V, N);
#ifdef OVERWORLD
        R.y = abs(R.y);
        vec3 reflection = calcSky(R, getSunDir()) * smoothstep(0.15, 0.85, lm.y);
#else
        vec3 reflection = END_FOG_COLOR + ambientCol * 0.3;
#endif
        float RdotL = max(dot(R, lightDir), 0.0);
        float spec = (pow(RdotL, 900.0) * 14.0 + pow(RdotL, 48.0) * 0.45) * sunVis;
        reflection += lightCol * spec;

        color = mix(color, reflection, fresnel);
        alpha = mix(min(alpha + spec, 1.0), 1.0, fresnel);
    }

    color = applyFog(color, playerPos);
    fragColor = vec4(max(color, vec3(0.0)), alpha);
}
