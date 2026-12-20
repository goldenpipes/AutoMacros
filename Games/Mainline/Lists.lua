-- AutoMacros: spell and item ID lists for retail only (Mainline, see Game.lua): every
-- expansion's. IDs after vanilla are from memory, unverified: a wrong one is
-- never known or found, so it never shows. Retail's professions and tracking
-- may not use these spells at all (the buttons may stay empty there).

local ADDON, ns = ...
-- every file shares the addon's own table: names set here are seen by the
-- other files, anything else (the game's API) comes from _G
if not getmetatable(ns) then setmetatable(ns, { __index = _G }) end
setfenv(1, ns)
if GAME ~= "mainline" then return end

-- Hearth/Teleport button's spells: Astral Recall (Shaman), Teleport: Moonglade
-- and Dreamwalk (Druid), Death Gate, Zen Pilgrimage, then the mage teleports:
-- vanilla cities, TBC, Wrath, Cata, MoP, Legion, WoD, BfA, Shadowlands,
-- Dragonflight, The War Within.
TRAVEL_SPELLS = {
    556, 18960, 193753, 50977, 126892,
    3561, 3562, 3565, 3567, 3563, 3566,
    32271, 32272, 33690, 35715, 49359, 49358,
    53140, 88342, 88344, 132621, 132627, 120145,
    224869, 176248, 176242, 281403, 281404,
    344587, 395277, 446540,
}
-- Profession windows, every rank (Apprentice ... Grand Master): First Aid,
-- Cooking, Alchemy, Blacksmithing, Enchanting, Engineering, Leatherworking,
-- Tailoring, Jewelcrafting, Inscription, then Smelting (Mining) and Poisons.
PROFESSION_SPELLS = {
    3273, 3274, 7924, 10846, 27028, 45542,
    2550, 3102, 3413, 18260, 33359, 51296,
    2259, 3101, 3464, 11611, 28596, 51304,
    2018, 3100, 3538, 9785, 29844, 51300,
    7411, 7412, 7413, 13920, 28029, 51313,
    4036, 4037, 4038, 12656, 30350, 51306,
    2108, 3104, 3811, 10662, 32549, 51302,
    3908, 3909, 3910, 12180, 26790, 51309,
    25229, 25230, 28894, 28895, 28897, 51311,
    45357, 45358, 45359, 45360, 45361, 45363,
    2656, 2842,
}
-- Tracking: Find Herbs, Find Minerals, Find Fish, Find Treasure (Dwarf), Sense
-- Undead (Paladin), Sense Demons (Warlock), Track Humanoids (Druid), and the
-- Hunter's.
TRACKING_SPELLS = {
    2383, 2580, 43308, 2481, 5502, 5500, 5225,
    1494, 19883, 19884, 19885, 19880, 19878, 19882, 19879,
}
-- Warlock pets: Imp, Voidwalker, Sayaad, Felhunter, Felguard (the first one
-- is the button's icon). IDs from memory, unverified.
PET_SPELLS = { 688, 697, 366222, 691, 30146 }
-- Hunter aspects (every rank; the button keeps the best one of each name).
ASPECT_SPELLS = { 186257, 186265, 186289, 193530, 61648 }
-- Paladin blessings: only ones with a Greater one, and retail has none, so no button.
BLESSING_SPELLS = {}
-- Paladin seals: none on retail, so no button.
SEAL_SPELLS = {}
-- Class buffs (Class Buffs button): Mark of the Wild, Arcane Intellect / Brilliance,
-- Power Word: Fortitude; each reaches the whole group, so none has a group one.
-- IDs from memory, unverified.
CLASS_BUFF_SPELLS = {
    DRUID = { 1126 },
    MAGE = { 1459 },
    PRIEST = { 21562 },
}
GROUP_BUFFS = {}
-- Mage portals, in the same order (the first one is the button's icon).
PORTAL_SPELLS = {
    10059, 11417, 11416, 11418, 11419, 11420,
    32266, 32267, 33691, 35717, 49360, 49361,
    53142, 88345, 88346, 132620, 132626, 120146,
    224871, 176246, 176244, 281400, 281402,
    344597, 395289, 446534,
}

-- Healthstone ranks: the old ones, then since Wrath one Healthstone (5512,
-- rank 1) and the Demonic Healthstone (224464, talent). Create Healthstone,
-- best first (6201 is the only one since Wrath).
HS_RANK = {
    [5512] = 1, [19004] = 1, [19005] = 1, [224464] = 1,
    [5511] = 2, [19006] = 2, [19007] = 2,
    [5509] = 3, [19008] = 3, [19009] = 3,
    [5510] = 4, [19010] = 4, [19011] = 4,
    [9421] = 5, [19012] = 5, [19013] = 5,
    [22103] = 6, [22104] = 6, [22105] = 6,
}
CREATE_HS = { 27230, 11730, 11729, 5699, 6202, 6201 }
-- Mana gems: 1 Agate ... 5 Emerald, 6 Mana Gem; Conjure spells, best first
-- (759 is also retail's Conjure Mana Gem).
MANA_GEM_RANK = { [5514] = 1, [5513] = 2, [8007] = 3, [8008] = 4, [22044] = 5, [36799] = 6 }
CONJURE_GEM = { 42985, 27101, 10054, 10053, 3552, 759 }
-- Conjure Refreshment makes mana food that is food and drink at once, so both
-- buttons share it: Conjured Mana Bun (and the older mana foods).
WATER_RANK = { [65517] = 1, [65516] = 2, [65515] = 3, [65500] = 4, [43518] = 5, [43523] = 6,
    [65499] = 7, [80610] = 8, [80618] = 9, [113509] = 10 }
CONJURE_WATER = { 190336, 42955 }
FOOD_RANK = WATER_RANK
CONJURE_FOOD = CONJURE_WATER
-- The Shields button: spells that absorb damage or make you immune, by class, best
-- first. From memory, unverified.
SHIELD_SPELLS = {
    PALADIN = { 642, 498 },                        -- Divine Shield, Divine Protection
    PRIEST = { 17 },                               -- Power Word: Shield
    MAGE = { 11426, 235313, 235450, 45438 },       -- Ice / Blazing / Prismatic Barrier, Ice Block
    WARLOCK = { 108416 },                          -- Dark Pact
    DEATHKNIGHT = { 48707 },                       -- Anti-Magic Shell
    SHAMAN = { 192106, 974, 52127 },        -- Lightning, Earth (talent), Water Shield
}
-- The Weapon Buff button: Shaman weapon imbues.
WEAPON_SPELLS = { 318038, 33757, 382021 }   -- Flametongue, Windfury, Earthliving
