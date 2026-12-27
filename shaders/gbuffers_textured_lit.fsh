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

/* RENDERTARGETS: 1,2,3,4 */
layout(location = 0) out vec4 outAlbedo;
layout(location = 1) out vec4 outNormal;
layout(location = 2) out vec4 outMaterial;
layout(location = 3) out vec4 outLight;

void main() {
    vec4 texel = texture(gtexture, texcoord);
    if (texel.a < 0.10) discard;
    vec3 albedo = pow(max(texel.rgb * vertexColor.rgb, vec3(0.0)), vec3(2.2));

    int id = 0;
    if (blockEntityId > 0) id = blockEntityId;
    else if (entityId > 0) id = entityId;

    AerMaterial m = aerMaterialDefaults();
    if (blockEntityId > 0) m = aerClassifyBlock(blockEntityId, 0.0, albedo);
    float special = aerSpecialEmission(entityId, blockEntityId, albedo);
    m.emission = max(m.emission, special);
    if (renderStage == MC_RENDER_STAGE_PARTICLES) {
        id = ID_PARTICLE;
        m.metallic = 0.0;
        m.roughness = 0.62;
        m.emission = 0.29;
        albedo = mix(albedo, vec3(0.26, 0.50, 0.72), 0.62);
    }
    float luma = aerLuma(texel.rgb);
    float roughness = clamp(m.roughness + (luma - 0.32) * 0.07, 0.035, 1.0);

    vec3 normal = normalize(normalPlayer);
    if (dot(normal, normal) < 0.01) normal = vec3(0.0, 1.0, 0.0);
    outAlbedo = vec4(albedo, vertexAo);
    outNormal = vec4(normal * 0.5 + 0.5, roughness);
    outMaterial = vec4(clamp(m.metallic, 0.0, 1.0), clamp(float(id) / 255.0, 0.0, 1.0), clamp(m.emission / 8.0, 0.0, 1.0), 1.0);
    outLight = vec4(clamp(lmcoord.y, 0.0, 1.0), clamp(lmcoord.x, 0.0, 1.0), clamp(m.emission / 8.0, 0.0, 1.0), clamp(m.porosity, 0.0, 1.0));
}
