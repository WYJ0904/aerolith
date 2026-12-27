#ifndef AEROLITH_ATMOSPHERE
#define AEROLITH_ATMOSPHERE

#include "/lib/options.glsl"
#include "/lib/uniforms.glsl"
#include "/lib/noise.glsl"

vec3 aerSunDir() {
    return normalize(mat3(gbufferModelViewInverse) * normalize(sunPosition));
}

vec3 aerMoonDir() {
    return normalize(mat3(gbufferModelViewInverse) * normalize(moonPosition));
}

float aerRayleighPhase(float mu) {
    return 0.75 * (1.0 + mu * mu);
}

float aerMiePhase(float mu, float g) {
    float g2 = g * g;
    return (1.0 - g2) / (4.0 * AER_PI * pow(max(1.0 + g2 - 2.0 * g * mu, 0.001), 1.5));
}

vec3 aerSunTransmittance(float sunY) {
    const vec3 betaR = vec3(0.055, 0.140, 0.480);
    const float betaM = 0.075;
    float elevation = max(sunY, -0.045);
    float airMass = 1.0 / (elevation + 0.09);
    return exp(-(betaR * airMass + vec3(betaM * airMass * 0.55)));
}

float aerCloudDensity(vec2 p) {
#ifdef CLOUDS_ENABLED
    int octaves = QUALITY_PRESET >= 3 ? 5 : (QUALITY_PRESET == 2 ? 4 : 3);
    float base = aerFbm2(p, octaves);
    float detail = aerFbm2(p * 2.37 + vec2(4.1, -2.8), octaves > 2 ? octaves - 1 : 2);
    float coverage = mix(0.54, 0.31, clamp(rainStrength * 0.86 + thunderStrength * 0.14, 0.0, 1.0));
    float field = base * 0.78 + detail * 0.22 + rainStrength * 0.075;
    return smoothstep(coverage, coverage + 0.20, field);
#else
    return 0.0;
#endif
}

float aerCloudShadow(vec3 worldPos, vec3 sunDir) {
#ifdef CLOUDS_ENABLED
    float effectiveSunY = max(sunDir.y, 0.12);
    float cloudPlane = 420.0;
    float toLayer = max(cloudPlane - worldPos.y, 0.0) / effectiveSunY;
    vec2 p = (worldPos.xz + sunDir.xz * toLayer) * 0.0019;
    p += vec2(frameTimeCounter * 0.0040, frameTimeCounter * 0.0017);
    float d = aerCloudDensity(p);
    float upper = smoothstep(0.02, 0.22, sunDir.y);
    return 1.0 - d * upper * mix(0.72, 0.90, rainStrength);
#else
    return 1.0;
#endif
}

float aerStars(vec3 dir) {
    vec3 p = dir * 220.0;
    vec3 cell = floor(p);
    vec3 f = fract(p) - 0.5;
    vec3 rnd = aerHash33(cell);
    vec3 offset = (rnd - 0.5) * 0.68;
    float d = length(f - offset);
    float exists = step(0.972, aerHash13(cell + 17.31));
    float core = 1.0 - smoothstep(0.015, 0.17, d);
    float twinkle = 0.72 + 0.28 * sin(frameTimeCounter * (1.2 + rnd.x * 3.0) + rnd.y * AER_TAU);
    return core * exists * twinkle * (0.45 + 0.9 * rnd.z);
}

