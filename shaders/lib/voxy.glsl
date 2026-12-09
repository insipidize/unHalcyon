// Helpers for Voxy's LOD shader patches. Voxy pastes the patch into its own
// fragment shader and injects the uniforms listed in voxy.json, so nothing
// here (or in the libs the patches include) may declare a uniform.

// Camera-relative world position of the LOD fragment being shaded.
vec3 vxPlayerPos() {
    vec3 ndc = vec3(gl_FragCoord.xy / vec2(viewWidth, viewHeight), gl_FragCoord.z) * 2.0 - 1.0;
    vec4 view = vxProjInv * vec4(ndc, 1.0);
    return (vxModelViewInv * vec4(view.xyz / view.w, 1.0)).xyz;
}

// Axis-aligned face normal from Voxy's face index.
vec3 vxNormal(uint face) {
    uint axis = face >> 1;
    return vec3(float(axis == 2u), float(axis == 0u), float(axis == 1u)) * (float(face & 1u) * 2.0 - 1.0);
}
