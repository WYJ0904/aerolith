#ifndef AEROLITH_SHADER_CONFIG
#define AEROLITH_SHADER_CONFIG

const int shadowMapResolution = 2048; // [1024 2048 3072 4096] Shadow map resolution.
const float shadowDistance = 96.0; // [48 64 96 128 160 192] Shadow coverage in blocks.
const float shadowDistanceRenderMul = 1.0;
const float wetnessHalflife = 600.0;
const float drynessHalflife = 110.0;
const float eyeBrightnessHalflife = 6.0;

#endif