vec3 aerOverworldSky(vec3 dir, bool fullSky) {
    vec3 sunDir = aerSunDir();
    vec3 moonDir = aerMoonDir();
    float sunY = sunDir.y;
    float mu = clamp(dot(dir, sunDir), -1.0, 1.0);
    float viewY = clamp(dir.y, 0.0, 1.0);

    const vec3 betaR = vec3(0.055, 0.140, 0.480);
    const float betaM = 0.075;
    vec3 extinction = betaR + vec3(betaM);

    float rayAir = 1.0 / (max(dir.y, 0.015) + 0.09);
    float phaseR = aerRayleighPhase(mu);
    float phaseM = aerMiePhase(mu, 0.78);
    vec3 coefficients = betaR * phaseR + vec3(betaM * phaseM);
    vec3 optical = 1.0 - exp(-extinction * rayAir * 1.12);
    vec3 scatter = coefficients / extinction * optical;

    float dayLight = smoothstep(-0.20, 0.04, sunY);
    float sunUp = smoothstep(-0.025, 0.06, sunY);
    vec3 sunTint = aerSunTransmittance(sunY);
    float weather = clamp(rainStrength * 0.88 + thunderStrength * 0.12, 0.0, 1.0);
    // Higher rays are lit by less-extinguished air; keeping the zenith Rayleigh-blue avoids a global sunset tint.
    float altitudeBlue = smoothstep(0.04, 0.62, dir.y);
    vec3 scatterTint = mix(sunTint, vec3(1.0, 0.955, 0.91), altitudeBlue * 0.86);
    vec3 sky = scatter * scatterTint * vec3(0.78, 0.93, 1.08) * mix(2.15, 0.90, weather);

    // Rayleigh-scattered twilight glow follows the solar azimuth.
    float twilight = exp(-abs(sunY) * 10.5) * smoothstep(-0.24, -0.01, sunY);
    float towardSun = pow(max(mu, 0.0), 5.0);
    sky += vec3(1.15, 0.24, 0.055) * twilight * towardSun * (0.40 + 0.55 * pow(1.0 - viewY, 3.0));
    sky += vec3(0.24, 0.08, 0.18) * twilight * (1.0 - towardSun) * pow(1.0 - viewY, 4.0) * 0.35;

    // Moonlit night air stays readable without becoming a flat daytime sky.
    vec3 nightSky = mix(vec3(0.012, 0.022, 0.058), vec3(0.005, 0.010, 0.032), pow(viewY, 0.62));
    float moonScatter = pow(max(dot(dir, moonDir), 0.0), 5.0);
    nightSky += vec3(0.025, 0.045, 0.105) * moonScatter * (0.25 + 0.75 * pow(1.0 - viewY, 2.0));
    nightSky *= 1.0 - weather * 0.62;
    sky = sky * dayLight + nightSky * (1.0 - 0.72 * dayLight);

    if (fullSky && dir.y > -0.02) {
        float starFade = (1.0 - dayLight) * (1.0 - weather) * smoothstep(0.0, 0.18, dir.y);
        float stars = aerStars(dir) * starFade * 3.1;
        sky += vec3(0.72, 0.84, 1.0) * stars;
    }

    // Analytic sun disc and Mie aureole.
    float sunDot = max(dot(dir, sunDir), 0.0);
    float sunDisc = smoothstep(0.99952, 0.99990, sunDot);
    float sunHalo = pow(sunDot, 680.0) * 0.55 + pow(sunDot, 38.0) * 0.075;
    vec3 sunEnergy = sunTint * (sunDisc * 34.0 + sunHalo * 5.0) * sunUp * mix(1.0, 0.10, weather);
    sky += sunEnergy;

    // Moon disc with a soft limb and procedural maria.
    float moonDot = max(dot(dir, moonDir), 0.0);
    float moonDisc = smoothstep(0.99962, 0.99988, moonDot);
    float maria = 0.62 + 0.38 * aerFbm2(dir.xy * 480.0 + dir.z * 71.0, 3);
    float moonLight = (moonDisc * maria * 2.6 + pow(moonDot, 320.0) * 0.36);
    float phaseDim = 0.72 + 0.28 * cos(float(moonPhase) * AER_PI * 0.25);
    sky += vec3(0.64, 0.78, 1.0) * moonLight * phaseDim * (1.0 - dayLight * 0.85) * (1.0 - weather * 0.88);

#ifdef CLOUDS_ENABLED
    if (dir.y > 0.004) {
        float cloudPlane = cameraPosition.y > 360.0 ? cameraPosition.y + 120.0 : 420.0;
        float t = min(max(cloudPlane - cameraPosition.y, 40.0) / max(dir.y, 0.012), 9200.0);
        vec2 hit = cameraPosition.xz + dir.xz * t;
        vec2 wind = vec2(frameTimeCounter * 0.0046, frameTimeCounter * 0.0019);
        vec2 p = hit * 0.0019 + wind;
        float density = aerCloudDensity(p);
        if (density > 0.002) {
            float densityTowardSun = aerCloudDensity(p + sunDir.xz * 0.115);
            float selfShadow = exp(-densityTowardSun * 2.35);
            vec3 dayLit = vec3(1.00, 0.94, 0.86) * sunTint * vec3(0.78, 0.93, 1.08) * (1.28 * sunUp);
            vec3 dayShade = vec3(0.18, 0.23, 0.34) * (0.35 + 0.65 * dayLight);
            vec3 litColor = mix(dayShade, dayLit, 0.28 + 0.72 * selfShadow);
            litColor += vec3(1.0, 0.36, 0.12) * twilight * towardSun * selfShadow * 1.2;
            vec3 nightLit = vec3(0.075, 0.105, 0.18) * (0.55 + 0.45 * selfShadow);
            litColor = mix(nightLit, litColor, dayLight);
            litColor = mix(litColor, vec3(dot(litColor, vec3(0.22, 0.55, 0.23))) * vec3(0.62, 0.68, 0.78), weather * 0.78);

            float horizonFade = smoothstep(0.012, 0.115, dir.y);
            float altitudeFade = exp(-t * 0.000025);
            float alpha = clamp(density * horizonFade * mix(0.90, 1.0, weather) * (0.72 + 0.28 * altitudeFade), 0.0, 1.0);
            float silver = pow(max(mu, 0.0), 12.0) * selfShadow * (1.0 - density * 0.55) * sunUp;
            litColor += sunEnergy * silver * 0.085;
            sky = mix(sky, litColor, alpha);
        }
    }
#endif
    return max(sky, vec3(0.0));
}

