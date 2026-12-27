#ifndef AEROLITH_NETHER
#define AEROLITH_NETHER

// Iris 1.12.5 assigns compact IDs in biome registration order; values verified in-game on MC 26.4.1.
vec3 aerNetherPalette(vec3 worldDir, out vec3 accent, out float densityScale) {
    int b = biome;
    if (b == 61) {                 // soul sand valley
        accent = vec3(0.24, 0.68, 0.84);
        densityScale = 1.06;
        return vec3(0.100, 0.210, 0.285);
    } else if (b == 60) {          // crimson forest
        accent = vec3(1.00, 0.24, 0.19);
        densityScale = 0.96;
        return vec3(0.275, 0.046, 0.060);
    } else if (b == 59) {          // warped forest
        accent = vec3(0.10, 0.86, 0.70);
        densityScale = 0.95;
        return vec3(0.050, 0.205, 0.190);
    } else if (b == 62) {          // basalt deltas
        accent = vec3(1.00, 0.39, 0.11);
        densityScale = 1.46;
        return vec3(0.205, 0.130, 0.092);
    }
    // nether wastes (58) and any custom Nether biome
    accent = vec3(1.00, 0.30, 0.055);
    densityScale = 1.0;
    return vec3(0.285, 0.073, 0.030);
}

#endif
