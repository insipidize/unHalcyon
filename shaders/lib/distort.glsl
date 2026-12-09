// Shadow map distortion: spends most of the shadow map's texels near the
// player, so a small map still gives crisp close-up shadows.

float distortFactor(vec2 p) {
    return length(p) * SHADOW_DISTORTION + (1.0 - SHADOW_DISTORTION);
}

vec3 distortShadow(vec3 clip) {
    return vec3(clip.xy / distortFactor(clip.xy), clip.z * SHADOW_Z_SCALE);
}

vec3 toShadowClip(vec3 playerPos) {
    vec3 shadowView = (shadowModelView * vec4(playerPos, 1.0)).xyz;
    return (shadowProjection * vec4(shadowView, 1.0)).xyz;
}

// Undistorted shadow clip position, pushed along the surface normal by roughly
// one shadow texel to prevent acne. Linear, so it can be computed per vertex
// and interpolated; the fragment shader only has to apply the distortion.
vec3 calcShadowPos(vec3 playerPos, vec3 normal) {
    vec3 clip = toShadowClip(playerPos);
    float f = distortFactor(clip.xy);
    float texel = (2.0 * shadowDistance / float(shadowMapResolution)) * f * f / (1.0 - SHADOW_DISTORTION);
    return toShadowClip(playerPos + normal * (0.03 + texel * 1.2));
}
