// The only full-screen pass besides final. Fills pixels where nothing was
// drawn with the procedural sky (plus the sun, moon and stars already in the
// buffer). Runs before translucents, so water and glass blend over it.
// Voxy copies its LOD depth into the depth buffer, so LODs are left alone.

#include "/lib/settings.glsl"
#include "/lib/uniforms.glsl"
#include "/lib/sky.glsl"

#ifdef VSH

void main() {
    gl_Position = ftransform();
}

#endif

#ifdef FSH

#include "/lib/skyfx.glsl"
#include "/lib/fog.glsl"

/* RENDERTARGETS: 0 */
layout(location = 0) out vec4 fragColor;

void main() {
    ivec2 texel = ivec2(gl_FragCoord.xy);
    vec3 color = texelFetch(colortex0, texel, 0).rgb;

    if (texelFetch(depthtex0, texel, 0).r >= 1.0) {
        if (isEyeInWater == 1) {
            color = waterFogColor();
        } else {
            vec2 ndc = gl_FragCoord.xy / vec2(viewWidth, viewHeight) * 2.0 - 1.0;
            vec3 viewDir = (gbufferProjectionInverse * vec4(ndc, 0.0, 1.0)).xyz;
            vec3 dir = normalize(mat3(gbufferModelViewInverse) * viewDir);
#ifdef OVERWORLD
            vec3 sunDir = getSunDir();
            vec3 sky = calcSky(dir, sunDir);
#ifdef AURORA
            float night = (1.0 - dayAmount(sunDir.y)) * (1.0 - rainStrength);
            if (night > 0.01) sky += aurora(dir) * night;
#endif
            color = sky + color * (1.0 - rainStrength);
#elif defined NETHER
            color = fogColor * fogColor;
#else
            color = endSky(dir);
#endif
        }
        color *= 1.0 - blindness;
    }

    fragColor = vec4(color, 1.0);
}

#endif
