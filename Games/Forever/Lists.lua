-- AutoMacros: spell and item ID lists for WoW Forever only (see Game.lua).
-- Forever is vanilla-based, so for now these are Classic Era's lists; change
-- them here when Forever turns out to differ.

local ADDON, ns = ...
-- every file shares the addon's own table: names set here are seen by the
-- other files, anything else (the game's API) comes from _G
if not getmetatable(ns) then setmetatable(ns, { __index = _G }) end
setfenv(1, ns)
if GAME ~= "forever" then return end

-- Hearth/Teleport button's spells: Astral Recall (Shaman), Teleport: Moonglade
-- (Druid), the mage city teleports.
TRAVEL_SPELLS = {
    556, 18960,
    3561, 3562, 3565, 3567, 3563, 3566,
}
-- Profession windows, every rank (Apprentice, Journeyman, Expert, Artisan):
-- First Aid, Cooking, Alchemy, Blacksmithing, Enchanting, Engineering,
-- Leatherworking, Tailoring, then Smelting (Mining) and Poisons (Rogue).
PROFESSION_SPELLS = {
    3273, 3274, 7924, 10846,
    2550, 3102, 3413, 18260,
    2259, 3101, 3464, 11611,
    2018, 3100, 3538, 9785,
    7411, 7412, 7413, 13920,
    4036, 4037, 4038, 12656,
    2108, 3104, 3811, 10662,
    3908, 3909, 3910, 12180,
    2656, 2842,
}
-- Tracking: Find Herbs, Find Minerals, Find Treasure (Dwarf), Sense Undead
-- (Paladin), Sense Demons (Warlock), Track Humanoids (Druid), and the Hunter's.
TRACKING_SPELLS = {
    2383, 2580, 2481, 5502, 5500, 5225,
    1494, 19883, 19884, 19885, 19880, 19878, 19882, 19879,
}
-- Warlock pets: Imp, Voidwalker, Succubus, Felhunter, Inferno (the first one is
-- the button's icon). IDs from memory, unverified.
PET_SPELLS = { 688, 697, 712, 691, 1122 }
-- Hunter aspects (every rank; the button keeps the best one of each name).
ASPECT_SPELLS = { 13165, 14318, 14319, 14320, 14321, 14322, 25296, 13163, 5118, 13159, 13161, 20043, 20190 }
-- Paladin blessings (rank 1 of each; the button keeps the best rank of each name)
-- and their Greater ones, cast by right-click. Forever (Wowhead Forever, 2026-12-07):
-- only blessings with a Greater one (Lewis): Might, Wisdom, Kings (Freedom, Protection,
-- Sacrifice have none; Salvation, Light, Sanctuary aren't in Forever).
BLESSING_SPELLS = { 19740, 19742, 20217 }
GREATER_BLESSINGS = { [19740] = 25782, [19742] = 25894, [20217] = 25898 }
-- Paladin seals (rank 1 of each; the button keeps the best rank of each name) and
-- Judgement, cast by right-click. Wowhead Forever (2026-12-07): Righteousness 21084 /
-- 20154, Crusader 21082, Justice 20164, Light 20165, Wisdom 20166, Command 20375
-- (talent), Fury 1311649 (Forever's own).
SEAL_SPELLS = { 21084, 20154, 21082, 20164, 20165, 20166, 20375, 1311649 }
JUDGEMENT = 20271
-- Class buffs (Class Buffs button; the button keeps the best rank of each name) and
-- the group one a right-click casts: Mark of the Wild / Gift of the Wild;
-- Arcane Intellect / Brilliance; Power Word: Fortitude, Divine Spirit, Shadow
-- Protection / their Prayers. IDs from memory, unverified.
CLASS_BUFF_SPELLS = {
    DRUID = { 1126 },
    MAGE = { 1459 },
    PRIEST = { 1243, 14752, 976 },
}
GROUP_BUFFS = { [1126] = 21849, [1459] = 23028, [1243] = 21562, [14752] = 27681, [976] = 27683 }
-- Mage portals (the first one is the button's icon).
PORTAL_SPELLS = { 10059, 11417, 11416, 11418, 11419, 11420 }

-- Healthstone ranks: 1 Minor, 2 Lesser, 3 Healthstone, 4 Greater, 5 Major
-- (the higher ID of each is the talented one); Create Healthstone, best first.
HS_RANK = {
    [5512] = 1, [19004] = 1, [19005] = 1,
    [5511] = 2, [19006] = 2, [19007] = 2,
    [5509] = 3, [19008] = 3, [19009] = 3,
    [5510] = 4, [19010] = 4, [19011] = 4,
    [9421] = 5, [19012] = 5, [19013] = 5,
}
CREATE_HS = { 11730, 11729, 5699, 6202, 6201 }
-- Mana gems: 1 Agate, 2 Jade, 3 Citrine, 4 Ruby; Conjure spells, best first.
MANA_GEM_RANK = { [5514] = 1, [5513] = 2, [8007] = 3, [8008] = 4 }
CONJURE_GEM = { 10054, 10053, 3552, 759 }
-- Conjured water: 1 Water, 2 Fresh, 3 Purified, 4 Spring, 5 Mineral, 6 Sparkling,
-- 7 Crystal; Conjure Water spells, best first.
WATER_RANK = { [5350] = 1, [2288] = 2, [2136] = 3, [3772] = 4, [8077] = 5, [8078] = 6, [8079] = 7 }
CONJURE_WATER = { 10140, 10139, 10138, 6127, 5506, 5505, 5504 }
-- Conjured food: 1 Muffin, 2 Bread, 3 Rye, 4 Pumpernickel, 5 Sourdough, 6 Sweet
-- Roll, 7 Cinnamon Roll; Conjure Food spells, best first.
FOOD_RANK = { [5349] = 1, [1113] = 2, [1114] = 3, [1487] = 4, [8075] = 5, [8076] = 6, [22895] = 7 }
CONJURE_FOOD = { 28612, 10145, 10144, 6129, 990, 597, 587 }
-- Items used for a quest that the game doesn't mark as quest items (no "Quest
-- Item" line, not the Quest class): they go on the Quest Item button. The value
-- is the quest's ID (the item is a quest item only while that quest is in your
-- log; you may keep it afterwards) or true (always).
-- 213562 Bug Catching Net (Junk; quest 93176 "My Little Friends", Swamp of Sorrows)
-- 211272 Empty Bait Cage (Junk; "Catch a critter to be used as bait"; quest unknown)
-- 281371 Elemental Attractor (from quest 98477 "Unstable Magic", used after it)
-- 226856 Guided Buoyancy Accelerant (swim speed; quest 84137 "Mechanical Romance")
QUEST_ITEMS = {
    [213562] = 93176,
    [211272] = true,
    [281371] = true,
    [226856] = 84137,
}
-- Items the learning rules can't place (the tooltip doesn't say what they do, or
-- they count as quest items): the sets they belong to. last =
-- used only when you pick it or carry nothing else for that button.
-- 216619 Student Fodder (quest reward; heals and restores mana, not seated)
LISTED_ITEMS = {
    [13180] = { "explosives", undead = true, last = true },   -- Stratholme Holy Water (quest class): for undead, so last
    [216619] = { "hpot", "mpot", last = true },
    [3387] = { "buff_utility", "shield" },   -- Limited Invulnerability Potion
    [8766] = { "water" },            -- Morning Glory Dew (missed by its tooltip for some players)
    -- the Un'Goro crystals (quest class, but for use anywhere)
    [11562] = { "hpot" },            -- Crystal Restore (heals over 15 sec)
    [11563] = { "buff_spirit" },     -- Crystal Force
    [11564] = { "buff_armor" },      -- Crystal Ward
    [11565] = { "enemy_debuff" },    -- Crystal Yield (lowers its armor)
    [11566] = { "explosives" },      -- Crystal Charge
    [11567] = { "buff_other" },      -- Crystal Spire (hurts attackers)
}
-- This game has a ranged weapon slot (18): the Ranged Weapon button.
RANGED_SLOT = true
-- Profession tools the game files as ordinary weapons (IsWeaponTool): 269716 Keen
-- Skinning Knife, a dagger.
WEAPON_TOOLS = { [269716] = true }
-- The Shields button: spells that absorb damage or make you immune, by class, best
-- first (rank 1 of each; Sacrifice, the Voidwalker's, every rank). Checked on Wowhead
-- Forever.
SHIELD_SPELLS = {
    PALADIN = { 642, 1311015, 498 },               -- Divine Shield, Templar's Bulwark (talent), Divine Protection
    PRIEST = { 17 },                               -- Power Word: Shield
    MAGE = { 11426, 1463, 11958, 543, 6143, 7302, 168, 6117 },   -- Ice Barrier, Mana Shield, Ice Block, Fire Ward,
        -- Frost Ward, Ice Armor, Frost Armor, Mage Armor
    WARLOCK = { 7812, 19438, 19440, 19441, 19442, 19443, 6229, 706, 687 },   -- Sacrifice, Shadow Ward, Demon Armor, Demon Skin
    SHAMAN = { 324, 974, 408510 },          -- Lightning, Earth (talent), Water Shield
}
-- Shields left out once the better spell that replaces them is known.
SHIELD_REPLACED = { [687] = 706, [168] = 7302 }   -- Demon Skin by Demon Armor, Frost Armor by Ice Armor
PET_SHIELDS = { [7812] = true, [19438] = true, [19440] = true, [19441] = true, [19442] = true, [19443] = true }
-- The Weapon Buff button: Shaman weapon imbues, rank 1 of each (cast by name, so
-- your best rank). Checked on Wowhead Forever.
WEAPON_SPELLS = { 8017, 8024, 8033, 8232 }   -- Rockbiter, Flametongue, Frostbrand, Windfury
