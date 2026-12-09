// Distance fog, applied in the forward pass. In the overworld the fog colour
// is the sky colour in the view direction, hiding the edge of the world.
// Also pasted into Voxy's LOD shader: no uniform declarations in here.

vec3 waterFogColor() {
#ifdef OVERWORLD
    float day = dayAmount(getSunDir().y);
#else
    float day = 0.3;
#endif
    float eyeSky = float(eyeBrightnessSmooth.y) / 240.0;
    return vec3(0.015, 0.09, 0.16) * ((0.15 + 0.85 * day) * (0.2 + 0.8 * eyeSky));
}

// Distance at which the world ends. With Voxy installed that is the LOD
// distance, so regular chunks no longer fade out where the LODs take over.
float fogEnd() {
    return vxRenderDistance > 0 ? max(far, float(vxRenderDistance) * 16.0) : far;
}

vec3 applyFog(vec3 color, vec3 playerPos) {
    float dist = length(playerPos);

    if (isEyeInWater == 1) {
        color = mix(color, waterFogColor(), 1.0 - exp(-dist * 0.07));
    } else if (isEyeInWater == 2) {
        color = mix(color, vec3(2.0, 0.35, 0.04), 1.0 - exp(-dist * 1.5));
    } else if (isEyeInWater == 3) {
        color = mix(color, vec3(0.75, 0.85, 1.0), 1.0 - exp(-dist * 0.8));
    } else {
        float end = fogEnd();
        float rel = dist / end;
        float border = smoothstep(0.80, 0.98, length(playerPos.xz) / end);
#ifdef OVERWORLD
        float eyeSky = float(eyeBrightnessSmooth.y) / 240.0;
        vec3 fogCol = calcSky(playerPos / max(dist, 1e-4), getSunDir()) * (0.06 + 0.94 * eyeSky * eyeSky);
        float atm = 1.0 - exp(-rel * rel * (FOG_DENSITY * (1.0 + 3.0 * rainStrength)));
#elif defined NETHER
        vec3 fogCol = fogColor * fogColor;
        float atm = 1.0 - exp(-min(dist, 384.0) * 0.012 - rel * rel * FOG_DENSITY);
#else
        vec3 fogCol = END_FOG_COLOR;
        float atm = 1.0 - exp(-rel * rel * FOG_DENSITY * 1.5);
#endif
        color = mix(color, fogCol, 1.0 - (1.0 - atm) * (1.0 - border));
    }

    return color * (1.0 - blindness * clamp(dist * 0.2, 0.0, 1.0));
}
