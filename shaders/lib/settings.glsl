// Halcyon Shaders - user options and Iris pipeline directives.
// Included by every program, so everything here must be valid in both stages.

// ---------------------------------------------------------------- Lighting
#define SHADOWS // Real-time sun and moon shadows. The single biggest performance cost.
#define SHADOW_FILTER 1 // 0 = one hardware-filtered tap, 1 = four taps, 2 = eight rotated taps (widest, smoothest edge). [0 1 2]
#define COLORED_SHADOWS // Stained glass tints the light passing through it, and water casts caustics on the bottom.
const int   shadowMapResolution = 1536;  // [1024 1536 2048 3072 4096]
const float shadowDistance      = 112.0; // [64.0 80.0 96.0 112.0 128.0 160.0 192.0]
const float sunPathRotation     = -30.0; // [-45.0 -30.0 -15.0 0.0 15.0 30.0 45.0]
#define BLOCKLIGHT_STRENGTH 1.0 // [0.5 0.75 1.0 1.25 1.5 2.0]
#define MIN_LIGHT 0.012 // Brightness of completely unlit caves. [0.0 0.006 0.012 0.025 0.05]
#define EMISSIVE_BLOCKS // Lava, glowstone, froglights etc. glow on their own.
#define HANDLIGHT // Held torches and other light sources light up their surroundings.
#define CAUSTICS // Rippling light on surfaces while the camera is underwater.

// -------------------------------------------------------------- Atmosphere
#define FOG_DENSITY 0.6 // [0.0 0.3 0.6 0.9 1.2 1.8]
#define WAVING_PLANTS // Grass, crops and leaves sway in the wind.
#define AURORA // Northern lights in the night sky.
#define AURORA_STRENGTH 1.5 // [0.5 1.0 1.5 2.0 3.0 4.0]
#define END_SKY_QUALITY 1 // 0 = simple, 1 = nebula, 2 = detailed nebula and extra stars. [0 1 2]
#define LIGHT_SHAFTS // Rays of light around the sun and moon.
#define SHAFT_SAMPLES 10 // [6 10 16 24]

// ------------------------------------------------------------------- Water
#define WATER_WAVES // The water surface rises, falls and ripples.
#define WATER_ALPHA 0.55 // Opacity of shallow water. Deep water is always nearly opaque. [0.35 0.45 0.55 0.65 0.75 0.85]

// --------------------------------------------------------- Post-processing
#define BLOOM // Soft glow around bright areas.
#define BLOOM_STRENGTH 0.10 // [0.05 0.10 0.15 0.20 0.30]
#define EXPOSURE 1.0 // [0.6 0.8 1.0 1.2 1.4 1.6]
#define SATURATION 1.1 // [0.8 0.9 1.0 1.1 1.2 1.3]
#define VIGNETTE // Slightly darkens the screen corners.

// ----------------------------------------------------- Internal constants
#define SHADOW_DISTORTION 0.85
#define SHADOW_Z_SCALE 0.25
#define BLOCKLIGHT_COLOR vec3(1.0, 0.56, 0.28)

// The End: direction of the eclipse that lights it, and its haze colour.
#define END_LIGHT_DIR vec3(0.4472, 0.5367, -0.7155)
#define END_FOG_COLOR vec3(0.030, 0.020, 0.050)

// Material ids, see block.properties
#define MAT_PLANT       10001
#define MAT_LEAVES      10002
#define MAT_WATER       10003
#define MAT_EMISSIVE    10004
#define MAT_PLANT_UPPER 10005

// ------------------------------------------------------- Iris directives
const bool  shadowHardwareFiltering = true;
const float shadowDistanceRenderMul = 1.0;
const float ambientOcclusionLevel   = 1.0;
const vec4  colortex0ClearColor     = vec4(0.0, 0.0, 0.0, 1.0);

/*
const int colortex0Format = R11F_G11F_B10F;
*/
