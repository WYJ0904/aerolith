#version 330 compatibility

/*
const int colortex0Format = RGBA16F;
const int colortex1Format = RGBA16;
const int colortex2Format = RGBA16;
const int colortex3Format = RGBA16;
const int colortex4Format = RGBA16;
const int colortex5Format = RGBA16F;
const int colortex7Format = RGBA16;
const int colortex8Format = RGBA16;
const int colortex9Format = RGBA16;
*/

#include "/lib/options.glsl"
#include "/lib/uniforms.glsl"
#include "/lib/shader_config.glsl"
#include "/lib/noise.glsl"
#include "/lib/materials.glsl"
#include "/lib/atmosphere.glsl"
#include "/lib/shadows.glsl"
#include "/lib/water.glsl"
#include "/lib/nether.glsl"

uniform sampler2D colortex1;
uniform sampler2D colortex2;
uniform sampler2D colortex3;
uniform sampler2D colortex4;
uniform sampler2D depthtex0;

in vec2 texcoord;

/* RENDERTARGETS: 0 */
layout(location = 0) out vec4 outColor;

vec3 aerViewFromDepth(vec2 uv, float depth) {
    vec4 clip = vec4(uv * 2.0 - 1.0, depth * 2.0 - 1.0, 1.0);
    vec4 view = gbufferProjectionInverse * clip;
    return view.xyz / view.w;
}

float aerComputeSSAO(vec3 viewPos, vec3 playerNormal, vec3 sampledViewPos, vec2 uv) {
#if QUALITY_PRESET == 0
    const int taps = 5;
#elif QUALITY_PRESET == 1
    const int taps = 9;
#elif QUALITY_PRESET == 2
    const int taps = 14;
#else
    const int taps = 22;
#endif
    vec3 viewNormal = normalize(mat3(gbufferModelView) * playerNormal);
    float rot = aerInterleavedGradient(gl_FragCoord.xy) * AER_TAU;
    float radiusPixels = 26.0;
    float occlusion = 0.0;
    for (int i = 0; i < taps; i++) {
        float fi = float(i) + 0.5;
        float r = sqrt(fi / float(taps));
        float a = fi * 2.39996323 + rot;
        vec2 offs = vec2(cos(a), sin(a)) * r * radiusPixels / vec2(viewWidth, viewHeight);
        vec2 suv = clamp(texcoord + offs, vec2(0.001), vec2(0.999));
        float sd = texture(depthtex0, suv).r;
        if (sd >= 0.99999) continue;
        vec3 spos = aerViewFromDepth(suv, sd);
        vec3 delta = spos - sampledViewPos;
        float dist = length(delta);
        if (dist < 0.03 || dist > 2.2) continue;
        float alignment = max(dot(delta / dist, viewNormal) - 0.10, 0.0);
        float falloff = 1.0 - clamp(dist / 2.2, 0.0, 1.0);
        occlusion += alignment * falloff;
    }
    occlusion /= float(taps);
    return clamp(1.0 - occlusion * 2.35, 0.28, 1.0);
}

vec3 aerLocalEmitterTint(vec2 uv) {
#ifdef COLORED_LIGHTING
#if QUALITY_PRESET == 0
    const int taps = 6;
    const float radius = 18.0;
#elif QUALITY_PRESET == 1
    const int taps = 10;
    const float radius = 28.0;
#elif QUALITY_PRESET == 2
    const int taps = 15;
    const float radius = 38.0;
#else
    const int taps = 20;
    const float radius = 50.0;
#endif
    float rot = aerInterleavedGradient(gl_FragCoord.yx + 19.7) * AER_TAU;
    vec3 sum = vec3(0.0);
    for (int i = 0; i < taps; i++) {
        float fi = float(i) + 0.5;
        float r = sqrt(fi / float(taps)) * radius;
        float a = fi * 2.39996323 + rot;
        vec2 offs = vec2(cos(a), sin(a) / aspectRatio) * r / vec2(viewWidth, viewHeight);
        vec2 suv = clamp(uv + offs, vec2(0.001), vec2(0.999));
        vec4 em = texture(colortex3, suv);
        if (em.z < 0.015) continue;
        int sid = int(em.y * 255.0 + 0.5);
        vec3 scol = texture(colortex1, suv).rgb;
        vec3 hue = aerEmissionColor(sid, scol);
        hue /= max(max(hue.r, hue.g), max(hue.b, 0.08));
        float weight = 1.0 - r / radius;
        weight *= weight;
        sum += hue * (em.z * 8.0) * weight;
    }
    float total = aerLuma(sum);
    return sum / max(total, 0.0001) * clamp(total * 1.25, 0.0, 1.0);
#else
    return vec3(0.94, 0.69, 0.46);
#endif
}

