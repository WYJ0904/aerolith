#ifndef AEROLITH_NOISE
#define AEROLITH_NOISE

const float AER_PI = 3.141592653589793;
const float AER_TAU = 6.283185307179586;

float aerHash11(float p) {
    p = fract(p * 0.1031);
    p *= p + 33.33;
    p *= p + p;
    return fract(p);
}

float aerHash12(vec2 p) {
    vec3 p3 = fract(vec3(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}

float aerHash13(vec3 p3) {
    p3 = fract(p3 * 0.1031);
    p3 += dot(p3, p3.zyx + 31.32);
    return fract((p3.x + p3.y) * p3.z);
}

vec2 aerHash22(vec2 p) {
    vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.xx + p3.yz) * p3.zy);
}

vec3 aerHash33(vec3 p3) {
    p3 = fract(p3 * vec3(0.1031, 0.1030, 0.0973));
    p3 += dot(p3, p3.yxz + 33.33);
    return fract((p3.xxy + p3.yxx) * p3.zyx);
}

float aerValueNoise2(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(aerHash12(i), aerHash12(i + vec2(1.0, 0.0)), f.x),
               mix(aerHash12(i + vec2(0.0, 1.0)), aerHash12(i + vec2(1.0, 1.0)), f.x), f.y);
}

float aerValueNoise3(vec3 p) {
    vec3 i = floor(p);
    vec3 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    float n000 = aerHash13(i);
    float n100 = aerHash13(i + vec3(1.0, 0.0, 0.0));
    float n010 = aerHash13(i + vec3(0.0, 1.0, 0.0));
    float n110 = aerHash13(i + vec3(1.0, 1.0, 0.0));
    float n001 = aerHash13(i + vec3(0.0, 0.0, 1.0));
    float n101 = aerHash13(i + vec3(1.0, 0.0, 1.0));
    float n011 = aerHash13(i + vec3(0.0, 1.0, 1.0));
    float n111 = aerHash13(i + vec3(1.0, 1.0, 1.0));
    float nx00 = mix(n000, n100, f.x);
    float nx10 = mix(n010, n110, f.x);
    float nx01 = mix(n001, n101, f.x);
    float nx11 = mix(n011, n111, f.x);
    return mix(mix(nx00, nx10, f.y), mix(nx01, nx11, f.y), f.z);
}

float aerFbm2(vec2 p, int octaves) {
    float sum = 0.0;
    float amp = 0.5;
    mat2 rot = mat2(0.80, -0.60, 0.60, 0.80);
    for (int i = 0; i < 6; i++) {
        if (i >= octaves) break;
        sum += amp * aerValueNoise2(p);
        p = rot * p * 2.03 + vec2(11.7, 7.3);
        amp *= 0.5;
    }
    return sum;
}

float aerFbm3(vec3 p, int octaves) {
    float sum = 0.0;
    float amp = 0.5;
    for (int i = 0; i < 5; i++) {
        if (i >= octaves) break;
        sum += amp * aerValueNoise3(p);
        p = p * 2.02 + vec3(13.1, 5.7, 9.3);
        amp *= 0.5;
    }
    return sum;
}

float aerLuma(vec3 c) {
    return dot(c, vec3(0.2126, 0.7152, 0.0722));
}

// Ridged cellular distance used for refracted caustic filaments.
float aerCellular(vec2 p, float time) {
    vec2 cell = floor(p);
    vec2 local = fract(p);
    float d1 = 8.0;
    float d2 = 8.0;
    for (int y = -1; y <= 1; y++) {
        for (int x = -1; x <= 1; x++) {
            vec2 offs = vec2(float(x), float(y));
            vec2 h = aerHash22(cell + offs);
            vec2 point = offs + 0.5 + 0.36 * sin(time * (0.65 + h.yx * 0.9) + AER_TAU * h);
            float d = length(point - local);
            if (d < d1) { d2 = d1; d1 = d; }
            else if (d < d2) { d2 = d; }
        }
    }
    return d2 - d1;
}

float aerCausticPattern(vec2 p, float time) {
    float a = aerCellular(p + vec2(time * 0.035, -time * 0.027), time);
    float b = aerCellular(p * 1.47 + vec2(-time * 0.041, time * 0.032) + vec2(4.3, 1.7), time * 1.13);
    float ridgeA = 1.0 - smoothstep(0.015, 0.18, a);
    float ridgeB = 1.0 - smoothstep(0.02, 0.22, b);
    float lines = max(ridgeA * 0.95, ridgeB * 0.65);
    float glow = 0.10 / (0.16 + a * a * 9.0);
    return clamp(lines + glow * 0.40, 0.0, 2.4);
}

#endif
