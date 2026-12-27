#ifndef AEROLITH_MATERIALS
#define AEROLITH_MATERIALS

// IDs shared with block.properties, entity.properties and item.properties.
const int ID_WATER = 100;
const int ID_LAVA = 101;
const int ID_ICE = 102;
const int ID_PACKED_ICE = 103;
const int ID_BLUE_ICE = 104;
const int ID_GLASS = 110;
const int ID_STAINED_GLASS = 111;
const int ID_TINTED_GLASS = 112;

const int ID_IRON = 120;
const int ID_GOLD = 121;
const int ID_COPPER = 122;
const int ID_DIAMOND = 123;
const int ID_EMERALD = 124;
const int ID_NETHERITE = 125;
const int ID_AMETHYST = 126;
const int ID_QUARTZ = 127;
const int ID_OBSIDIAN = 128;

const int ID_STONE = 140;
const int ID_EARTH = 141;
const int ID_SAND = 142;
const int ID_WOOD = 143;
const int ID_LEAVES = 144;
const int ID_PLANT = 145;
const int ID_SNOW = 146;
const int ID_MUD = 147;
const int ID_BRICK = 148;

const int ID_GLOWSTONE = 160;
const int ID_SEA_LANTERN = 161;
const int ID_SHROOMLIGHT = 162;
const int ID_FROGLIGHT = 163;
const int ID_REDSTONE_LAMP = 164;
const int ID_MAGMA = 165;
const int ID_TORCH = 170;
const int ID_SOUL_TORCH = 171;
const int ID_LANTERN = 172;
const int ID_SOUL_LANTERN = 173;
const int ID_CAMPFIRE = 174;
const int ID_SOUL_CAMPFIRE = 175;
const int ID_END_ROD = 176;
const int ID_END_PORTAL = 177;
const int ID_END_GATEWAY = 178;
const int ID_CRYING_OBSIDIAN = 179;
const int ID_RESPAWN_ANCHOR = 180;
const int ID_AMETHYST_CLUSTER = 181;
const int ID_FIRE = 182;
const int ID_SOUL_FIRE = 183;
const int ID_BEACON = 184;
const int ID_CONDUIT = 185;

const int ENT_END_CRYSTAL = 300;
const int ENT_BLAZE = 301;
const int ENT_MAGMA_CUBE = 302;
const int ENT_GLOW_SQUID = 303;
const int ENT_ALLAY = 304;
const int ENT_EYE = 305;
const int ID_PARTICLE = 190;

const int ITEM_TORCH = 400;
const int ITEM_SOUL_TORCH = 401;
const int ITEM_LANTERN = 402;
const int ITEM_SOUL_LANTERN = 403;
const int ITEM_GLOWSTONE = 404;
const int ITEM_REDSTONE_TORCH = 405;
const int ITEM_SEA_LANTERN = 406;
const int ITEM_END_ROD = 407;
const int ITEM_LAVA_BUCKET = 408;
const int ITEM_CAMPFIRE = 409;
const int ITEM_SOUL_CAMPFIRE = 410;

struct AerMaterial {
    float metallic;
    float roughness;
    float emission;
    float porosity;
    float puddleAllowed;
};

bool aerIsEmissiveId(int id) {
    return (id >= ID_GLOWSTONE && id <= ID_CONDUIT);
}

