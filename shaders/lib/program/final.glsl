// Final pass: light shafts, bloom, tonemapping and grading in a single
// full-screen shader. Bloom reuses the hardware mip chain of the scene buffer
// instead of running dedicated blur passes.

#include "/lib/settings.glsl"
#include "/lib/uniforms.glsl"
#include "/lib/sky.glsl"

#if defined LIGHT_SHAFTS && defined OVERWORLD
#define USE_SHAFTS
#endif

#ifdef VSH

out vec2 texcoord;
flat out vec2 lightScreen;
flat out vec3 shaftCol;

void main() {
    gl_Position = ftransform();
    texcoord = gl_MultiTexCoord0.xy;

    lightScreen = vec2(0.5);
    shaftCol = vec3(0.0);
#ifdef USE_SHAFTS
    // Where the sun or moon is on screen. Shafts are off when it is behind us.
    vec4 clip = gbufferProjection * vec4(shadowLightPosition, 1.0);
    if (clip.w > 0.0) {
        lightScreen = clip.xy / clip.w * 0.5 + 0.5;
        vec3 lightCol, ambientCol, lightDir;
        getLightColors(lightCol, ambientCol, lightDir);
        shaftCol = lightCol * 0.11;
    }
#endif
}

#endif

#ifdef FSH

#ifdef BLOOM
const bool colortex0MipmapEnabled = true;
#endif

in vec2 texcoord;
flat in vec2 lightScreen;
flat in vec3 shaftCol;

layout(location = 0) out vec4 fragColor;

void main() {
    vec2 uv = texcoord;
    float dither = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715))));

    // Gentle refraction wobble while submerged.
    if (isEyeInWater == 1) {
        float t = frameTimeCounter;
        uv += vec2(sin(uv.y * 40.0 + t * 2.5), cos(uv.x * 40.0 + t * 2.1)) * 0.0015;
    }

    vec3 color = textureLod(colortex0, uv, 0.0).rgb;

#ifdef BLOOM
    vec3 bloom = textureLod(colortex0, uv, 3.0).rgb * 0.30
               + textureLod(colortex0, uv, 4.5).rgb * 0.35
               + textureLod(colortex0, uv, 6.0).rgb * 0.35;
    if (!any(isnan(bloom))) color = mix(color, bloom, BLOOM_STRENGTH);
#endif

#ifdef USE_SHAFTS
    // Screen-space light shafts: march towards the sun and count how much open
    // sky is in the way. Only runs for pixels near an on-screen sun.
    if (shaftCol.r + shaftCol.g + shaftCol.b > 0.05 && isEyeInWater == 0) {
        vec2 delta = lightScreen - texcoord;
        float falloff = max(1.0 - length(delta * vec2(viewWidth / viewHeight, 1.0)) * 0.9, 0.0);
        if (falloff > 0.0) {
            vec2 stepUV = delta / float(SHAFT_SAMPLES);
            vec2 p = texcoord + stepUV * dither;
            float open = 0.0;
            for (int i = 0; i < SHAFT_SAMPLES; i++) {
                open += step(1.0, textureLod(depthtex0, p, 0.0).r);
                p += stepUV;
            }
            color += shaftCol * (open / float(SHAFT_SAMPLES) * falloff * falloff);
        }
    }
#endif

    color *= EXPOSURE;

    // ACES filmic approximation (Narkowicz), then display gamma.
    color = clamp((color * (2.51 * color + 0.03)) / (color * (2.43 * color + 0.59) + 0.14), 0.0, 1.0);
    color = pow(color, vec3(1.0 / 2.2));

    color = mix(vec3(dot(color, vec3(0.2126, 0.7152, 0.0722))), color, SATURATION);

#ifdef VIGNETTE
    vec2 d = texcoord - 0.5;
    color *= 1.0 - dot(d, d) * 0.5;
#endif

    // Dither to hide banding in sky gradients.
    color += (dither - 0.5) / 255.0;

    fragColor = vec4(color, 1.0);
}

#endif
