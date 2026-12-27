#version 330 compatibility

#include "/lib/options.glsl"
#include "/lib/uniforms.glsl"

in vec2 mc_Entity;
in vec4 at_midBlock;

void main() {
    gl_Position = ftransform();
#ifdef PLANT_WIND
    int id = int(mc_Entity.x + 0.5);
    if (id == 144 || id == 145) {
        vec4 viewPos = shadowModelView * gl_Vertex;
        vec4 playerPos = gbufferModelViewInverse * (gl_ModelViewMatrix * gl_Vertex);
        vec3 worldPos = playerPos.xyz + cameraPosition;
        float anchor = id == 144 ? 0.34 : clamp(-at_midBlock.y / 32.0, 0.0, 1.0);
        float speed = 1.15 + rainStrength * 0.55;
        float phase = worldPos.x * 0.42 + worldPos.z * 0.36 + frameTimeCounter * speed;
        float gust = sin(phase) + 0.42 * sin(worldPos.x * 0.91 - worldPos.z * 0.57 + frameTimeCounter * speed * 1.73);
        float amp = (id == 144 ? 0.025 : 0.055) * anchor * WATER_WAVE_HEIGHT;
        vec4 shadowPos = vec4(playerPos.xyz + vec3(gust * amp, 0.0, cos(phase * 0.83) * amp * 0.62), 1.0);
        gl_Position = shadowProjection * shadowModelView * shadowPos;
    }
#endif
}
