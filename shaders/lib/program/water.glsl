// Translucent terrain: water, stained glass, ice, slime...
// Water gets real waves (the surface moves, and is lit by the same wave
// function), depth-based colour and opacity, shoreline foam, a fresnel sky
// reflection and a mirror image of the sun. The reflection is the analytic
// sky, not a screen-space trace, so it costs almost nothing.

#include "/lib/settings.glsl"
#include "/lib/uniforms.glsl"
#include "/lib/sky.glsl"

#if defined SHADOWS && defined OVERWORLD
#define USE_SHADOWS
#endif
// The water surface must not be tinted by its own entry in the shadow map.
#define NO_SHADOW_TINT

#include "/lib/distort.glsl"
#include "/lib/water.glsl"

// ============================================================== VERTEX
#ifdef VSH

out vec2 texcoord;
out vec2 lmcoord;
out vec4 tint;
out vec3 normalW;
out vec3 playerPos;
out vec3 shadowPos;
flat out vec3 lightCol;
flat out vec3 ambientCol;
flat out vec3 lightDir;
flat out int matId;

in vec2 mc_Entity;

void main() {
    texcoord = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    lmcoord  = clamp(((gl_TextureMatrix[1] * gl_MultiTexCoord1).xy - 0.03125) * 1.06667, 0.0, 1.0);
    tint     = gl_Color;

    vec3 viewPos = (gl_ModelViewMatrix * gl_Vertex).xyz;
    playerPos = (gbufferModelViewInverse * vec4(viewPos, 1.0)).xyz;

    normalW = mat3(gbufferModelViewInverse) * (gl_NormalMatrix * gl_Normal);
    normalW *= inversesqrt(max(dot(normalW, normalW), 1e-8));

    matId = int(mc_Entity.x + 0.5);

#ifdef WATER_WAVES
    if (matId == MAT_WATER) {
        // Only the surface moves (vertices that are not on a block boundary),
        // and only downwards, so the water never pokes through the shore.
        vec3 worldPos = playerPos + cameraPosition;
        if (fract(worldPos.y + 0.01) > 0.05) {
            playerPos.y += (waveHeight(worldPos.xz) - 1.0) * WAVE_AMPLITUDE;
        }
    }
#endif
    gl_Position = gl_ProjectionMatrix * (gbufferModelView * vec4(playerPos, 1.0));

    getLightColors(lightCol, ambientCol, lightDir);

    shadowPos = vec3(0.0);
#ifdef USE_SHADOWS
    shadowPos = calcShadowPos(playerPos, normalW);
#endif
}

#endif

// ============================================================ FRAGMENT
#ifdef FSH

#include "/lib/lighting.glsl"
#include "/lib/skyfx.glsl"
#include "/lib/fog.glsl"

in vec2 texcoord;
in vec2 lmcoord;
in vec4 tint;
in vec3 normalW;
in vec3 playerPos;
in vec3 shadowPos;
flat in vec3 lightCol;
flat in vec3 ambientCol;
flat in vec3 lightDir;
flat in int matId;

/* RENDERTARGETS: 0 */
layout(location = 0) out vec4 fragColor;

// Distance in front of the camera for a depth buffer value.
float viewDepth(float depth) {
    vec2 zw = (depth * 2.0 - 1.0) * gbufferProjectionInverse[2].zw + gbufferProjectionInverse[3].zw;
    return -zw.x / max(zw.y, 1e-6);
}

void main() {
    vec4 albedo = texture(gtexture, texcoord) * tint;
    if (albedo.a < alphaTestRef) discard;

    float dist = length(playerPos);
    vec3 V = playerPos / max(dist, 1e-4);
    vec3 N = normalW * inversesqrt(max(dot(normalW, normalW), 1e-8));

    bool isWater = matId == MAT_WATER;
    vec3 base = albedo.rgb * albedo.rgb;
    float alpha = albedo.a;

    if (isWater) {
        vec2 worldXZ = playerPos.xz + cameraPosition.xz;
        bool surface = N.y > 0.5;

        // How much water the view ray crosses before hitting the bottom:
        // one depth lookup. Shallow water is clear and turquoise, deep water
        // is dark and nearly opaque.
        float thickness = 6.0;
        if (isEyeInWater == 0) {
            float front = viewDepth(gl_FragCoord.z);
            float back  = viewDepth(texelFetch(depthtex1, ivec2(gl_FragCoord.xy), 0).r);
            thickness = max(back - front, 0.0) * dist / max(front, 1e-3);
        }
        float deep = 1.0 - exp(-thickness * 0.30);

        vec3 waterTint = tint.rgb * tint.rgb;
        vec3 shallowCol = mix(waterTint, vec3(0.05, 0.36, 0.38), 0.45) * 0.70;
        vec3 deepCol    = waterTint * 0.33 + vec3(0.0, 0.015, 0.04);
        base  = mix(shallowCol, deepCol, deep);
        alpha = mix(WATER_ALPHA * 0.45, 0.94, deep);

#ifdef WATER_WAVES
        if (surface) {
            vec2 g = waveGradient(worldXZ, dist);
            N = normalize(vec3(-g.x, 1.0, -g.y));
        }
#endif

        // Foam where the water meets the shore, breathing with the swell.
        if (surface && thickness < 0.7) {
            float foam = 1.0 - smoothstep(0.0, 0.38 + 0.22 * waveHeight(worldXZ), thickness);
            base  = mix(base, vec3(0.85), foam * 0.75);
            alpha = max(alpha, foam * 0.85);
        }
    }

    float sunVis;
    vec3 color = base * surfaceLight(N, lmcoord, playerPos, shadowPos, lightCol, ambientCol, lightDir, 0.0, sunVis);

    if (isWater) {
        float f = 1.0 - abs(dot(N, V));
        float f2 = f * f;
        float fresnel = 0.03 + 0.97 * f2 * f2 * f;

        vec3 R = reflect(V, N);
#ifdef OVERWORLD
        R.y = abs(R.y);
        vec3 sunDir = getSunDir();
        vec3 reflection = calcSky(R, sunDir);
#ifdef AURORA
        float night = (1.0 - dayAmount(sunDir.y)) * (1.0 - rainStrength);
        if (night > 0.01) reflection += aurora(R) * night;
#endif
        // No sky reflections deep inside caves.
        reflection *= smoothstep(0.15, 0.85, lmcoord.y);
#elif defined END
        vec3 reflection = endSky(R);
#else
        vec3 reflection = fogColor * fogColor;
#endif
        // Mirror image of the sun (or moon, or the End's eclipse): a tight
        // bright core inside a wide soft streak, both broken up by the waves.
        float RdotL = max(dot(R, lightDir), 0.0);
        float spec = (pow(RdotL, 900.0) * 14.0 + pow(RdotL, 48.0) * 0.45) * sunVis;
        reflection += lightCol * spec;
        alpha = min(alpha + spec, 1.0);
        color = mix(color, reflection, fresnel);
        alpha = mix(alpha, 1.0, fresnel);
    }

    color = applyFog(color, playerPos);
    fragColor = vec4(max(color, vec3(0.0)), alpha);
}

#endif
