// Forward lighting. Everything is shaded once, in the gbuffers pass, so there
// are no deferred lighting passes and no extra full-screen buffers.
// Also pasted into Voxy's LOD shader, so no uniform declarations in here
// except the shadow samplers (which LODs never use).

#ifdef USE_SHADOWS
uniform sampler2DShadow shadowtex1;

#if defined COLORED_SHADOWS && !defined NO_SHADOW_TINT
#define USE_SHADOW_TINT
uniform sampler2DShadow shadowtex0;
uniform sampler2D shadowcolor0;
#endif

// Returns the colour of the light that gets through: black in full shadow,
// white in the open, tinted behind stained glass and under water.
vec3 getShadow(vec3 shadowClip) {
    vec3 p = distortShadow(shadowClip) * 0.5 + 0.5;
    p.z -= 0.00006;
    float texel = 1.0 / float(shadowMapResolution);

#if SHADOW_FILTER == 0
    float s = texture(shadowtex1, p);
#elif SHADOW_FILTER == 1
    float o = 0.75 * texel;
    float s = 0.25 * (texture(shadowtex1, vec3(p.xy + vec2( o,  o), p.z))
                    + texture(shadowtex1, vec3(p.xy + vec2(-o,  o), p.z))
                    + texture(shadowtex1, vec3(p.xy + vec2( o, -o), p.z))
                    + texture(shadowtex1, vec3(p.xy + vec2(-o, -o), p.z)));
#else
    // Eight taps on a golden-angle spiral, rotated per pixel: a wide, smooth
    // penumbra without banding.
    float a = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715)))) * 6.2831853;
    vec2 v = vec2(cos(a), sin(a)) * (1.8 * texel);
    const mat2 golden = mat2(-0.7374, 0.6755, -0.6755, -0.7374);
    float s = 0.0;
    for (int i = 0; i < 8; i++) {
        s += texture(shadowtex1, vec3(p.xy + v * sqrt((float(i) + 0.5) * 0.125), p.z));
        v = golden * v;
    }
    s *= 0.125;
#endif

#ifdef USE_SHADOW_TINT
    // shadowtex1 only holds solid blocks, shadowtex0 also holds translucent
    // ones. Light that passes the first but not the second went through
    // something see-through, and picks up its colour.
    if (s > 0.0) {
        float s0 = texture(shadowtex0, p);
        if (s0 < s) {
            vec3 tint = texture(shadowcolor0, p.xy).rgb * 2.0;
            return vec3(s0) + tint * (s - s0);
        }
    }
#endif
    return vec3(s);
}
#endif

// Block light, minimum light and night vision. dist = distance from camera.
vec3 baseLight(vec2 lm, float dist) {
    float blk = lm.x;
#ifdef HANDLIGHT
    // A held torch lights its surroundings, with vanilla-like falloff.
    blk = max(blk, (float(max(heldBlockLightValue, heldBlockLightValue2)) - dist) / 15.0);
#endif
    float b = blk * blk;
    vec3 light = BLOCKLIGHT_COLOR * ((b * b * 1.7 + b * 0.4) * BLOCKLIGHT_STRENGTH);
    return light + vec3(0.85, 0.92, 1.0) * MIN_LIGHT + nightVision * 0.25;
}

// Normal-less lighting for particles, weather and other camera-facing quads.
vec3 simpleLight(vec2 lm, vec3 lightCol, vec3 ambientCol, float dist) {
    vec3 light = baseLight(lm, dist);
#ifdef OVERWORLD
    light += ambientCol * (lm.y * lm.y) + lightCol * (0.45 * smoothstep(0.70, 0.95, lm.y));
#else
    light += ambientCol + lightCol * 0.4;
#endif
    return light;
}

// Full surface lighting. sunVis returns how much direct light reaches the
// surface (used by water for its sun glint).
vec3 surfaceLight(vec3 N, vec2 lm, vec3 playerPos, vec3 shadowPos, vec3 lightCol, vec3 ambientCol, vec3 lightDir, float foliage, out float sunVis) {
    float dist = length(playerPos);
    vec3 light = baseLight(lm, dist);
    sunVis = 0.0;
#ifdef OVERWORLD
    //light += ambientCol * (lm.y * lm.y * (0.62 + 0.38 * N.y)); [-]

    float NdotL = max(dot(N, lightDir), 0.0);
    NdotL = mix(NdotL, 0.7, foliage * 0.6);

    // Skylight stands in for shadows where the shadow map does not reach.
    vec3 vis = vec3(smoothstep(0.75, 0.95, lm.y));

    float ambientShadow = 1.0;
#ifdef USE_SHADOWS
    float fade = clamp(dist / shadowDistance * 6.0 - 5.0, 0.0, 1.0);
    if (fade < 1.0 && NdotL > 0.001) vis = mix(getShadow(shadowPos), vis, fade);

    float shadowAmt = 1.0 - clamp(
        (vis.r + vis.g + vis.b) / 3.0,
        0.0,
        1.0
    );

e for     ambientShadow = mix(1.0, 0.95, shadowAmt);
#endif

    // reduce ambient light calculation inside shadows

    light += ambientCol
        * (lm.y * lm.y * (0.62 + 0.38 * N.y))
        * ambientShadow;

#if defined CAUSTICS && !defined USE_SHADOW_TINT
    // Fallback caustics while the camera is underwater. With coloured shadows
    // on, real ones are projected through the water by the shadow pass.
    if (isEyeInWater == 1) {
        float t = frameTimeCounter;
        vec2 q = playerPos.xz + cameraPosition.xz + (playerPos.y + cameraPosition.y) * 0.35;
        float c = sin(q.x * 1.7 + q.y * 1.1 + t * 1.3 + sin(q.y * 2.3 - t * 0.9))
                * sin(q.y * 1.9 - q.x * 0.8 + t * 1.1 + sin(q.x * 2.1 + t * 0.7));
        vis *= 0.55 + 1.3 * c * c;
    }
#endif

    sunVis = max(vis.r, max(vis.g, vis.b));
    light += lightCol * vis * NdotL;

    // Light shining through leaves when looking towards the sun.
    if (foliage > 0.0) {
        float back = max(dot(playerPos, lightDir), 0.0) * inversesqrt(max(dot(playerPos, playerPos), 1e-6));
        back *= back;
        light += lightCol * vis * (back * back * 0.35 * foliage);
    }
#else
    // Nether: ambient only (lightCol is zero). End: lit by the eclipse.
    light += ambientCol * (0.62 + 0.38 * N.y) + lightCol * max(dot(N, lightDir), 0.0);
    sunVis = 1.0;
#endif
    return light;
}
