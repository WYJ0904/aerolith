#ifndef AEROLITH_WATER
#define AEROLITH_WATER

#include "/lib/options.glsl"
#include "/lib/uniforms.glsl"
#include "/lib/noise.glsl"
#include "/lib/materials.glsl"

const int SURF_WATER = 1;
const int SURF_LAVA = 2;
const int SURF_GLASS = 3;
const int SURF_ICE = 4;

float aerPuddleAmount(vec3 worldPos, vec3 normal, int materialId, float skyLight) {
#ifdef WET_SURFACES
    if (materialId >= 149) return 0.0;
    int surfaceId = materialId > 0 ? materialId : ID_STONE;
    AerMaterial m = aerClassifyBlock(surfaceId, 0.0, vec3(0.5));
    float up = smoothstep(0.72, 0.96, normal.y);
    float exposed = smoothstep(0.40, 0.82, skyLight);
    float wet = clamp(wetness * WETNESS_RESPONSE, 0.0, 1.0);
    float basin = aerFbm2(worldPos.xz * 0.085 + vec2(3.1, -1.7), 3) * 0.68
                + aerFbm2(worldPos.xz * 0.265 + vec2(-8.0, 5.2), 2) * 0.24;
    float signal = basin + wet * 0.46 - 0.08 + rainStrength * 0.04;
    float pool = smoothstep(0.62, 0.76, signal);
    return clamp(pool * wet * up * exposed * m.puddleAllowed, 0.0, 1.0);
#else
    return 0.0;
#endif
}

float aerRainRippleHeight(vec2 p, float time, float rain) {
    float height = 0.0;
    for (int layer = 0; layer < 2; layer++) {
        float fl = float(layer);
        vec2 q = p * (0.37 + fl * 0.19) + vec2(fl * 13.7, fl * 8.3);
        vec2 cell = floor(q);
        vec2 local = fract(q) - 0.5;
        vec2 rnd = aerHash22(cell + fl * 31.0);
        float age = fract(time * (0.52 + rnd.x * 0.48) + rnd.y * 7.1);
        vec2 center = (rnd - 0.5) * 0.34;
        float d = length(local - center);
        float radius = age * 0.50;
        float wave = sin((d - radius) * 48.0) * exp(-abs(d - radius) * 22.0);
        float envelope = (1.0 - age);
        envelope *= envelope;
        height += wave * envelope * step(0.25, aerHash12(cell + 7.3));
    }
    return height * rain;
}

vec3 aerWaterNormal(vec2 worldXZ, vec3 geometryNormal, float time, float rain, float amplitude) {
    if (abs(geometryNormal.y) < 0.25) return geometryNormal;
    float t = time;
    vec2 slope = vec2(0.0);
    vec2 p = worldXZ;

    vec2 d1 = vec2(0.52, 0.31);
    float ph1 = dot(p, d1) + t * 1.18;
    slope += d1 * cos(ph1) * 0.50;

    vec2 d2 = vec2(-0.37, 0.66);
    float ph2 = dot(p, d2) + t * 0.86 + 1.7;
    slope += d2 * cos(ph2) * 0.32;

    vec2 d3 = vec2(0.91, -0.54);
    float ph3 = dot(p, d3) + t * 1.72 + 0.4;
    slope += d3 * cos(ph3) * 0.15;

    vec2 d4 = vec2(-1.43, -0.91);
    float ph4 = dot(p, d4) + t * 2.24 + 2.2;
    slope += d4 * cos(ph4) * 0.065;

    float detail0 = aerValueNoise2(p * 0.73 + vec2(t * 0.17, -t * 0.12));
    float detailX = aerValueNoise2((p + vec2(0.045, 0.0)) * 0.73 + vec2(t * 0.17, -t * 0.12));
    float detailZ = aerValueNoise2((p + vec2(0.0, 0.045)) * 0.73 + vec2(t * 0.17, -t * 0.12));
    slope += vec2(detailX - detail0, detailZ - detail0) * 4.8;

    float eps = 0.025;
    float rip = aerRainRippleHeight(p, t, rain);
    float ripX = aerRainRippleHeight(p + vec2(eps, 0.0), t, rain);
    float ripZ = aerRainRippleHeight(p + vec2(0.0, eps), t, rain);
    slope += vec2(ripX - rip, ripZ - rip) / eps * 0.075;

    float scale = 0.105 * amplitude * (0.72 + 0.35 * rainStrength);
    float signY = geometryNormal.y >= 0.0 ? 1.0 : -1.0;
    return normalize(vec3(-slope.x * scale, signY, -slope.y * scale));
}

float aerCaustic(vec3 worldPos, vec3 normal, float time, vec3 sunDir) {
#ifdef UNDERWATER_CAUSTICS
    float sunSlope = sunDir.y / max(length(sunDir.xz), 0.2);
    vec2 base = worldPos.xz * 0.44 + worldPos.y * vec2(0.21, -0.17) + sunDir.xz * sunSlope * 0.18;
    float c1 = aerCausticPattern(base + vec2(time * 0.018, -time * 0.011), time);
    float c2 = aerCausticPattern(base * 1.37 + vec2(3.8, 9.1) + vec2(-time * 0.014, time * 0.021), time * 1.12);
    float pattern = mix(c1, c2, QUALITY_PRESET >= 3 ? 0.48 : 0.32);
    pattern = clamp(pattern, 0.0, 2.2);
    float facing = 0.24 + 0.76 * max(dot(normal, sunDir), 0.0);
    return pattern * facing;
#else
    return 0.0;
#endif
}

// Molten basalt crust and bright fluid veins. Used whether lava reaches the deferred opaque path or the translucent path.
vec3 aerLavaRadiance(vec3 worldPos, vec3 normal, float time) {
    vec2 p = worldPos.xz * 0.52 + worldPos.y * vec2(0.17, -0.13);
    vec2 flow = vec2(time * 0.025, -time * 0.017);
    float broad = aerFbm2(p * 0.62 + flow, 4);
    float fine = aerFbm2(p * 2.2 - flow * 1.7 + vec2(4.2, 8.7), 3);
    float heat = smoothstep(0.38, 0.73, broad * 0.70 + fine * 0.36);
    float veins = 1.0 - smoothstep(0.015, 0.11, abs(fine - 0.51));
    float crust = smoothstep(0.52, 0.76, broad * 0.48 + fine * 0.58);
    vec3 hot = mix(vec3(0.46, 0.052, 0.003), vec3(1.16, 0.175, 0.008), clamp(heat * heat + veins * 0.24, 0.0, 1.0));
    vec3 cooled = vec3(0.022, 0.004, 0.002) + vec3(0.065, 0.008, 0.003) * fine;
    vec3 color = mix(hot, cooled, crust * 0.80);
    color += vec3(1.26, 0.205, 0.012) * veins * (1.0 - crust * 0.65);
    float facing = 0.68 + 0.32 * abs(normal.y);
    return color * facing;
}

#endif
