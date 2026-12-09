// Water surface shape. One set of sine waves drives both the vertex
// displacement and the shading normals, so what you see move is what gets lit.
// Pure maths: no noise textures.

#define WAVE_AMPLITUDE 0.055

// Rolling swell, -1..1. Used to move the surface up and down.
float waveHeight(vec2 p) {
    float t = frameTimeCounter;
    return sin(dot(p, vec2( 0.80,  0.60)) * 0.55 + t * 1.1) * 0.5
         + sin(dot(p, vec2(-0.50,  0.86)) * 0.90 + t * 1.5) * 0.3
         + sin(dot(p, vec2( 0.30, -0.95)) * 1.60 + t * 2.1) * 0.2;
}

// Slope of the surface: the swell above (exaggerated a little so it reads)
// plus three finer ripples that fade with distance so they do not shimmer.
vec2 waveGradient(vec2 p, float dist) {
    float t = frameTimeCounter;

    vec2 swell = vec2( 0.80,  0.60) * (cos(dot(p, vec2( 0.80,  0.60)) * 0.55 + t * 1.1) * 0.275)
               + vec2(-0.50,  0.86) * (cos(dot(p, vec2(-0.50,  0.86)) * 0.90 + t * 1.5) * 0.270)
               + vec2( 0.30, -0.95) * (cos(dot(p, vec2( 0.30, -0.95)) * 1.60 + t * 2.1) * 0.320);

    vec2 ripple = vec2( 0.62, -0.78) * (cos(dot(p, vec2( 0.62, -0.78)) * 3.1 + t * 2.6) * 0.035)
                + vec2(-0.90, -0.43) * (cos(dot(p, vec2(-0.90, -0.43)) * 5.3 + t * 3.3) * 0.028)
                + vec2( 0.20,  0.98) * (cos(dot(p, vec2( 0.20,  0.98)) * 8.7 + t * 4.4) * 0.018);

    return swell * (WAVE_AMPLITUDE * 3.0 / (1.0 + dist * 0.004)) + ripple / (1.0 + dist * 0.03);
}
