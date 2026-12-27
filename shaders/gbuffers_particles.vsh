#version 330 compatibility

#include "/lib/options.glsl"
#include "/lib/uniforms.glsl"

in vec2 mc_Entity;

out vec2 texcoord;
out vec2 lmcoord;
out vec4 vertexColor;
out vec3 normalPlayer;
out float vertexAo;
out float particleId;

void main() {
    gl_Position = ftransform();
    texcoord = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    lmcoord = (gl_TextureMatrix[1] * gl_MultiTexCoord1).xy;
    lmcoord = clamp((lmcoord - 1.0 / 32.0) / (30.0 / 32.0), 0.0, 1.0);
    vertexColor = gl_Color;
    vertexAo = clamp(gl_Color.a, 0.28, 1.0);
    normalPlayer = mat3(gbufferModelViewInverse) * (gl_NormalMatrix * gl_Normal);
    particleId = mc_Entity.x;
}
