#version 330 compatibility

#include "/lib/options.glsl"
#include "/lib/uniforms.glsl"
#include "/lib/shader_config.glsl"
#include "/lib/noise.glsl"
#include "/lib/materials.glsl"
#include "/lib/atmosphere.glsl"
#include "/lib/shadows.glsl"
#include "/lib/water.glsl"

uniform sampler2D colortex0;
uniform sampler2D colortex1;
uniform sampler2D colortex2;
uniform sampler2D colortex3;
uniform sampler2D colortex4;
uniform sampler2D colortex7;
uniform sampler2D colortex8;
uniform sampler2D colortex9;
uniform sampler2D depthtex0;
uniform sampler2D depthtex1;

in vec2 texcoord;

/* RENDERTARGETS: 0 */
layout(location = 0) out vec4 outColor;

vec3 aerViewFromDepthC(vec2 uv, float depth) {
    vec4 clip = vec4(uv * 2.0 - 1.0, depth * 2.0 - 1.0, 1.0);
    vec4 view = gbufferProjectionInverse * clip;
    return view.xyz / view.w;
}

vec3 aerProjectView(vec3 viewPos) {
    vec4 clip = gbufferProjection * vec4(viewPos, 1.0);
    return clip.xyz / clip.w * 0.5 + 0.5;
}

// Returns premultiplied reflection colour in rgb and hit confidence in alpha.
vec4 aerTraceSSR(vec3 viewPos, vec3 playerNormal, float roughness, vec2 uv, float dither) {
#ifdef SSR_ENABLED
#if QUALITY_PRESET <= 1
    const int steps = 12;
#elif QUALITY_PRESET == 2
    const int steps = 22;
#else
    const int steps = 32;
#endif
    vec3 viewNormal = normalize(mat3(gbufferModelView) * playerNormal);
    vec3 ray = reflect(normalize(viewPos), viewNormal);
    vec3 rayPos = viewPos + viewNormal * (0.035 + 0.055 * roughness) + ray * 0.035;
    float stepLen = 0.22 + roughness * 0.10;
    float maxDistance = mix(42.0, 24.0, clamp(roughness * 2.5, 0.0, 1.0));
    vec2 prevUV = uv;
    for (int i = 0; i < steps; i++) {
        prevUV = aerProjectView(rayPos).xy;
        float phase = fract(dither + float(i) * 0.61803398875);
        rayPos += ray * stepLen * (0.62 + 0.76 * phase);
        stepLen *= 1.105;
        vec3 projected = aerProjectView(rayPos);
        if (projected.x <= 0.004 || projected.x >= 0.996 || projected.y <= 0.004 || projected.y >= 0.996 || projected.z <= 0.0 || projected.z >= 1.0) {
            break;
        }
        float rawDepth = texture(depthtex1, projected.xy).r;
        if (rawDepth >= 0.99999) continue;
        vec3 scenePos = aerViewFromDepthC(projected.xy, rawDepth);
        float behind = scenePos.z - rayPos.z;
        float tolerance = max(0.28, stepLen * (1.25 + roughness * 1.8));
        if (behind > -0.02 && behind < tolerance) {
            vec3 hitColor = texture(colortex0, projected.xy).rgb;
            float edge = smoothstep(0.004, 0.075, min(min(projected.x, 1.0 - projected.x), min(projected.y, 1.0 - projected.y)));
            float dist = length(rayPos - viewPos);
            float distFade = 1.0 - smoothstep(maxDistance * 0.58, maxDistance, dist);
            float confidence = edge * distFade * (1.0 - roughness * 0.72);
            return vec4(hitColor * confidence, confidence);
        }
    }
#endif
    return vec4(0.0);
}

vec3 aerSkyReflection(vec3 rayView, float roughness) {
    vec3 rayPlayer = normalize(mat3(gbufferModelViewInverse) * rayView);
    rayPlayer.y = max(rayPlayer.y, 0.012 + roughness * 0.10);
    return aerSkyRadiance(normalize(rayPlayer));
}

float aerD_GGX_C(float NoH, float roughness) {
    float a = roughness * roughness;
    float a2 = a * a;
    float d = NoH * NoH * (a2 - 1.0) + 1.0;
    return a2 / max(AER_PI * d * d, 0.00001);
}

