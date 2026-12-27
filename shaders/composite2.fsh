#version 330 compatibility

#include "/lib/options.glsl"
#include "/lib/uniforms.glsl"
#include "/lib/noise.glsl"

uniform sampler2D colortex0;

in vec2 texcoord;

/* RENDERTARGETS: 5 */
layout(location = 0) out vec4 outBloom;

vec3 aerBrightExtract(vec2 uv) {
    vec3 c = max(texture(colortex0, uv).rgb, vec3(0.0));
    float l = max(c.r, max(c.g, c.b));
    float threshold = 1.05;
    float knee = 0.72;
    float soft = clamp(l - threshold + knee, 0.0, 2.0 * knee);
    soft = soft * soft / (4.0 * knee + 0.0001);
    float contribution = max(soft, l - threshold) / max(l, 0.0001);
    return min(c * contribution, vec3(18.0));
}

void main() {
#ifdef BLOOM_ENABLED
    vec2 texel = 1.0 / vec2(viewWidth, viewHeight);
    float radius = QUALITY_PRESET >= 3 ? 2.0 : (QUALITY_PRESET == 2 ? 1.65 : 1.35);
    vec3 bloom = aerBrightExtract(texcoord) * 0.16;
    bloom += aerBrightExtract(texcoord + texel * vec2( radius, 0.0)) * 0.085;
    bloom += aerBrightExtract(texcoord + texel * vec2(-radius, 0.0)) * 0.085;
    bloom += aerBrightExtract(texcoord + texel * vec2(0.0,  radius)) * 0.085;
    bloom += aerBrightExtract(texcoord + texel * vec2(0.0, -radius)) * 0.085;
    vec2 d1 = vec2(0.7071, 0.7071) * radius * 1.8;
    bloom += aerBrightExtract(texcoord + texel * vec2( d1.x,  d1.y)) * 0.052;
    bloom += aerBrightExtract(texcoord + texel * vec2(-d1.x,  d1.y)) * 0.052;
    bloom += aerBrightExtract(texcoord + texel * vec2( d1.x, -d1.y)) * 0.052;
    bloom += aerBrightExtract(texcoord + texel * vec2(-d1.x, -d1.y)) * 0.052;
    vec2 d2 = vec2(1.0, 0.0) * radius * 3.6;
    bloom += aerBrightExtract(texcoord + texel * d2) * 0.026;
    bloom += aerBrightExtract(texcoord - texel * d2) * 0.026;
    bloom += aerBrightExtract(texcoord + texel * vec2(0.0, d2.x)) * 0.026;
    bloom += aerBrightExtract(texcoord - texel * vec2(0.0, d2.x)) * 0.026;
    bloom += aerBrightExtract(texcoord + texel * vec2( d2.x,  d2.x) * 0.7071) * 0.015;
    bloom += aerBrightExtract(texcoord + texel * vec2(-d2.x,  d2.x) * 0.7071) * 0.015;
    bloom += aerBrightExtract(texcoord + texel * vec2( d2.x, -d2.x) * 0.7071) * 0.015;
    bloom += aerBrightExtract(texcoord + texel * vec2(-d2.x, -d2.x) * 0.7071) * 0.015;
    outBloom = vec4(bloom, 1.0);
#else
    outBloom = vec4(0.0);
#endif
}
