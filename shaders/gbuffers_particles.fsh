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
in float vertexAo;
in float particleId;

/* RENDERTARGETS: 1,2,3,4 */
layout(location = 0) out vec4 outAlbedo;
layout(location = 1) out vec4 outNormal;
layout(location = 2) out vec4 outMaterial;
layout(location = 3) out vec4 outLight;

void main() {
    // Rain streaks and splash sprites are generated analytically with proper depth and puddle ripples.
    if (abs(particleId - 1.0) < 0.5) discard;
    vec4 texel = texture(gtexture, texcoord);
    if (texel.a < 0.10) discard;
    vec3 albedo = pow(max(texel.rgb * vertexColor.rgb, vec3(0.0)), vec3(2.2));
    vec3 normal = normalize(normalPlayer);
    if (dot(normal, normal) < 0.01) normal = vec3(0.0, 1.0, 0.0);
    albedo = mix(albedo, vec3(0.25, 0.48, 0.72), 0.42);
    outAlbedo = vec4(albedo, vertexAo);
    outNormal = vec4(normal * 0.5 + 0.5, 0.62);
    outMaterial = vec4(0.0, float(ID_PARTICLE) / 255.0, 0.075, 1.0);
    outLight = vec4(clamp(lmcoord.y, 0.0, 1.0), clamp(lmcoord.x, 0.0, 1.0), 0.075, 0.3);
}