vec3 aerTonePremul(vec3 sky, vec4 ssr) {
    return sky * (1.0 - ssr.a) + ssr.rgb;
}

void main() {
    vec2 uv = texcoord;
    bool nether = hasCeiling;
    if (nether) {
        // Refraction by hot air; amplitude rises near warm, low-lying surfaces.
        vec2 heatCoord = vec2(uv.x * aspectRatio * 6.5 + frameTimeCounter * 0.19, uv.y * 11.0 - frameTimeCounter * 0.63);
        float h1 = aerFbm2(heatCoord, 3) - 0.5;
        float h2 = aerFbm2(heatCoord * 1.57 + vec2(4.2, -3.1), 2) - 0.5;
        float lowHeat = mix(1.0, 0.55, clamp(uv.y, 0.0, 1.0));
        uv += vec2(h2, h1) * vec2(0.0021, 0.0032) * lowHeat;
        uv = clamp(uv, vec2(0.001), vec2(0.999));
    }

    vec3 original = texture(colortex0, uv).rgb;
    float d0 = texture(depthtex0, uv).r;
    float d1 = texture(depthtex1, uv).r;

    if (d0 >= 0.999999 && d1 >= 0.999999) {
        outColor = vec4(original, 1.0);
        return;
    }

    bool translucent = d0 < d1 - 0.00001;
    if (translucent) {
        vec4 surfaceData = texture(colortex7, uv);
        vec4 surfaceNormalData = texture(colortex8, uv);
        vec4 property = texture(colortex9, uv);
        int surfaceType = int(property.a * 255.0 + 0.5);
        if (surfaceType <= 0) {
            outColor = vec4(original, 1.0);
            return;
        }

        vec3 surfaceView = aerViewFromDepthC(uv, d0);
        vec4 feet = gbufferModelViewInverse * vec4(surfaceView, 1.0);
        vec3 worldPos = feet.xyz + cameraPosition;
        vec3 V = normalize(-feet.xyz);
        vec3 geometryN = normalize(surfaceNormalData.xyz * 2.0 - 1.0);
        float roughness = surfaceNormalData.a;

        if (surfaceType == SURF_LAVA) {
            vec3 lava = aerLavaRadiance(worldPos, geometryN, frameTimeCounter);
            outColor = vec4(lava, 1.0);
            return;
        }

        vec3 N = geometryN;
        if (surfaceType == SURF_WATER) {
            N = aerWaterNormal(worldPos.xz, geometryN, frameTimeCounter, rainStrength, 1.0);
            roughness = clamp(0.025 + rainStrength * 0.018, 0.02, 0.08);
        } else if (surfaceType == SURF_ICE) {
            float frost = aerValueNoise2(worldPos.xz * 0.7 + worldPos.y * 0.31);
            N = normalize(geometryN + vec3((frost - 0.5) * 0.045, 0.0, (aerValueNoise2(worldPos.zx * 0.8) - 0.5) * 0.045));
        }

        float NoV = max(dot(N, V), 0.001);
        float f0Scalar = surfaceType == SURF_WATER ? 0.02 : (surfaceType == SURF_ICE ? 0.035 : 0.04);
        vec3 f0 = vec3(f0Scalar);
        vec3 fresnel = f0 + (1.0 - f0) * pow(1.0 - NoV, 5.0);
        float fresnelWeight = clamp(max(fresnel.r, max(fresnel.g, fresnel.b)), 0.0, 1.0);

        float dither = aerInterleavedGradient(gl_FragCoord.xy + float(frameCounter % 32) * 0.71);
        vec3 viewN = normalize(mat3(gbufferModelView) * N);
        vec3 viewR = reflect(normalize(surfaceView), viewN);
        vec4 ssr = aerTraceSSR(surfaceView, N, roughness, uv, dither);
        vec3 skyRefl = aerSkyReflection(viewR, roughness);
        vec3 reflection = aerTonePremul(skyRefl, ssr);

        // Direct sun/moon glint is added analytically so it survives SSR clipping.
        vec3 glintDir = normalize(mat3(gbufferModelViewInverse) * normalize(shadowLightPosition));
        vec3 H = normalize(V + glintDir);
        float NoH = max(dot(N, H), 0.0);
        float NoL = max(dot(N, glintDir), 0.0);
        vec3 sunDir = aerSunDir();
        bool sunSide = dot(glintDir, sunDir) > 0.15;
        float dayLight = smoothstep(-0.05, 0.12, sunDir.y);
        vec3 glintRadiance = sunSide
            ? vec3(1.0, 0.91, 0.78) * aerSunTransmittance(sunDir.y) * 4.7 * smoothstep(-0.025, 0.07, sunDir.y) * (1.0 - rainStrength * 0.86)
            : vec3(0.34, 0.52, 0.96) * 0.58 * (1.0 - dayLight) * (1.0 - rainStrength * 0.72);
        float D = aerD_GGX_C(NoH, clamp(roughness, 0.025, 0.5));
        vec3 glint = fresnel * D * glintRadiance * NoL * 0.24;

        vec3 transmitted = original;
        vec3 tint = vec3(1.0);
        float transmissionStrength = 1.0;

        if (surfaceType == SURF_WATER) {
            vec2 distort = viewN.xy * (0.040 * WATER_WAVE_HEIGHT) / (1.0 + length(surfaceView) * 0.085);
#ifndef WATER_REFRACTION
            distort = vec2(0.0);
#endif
            vec2 refrUV = clamp(uv + distort, vec2(0.003), vec2(0.997));
            vec3 behind = texture(colortex0, refrUV).rgb;
            float behindDepth = texture(depthtex1, refrUV).r;
            vec3 behindView = aerViewFromDepthC(refrUV, behindDepth);
            float thickness = max(0.0, surfaceView.z - behindView.z);
            if (behindDepth >= 0.99999) thickness = max(thickness, 18.0);
            float clarity = max(WATER_CLARITY, 0.35);
            vec3 sigma = vec3(0.300, 0.082, 0.052) / clarity;
            if (isEyeInWater == 1) {
                // Looking from water toward air: the path is from eye to the surface.
                thickness = max(0.15, length(surfaceView));
                sigma = vec3(0.120, 0.036, 0.022) / clarity;
            }
            vec3 transmittance = exp(-sigma * thickness);
            float daylight = mix(0.18, 1.0, smoothstep(-0.12, 0.18, sunDir.y));
            float scatterAmount = (1.0 - exp(-thickness * 0.082 / clarity)) * daylight;
            vec3 scatterColor = mix(vec3(0.015, 0.112, 0.190), vec3(0.006, 0.066, 0.125), clamp(thickness / 18.0, 0.0, 1.0));
            // Surface ripples modulate how refraction bends and how much light exits.
            float causticSheen = 1.0 + 0.08 * sin(worldPos.x * 1.3 + worldPos.z * 0.9 + frameTimeCounter * 1.8);
            transmitted = behind * transmittance * causticSheen + scatterColor * scatterAmount;
            if (isEyeInWater == 1) {
                // From below the interface, Fresnel approaches total internal reflection at grazing angles.
                fresnelWeight = clamp(pow(1.0 - NoV, 2.0) * 0.72 + 0.07, 0.0, 0.96);
            }
        } else if (surfaceType == SURF_GLASS) {
            float glassRough = max(roughness, 0.025);
            vec2 distort = viewN.xy * 0.012 / (1.0 + length(surfaceView) * 0.18);
#ifndef WATER_REFRACTION
            distort = vec2(0.0);
#endif
            vec2 refrUV = clamp(uv + distort, vec2(0.003), vec2(0.997));
            vec3 behind = texture(colortex0, refrUV).rgb;
            float alpha = clamp(surfaceData.a, 0.12, 0.90);
            vec3 glassColor = surfaceData.rgb;
            vec3 glassHue = glassColor / max(max(glassColor.r, glassColor.g), max(glassColor.b, 0.12));
            tint = mix(vec3(1.0), clamp(glassHue, 0.0, 1.8), mix(0.30, 0.92, alpha));
            float clarity = mix(0.92, 0.68, alpha);
            float attenuation = exp(-(0.18 + alpha * 0.65) * (1.0 - aerLuma(min(glassColor, vec3(2.0))) * 0.25) * 0.45);
            transmitted = behind * tint * mix(clarity, 1.0, 0.35) * attenuation;
            // Glass panes have almost no path length; alpha describes tint density.
            transmitted = mix(behind, transmitted, 0.72 + 0.28 * (1.0 - alpha));
            fresnelWeight = clamp(fresnelWeight + (1.0 - alpha) * 0.18, 0.0, 1.0);
        } else {
            // Ice: frosted dielectric with shallow subsurface scattering.
            float iceAlpha = clamp(surfaceData.a, 0.25, 0.92);
            vec2 refrUV = uv;
#ifdef WATER_REFRACTION
            refrUV = clamp(uv + viewN.xy * (0.018 * (surfaceType == SURF_ICE ? 1.0 : 0.6)) / (1.0 + length(surfaceView) * 0.10), vec2(0.003), vec2(0.997));
#endif
            vec3 behind = texture(colortex0, refrUV).rgb;
            vec3 iceTint = mix(vec3(0.72, 0.90, 1.0), surfaceData.rgb * vec3(0.70, 0.92, 1.0) + vec3(0.04, 0.08, 0.10), 0.45);
            float frost = aerFbm2(worldPos.xz * 0.42 + worldPos.y * 0.27, 3);
            vec3 iceScatter = vec3(0.10, 0.23, 0.34) * (0.35 + 0.65 * smoothstep(-0.1, 0.18, sunDir.y));
            transmitted = mix(behind * iceTint, iceScatter, (0.24 + 0.23 * frost) * iceAlpha);
            fresnelWeight = clamp(fresnelWeight * (0.72 + roughness), 0.0, 0.95);
        }

        vec3 result = transmitted * (1.0 - fresnelWeight) + reflection * fresnelWeight + glint;
        result = min(max(result, vec3(0.0)), vec3(48.0));
        outColor = vec4(result, 1.0);
        return;
    }

    // Opaque scene: add screen-space reflections to polished PBR materials and puddles.
    if (d1 < 0.999999) {
        vec4 normalData = texture(colortex2, uv);
        vec4 material = texture(colortex3, uv);
        vec4 albedoData = texture(colortex1, uv);
        vec4 lightData = texture(colortex4, uv);
        vec3 N = normalize(normalData.xyz * 2.0 - 1.0);
        float roughness = clamp(normalData.a, 0.025, 1.0);
        float metallic = clamp(material.r, 0.0, 1.0);
        int materialId = int(material.g * 255.0 + 0.5);
        vec3 viewPos = aerViewFromDepthC(uv, d1);
        vec4 feet = gbufferModelViewInverse * vec4(viewPos, 1.0);
        vec3 worldPos = feet.xyz + cameraPosition;
        vec3 V = normalize(-feet.xyz);
        float puddle = (!hasCeiling && ambientLight < 0.15) ? aerPuddleAmount(worldPos, N, materialId, lightData.r) : 0.0;
        vec3 shadedN = N;
        float effectiveRough = roughness;
        if (puddle > 0.01) {
            shadedN = aerWaterNormal(worldPos.xz, N, frameTimeCounter, rainStrength, 0.42);
            effectiveRough = mix(roughness, 0.025, puddle);
        }
        float gloss = 1.0 - effectiveRough;
        bool polished = metallic > 0.08 || roughness < 0.32;
#ifdef PBR_REFLECTIONS
        if (puddle > 0.01 || polished) {
            float NoV = max(dot(shadedN, V), 0.001);
            vec3 f0 = mix(vec3(0.04) + albedoData.rgb * 0.025, albedoData.rgb, metallic * (1.0 - puddle));
            if (puddle > 0.01) f0 = mix(vec3(0.02), f0, 1.0 - puddle);
            vec3 Fenv = f0 + (max(vec3(1.0 - effectiveRough), f0) - f0) * pow(1.0 - NoV, 5.0);
            float dither = aerInterleavedGradient(gl_FragCoord.xy + float(frameCounter % 32) * 0.53);
            vec4 ssr = aerTraceSSR(viewPos, shadedN, effectiveRough, uv, dither);
            float strength = puddle > 0.01 ? puddle * (0.44 + 0.56 * gloss) : gloss * gloss * (0.30 + 0.50 * metallic);
            original += ssr.rgb * Fenv * strength * clamp(albedoData.a, 0.35, 1.0);
        }
#endif
    }

    outColor = vec4(original, 1.0);
}
