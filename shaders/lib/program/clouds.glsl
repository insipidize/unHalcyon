// Vanilla cloud geometry, relit with the pack's sun and sky colours and faded
// into the sky at a distance.

#include "/lib/settings.glsl"
#include "/lib/uniforms.glsl"
#include "/lib/sky.glsl"

#ifdef VSH

out vec2 texcoord;
out vec4 tint;
out vec3 playerPos;
flat out vec3 lightCol;
flat out vec3 ambientCol;

void main() {
    texcoord = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    tint = gl_Color;
    playerPos = (gbufferModelViewInverse * (gl_ModelViewMatrix * gl_Vertex)).xyz;
    gl_Position = ftransform();

    vec3 lightDir;
    getLightColors(lightCol, ambientCol, lightDir);
}

#endif

#ifdef FSH

in vec2 texcoord;
in vec4 tint;
in vec3 playerPos;
flat in vec3 lightCol;
flat in vec3 ambientCol;

/* RENDERTARGETS: 0 */
layout(location = 0) out vec4 fragColor;

void main() {
    float alpha = texture(gtexture, texcoord).a * tint.a;
    if (alpha < alphaTestRef) discard;

    // Face normal from screen-space derivatives: works on every game version
    // regardless of how the cloud mesh is built.
    vec3 n = cross(dFdx(playerPos), dFdy(playerPos));
    float ny = n.y * inversesqrt(max(dot(n, n), 1e-12));
    vec3 color = (ambientCol * 1.1 + lightCol * 0.42) * (0.8 + 0.2 * ny);

    float fade = clamp(length(playerPos.xz) / max(far * 1.6, 384.0), 0.0, 1.0);
    fade *= fade;
#ifdef OVERWORLD
    color = mix(color, calcSky(normalize(playerPos), getSunDir()), fade * 0.9);
#endif

    color *= 1.0 - blindness;
    fragColor = vec4(max(color, vec3(0.0)), alpha * (1.0 - fade) * 0.9);
}

#endif
