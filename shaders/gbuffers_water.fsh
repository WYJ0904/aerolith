#version 330 compatibility

#include "/lib/options.glsl"
#include "/lib/uniforms.glsl"
#include "/lib/noise.glsl"
#include "/lib/materials.glsl"

uniform sampler2D gtexture;

in vec2 texcoord;
in vec2 lmcoord;
in vec4 vertexColor;
in vec3 normalPlayer;
in float surfaceId;
in float surfaceEmission;

/* RENDERTARGETS: 7,8,9 */
layout(location = 0) out vec4 outSurface;
layout(location = 1) out vec4 outNormal;
layout(location = 2) out vec4 outProperties;

void main() {
    vec4 texel = texture(gtexture, texcoord);
    int id = int(surfaceId + 0.5);
    if (id != ID_WATER && id != ID_LAVA && texel.a < 0.012) discard;
    vec3 albedo = pow(max(texel.rgb * vertexColor.rgb, vec3(0.0)), vec3(2.2));
    vec3 normal = normalize(normalPlayer);
    if (dot(normal, normal) < 0.01) normal = vec3(0.0, 1.0, 0.0);

    float type = 0.0;
    float opacity = texel.a;
    float roughness = 0.04;
    float emission = 0.0;
    if (id == ID_WATER) {
        type = 1.0;
        opacity = clamp(max(texel.a, 0.58), 0.0, 1.0);
        roughness = 0.035;
        albedo = mix(albedo, vec3(0.025, 0.12, 0.16), 0.48);
    } else if (id == ID_LAVA) {
        type = 2.0;
        opacity = 1.0;
        roughness = 0.58;
        emission = 8.0;
    } else if (id == ID_ICE || id == ID_PACKED_ICE || id == ID_BLUE_ICE) {
        type = 4.0;
        opacity = id == ID_BLUE_ICE ? 0.80 : 0.68;
        roughness = id == ID_BLUE_ICE ? 0.11 : 0.19;
    } else {
        type = 3.0;
        opacity = id == ID_TINTED_GLASS ? 0.74 : clamp(texel.a, 0.16, 0.82);
        roughness = id == ID_TINTED_GLASS ? 0.16 : 0.04;
    }

    outSurface = vec4(albedo, opacity);
    outNormal = vec4(normal * 0.5 + 0.5, roughness);
    outProperties = vec4(emission / 8.0, clamp(lmcoord.y, 0.0, 1.0), clamp(lmcoord.x, 0.0, 1.0), type / 255.0);
}