vec3 aerEndSky(vec3 dir) {
    float angle = atan(dir.z, dir.x) / AER_TAU + 0.5;
    float elevation = clamp(dir.y * 0.5 + 0.5, 0.0, 1.0);
    vec3 voidColor = mix(vec3(0.008, 0.004, 0.026), vec3(0.032, 0.012, 0.082), pow(elevation, 1.7));

    vec2 nebulaUV = vec2(angle * 6.0, dir.y * 3.4);
    float n1 = aerFbm2(nebulaUV + vec2(frameTimeCounter * 0.0012, 0.0), QUALITY_PRESET >= 2 ? 5 : 3);
    float n2 = aerFbm2(nebulaUV * 1.8 + vec2(3.7, 9.1), 4);
    float veil = smoothstep(0.47, 0.79, n1 * 0.66 + n2 * 0.42);
    vec3 violet = vec3(0.31, 0.085, 0.54);
    vec3 cyan = vec3(0.055, 0.34, 0.43);
    vec3 nebula = mix(violet, cyan, smoothstep(0.35, 0.68, n2));
    voidColor += nebula * veil * (0.48 + 0.36 * smoothstep(-0.2, 0.8, dir.y));

    // Slowly drifting aurora curtains
    float ribbonCenter = 0.27 + 0.11 * sin(angle * AER_TAU * 2.0 + frameTimeCounter * 0.045);
    float ribbon = exp(-pow((dir.y - ribbonCenter) / 0.085, 2.0));
    float folds = 0.55 + 0.45 * sin(angle * AER_TAU * 9.0 + sin(angle * AER_TAU * 3.0 - frameTimeCounter * 0.05) * 1.8);
    voidColor += mix(vec3(0.12, 0.64, 0.72), vec3(0.58, 0.20, 0.82), smoothstep(0.15, 0.58, dir.y)) * ribbon * folds * 0.32;

    float stars = aerStars(dir) * (0.72 + 0.28 * elevation);
    voidColor += vec3(0.78, 0.72, 1.0) * stars * 3.0;

    // Distant luminous singularity and the new End-flash phenomenon.
    float vortex = pow(max(1.0 - abs(dir.y), 0.0), 18.0) * (0.25 + 0.75 * pow(max(dot(normalize(dir.xz + vec2(0.0001)), normalize(vec2(0.55, 0.83))), 0.0), 12.0));
    voidColor += vec3(0.18, 0.11, 0.42) * vortex * 0.8;

    vec3 flashDir = normalize(mat3(gbufferModelViewInverse) * normalize(endFlashPosition + vec3(0.0001, 1.0, 0.0001)));
    float flashDot = max(dot(dir, flashDir), 0.0);
    float flash = endFlashIntensity;
    voidColor += vec3(0.65, 0.38, 1.0) * flash * (0.14 + pow(flashDot, 7.0) * 2.2 + pow(flashDot, 90.0) * 3.5);

    float horizon = exp(-abs(dir.y) * 14.0);
    voidColor += vec3(0.10, 0.035, 0.17) * horizon * 0.55;
    return max(voidColor, vec3(0.0));
}

vec3 aerNetherVoid(vec3 dir) {
    float n = aerFbm2(vec2(atan(dir.z, dir.x) * 1.6 + frameTimeCounter * 0.003, dir.y * 3.0 - frameTimeCounter * 0.008), 3);
    return vec3(0.025, 0.006, 0.003) + vec3(0.085, 0.020, 0.006) * smoothstep(0.35, 0.8, n);
}

vec3 aerSkyRadiance(vec3 dir) {
    vec3 d = normalize(dir);
    if (hasCeiling) return aerNetherVoid(d);
    if (!hasCeiling && ambientLight > 0.15) return aerEndSky(d);
    return aerOverworldSky(d, true);
}

#endif