float aerD_GGX(float NoH, float roughness) {
    float a = roughness * roughness;
    float a2 = a * a;
    float d = NoH * NoH * (a2 - 1.0) + 1.0;
    return a2 / max(AER_PI * d * d, 0.00001);
}

float aerG_Smith(float NoV, float NoL, float roughness) {
    float r = roughness + 1.0;
    float k = r * r / 8.0;
    float gv = NoV / (NoV * (1.0 - k) + k);
    float gl = NoL / (NoL * (1.0 - k) + k);
    return gv * gl;
}

vec3 aerFresnelSchlick(float cosTheta, vec3 f0) {
    float f = pow(clamp(1.0 - cosTheta, 0.0, 1.0), 5.0);
    return f0 + (1.0 - f0) * f;
}

vec3 aerDirectBRDF(vec3 N, vec3 V, vec3 L, vec3 albedo, float metallic, float roughness, vec3 radiance) {
    float NoL = max(dot(N, L), 0.0);
    if (NoL <= 0.0) return vec3(0.0);
    vec3 H = normalize(V + L);
    float NoV = max(dot(N, V), 0.001);
    float NoH = max(dot(N, H), 0.0);
    float VoH = max(dot(V, H), 0.0);
    float rough = clamp(roughness, 0.035, 1.0);
    vec3 f0 = mix(vec3(0.04) + albedo * 0.025, albedo, metallic);
    float D = aerD_GGX(NoH, rough);
    float G = aerG_Smith(NoV, NoL, rough);
    vec3 F = aerFresnelSchlick(VoH, f0);
    vec3 specular = (D * G * F) / max(4.0 * NoV * NoL, 0.0001);
    vec3 kd = (vec3(1.0) - F) * (1.0 - metallic);
    vec3 diffuse = kd * albedo / AER_PI;
    return (diffuse + specular) * radiance * NoL;
}

vec3 aerHeldLight(vec3 relativePos, vec3 N, vec3 V, vec3 albedo, float metallic, float roughness, bool underwater) {
#ifdef HELD_LIGHT_ENABLED
    int level = max(heldBlockLightValue, heldBlockLightValue2);
    if (level <= 0) return vec3(0.0);
    bool useOffhand = heldBlockLightValue2 > heldBlockLightValue;
    int activeItem = useOffhand ? heldItemId2 : heldItemId;
    vec3 forward = normalize(mat3(gbufferModelViewInverse) * vec3(0.0, 0.0, -1.0));
    vec3 right = normalize(mat3(gbufferModelViewInverse) * vec3(1.0, 0.0, 0.0));
    vec3 up = normalize(mat3(gbufferModelViewInverse) * vec3(0.0, 1.0, 0.0));
    vec3 lightPos = forward * 0.78 + right * (useOffhand ? -0.36 : 0.32) - up * 0.28;
    vec3 toLight = lightPos - relativePos;
    float dist = length(toLight);
    float radius = 5.0 + float(level) * 0.90;
    if (dist >= radius) return vec3(0.0);
    vec3 L = toLight / max(dist, 0.001);
    float lvl = float(level) / 15.0;
    float attenuation = 1.0 / (1.0 + 0.16 * dist + 0.065 * dist * dist);
    attenuation *= 1.0 - smoothstep(radius * 0.68, radius, dist);
    vec3 tint = aerHeldLightColor(activeItem, activeItem);
    if (underwater) tint = mix(tint, vec3(0.20, 0.72, 0.82), 0.45);
    vec3 radiance = tint * (lvl * (underwater ? 4.8 : 10.5)) * attenuation;
    return aerDirectBRDF(N, V, L, albedo, metallic, roughness, radiance);
#else
    return vec3(0.0);
#endif
}

