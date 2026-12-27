#version 330 compatibility

#include "/lib/options.glsl"
#include "/lib/uniforms.glsl"
#include "/lib/noise.glsl"
#include "/lib/atmosphere.glsl"

uniform sampler2D colortex0;
uniform sampler2D colortex5;

in vec2 texcoord;

layout(location = 0) out vec4 outColor;

vec3 aerACES(vec3 x) {
    const float a = 2.51;
    const float b = 0.03;
    const float c = 2.43;
    const float d = 0.59;
    const float e = 0.14;
    return clamp((x * (a * x + b)) / (x * (c * x + d) + e), 0.0, 1.0);
}

vec3 aerDisplayColor(vec2 uv) {
    vec3 hdr = max(texture(colortex0, uv).rgb, vec3(0.0));
#ifdef BLOOM_ENABLED
    vec3 bloom = max(texture(colortex5, uv).rgb, vec3(0.0));
    hdr += bloom * (0.26 * BLOOM_STRENGTH);
#endif

    float dayLight = smoothstep(-0.12, 0.16, aerSunDir().y);
    bool nether = hasCeiling;
    bool end = !hasCeiling && ambientLight > 0.15;
    bool overworld = !nether && !end;
    float exposure = 1.0;
    if (overworld) exposure *= mix(1.30, 1.0, dayLight);
    else if (nether) exposure *= 1.04;
    else exposure *= 1.12;
    if (isEyeInWater == 1) exposure *= 1.10;
    exposure *= mix(0.84, 1.16, clamp(screenBrightness, 0.0, 1.0));
    exposure *= 1.0 + clamp(nightVision, 0.0, 1.0) * 0.45;
    exposure *= 1.0 - clamp(blindness, 0.0, 1.0) * 0.28;
    exposure *= EXPOSURE_BIAS;

    vec3 mapped = aerACES(hdr * exposure);
    float l = aerLuma(mapped);
    // Gentle photographic grade: restrained saturation and cool-shadow / warm-highlight split.
    mapped = mix(vec3(l), mapped, 0.985);
    mapped += (vec3(-0.007, 0.002, 0.014) * (1.0 - smoothstep(0.0, 0.42, l))
             + vec3(0.012, 0.005, -0.008) * smoothstep(0.52, 0.95, l));
    mapped = clamp(mapped, 0.0, 1.0);
    return pow(mapped, vec3(1.0 / 2.2));
}

void main() {
    vec2 uv = texcoord;
#ifdef FXAA_ENABLED
    vec2 texel = 1.0 / vec2(viewWidth, viewHeight);
    vec3 rgbM = aerDisplayColor(uv);
    float lM = aerLuma(rgbM);
    vec3 rgbN = aerDisplayColor(uv + vec2(0.0, texel.y));
    vec3 rgbS = aerDisplayColor(uv - vec2(0.0, texel.y));
    vec3 rgbE = aerDisplayColor(uv + vec2(texel.x, 0.0));
    vec3 rgbW = aerDisplayColor(uv - vec2(texel.x, 0.0));
    float lN = aerLuma(rgbN);
    float lS = aerLuma(rgbS);
    float lE = aerLuma(rgbE);
    float lW = aerLuma(rgbW);
    float lMin = min(lM, min(min(lN, lS), min(lE, lW)));
    float lMax = max(lM, max(max(lN, lS), max(lE, lW)));
    float contrast = lMax - lMin;
    if (contrast >= max(0.035, lMax * 0.105)) {
        float lNW = aerLuma(aerDisplayColor(uv + vec2(-texel.x, texel.y)));
        float lNE = aerLuma(aerDisplayColor(uv + vec2( texel.x, texel.y)));
        float lSW = aerLuma(aerDisplayColor(uv + vec2(-texel.x, -texel.y)));
        float lSE = aerLuma(aerDisplayColor(uv + vec2( texel.x, -texel.y)));
        vec2 dir = vec2(-((lNW + lNE) - (lSW + lSE)), (lNW + lSW) - (lNE + lSE));
        float reduce = max((lNW + lNE + lSW + lSE) * 0.03125, 0.0078125);
        float rcpMin = 1.0 / (min(abs(dir.x), abs(dir.y)) + reduce);
        dir = clamp(dir * rcpMin, vec2(-8.0), vec2(8.0)) * texel;
        vec3 rgbA = 0.5 * (aerDisplayColor(uv + dir * (1.0 / 3.0 - 0.5)) + aerDisplayColor(uv + dir * (2.0 / 3.0 - 0.5)));
        vec3 rgbB = rgbA * 0.5 + 0.25 * (aerDisplayColor(uv + dir * -0.5) + aerDisplayColor(uv + dir * 0.5));
        float lB = aerLuma(rgbB);
        outColor = vec4((lB < lMin || lB > lMax) ? rgbA : rgbB, 1.0);
    } else {
        outColor = vec4(rgbM, 1.0);
    }
#else
    outColor = vec4(aerDisplayColor(uv), 1.0);
#endif
}
