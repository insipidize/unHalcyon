// Shadow map pass. Solid blocks only write depth. With coloured shadows on,
// translucent blocks are drawn too and write the colour of the light they let
// through: stained glass tints it, water tints it and focuses it into caustics.

#include "/lib/settings.glsl"
#include "/lib/uniforms.glsl"
#include "/lib/distort.glsl"

#ifdef VSH

#include "/lib/waving.glsl"

out vec2 texcoord;
out vec4 tint;
out vec2 worldXZ;
flat out int matId;

in vec2 mc_Entity;
in vec4 mc_midTexCoord;

void main() {
    texcoord = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    tint = gl_Color;
    matId = int(mc_Entity.x + 0.5);

    vec3 playerPos = (shadowModelViewInverse * (gl_ModelViewMatrix * gl_Vertex)).xyz;
#ifdef WAVING_PLANTS
    float skyLight = clamp(((gl_TextureMatrix[1] * gl_MultiTexCoord1).y - 0.03125) * 1.06667, 0.0, 1.0);
    playerPos = wavePlayerPos(playerPos, matId, gl_MultiTexCoord0.t < mc_midTexCoord.t, skyLight);
#endif
    worldXZ = playerPos.xz + cameraPosition.xz;

    gl_Position = gl_ProjectionMatrix * (shadowModelView * vec4(playerPos, 1.0));
    gl_Position.xyz = distortShadow(gl_Position.xyz);
}

#endif

#ifdef FSH

in vec2 texcoord;
in vec4 tint;
in vec2 worldXZ;
flat in int matId;

layout(location = 0) out vec4 shadowColor;

void main() {
    vec4 albedo = texture(gtexture, texcoord) * tint;
    if (albedo.a < 0.1) discard;

    // Stored at half strength so values above 1 (caustic highlights) survive
    // the 8-bit buffer. White for anything solid.
    vec3 light = vec3(1.0);
#ifdef COLORED_SHADOWS
    if (matId == MAT_WATER) {
        light = vec3(0.55, 0.85, 1.0);
#ifdef CAUSTICS
        float t = frameTimeCounter;
        float c = sin(worldXZ.x * 1.7 + worldXZ.y * 1.1 + t * 1.3 + sin(worldXZ.y * 2.3 - t * 0.9))
                * sin(worldXZ.y * 1.9 - worldXZ.x * 0.8 + t * 1.1 + sin(worldXZ.x * 2.1 + t * 0.7));
        light *= 0.60 + 1.3 * c * c;
#endif
    } else if (albedo.a < 0.99) {
        light = mix(vec3(1.0), albedo.rgb * albedo.rgb * 1.5, sqrt(albedo.a));
    }
#endif
    shadowColor = vec4(min(light, vec3(2.0)) * 0.5, 1.0);
}

#endif
