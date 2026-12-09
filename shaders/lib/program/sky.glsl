// Sky geometry. The sky gradient itself is drawn by the deferred pass, so
// these programs only contribute the things layered on top of it:
//   SKY_BASIC     stars (the vanilla sky dome, void and sunrise fan are dropped)
//   SKY_TEXTURED  sun and moon (the vanilla End sky is dropped)
// colortex0 is cleared to black, so their additive output can simply be added
// to the gradient later.

#include "/lib/settings.glsl"
#include "/lib/uniforms.glsl"

#ifdef VSH

out vec2 texcoord;
out vec4 tint;

void main() {
    texcoord = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    tint = gl_Color;
    gl_Position = ftransform();
}

#endif

#ifdef FSH

in vec2 texcoord;
in vec4 tint;

/* RENDERTARGETS: 0 */
layout(location = 0) out vec4 fragColor;

void main() {
#ifdef SKY_BASIC
#ifdef OVERWORLD
    if (renderStage != MC_RENDER_STAGE_STARS) discard;
    fragColor = vec4(tint.rgb * 1.5, tint.a);
#else
    discard;
#endif
#else
#ifdef OVERWORLD
    vec4 color = texture(gtexture, texcoord) * tint;
    color.rgb *= color.rgb * 3.0;
    fragColor = color;
#else
    // The End sky is fully procedural (see endSky in lib/skyfx.glsl).
    discard;
#endif
#endif
}

#endif
