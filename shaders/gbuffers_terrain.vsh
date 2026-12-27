#version 330 compatibility

#include "/lib/options.glsl"
#include "/lib/uniforms.glsl"

in vec2 mc_Entity;
in vec4 at_midBlock;

out vec2 texcoord;
out vec2 lmcoord;
out vec4 vertexColor;
out vec3 normalPlayer;
out float vertexAo;
out float blockId;
out float blockEmission;

void main() {
    vec3 modelPos = gl_Vertex.xyz;
    vec4 viewPos = gl_ModelViewMatrix * vec4(modelPos, 1.0);
    vec4 playerPos = gbufferModelViewInverse * viewPos;

    int id = int(mc_Entity.x + 0.5);
#ifdef PLANT_WIND
    if (id == 144 || id == 145) {
        vec3 worldPos = playerPos.xyz + cameraPosition;
        float anchor = id == 144 ? 0.34 : clamp(-at_midBlock.y / 32.0, 0.0, 1.0);
        float speed = 1.15 + rainStrength * 0.55;
        float phase = worldPos.x * 0.42 + worldPos.z * 0.36 + frameTimeCounter * speed;
        float gust = sin(phase) + 0.42 * sin(worldPos.x * 0.91 - worldPos.z * 0.57 + frameTimeCounter * speed * 1.73);
        float amp = (id == 144 ? 0.025 : 0.055) * anchor * WATER_WAVE_HEIGHT;
        playerPos.xyz += vec3(gust * amp, 0.0, cos(phase * 0.83) * amp * 0.62);
        gl_Position = gl_ProjectionMatrix * (gbufferModelView * playerPos);
    } else {
        gl_Position = gl_ProjectionMatrix * viewPos;
    }
#else
    gl_Position = gl_ProjectionMatrix * viewPos;
#endif

    texcoord = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    lmcoord = (gl_TextureMatrix[1] * gl_MultiTexCoord1).xy;
    lmcoord = clamp((lmcoord - 1.0 / 32.0) / (30.0 / 32.0), 0.0, 1.0);
    vertexColor = gl_Color;
    vertexAo = clamp(gl_Color.a, 0.22, 1.0);
    normalPlayer = mat3(gbufferModelViewInverse) * (gl_NormalMatrix * gl_Normal);
    blockId = mc_Entity.x;
#ifdef IRIS_FEATURE_BLOCK_EMISSION_ATTRIBUTE
    blockEmission = at_midBlock.w;
#else
    blockEmission = 0.0;
#endif
}
