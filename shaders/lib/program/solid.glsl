// Shared program for almost all world geometry. Variants are selected by the
// wrapper files with defines:
//   TERRAIN      block ids, waving plants, emissive blocks
//   ENTITIES     hurt/flash overlay colour
//   SIMPLE_LIGHT lightmap-only lighting, no normals or shadows (particles, weather)
//   UNLIT        no lighting at all (lines, eyes, beams); EMISSIVE brightens it
//   NO_TEXTURE   vertex colour only
//   NO_FOG       skip fog (additively blended geometry)
//   WEATHER      thinner rain and snow
//   RAW          output the texture untouched (block breaking overlay)

#include "/lib/settings.glsl"
#include "/lib/uniforms.glsl"
#include "/lib/sky.glsl"

#if defined SHADOWS && defined OVERWORLD && !defined SIMPLE_LIGHT && !defined UNLIT && !defined RAW
#define USE_SHADOWS
#endif

#include "/lib/distort.glsl"

// ============================================================== VERTEX
#ifdef VSH

#include "/lib/waving.glsl"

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

#ifdef TERRAIN
in vec2 mc_Entity;
in vec4 mc_midTexCoord;
#endif

void main() {
    texcoord = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    lmcoord  = clamp(((gl_TextureMatrix[1] * gl_MultiTexCoord1).xy - 0.03125) * 1.06667, 0.0, 1.0);
    tint     = gl_Color;

    vec3 viewPos = (gl_ModelViewMatrix * gl_Vertex).xyz;
    playerPos = (gbufferModelViewInverse * vec4(viewPos, 1.0)).xyz;

    normalW = mat3(gbufferModelViewInverse) * (gl_NormalMatrix * gl_Normal);
    normalW *= inversesqrt(max(dot(normalW, normalW), 1e-8));

    matId = 0;
#ifdef TERRAIN
    matId = int(mc_Entity.x + 0.5);
#ifdef WAVING_PLANTS
    playerPos = wavePlayerPos(playerPos, matId, gl_MultiTexCoord0.t < mc_midTexCoord.t, lmcoord.y);
#endif
    // Cross-shaped plants are lit as if they were part of the ground.
    if (matId == MAT_PLANT || matId == MAT_PLANT_UPPER) normalW = vec3(0.0, 1.0, 0.0);
    gl_Position = gl_ProjectionMatrix * (gbufferModelView * vec4(playerPos, 1.0));
#else
    gl_Position = ftransform();
#endif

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

void main() {
#ifdef NO_TEXTURE
    vec4 albedo = tint;
#else
    vec4 albedo = texture(gtexture, texcoord) * tint;
#endif
    if (albedo.a < alphaTestRef) discard;

#ifdef RAW
    fragColor = albedo;
#else

#ifdef ENTITIES
    albedo.rgb = mix(albedo.rgb, entityColor.rgb, entityColor.a);
#endif

    // Cheap gamma 2.0 approximation of sRGB -> linear.
    vec3 color = albedo.rgb * albedo.rgb;

#ifdef UNLIT
#ifdef EMISSIVE
    color *= 1.6;
#endif
#elif defined SIMPLE_LIGHT
    color *= simpleLight(lmcoord, lightCol, ambientCol, length(playerPos));
#else
    vec3 N = normalW * inversesqrt(max(dot(normalW, normalW), 1e-8));
    float foliage = matId == MAT_LEAVES ? 1.0 : 0.0;
    float sunVis;
    vec3 light = surfaceLight(N, lmcoord, playerPos, shadowPos, lightCol, ambientCol, lightDir, foliage, sunVis);
#ifdef EMISSIVE_BLOCKS
    if (matId == MAT_EMISSIVE) light += 1.0 + 2.5 * luma(color);
#endif
    color *= light;
#endif

#ifndef NO_FOG
    color = applyFog(color, playerPos);
#endif

#ifdef WEATHER
    albedo.a *= 0.6;
#endif

    fragColor = vec4(max(color, vec3(0.0)), albedo.a);
#endif
}

#endif
