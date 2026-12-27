#version 330 compatibility

#include "/lib/options.glsl"
#include "/lib/uniforms.glsl"
#include "/lib/shader_config.glsl"
#include "/lib/noise.glsl"
#include "/lib/atmosphere.glsl"
#include "/lib/shadows.glsl"
#include "/lib/water.glsl"
#include "/lib/nether.glsl"

uniform sampler2D colortex0;
uniform sampler2D depthtex0;

in vec2 texcoord;

/* RENDERTARGETS: 0 */
layout(location = 0) out vec4 outColor;

vec3 aerViewFromDepthV(vec2 uv, float depth) {
    vec4 clip = vec4(uv * 2.0 - 1.0, depth * 2.0 - 1.0, 1.0);
    vec4 view = gbufferProjectionInverse * clip;
    return view.xyz / view.w;
}

vec3 aerEndPalette(vec3 worldDir, out vec3 accent, out float densityScale) {
    float angle = atan(worldDir.z, worldDir.x) / AER_TAU + 0.5;
    float swirl = 0.5 + 0.5 * sin(angle * AER_TAU * 2.0 + worldDir.y * 3.1 + frameTimeCounter * 0.018);
    accent = mix(vec3(0.16, 0.07, 0.26), vec3(0.07, 0.26, 0.31), swirl);
    densityScale = 1.0;
    return mix(vec3(0.038, 0.018, 0.105), vec3(0.075, 0.035, 0.165), swirl);
}

float aerRainLayer(vec2 uv, float time, float scale, float speedScale, float phaseOffset) {
    float columns = max(aspectRatio, 0.8) * 112.0 * scale;
    float cx = uv.x * columns;
    float col = floor(cx);
    float fx = fract(cx) - 0.5;
    float h1 = aerHash11(col * 1.731 + phaseOffset);
    float h2 = aerHash11(col * 4.217 + 19.13 + phaseOffset);
    float y = uv.y * 1.05 - time * (10.0 + 9.0 * h2) * speedScale + h1 * 17.0;
    float cell = floor(y);
    float fy = fract(y);
    float h3 = aerHash12(vec2(col, cell) + phaseOffset);
    float dropActive = step(0.70, h3);
    float xcenter = (h1 - 0.5) * 0.32 + (fy - 0.5) * 0.075;
    float line = 1.0 - smoothstep(0.0, 0.065 * scale, abs(fx - xcenter));
    float vertical = smoothstep(0.0, 0.10, fy) * (1.0 - smoothstep(0.70, 1.0, fy));
    return dropActive * line * vertical * (0.45 + 0.55 * h2);
}

vec3 aerApplyRain(vec3 color, vec2 uv) {
    float rain = clamp(rainStrength, 0.0, 1.0);
    if (rain <= 0.015) return color;
    float layers = aerRainLayer(uv, frameTimeCounter, 1.0, 1.0, 0.0) * 0.56
                 + aerRainLayer(uv + vec2(0.173, 0.0), frameTimeCounter + 3.7, 1.47, 1.22, 7.3) * 0.44;
    // Fade drops that would sit unrealistically close to the lens.
    float lensFade = smoothstep(0.02, 0.20, uv.y) * (1.0 - smoothstep(0.94, 1.0, uv.y));
    return color + vec3(0.58, 0.72, 0.90) * layers * rain * lensFade * 0.052;
}

