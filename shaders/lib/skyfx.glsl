// Sky extras: the overworld aurora and the whole End sky. They run on sky
// pixels in the deferred pass and in water reflections. All procedural.

#ifdef OVERWORLD

// One curtain of light on a plane overhead.
float auroraCurtain(vec2 p, float t) {
    float band = sin(p.x * 1.2 + sin(p.y * 0.7 + t) * 1.5 + t);
    band = smoothstep(0.35, 1.0, band);
    float rays = 0.5 + 0.5 * sin(p.x * 9.0 + p.y * 3.0 + sin(p.y * 2.0 - t * 3.0) * 2.0);
    return band * (0.35 + 0.65 * rays);
}

// Two overlapping curtains, green near the horizon and violet overhead, with
// a slow pulse. Scaled by AURORA_STRENGTH.
vec3 aurora(vec3 dir) {
    if (dir.y < 0.05) return vec3(0.0);

    vec2 p = dir.xz / (dir.y + 0.08);
    float t = frameTimeCounter * 0.05;

    float glow = auroraCurtain(p, t) + auroraCurtain(p.yx * 0.7 + 4.0, t * 0.8 + 2.0) * 0.6;
    float fade = smoothstep(0.05, 0.28, dir.y) * (1.0 - smoothstep(0.50, 1.05, dir.y));
    float pulse = 0.8 + 0.2 * sin(frameTimeCounter * 0.35 + p.x);

    vec3 col = mix(vec3(0.05, 0.95, 0.42), vec3(0.50, 0.20, 0.95), clamp(dir.y * 1.6 - 0.1, 0.0, 1.0));
    return col * (glow * fade * pulse * 0.20 * AURORA_STRENGTH);
}

#elif defined END

float hash12(vec2 p) {
    vec3 p3 = fract(vec3(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}

#if END_SKY_QUALITY > 0
float valueNoise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash12(i), hash12(i + vec2(1.0, 0.0)), f.x),
               mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0, 1.0)), f.x), f.y);
}
#endif

// One twinkling star per grid cell, in roughly one cell out of seven.
vec3 endStars(vec2 sp) {
    vec2 cell = floor(sp);
    float r = hash12(cell);
    if (r < 0.86) return vec3(0.0);
    vec2 c = fract(sp) - 0.5 - (vec2(hash12(cell + 17.0), hash12(cell + 31.0)) - 0.5) * 0.6;
    float star = 1.0 - smoothstep(0.0, 0.14, length(c));
    return vec3(0.80, 0.70, 1.00) * (star * (0.6 + 0.4 * sin(frameTimeCounter * 2.0 + r * 60.0)) * 1.5);
}

// Violet void, drifting nebula clouds, twinkling stars and a black eclipse
// with a glowing ring. The ring sits at END_LIGHT_DIR, the direction the End's
// light comes from, so terrain is lit from the thing you can see in the sky.
//   END_SKY_QUALITY 0: nebula from two sine bands (no noise lookups at all)
//   END_SKY_QUALITY 1: three octaves of value noise
//   END_SKY_QUALITY 2: warped, four-octave nebula and a second star field
vec3 endSky(vec3 dir) {
    vec3 col = mix(vec3(0.010, 0.006, 0.020), vec3(0.030, 0.018, 0.055), dir.y * 0.5 + 0.5);

    vec2 p = dir.xz / (abs(dir.y) + 0.55) * 1.6 + dir.y * 0.8;
    float t = frameTimeCounter * 0.01;

#if END_SKY_QUALITY == 0
    float n = 0.5 + 0.25 * sin(p.x * 1.3 + sin(p.y * 0.9 + t * 4.0) * 1.2) + 0.25 * sin(p.y * 1.7 - p.x * 0.6 + t * 3.0);
    vec3 nebulaCol = mix(vec3(0.30, 0.06, 0.45), vec3(0.05, 0.35, 0.40), 0.5 + 0.5 * sin(p.x * 0.6 + p.y * 0.4));
    col += nebulaCol * (smoothstep(0.50, 0.98, n) * 0.28);
#else
#if END_SKY_QUALITY == 2
    vec2 q = p + (vec2(valueNoise(p * 0.9 + t), valueNoise(p * 0.9 + 7.0 - t)) - 0.5) * 1.3;
    float n = valueNoise(q + t) * 0.46 + valueNoise(q * 2.1 - t) * 0.28 + valueNoise(q * 4.3 + 3.0) * 0.17 + valueNoise(q * 8.9) * 0.09;
#else
    vec2 q = p;
    float n = valueNoise(q + t) * 0.5 + valueNoise(q * 2.1 - t) * 0.3 + valueNoise(q * 4.3 + 3.0) * 0.2;
#endif
    vec3 nebulaCol = mix(vec3(0.30, 0.06, 0.45), vec3(0.05, 0.35, 0.40), valueNoise(q * 0.7 + 11.0));
    col += nebulaCol * (smoothstep(0.42, 0.85, n) * 0.35);
#endif

    col += endStars(p * 40.0);
#if END_SKY_QUALITY == 2
    col += endStars(p * 95.0 + 13.0) * 0.5;
#endif

    float a = 1.0 - dot(dir, END_LIGHT_DIR);
    col *= smoothstep(0.0046, 0.0058, a);
    col += vec3(0.85, 0.60, 1.00) * (exp(-abs(a - 0.0060) * 900.0) * 3.0 + exp(-a * 30.0) * 0.30);

    return col;
}

#endif