void main() {
    float depth = texture(depthtex0, texcoord).r;
    vec3 viewPos = aerViewFromDepth(texcoord, depth);
    vec3 viewDir = normalize(mat3(gbufferModelViewInverse) * viewPos);

    if (depth >= 0.999999) {
        outColor = vec4(aerSkyRadiance(viewDir), 1.0);
        return;
    }

    vec4 feetPos = gbufferModelViewInverse * vec4(viewPos, 1.0);
    vec3 relativePos = feetPos.xyz;
    vec3 worldPos = relativePos + cameraPosition;
    vec3 V = normalize(-relativePos);

    vec4 albedoData = texture(colortex1, texcoord);
    vec3 albedo = albedoData.rgb;
    float vertexAo = clamp(albedoData.a, 0.22, 1.0);
    vec4 normalData = texture(colortex2, texcoord);
    vec3 N = normalize(normalData.xyz * 2.0 - 1.0);
    float roughness = clamp(normalData.a, 0.035, 1.0);
    vec4 material = texture(colortex3, texcoord);
    float metallic = clamp(material.r, 0.0, 1.0);
    int materialId = int(material.g * 255.0 + 0.5);
    float emissionStrength = clamp(material.b, 0.0, 1.0) * 3.70;
    vec4 lightData = texture(colortex4, texcoord);
    float skyLight = clamp(lightData.r, 0.0, 1.0);
    float blockLight = clamp(lightData.g, 0.0, 1.0);
    float blockEmission = clamp(lightData.b, 0.0, 1.0);
    float porosity = clamp(lightData.a, 0.0, 1.0);

    bool isNether = hasCeiling;
    bool isEnd = !hasCeiling && ambientLight > 0.15;
    bool isOverworld = !isNether && !isEnd;
    bool underwater = isEyeInWater == 1;

    float ssao = aerComputeSSAO(viewPos, N, viewPos, texcoord);
    float ao = clamp(vertexAo * ssao, 0.16, 1.0);

    // Rain darkens porous matter and lowers roughness; standing water forms in basins.
    float puddle = 0.0;
#ifdef WET_SURFACES
    float wetBase = clamp(wetness * WETNESS_RESPONSE, 0.0, 1.0) * smoothstep(0.24, 0.78, skyLight);
    float facing = clamp(N.y * 0.78 + 0.22, 0.0, 1.0);
    float wetAmount = wetBase * facing * (0.42 + 0.58 * porosity);
    puddle = isOverworld ? aerPuddleAmount(worldPos, N, materialId, skyLight) : 0.0;
    albedo *= mix(1.0, mix(0.66, 0.52, porosity), wetAmount);
    albedo *= mix(1.0, 0.50, puddle);
    roughness = mix(roughness, max(0.075, roughness * 0.42), wetAmount);
    roughness = mix(roughness, 0.025, puddle);
    metallic *= 1.0 - puddle;
#endif

    vec3 sunDir = aerSunDir();
    vec3 directDir = normalize(mat3(gbufferModelViewInverse) * normalize(shadowLightPosition));
    vec3 sunTint = aerSunTransmittance(sunDir.y);
    float sunY = sunDir.y;
    float weather = clamp(rainStrength * 0.88 + thunderStrength * 0.12, 0.0, 1.0);
    vec3 localTint = aerLocalEmitterTint(texcoord);

    vec3 diffuseAmbient = vec3(0.0);
    vec3 directLight = vec3(0.0);
    vec3 environmentSpec = vec3(0.0);
    vec3 emissive = vec3(0.0);

    if (isOverworld) {
        float dayLight = smoothstep(-0.12, 0.12, sunY);
        bool sunSide = dot(directDir, sunDir) > 0.15;
        float shadow = aerShadowVisibility(feetPos, N, directDir);
        float cloudVis = aerCloudShadow(worldPos, sunDir);
        vec3 directRadiance;
        if (sunSide) {
            float sunPower = 2.55 * smoothstep(-0.035, 0.06, sunY) * (1.0 - weather * 0.84) * cloudVis;
            directRadiance = vec3(1.0, 0.91, 0.78) * sunTint * sunPower;
        } else {
            float moonPower = 0.46 * (1.0 - dayLight) * (1.0 - weather * 0.72) * (0.45 + 0.55 * cloudVis);
            directRadiance = vec3(0.34, 0.52, 0.96) * moonPower;
        }

        float causticBoost = 0.0;
#ifdef UNDERWATER_CAUSTICS
        if (underwater) {
            N = normalize(N + (vec3(aerValueNoise3(worldPos * 0.75 + vec3(0.0, 0.0, frameTimeCounter * 0.35)),
                                                aerValueNoise3(worldPos * 0.75 + vec3(3.1, 8.2, -frameTimeCounter * 0.28)),
                                                aerValueNoise3(worldPos * 0.75 + vec3(7.3, 1.4, frameTimeCounter * 0.22))) - 0.5) * 0.12);
            causticBoost = aerCaustic(worldPos, N, frameTimeCounter, sunDir) * directRadiance.r;
        }
#endif
        vec3 direct = aerDirectBRDF(N, V, directDir, albedo, metallic, roughness, directRadiance) * shadow;
        if (underwater) {
            vec3 causticRadiance = vec3(0.72, 0.94, 0.88) * sunTint * causticBoost * 1.25 * shadow;
            direct += (1.0 - metallic) * albedo / AER_PI * causticRadiance * max(dot(N, sunDir), 0.08) * 2.2;
        }
        directLight = direct;

        vec3 dayAmbient = mix(vec3(0.100, 0.145, 0.245), vec3(0.130, 0.158, 0.195), weather);
        vec3 nightAmbient = vec3(0.020, 0.034, 0.075);
        vec3 skyAmbient = mix(nightAmbient, dayAmbient, dayLight);
        skyAmbient *= mix(0.55, 1.0, 1.0 - weather * 0.20);
        float skyCurve = pow(max(skyLight, 0.0), 1.35);

        vec3 warmBlock = mix(vec3(1.00, 0.58, 0.30), localTint, 0.78);
        float blockCurve = pow(max(blockLight, 0.0), 1.55);
        vec3 blockRadiance = warmBlock * blockCurve * 1.72;
        diffuseAmbient = albedo * (skyAmbient * skyCurve * 1.05 + blockRadiance) * (1.0 - metallic) * ao;

        vec3 held = aerHeldLight(relativePos, N, V, albedo, metallic, roughness, underwater);
        directLight += held;

        float NoV = max(dot(N, V), 0.001);
        vec3 f0 = mix(vec3(0.04) + albedo * 0.025, albedo, metallic);
        vec3 fresnelEnv = f0 + (max(vec3(1.0 - roughness), f0) - f0) * pow(1.0 - NoV, 5.0);
        vec3 reflDir = reflect(-V, N);
        reflDir.y = abs(reflDir.y) + 0.015;
        vec3 env = aerSkyRadiance(normalize(reflDir));
        float gloss = 1.0 - roughness;
        float envWeight = mix(0.10, 1.0, gloss * gloss);
        float envVisibility = mix(0.025, 1.0, skyCurve) * ao;
        environmentSpec = fresnelEnv * env * envWeight * envVisibility;

        // Rainy overcast reflects the surrounding warm light on wet puddles.
        environmentSpec += fresnelEnv * (warmBlock * blockCurve * 0.45) * puddle * wetBase;
    } else if (isNether) {
        vec3 biomeAccent;
        float biomeDensity;
        vec3 biomeFog = aerNetherPalette(normalize(worldPos - cameraPosition + vec3(0.0, 1.0, 0.0)), biomeAccent, biomeDensity);
        float hemisphere = 0.72 + 0.28 * clamp(N.y * 0.5 + 0.5, 0.0, 1.0);
        vec3 ambientBase = (biomeFog * 1.55 + vec3(0.040, 0.017, 0.011)) * hemisphere;
        vec3 upwardBounce = (biomeAccent * 0.30 + vec3(0.16, 0.050, 0.016)) * max(dot(N, normalize(vec3(0.15, 1.0, 0.10))), 0.0) * 0.65;
        vec3 warmBlock = mix(vec3(1.00, 0.42, 0.16), localTint, 0.72);
        float blockCurve = pow(max(blockLight, 0.0), 1.40);
        vec3 blockRadiance = warmBlock * blockCurve * 2.15;
        diffuseAmbient = albedo * (ambientBase + upwardBounce + blockRadiance) * (1.0 - metallic) * ao;
        vec3 held = aerHeldLight(relativePos, N, V, albedo, metallic, roughness, false);
        directLight += held;

        float NoV = max(dot(N, V), 0.001);
        vec3 f0 = mix(vec3(0.04) + albedo * 0.025, albedo, metallic);
        vec3 fresnelEnv = f0 + (max(vec3(1.0 - roughness), f0) - f0) * pow(1.0 - NoV, 5.0);
        vec3 refl = reflect(-V, N);
        vec3 env = mix(vec3(0.16, 0.038, 0.018), vec3(0.58, 0.16, 0.045), clamp(refl.y * 0.5 + 0.5, 0.0, 1.0));
        env += localTint * blockCurve * 0.32;
        environmentSpec = fresnelEnv * env * mix(0.10, 1.0, (1.0 - roughness) * (1.0 - roughness)) * ao;
    } else {
        vec3 ambientTop = vec3(0.115, 0.098, 0.28);
        vec3 ambientBottom = vec3(0.040, 0.018, 0.085);
        vec3 hemi = mix(ambientBottom, ambientTop, clamp(N.y * 0.5 + 0.5, 0.0, 1.0));
        vec3 purpleBlock = mix(vec3(0.70, 0.40, 1.00), localTint, 0.68);
        float blockCurve = pow(max(blockLight, 0.0), 1.48);
        vec3 blockRadiance = purpleBlock * blockCurve * 1.75;
        diffuseAmbient = albedo * (hemi + blockRadiance) * (1.0 - metallic) * ao;

        float flash = endFlashIntensity;
        if (flash > 0.002) {
            vec3 flashDir = normalize(mat3(gbufferModelViewInverse) * normalize(endFlashPosition + vec3(0.0001, 0.5, 0.0001)));
            vec3 flashRadiance = vec3(0.72, 0.42, 1.0) * flash * 3.6;
            directLight += aerDirectBRDF(N, V, flashDir, albedo, metallic, roughness, flashRadiance);
        }
        vec3 held = aerHeldLight(relativePos, N, V, albedo, metallic, roughness, false);
        directLight += held;

        float NoV = max(dot(N, V), 0.001);
        vec3 f0 = mix(vec3(0.04) + albedo * 0.025, albedo, metallic);
        vec3 fresnelEnv = f0 + (max(vec3(1.0 - roughness), f0) - f0) * pow(1.0 - NoV, 5.0);
        vec3 refl = reflect(-V, N);
        vec3 env = aerEndSky(normalize(vec3(refl.x, max(refl.y, 0.03), refl.z)));
        env = mix(env, (ambientTop + ambientBottom) * 0.85, 0.34);
        environmentSpec = fresnelEnv * env * mix(0.12, 1.0, (1.0 - roughness) * (1.0 - roughness)) * ao;
    }

    if (materialId == ID_LAVA) {
        emissive = aerLavaRadiance(worldPos, N, frameTimeCounter);
    } else if (emissionStrength > 0.001) {
        vec3 emissionHue = aerEmissionColor(materialId, albedo);
        float flicker = 0.93 + 0.07 * sin(frameTimeCounter * 8.7 + worldPos.x * 2.1 + worldPos.z * 1.7);
        if (materialId == ID_END_PORTAL || materialId == ID_END_GATEWAY || materialId == ID_END_ROD || materialId >= ENT_END_CRYSTAL) {
            flicker = 0.90 + 0.10 * sin(frameTimeCounter * 2.2 + aerLuma(worldPos) * 0.8);
        }
        emissive = emissionHue * emissionStrength * flicker;
    }

    directLight *= 1.0 - 0.75 * puddle;
    diffuseAmbient *= 1.0 - 0.90 * puddle;
    vec3 color = directLight + diffuseAmbient + environmentSpec + emissive;
    // Keep radiance finite for the half-float HDR buffer.
    color = min(max(color, vec3(0.0)), vec3(48.0));
    outColor = vec4(color, 1.0);
}