void main() {
    vec2 uv = texcoord;
    bool underwater = isEyeInWater == 1;
    if (underwater) {
        vec2 wobble = vec2(sin(uv.y * 37.0 + frameTimeCounter * 2.6), cos(uv.x * 29.0 - frameTimeCounter * 2.15));
        wobble += 0.45 * vec2(sin((uv.x + uv.y) * 53.0 + frameTimeCounter * 3.1), -cos((uv.x - uv.y) * 43.0 + frameTimeCounter * 2.7));
        uv = clamp(uv + wobble * 0.00085, vec2(0.001), vec2(0.999));
    }

    float depth = texture(depthtex0, uv).r;
    vec3 viewPos = aerViewFromDepthV(uv, depth);
    vec3 dir = normalize(mat3(gbufferModelViewInverse) * viewPos);
    float rawDistance = length(viewPos);
    float rayLength = depth >= 0.99999 ? min(max(far * 1.45, 150.0), 230.0) : rawDistance;
    vec3 scene = texture(colortex0, uv).rgb;
    vec3 sunDir = aerSunDir();
    float sunHeight = sunDir.y;

    bool nether = hasCeiling;
    bool end = !hasCeiling && ambientLight > 0.15;
    bool overworld = !nether && !end;

    if (nether) {
        vec3 accent;
        float densityScale;
        vec3 fogColor = aerNetherPalette(dir, accent, densityScale);
        float trans = 1.0;
        vec3 scattered = vec3(0.0);
#ifdef VOLUMETRIC_FOG
#if QUALITY_PRESET <= 1
        const int steps = 8;
#elif QUALITY_PRESET == 2
        const int steps = 13;
#else
        const int steps = 19;
#endif
        float jitter = aerInterleavedGradient(gl_FragCoord.xy + float(frameCounter % 24) * 0.83);
        float maxDist = min(rayLength, 128.0);
        float dt = maxDist / float(steps);
        for (int i = 0; i < steps; i++) {
            float t = (float(i) + jitter) * dt;
            vec3 p = cameraPosition + dir * t;
            vec3 flowP = p * 0.036 + vec3(frameTimeCounter * 0.005, -frameTimeCounter * 0.022, frameTimeCounter * 0.003);
            float n1 = aerFbm3(flowP, QUALITY_PRESET >= 2 ? 3 : 2);
            float n2 = aerFbm2(p.xz * 0.055 + vec2(frameTimeCounter * 0.018, -frameTimeCounter * 0.013), 3);
            float strata = 0.55 + 0.45 * sin(p.y * 0.105 + n2 * 3.2 + frameTimeCounter * 0.025);
            float density = (0.0018 + 0.0088 * smoothstep(0.28, 0.70, n1) * strata * strata) * densityScale * FOG_DENSITY;
            float stepT = exp(-density * dt);
            float billow = smoothstep(0.28, 0.76, n1);
            float ember = pow(max(n2 * 0.60 + n1 * 0.44, 0.0), 4.0);
            vec3 localGlow = fogColor * (0.50 + 1.00 * billow) + accent * ember * 0.82;
            scattered += trans * localGlow * (1.0 - stepT) * 1.72;
            trans *= stepT;
        }
        scene = scene * trans + scattered;
#else
        float fogAmount = 1.0 - exp(-min(rawDistance, 96.0) * 0.0048 * densityScale * FOG_DENSITY);
        float strata = 0.55 + 0.45 * aerFbm3(cameraPosition * 0.025 + dir * 2.4, 3);
        scene = mix(scene, fogColor * (0.45 + 0.55 * strata), fogAmount);
#endif
    } else if (end) {
        vec3 accent;
        float densityScale;
        vec3 fogColor = aerEndPalette(dir, accent, densityScale);
        float trans = 1.0;
        vec3 scattered = vec3(0.0);
#ifdef VOLUMETRIC_FOG
#if QUALITY_PRESET <= 1
        const int steps = 9;
#elif QUALITY_PRESET == 2
        const int steps = 15;
#else
        const int steps = 22;
#endif
        float jitter = aerInterleavedGradient(gl_FragCoord.yx + float(frameCounter % 28) * 0.61);
        float maxDist = min(rayLength, 150.0);
        float dt = maxDist / float(steps);
        for (int i = 0; i < steps; i++) {
            float t = (float(i) + jitter) * dt;
            vec3 p = cameraPosition + dir * t;
            float n = aerFbm3(p * 0.031 + vec3(frameTimeCounter * 0.006, -frameTimeCounter * 0.004, frameTimeCounter * 0.003), QUALITY_PRESET >= 2 ? 3 : 2);
            float curtain = 0.5 + 0.5 * sin(p.y * 0.14 + p.x * 0.021 + p.z * 0.033 + frameTimeCounter * 0.032 + n * 3.6);
            float density = (0.0012 + 0.0062 * smoothstep(0.25, 0.78, n) * (0.30 + 0.70 * curtain * curtain)) * densityScale * FOG_DENSITY;
            float stepT = exp(-density * dt);
            vec3 local = fogColor * (0.38 + 0.82 * curtain) + accent * smoothstep(0.50, 0.82, n) * 0.42;
            local += vec3(0.35, 0.16, 0.60) * endFlashIntensity * 0.55;
            scattered += trans * local * (1.0 - stepT) * 1.55;
            trans *= stepT;
        }
        scene = scene * trans + scattered;
#else
        float fogAmount = 1.0 - exp(-min(rawDistance, 110.0) * 0.0052 * FOG_DENSITY);
        float curtain = 0.5 + 0.5 * aerFbm3(cameraPosition * 0.022 + dir * 2.8 + vec3(0.0, -frameTimeCounter * 0.01, 0.0), 3);
        scene = mix(scene, mix(fogColor, accent, curtain * 0.45), fogAmount);
#endif
    } else if (overworld && underwater) {
        // Underwater optics: wavelength-dependent absorption, in-scattering and shadowed light shafts.
        float clarity = max(WATER_CLARITY, 0.35);
        vec3 sigma = vec3(0.118, 0.036, 0.022) * FOG_DENSITY / clarity;
        float maxDist = min(rayLength, 78.0);
        float trans = 1.0;
        vec3 scattered = vec3(0.0);
        float dayFactor = mix(0.13, 1.0, smoothstep(-0.10, 0.20, sunHeight));
        float depthDim = mix(1.0, 0.62, clamp((64.0 - cameraPosition.y) / 90.0, 0.0, 1.0));
        vec3 waterTint = mix(vec3(0.018, 0.175, 0.255), vec3(0.010, 0.105, 0.165), clamp((64.0 - cameraPosition.y) / 64.0, 0.0, 1.0));
#ifdef VOLUMETRIC_FOG
#if QUALITY_PRESET <= 1
        const int steps = 8;
#elif QUALITY_PRESET == 2
        const int steps = 14;
#else
        const int steps = 20;
#endif
        float jitter = aerInterleavedGradient(gl_FragCoord.xy + float(frameCounter % 20) * 0.77);
        float dt = maxDist / float(steps);
        for (int i = 0; i < steps; i++) {
            float t = (float(i) + jitter) * dt;
            vec3 p = cameraPosition + dir * t;
            vec3 stepT3 = exp(-sigma * dt);
            float stepT = max(stepT3.r, max(stepT3.g, stepT3.b));
            float forward = 0.30 + 0.70 * pow(max(dot(dir, sunDir), 0.0), 3.0);
            vec3 ambientScatter = waterTint * dayFactor * depthDim * (0.42 + 0.18 * forward);
            vec3 shaft = vec3(0.0);
#ifdef UNDERWATER_CAUSTICS
            if (sunHeight > -0.04) {
                float shaftVisibility = aerShadowRaw(p - cameraPosition, sunDir);
                float caustic = aerCaustic(p, vec3(0.0, 1.0, 0.0), frameTimeCounter, sunDir);
                float shafts = smoothstep(0.18, 1.25, caustic);
                shaft = vec3(1.0, 0.88, 0.64) * aerSunTransmittance(sunHeight) * shafts * shaftVisibility * forward * smoothstep(-0.03, 0.12, sunHeight) * 0.56;
            }
#endif
            scattered += trans * (ambientScatter + shaft) * (1.0 - stepT) * 1.65;
            trans *= stepT;
        }
        scene = scene * trans + scattered;
#else
        vec3 stepT3 = exp(-sigma * maxDist);
        float amount = 1.0 - stepT3.r;
        scene = scene * stepT3 + waterTint * dayFactor * depthDim * amount * 0.72;
#endif
    } else if (overworld) {
#ifdef VOLUMETRIC_FOG
#if QUALITY_PRESET == 0
        const int steps = 6;
#elif QUALITY_PRESET == 1
        const int steps = 10;
#elif QUALITY_PRESET == 2
        const int steps = 15;
#else
        const int steps = 22;
#endif
        float jitter = aerInterleavedGradient(gl_FragCoord.xy + float(frameCounter % 24) * 0.79);
        float maxDist = min(rayLength, 190.0);
        float dt = maxDist / float(steps);
        float weather = clamp(rainStrength * 0.88 + thunderStrength * 0.12, 0.0, 1.0);
        float trans = 1.0;
        vec3 scattered = vec3(0.0);
        vec3 skySampleDir = normalize(vec3(dir.x, max(dir.y, 0.035), dir.z));
        vec3 hazeLight = min(aerOverworldSky(skySampleDir, false), vec3(3.2));
        float highSun = smoothstep(-0.04, 0.22, sunHeight);
        // At the horizon the direct beam is reddened and weaker; avoid washing foreground detail in bright scattering.
        hazeLight *= mix(vec3(0.56, 0.34, 0.22), vec3(1.0), highSun);
        float forward = pow(max(dot(dir, sunDir), 0.0), 5.0);
        vec3 sunShaftColor = vec3(1.0, 0.83, 0.58) * aerSunTransmittance(sunHeight) * smoothstep(-0.025, 0.16, sunHeight) * (1.0 - weather * 0.82);
        for (int i = 0; i < steps; i++) {
            float t = (float(i) + jitter) * dt;
            if (t > rawDistance + dt && depth < 0.99999) break;
            vec3 p = cameraPosition + dir * t;
            float height = max(p.y - 50.0, 0.0);
            float heightDensity = 0.0010 + 0.0038 * exp(-height / 38.0);
            heightDensity *= mix(1.0, 2.05, rainStrength);
            float n = aerFbm3(p * 0.043 + vec3(frameTimeCounter * 0.014, -frameTimeCounter * 0.009, frameTimeCounter * 0.012), QUALITY_PRESET >= 2 ? 3 : 2);
            float density = heightDensity * (0.55 + 0.78 * smoothstep(0.30, 0.72, n)) * FOG_DENSITY;
            float stepT = exp(-density * dt);
            vec3 ambientScatter = hazeLight * (0.42 + 0.30 * heightDensity / 0.0048) * (0.86 + 0.14 * weather) * mix(0.52, 1.0, highSun);
            float shaftVisibility = 1.0;
#ifdef SHADOWS_ENABLED
            shaftVisibility = aerShadowRaw(p - cameraPosition, sunDir);
#endif
            vec3 shaftScatter = sunShaftColor * shaftVisibility * (0.32 + 2.8 * forward) * (0.55 + 0.45 * n) * 0.52;
            scattered += trans * (ambientScatter + shaftScatter) * (1.0 - stepT) * 0.64;
            trans *= stepT;
        }
        scene = scene * trans + scattered;
#else
        float weather = clamp(rainStrength * 0.88 + thunderStrength * 0.12, 0.0, 1.0);
        float dayLight = smoothstep(-0.12, 0.14, sunHeight);
        vec3 skySampleDir = normalize(vec3(dir.x, max(dir.y, 0.05), dir.z));
        vec3 fogLight = aerOverworldSky(skySampleDir, false);
        fogLight = mix(fogLight, vec3(dot(fogLight, vec3(0.25, 0.6, 0.15))) * vec3(0.62, 0.68, 0.78), weather * 0.72);
        fogLight = min(fogLight, vec3(3.0));
        float fogAmount = 1.0 - exp(-min(rawDistance, 170.0) * (0.0024 + rainStrength * 0.0032) * FOG_DENSITY);
        scene = mix(scene, fogLight, fogAmount);
#endif
        scene = aerApplyRain(scene, uv);
    }

    scene = min(max(scene, vec3(0.0)), vec3(64.0));
    outColor = vec4(scene, 1.0);
}
