// Every uniform the pack uses. Unused ones are stripped by the GLSL compiler.

uniform sampler2D gtexture;
uniform sampler2D colortex0;
uniform sampler2D depthtex0;
uniform sampler2D depthtex1;

uniform mat4 gbufferModelView;
uniform mat4 gbufferModelViewInverse;
uniform mat4 gbufferProjection;
uniform mat4 gbufferProjectionInverse;
uniform mat4 shadowModelView;
uniform mat4 shadowModelViewInverse;
uniform mat4 shadowProjection;

uniform vec3 sunPosition;
uniform vec3 shadowLightPosition;
uniform vec3 cameraPosition;
uniform vec3 fogColor;
uniform vec4 entityColor;

uniform float rainStrength;
uniform float frameTimeCounter;
uniform float far;
uniform float viewWidth;
uniform float viewHeight;
uniform float alphaTestRef;
uniform float nightVision;
uniform float blindness;

uniform int isEyeInWater;
uniform int renderStage;
uniform int heldBlockLightValue;
uniform int heldBlockLightValue2;

// Provided by Voxy (LOD distance in chunks). Stays 0 when Voxy is absent.
uniform int vxRenderDistance;
uniform ivec2 eyeBrightnessSmooth;

#ifndef MC_RENDER_STAGE_STARS
#define MC_RENDER_STAGE_STARS 6
#endif
