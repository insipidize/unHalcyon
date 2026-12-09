// Wind animation, shared by the terrain and shadow passes so that shadows
// follow the moving geometry.

vec3 waveOffset(vec3 worldPos) {
    float t = frameTimeCounter;
    float a = sin(worldPos.x * 0.9 + worldPos.z * 0.6 + t * 1.7) + sin(worldPos.x * 2.1 - worldPos.z * 1.4 + t * 2.9) * 0.5;
    float b = sin(worldPos.z * 0.8 - worldPos.x * 0.5 + t * 1.4) + sin(worldPos.z * 2.3 + worldPos.x * 1.1 + t * 2.5) * 0.5;
    return vec3(a, 0.0, b) * (0.035 * (1.0 + rainStrength));
}

// isTop: whether this vertex is in the upper half of its quad.
// skyLight: plants that are indoors or underground stay still.
vec3 wavePlayerPos(vec3 playerPos, int id, bool isTop, float skyLight) {
    float amount = 0.0;
    if (id == MAT_PLANT)            amount = isTop ? 1.0 : 0.0;
    else if (id == MAT_PLANT_UPPER) amount = 1.0;
    else if (id == MAT_LEAVES)      amount = 0.5;

    if (amount > 0.0) playerPos += waveOffset(playerPos + cameraPosition) * (amount * skyLight);
    return playerPos;
}
