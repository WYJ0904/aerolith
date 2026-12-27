#version 330 compatibility

#include "/lib/options.glsl"
#include "/lib/uniforms.glsl"

in vec2 mc_Entity;
in vec4 at_midBlock;

out vec2 texcoord;
out vec2 lmcoord;
out vec4 vertexColor;
out vec3 normalPlayer;
out float surfaceId;
out float surfaceEmission;

void main() {
    vec4 viewPos = gl_ModelViewMatrix * gl_Vertex;
    vec4 playerPos = gbufferModelViewInverse * viewPos;
    int id = int(mc_Entity.x + 0.5);

    vec3 n = normalize(mat3(gbufferModelViewInverse) * (gl_NormalMatrix * gl_Normal));
#ifdef WATER_REFRACTION
    if (id == 100 && n.y > 0.55 && !firstPersonCamera) {
        vec3 worldPos = playerPos.xyz + cameraPosition;
        float time = frameTimeCounter;
        float wave = sin(worldPos.x * 0.51 + time * 1.25) * 0.50
                   + sin(worldPos.z * 0.43 - time * 1.02 + worldPos.x * 0.17) * 0.34
                   + sin((worldPos.x + worldPos.z) * 0.92 + time * 1.63) * 0.16;
        playerPos.y += wave * 0.047 * WATER_WAVE_HEIGHT;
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
    normalPlayer = n;
    surfaceId = mc_Entity.x;
    surfaceEmission = 0.0;
}