vec3 aerEmissionColor(int id, vec3 albedo) {
    if (id == ENT_END_CRYSTAL) return vec3(0.82, 0.58, 1.00);
    if (id == ENT_BLAZE) return vec3(1.00, 0.48, 0.12);
    if (id == ENT_MAGMA_CUBE) return vec3(1.00, 0.22, 0.035);
    if (id == ENT_GLOW_SQUID) return vec3(0.25, 0.76, 1.00);
    if (id == ENT_ALLAY) return vec3(0.42, 0.78, 1.00);
    if (id == ENT_EYE) return vec3(0.72, 0.88, 0.35);
    if (id == ID_PARTICLE) return vec3(0.34, 0.72, 1.00);
    if (id == ID_GLOWSTONE) return vec3(1.00, 0.53, 0.20);
    if (id == ID_SEA_LANTERN) return vec3(0.34, 0.88, 1.00);
    if (id == ID_SHROOMLIGHT) return vec3(1.00, 0.42, 0.14);
    if (id == ID_FROGLIGHT) return mix(vec3(0.84, 0.68, 1.00), albedo / max(max(albedo.r, albedo.g), max(albedo.b, 0.08)), 0.72);
    if (id == ID_REDSTONE_LAMP) return vec3(1.00, 0.47, 0.18);
    if (id == ID_MAGMA) return vec3(1.00, 0.22, 0.035);
    if (id == ID_TORCH) return vec3(1.00, 0.56, 0.20);
    if (id == ID_SOUL_TORCH) return vec3(0.20, 0.72, 1.00);
    if (id == ID_LANTERN) return vec3(1.00, 0.59, 0.24);
    if (id == ID_SOUL_LANTERN) return vec3(0.18, 0.72, 1.00);
    if (id == ID_CAMPFIRE) return vec3(1.00, 0.40, 0.11);
    if (id == ID_SOUL_CAMPFIRE) return vec3(0.16, 0.68, 1.00);
    if (id == ID_END_ROD) return vec3(0.84, 0.68, 1.00);
    if (id == ID_END_PORTAL) return vec3(0.24, 0.72, 0.72);
    if (id == ID_END_GATEWAY) return vec3(0.48, 0.28, 1.00);
    if (id == ID_CRYING_OBSIDIAN) return vec3(0.50, 0.20, 1.00);
    if (id == ID_RESPAWN_ANCHOR) return vec3(0.72, 0.28, 1.00);
    if (id == ID_AMETHYST_CLUSTER) return vec3(0.62, 0.32, 1.00);
    if (id == ID_FIRE) return vec3(1.00, 0.42, 0.10);
    if (id == ID_SOUL_FIRE) return vec3(0.15, 0.73, 1.00);
    if (id == ID_BEACON) return vec3(0.52, 0.92, 1.00);
    if (id == ID_CONDUIT) return vec3(0.28, 0.84, 1.00);
    return mix(vec3(1.0, 0.55, 0.25), albedo * 1.5, 0.30);
}

AerMaterial aerMaterialDefaults() {
    AerMaterial m;
    m.metallic = 0.0;
    m.roughness = 0.78;
    m.emission = 0.0;
    m.porosity = 0.76;
    m.puddleAllowed = 0.85;
    return m;
}

