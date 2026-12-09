// Procedural sky and the light colours derived from it.
// The same sky function feeds the sky itself, distance fog and water
// reflections, which is what lets terrain melt seamlessly into the horizon.

float luma(vec3 c) { return dot(c, vec3(0.2126, 0.7152, 0.0722)); }

#ifdef OVERWORLD

vec3 getSunDir()   { return normalize(mat3(gbufferModelViewInverse) * sunPosition); }
vec3 getLightDir() { return normalize(mat3(gbufferModelViewInverse) * shadowLightPosition); }

float dayAmount(float sunY) { return smoothstep(-0.10, 0.20, sunY); }

float duskAmount(float sunY) {
    float d = clamp(1.0 - abs(sunY - 0.03) * 3.5, 0.0, 1.0);
    return d * d;
}

vec3 calcSky(vec3 dir, vec3 sunDir) {
    float day  = dayAmount(sunDir.y);
    float dusk = duskAmount(sunDir.y);

    float h = 1.0 - max(dir.y, 0.0);
    h *= h;
    h *= h;

    vec3 zenith = mix(vec3(0.006, 0.010, 0.024), vec3(0.14, 0.33, 0.80), day);
    vec3 haze   = mix(vec3(0.016, 0.026, 0.050), vec3(0.55, 0.74, 0.98), day);

    float toSun = dot(dir, sunDir) * 0.5 + 0.5;
    float glow  = toSun * toSun;

    haze   = mix(haze,   vec3(1.10, 0.50, 0.19), dusk * (0.25 + 0.75 * glow));
    zenith = mix(zenith, vec3(0.16, 0.15, 0.36), dusk * 0.45);

    vec3 sky = mix(zenith, haze, h);

    // Warm halo around the sun.
    glow *= glow;
    glow *= glow;
    glow *= glow;
    sky += vec3(1.0, 0.72, 0.42) * (glow * 0.30 * day);

    // Overcast.
    sky = mix(sky, vec3(0.50, 0.55, 0.60) * luma(sky), rainStrength * 0.85);
    return sky;
}

void getLightColors(out vec3 lightCol, out vec3 ambientCol, out vec3 lightDir) {
    vec3 sunDir = getSunDir();
    lightDir = getLightDir();

    float day  = dayAmount(sunDir.y);
    float dusk = duskAmount(sunDir.y);

    vec3 sun  = mix(vec3(2.90, 2.72, 2.42), vec3(2.50, 1.18, 0.44), dusk);
    vec3 moon = vec3(0.034, 0.050, 0.092);

    lightCol  = sunDir.y > 0.0 ? sun : moon;
    lightCol *= smoothstep(0.0, 0.12, lightDir.y) * (1.0 - rainStrength * 0.85);

    ambientCol = mix(vec3(0.030, 0.045, 0.085), vec3(0.40, 0.54, 0.82), day);
    ambientCol = mix(ambientCol, vec3(0.34, 0.27, 0.36), dusk * 0.5);
    ambientCol = mix(ambientCol, vec3(luma(ambientCol)) * 0.85, rainStrength * 0.6);
}

#elif defined NETHER

void getLightColors(out vec3 lightCol, out vec3 ambientCol, out vec3 lightDir) {
    lightCol   = vec3(0.0);
    ambientCol = fogColor * fogColor * 0.9 + vec3(0.11, 0.075, 0.06);
    lightDir   = vec3(0.0, 1.0, 0.0);
}

#else

void getLightColors(out vec3 lightCol, out vec3 ambientCol, out vec3 lightDir) {
    // Cold violet light from the eclipse ring drawn by endSky().
    lightCol   = vec3(0.72, 0.56, 1.00);
    ambientCol = vec3(0.15, 0.12, 0.23);
    lightDir   = END_LIGHT_DIR;
}

#endif
