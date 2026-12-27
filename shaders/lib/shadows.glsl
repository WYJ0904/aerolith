#ifndef AEROLITH_SHADOWS
#define AEROLITH_SHADOWS

#include "/lib/options.glsl"
#include "/lib/shader_config.glsl"
#include "/lib/noise.glsl"

uniform sampler2D shadowtex0;

float aerInterleavedGradient(vec2 pixel) {
    return fract(52.9829189 * fract(dot(pixel, vec2(0.06711056, 0.00583715))));
}

float aerShadowVisibility(vec4 feetPos, vec3 playerNormal, vec3 lightDir) {
#ifdef SHADOWS_ENABLED
    vec4 biasedFeet = feetPos;
    biasedFeet.xyz += playerNormal * 0.075 + lightDir * 0.040;
    vec4 shadowView = shadowModelView * biasedFeet;
    vec4 shadowClip = shadowProjection * shadowView;
    vec3 ndc = shadowClip.xyz / shadowClip.w;
    vec3 coord = ndc * 0.5 + 0.5;
    if (coord.x <= 0.002 || coord.x >= 0.998 || coord.y <= 0.002 || coord.y >= 0.998 || coord.z <= 0.0 || coord.z >= 1.0) {
        return 1.0;
    }
    float slope = clamp(1.0 - max(dot(playerNormal, lightDir), 0.0), 0.0, 1.0);
    float bias = 0.00034 + 0.00105 * slope;
    float depth = coord.z - bias;

#if QUALITY_PRESET == 0
    const int sampleCount = 4;
#elif QUALITY_PRESET == 1
    const int sampleCount = 8;
#elif QUALITY_PRESET == 2
    const int sampleCount = 16;
#else
    const int sampleCount = 25;
#endif

    float rotation = aerInterleavedGradient(gl_FragCoord.xy) * AER_TAU;
    float radius = (1.15 + 1.35 * slope) / float(shadowMapResolution);
    float lit = 0.0;
    for (int i = 0; i < sampleCount; i++) {
        float fi = float(i) + 0.5;
        float r = sqrt(fi / float(sampleCount));
        float a = fi * 2.39996323 + rotation;
        vec2 offs = vec2(cos(a), sin(a)) * r * radius;
        float occluder = texture(shadowtex0, coord.xy + offs).r;
        lit += step(depth, occluder);
    }
    return lit / float(sampleCount);
#else
    return 1.0;
#endif
}

float aerShadowRaw(vec3 feetPos, vec3 lightDir) {
#ifdef SHADOWS_ENABLED
    vec4 shadowView = shadowModelView * vec4(feetPos + lightDir * 0.06, 1.0);
    vec4 shadowClip = shadowProjection * shadowView;
    vec3 coord = (shadowClip.xyz / shadowClip.w) * 0.5 + 0.5;
    if (coord.x <= 0.001 || coord.x >= 0.999 || coord.y <= 0.001 || coord.y >= 0.999 || coord.z <= 0.0 || coord.z >= 1.0) return 1.0;
    return step(coord.z - 0.00035, texture(shadowtex0, coord.xy).r);
#else
    return 1.0;
#endif
}

#endif
