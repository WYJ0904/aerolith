#ifndef AEROLITH_UNIFORMS
#define AEROLITH_UNIFORMS

uniform sampler2D noisetex;

uniform mat4 gbufferModelView;
uniform mat4 gbufferModelViewInverse;
uniform mat4 gbufferProjection;
uniform mat4 gbufferProjectionInverse;
uniform mat4 gbufferPreviousModelView;
uniform mat4 gbufferPreviousProjection;
uniform mat4 shadowModelView;
uniform mat4 shadowModelViewInverse;
uniform mat4 shadowProjection;
uniform mat4 shadowProjectionInverse;

uniform vec3 cameraPosition;
uniform vec3 previousCameraPosition;
uniform vec3 sunPosition;
uniform vec3 moonPosition;
uniform vec3 shadowLightPosition;
uniform vec2 eyeBrightnessSmooth;
uniform ivec2 eyeBrightness;

uniform float frameTime;
uniform float frameTimeCounter;
uniform float rainStrength;
uniform float wetness;
uniform float thunderStrength;
uniform float aspectRatio;
uniform float viewWidth;
uniform float viewHeight;
uniform float near;
uniform float far;
uniform float eyeAltitude;
uniform float nightVision;
uniform float blindness;
uniform float darknessFactor;
uniform float screenBrightness;

uniform int frameCounter;
uniform int worldTime;
uniform int worldDay;
uniform int moonPhase;
uniform int isEyeInWater;
uniform bool hasCeiling;
uniform bool hasSkylight;
uniform float ambientLight;
uniform float temperature;
uniform float rainfall;
uniform int biome;
uniform int biome_category;

uniform float endFlashIntensity;
uniform float previousEndFlashIntensity;
uniform vec3 endFlashPosition;

uniform int entityId;
uniform int blockEntityId;
uniform int renderStage;
uniform int heldItemId;
uniform int heldItemId2;
uniform int heldBlockLightValue;
uniform int heldBlockLightValue2;
uniform bool firstPersonCamera;

#endif
