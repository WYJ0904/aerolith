#ifndef AEROLITH_OPTIONS
#define AEROLITH_OPTIONS

// Quality profiles. Lower values reduce sample counts and optional passes.
#define QUALITY_PRESET 2 // [0 1 2 3] 0=Low 1=Medium 2=High 3=Ultra

// User-facing feature switches.
#define SHADOWS_ENABLED // Master switch for dynamic sun and moon shadows.
#define PBR_REFLECTIONS // Environment reflections on metals, crystals and obsidian.
#define SSR_ENABLED // Screen-space scene reflections for water, glass and polished surfaces.
#define VOLUMETRIC_FOG // Height/scattering fog and volumetric sun shafts.
#define CLOUDS_ENABLED // Procedural volumetric cloud layer and cloud shadows.
#define BLOOM_ENABLED // HDR bloom around emissive surfaces and the sun.
#define FXAA_ENABLED // Final edge-directed anti-aliasing.
#define COLORED_LIGHTING // Screen-space colour bleeding from visible emissive blocks.
#define WET_SURFACES // Rain wetness, puddles, ripples and drying after rain.
#define WATER_REFRACTION // Screen-space refraction through water, ice and glass.
#define UNDERWATER_CAUSTICS // Animated caustics and underwater light shafts.
#define PLANT_WIND // Vertex wind for vegetation and foliage.
#define HELD_LIGHT_ENABLED // Main-hand and off-hand dynamic light in the world.

// Numeric artist controls.
#define EXPOSURE_BIAS 1.00 // [0.70 0.85 1.00 1.15 1.30] Exposure multiplier before tone mapping.
#define BLOOM_STRENGTH 0.55 // [0.00 0.25 0.40 0.55 0.70 0.85] HDR bloom intensity.
#define WATER_WAVE_HEIGHT 1.00 // [0.50 0.75 1.00 1.25 1.50] Procedural wave amplitude.
#define WATER_CLARITY 1.00 // [0.70 0.85 1.00 1.15 1.30] Water visibility (higher is clearer).
#define FOG_DENSITY 1.00 // [0.50 0.75 1.00 1.25 1.50] Atmospheric and volumetric fog density.
#define WETNESS_RESPONSE 1.00 // [0.60 0.80 1.00 1.20 1.40] Wetting and puddle coverage speed.

#endif