AerMaterial aerClassifyBlock(int id, float blockEmission, vec3 albedo) {
    AerMaterial m = aerMaterialDefaults();

    if (id == ID_IRON)      { m.metallic = 0.96; m.roughness = 0.24; m.porosity = 0.0; m.puddleAllowed = 0.0; }
    else if (id == ID_GOLD) { m.metallic = 1.00; m.roughness = 0.17; m.porosity = 0.0; m.puddleAllowed = 0.0; }
    else if (id == ID_COPPER) { m.metallic = 0.92; m.roughness = 0.32; m.porosity = 0.0; m.puddleAllowed = 0.0; }
    else if (id == ID_DIAMOND) { m.metallic = 0.52; m.roughness = 0.065; m.porosity = 0.0; m.puddleAllowed = 0.0; }
    else if (id == ID_EMERALD) { m.metallic = 0.42; m.roughness = 0.085; m.porosity = 0.0; m.puddleAllowed = 0.0; }
    else if (id == ID_NETHERITE) { m.metallic = 0.94; m.roughness = 0.34; m.porosity = 0.0; m.puddleAllowed = 0.0; }
    else if (id == ID_AMETHYST) { m.metallic = 0.34; m.roughness = 0.115; m.porosity = 0.0; m.puddleAllowed = 0.0; }
    else if (id == ID_QUARTZ) { m.metallic = 0.0; m.roughness = 0.26; m.porosity = 0.15; m.puddleAllowed = 0.35; }
    else if (id == ID_OBSIDIAN) { m.metallic = 0.0; m.roughness = 0.15; m.porosity = 0.0; m.puddleAllowed = 0.20; }
    else if (id == ID_STONE) { m.roughness = 0.82; m.porosity = 0.62; m.puddleAllowed = 0.95; }
    else if (id == ID_EARTH) { m.roughness = 0.95; m.porosity = 0.94; m.puddleAllowed = 0.58; }
    else if (id == ID_SAND) { m.roughness = 0.90; m.porosity = 0.86; m.puddleAllowed = 0.72; }
    else if (id == ID_WOOD) { m.roughness = 0.70; m.porosity = 0.54; m.puddleAllowed = 0.10; }
    else if (id == ID_LEAVES) { m.roughness = 0.62; m.porosity = 0.50; m.puddleAllowed = 0.0; }
    else if (id == ID_PLANT) { m.roughness = 0.73; m.porosity = 0.40; m.puddleAllowed = 0.0; }
    else if (id == ID_SNOW) { m.roughness = 0.79; m.porosity = 0.34; m.puddleAllowed = 0.08; }
    else if (id == ID_MUD) { m.roughness = 0.30; m.porosity = 0.82; m.puddleAllowed = 0.90; }
    else if (id == ID_BRICK) { m.roughness = 0.83; m.porosity = 0.67; m.puddleAllowed = 0.90; }

    if (id == ID_LAVA) { m.emission = 8.0; m.roughness = 0.62; m.porosity = 0.0; m.puddleAllowed = 0.0; }
    else if (id == ID_GLOWSTONE) m.emission = 3.3;
    else if (id == ID_SEA_LANTERN) m.emission = 2.9;
    else if (id == ID_SHROOMLIGHT) m.emission = 3.1;
    else if (id == ID_FROGLIGHT) m.emission = 2.8;
    else if (id == ID_REDSTONE_LAMP) m.emission = 3.5;
    else if (id == ID_MAGMA) { m.emission = 1.65; m.roughness = 0.68; }
    else if (id == ID_TORCH) { m.emission = 5.4; m.roughness = 0.65; }
    else if (id == ID_SOUL_TORCH) { m.emission = 4.8; m.roughness = 0.65; }
    else if (id == ID_LANTERN) { m.emission = 4.8; m.roughness = 0.40; m.metallic = 0.35; }
    else if (id == ID_SOUL_LANTERN) { m.emission = 4.4; m.roughness = 0.40; m.metallic = 0.35; }
    else if (id == ID_CAMPFIRE) { m.emission = 5.0; m.roughness = 0.82; }
    else if (id == ID_SOUL_CAMPFIRE) { m.emission = 4.6; m.roughness = 0.82; }
    else if (id == ID_END_ROD) { m.emission = 4.2; m.roughness = 0.24; }
    else if (id == ID_END_PORTAL) { m.emission = 4.3; m.roughness = 0.10; }
    else if (id == ID_END_GATEWAY) { m.emission = 2.6; m.roughness = 0.12; }
    else if (id == ID_CRYING_OBSIDIAN) { m.emission = 2.1; m.roughness = 0.18; }
    else if (id == ID_RESPAWN_ANCHOR) { m.emission = 3.0; m.roughness = 0.18; }
    else if (id == ID_AMETHYST_CLUSTER) { m.emission = 1.15; m.roughness = 0.09; m.metallic = 0.08; m.porosity = 0.0; m.puddleAllowed = 0.0; }
    else if (id == ID_FIRE) { m.emission = 5.0; m.roughness = 0.9; }
    else if (id == ID_SOUL_FIRE) { m.emission = 4.6; m.roughness = 0.9; }
    else if (id == ID_BEACON) { m.emission = 3.4; m.roughness = 0.12; }
    else if (id == ID_CONDUIT) { m.emission = 3.0; m.roughness = 0.16; }

    // Iris exposes the block's own emission level through at_midBlock.w.
    if (!aerIsEmissiveId(id) && blockEmission > 0.5) {
        float strength = clamp(blockEmission / 15.0, 0.0, 1.0);
        m.emission = max(m.emission, 1.9 * strength * strength);
    }
    return m;
}

float aerSpecialEmission(int entity, int blockEntity, vec3 albedo) {
    if (entity == ENT_END_CRYSTAL) return 4.6;
    if (entity == ENT_BLAZE) return 3.2;
    if (entity == ENT_MAGMA_CUBE) return 1.55;
    if (entity == ENT_GLOW_SQUID) return 1.4;
    if (entity == ENT_ALLAY) return 0.75;
    if (entity == ENT_EYE) return 1.2;
    if (blockEntity > 0) {
        if (blockEntity == ID_TORCH) return 5.4;
        if (blockEntity == ID_SOUL_TORCH) return 4.8;
        if (blockEntity == ID_END_ROD) return 4.2;
        if (blockEntity == ID_BEACON) return 3.4;
        if (blockEntity == ID_CONDUIT) return 3.0;
        if (blockEntity == ID_GLOWSTONE) return 3.3;
        if (blockEntity == ID_SEA_LANTERN) return 2.9;
        if (blockEntity == ID_SHROOMLIGHT) return 3.1;
        if (blockEntity == ID_FROGLIGHT) return 2.8;
    }
    return 0.0;
}

vec3 aerSpecialEmissionColor(int entity, int blockEntity, vec3 albedo) {
    if (entity == ENT_END_CRYSTAL) return vec3(0.82, 0.58, 1.00);
    if (entity == ENT_BLAZE) return vec3(1.00, 0.48, 0.12);
    if (entity == ENT_MAGMA_CUBE) return vec3(1.00, 0.22, 0.035);
    if (entity == ENT_GLOW_SQUID) return vec3(0.25, 0.76, 1.00);
    if (entity == ENT_ALLAY) return vec3(0.42, 0.78, 1.00);
    if (entity == ENT_EYE) return vec3(0.72, 0.88, 0.35);
    if (blockEntity > 0 && (blockEntity == ID_TORCH || blockEntity == ID_SOUL_TORCH || blockEntity == ID_END_ROD ||
        blockEntity == ID_BEACON || blockEntity == ID_CONDUIT || blockEntity == ID_GLOWSTONE || blockEntity == ID_SEA_LANTERN ||
        blockEntity == ID_SHROOMLIGHT || blockEntity == ID_FROGLIGHT)) {
        return aerEmissionColor(blockEntity, albedo);
    }
    return mix(vec3(1.0, 0.55, 0.25), albedo * 1.5, 0.25);
}

vec3 aerHeldLightColor(int itemId, int hotbarItemId) {
    if (itemId == ITEM_SOUL_TORCH || itemId == ITEM_SOUL_LANTERN || itemId == ITEM_SOUL_CAMPFIRE) return vec3(0.20, 0.68, 1.00);
    if (itemId == ITEM_SEA_LANTERN) return vec3(0.36, 0.84, 1.00);
    if (itemId == ITEM_END_ROD) return vec3(0.86, 0.64, 1.00);
    if (itemId == ITEM_REDSTONE_TORCH) return vec3(1.00, 0.20, 0.08);
    if (itemId == ITEM_LANTERN || itemId == ITEM_CAMPFIRE) return vec3(1.00, 0.56, 0.22);
    if (itemId == ITEM_GLOWSTONE) return vec3(1.00, 0.72, 0.32);
    if (itemId == ITEM_LAVA_BUCKET) return vec3(1.00, 0.35, 0.06);
    if (hotbarItemId == ITEM_SOUL_TORCH || hotbarItemId == ITEM_SOUL_LANTERN) return vec3(0.22, 0.68, 1.00);
    return vec3(1.00, 0.60, 0.27);
}

#endif
