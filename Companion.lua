-- AutoMacros: keeps a companion pet out (General > Companion; per character, off
-- until switched on). Its events are registered only while it is on, and it
-- looks only after something that can send a pet away (a loading screen, combat,
-- mounting, a flight, dying, stealth), so a pet you dismiss stays away until then.

local ADDON, ns = ...
if not getmetatable(ns) then setmetatable(ns, { __index = _G }) end
setfenv(1, ns)

COMPANION_MODES = {
    { key = "favorite", label = "A random favorite" },
    { key = "any", label = "Any, at random" },
    { key = "last", label = "The last one out" },
}

COMPANION_EVENTS = {
    "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "PLAYER_REGEN_ENABLED",
    "PLAYER_MOUNT_DISPLAY_CHANGED", "PLAYER_CONTROL_GAINED", "PLAYER_UNGHOST",
    "PLAYER_ALIVE", "UPDATE_STEALTH",
}

-- (buffs you sit down with: a pet summoned then would stand you up)
SEATED_BUFFS = { Food = true, Drink = true, Refreshment = true, ["Food & Drink"] = true }
-- (the same buffs in the client's language: the vanilla bread and water spells)
SEATED_SPELLS = { 433, 430 }

function CompanionsHere()
    return C_PetJournal and C_PetJournal.GetOwnedPetIDs and C_PetJournal.SummonPetByGUID and true or false
end

-- this character's settings: { on, mode, instances, last }
function CompanionSettings()
    local t = DB().companion
    local o = type(t) == "table" and t[CharKey()]
    return type(o) == "table" and o or {}
end

function CompanionOn()
    return CompanionSettings().on == true and CompanionsHere()
end

function SetCompanion(field, v)
    local db = DB()
    if type(db.companion) ~= "table" then db.companion = {} end
    local key = CharKey()
    if type(db.companion[key]) ~= "table" then db.companion[key] = {} end
    db.companion[key][field] = v
    CompanionSync()
end

-- the companion out now (its journal GUID), or nil
function CompanionOut()
    if not C_PetJournal.GetSummonedPetGUID then return nil end
    local ok, g = pcall(C_PetJournal.GetSummonedPetGUID)
    return ok and Readable(g) and g or nil
end

function SeatedBuff()
    if SEATED_SPELLS then
        local all = true
        for _, id in ipairs(SEATED_SPELLS) do
            local name = SpellName(id)
            if name then SEATED_BUFFS[name] = true else all = false end
        end
        if all then SEATED_SPELLS = nil end
    end
    for i = 1, 40 do
        local name
        if C_UnitAuras and C_UnitAuras.GetBuffDataByIndex then
            local ok, a = pcall(C_UnitAuras.GetBuffDataByIndex, "player", i)
            name = ok and type(a) == "table" and a.name or nil
        elseif UnitBuff then
            local ok, n = pcall(UnitBuff, "player", i)
            name = ok and n or nil
        end
        if not name then return false end
        if Readable(name) and SEATED_BUFFS[name] then return true end
    end
    return false
end

-- true while a pet should not be summoned
function CompanionBlocked(o)
    if InCombatLockdown() or UnitIsDeadOrGhost("player") then return true end
    if IsMounted and IsMounted() then return true end
    if UnitOnTaxi and UnitOnTaxi("player") then return true end
    if IsStealthed and IsStealthed() then return true end
    local cast = UnitCastingInfo and UnitCastingInfo("player")
    local chan = UnitChannelInfo and UnitChannelInfo("player")
    if not Readable(cast) or cast or not Readable(chan) or chan then return true end
    if not o.instances and IsInInstance then
        local inside = IsInInstance()
        if inside then return true end
    end
    return SeatedBuff()
end

-- which pet to call: the last one out (mode "last", while you have it), else a
-- random favorite (mode "any": any pet; no favorites: any)
function PickCompanion(o)
    local ok, ids = pcall(C_PetJournal.GetOwnedPetIDs)
    if not ok or type(ids) ~= "table" then return nil end
    local function usable(g)
        if not C_PetJournal.PetIsSummonable then return true end
        local okS, s = pcall(C_PetJournal.PetIsSummonable, g)
        return okS and s == true
    end
    if o.mode == "last" and o.last and usable(o.last) then return o.last end
    local favs, all = {}, {}
    for _, g in ipairs(ids) do
        if usable(g) then
            all[#all + 1] = g
            local okI, info = pcall(C_PetJournal.GetPetInfoTableByPetID, g)
            if okI and type(info) == "table" and info.isFavorite then favs[#favs + 1] = g end
        end
    end
    local pool = (o.mode ~= "any" and #favs > 0) and favs or all
    if #pool == 0 then return nil end
    return pool[math.random(#pool)]
end

function CompanionCheck()
    companionQueued = false
    if not CompanionOn() then return end
    local o = CompanionSettings()
    local out = CompanionOut()
    if out then o.last = out return end
    if CompanionBlocked(o) then return end
    local g = PickCompanion(o)
    if g then pcall(C_PetJournal.SummonPetByGUID, g) end
end

-- one look a moment after a burst of events (a loading screen, a dismount)
companionQueued = false
function CompanionQueue(delay)
    if companionQueued or not (C_Timer and C_Timer.After) then return end
    companionQueued = true
    C_Timer.After(delay or 2, function()
        local ok, err = pcall(CompanionCheck)
        if not ok then companionQueued = false; Fail("companion", err) end
    end)
end

CompanionFrame = CreateFrame("Frame")
CompanionFrame:SetScript("OnEvent", function(_, event)
    if event == "UPDATE_STEALTH" and IsStealthed and IsStealthed() then return end
    CompanionQueue(event == "PLAYER_ENTERING_WORLD" and 4 or 2)
end)

-- events on while it is on, off otherwise (Init, the setting, /amac pet)
function CompanionSync()
    local on = CompanionOn()
    SetEventsOn(CompanionFrame, on, COMPANION_EVENTS)
    if on then CompanionQueue(1) end
end

-- ---- Companion and Mount buttons (CATALOG kind "collection") ----
-- The popout: "Random favorite" first, then your favorites (none marked: all
-- you have), A-Z, as many as fit. The bar button runs the picked one.

COLLECTION_MAX = 13   -- (+ Random favorite = MAX_ENTRIES 14)

function MountsHere()
    return C_MountJournal and C_MountJournal.GetMountIDs and C_MountJournal.GetMountInfoByID and true or false
end

function IconByPath(path, fallback)
    if GetFileIDFromPath then
        local ok, id = pcall(GetFileIDFromPath, path)
        if ok and type(id) == "number" and id > 0 then return id end
    end
    return fallback
end

function Slash(global, fallback)
    local s = _G[global]
    return type(s) == "string" and s or fallback
end

-- mounts you can ride here: favorites (or every one when none is), A-Z
function UsableMounts()
    local favs, all = {}, {}
    local ok, ids = pcall(C_MountJournal.GetMountIDs)
    if not ok or type(ids) ~= "table" then return all end
    for _, mid in ipairs(ids) do
        local okI, name, spellID, icon, _, usable, _, fav, _, _, hide, collected = pcall(C_MountJournal.GetMountInfoByID, mid)
        if okI and name and collected and usable and not hide then
            local e = { mount = mid, spellID = spellID, name = name, icon = icon }
            all[#all + 1] = e
            if fav then favs[#favs + 1] = e end
        end
    end
    local list = #favs > 0 and favs or all
    table.sort(list, function(x, y) return x.name < y.name end)
    return list
end

-- pets you can call out: favorites (or every one when none is), A-Z
function UsablePets()
    local favs, all = {}, {}
    local ok, ids = pcall(C_PetJournal.GetOwnedPetIDs)
    if not ok or type(ids) ~= "table" then return all, false end
    for _, g in ipairs(ids) do
        local okS, s = true, true
        if C_PetJournal.PetIsSummonable then okS, s = pcall(C_PetJournal.PetIsSummonable, g) end
        local okI, info = pcall(C_PetJournal.GetPetInfoTableByPetID, g)
        if okS and s and okI and type(info) == "table" then
            local e = { guid = g, name = info.customName or info.name or "?", icon = info.icon }
            all[#all + 1] = e
            if info.isFavorite then favs[#favs + 1] = e end
        end
    end
    local list = #favs > 0 and favs or all
    table.sort(list, function(x, y) return x.name < y.name end)
    return list, #favs > 0
end

function CollectionList(m)
    local list = {}
    if m.collect == "mounts" then
        if not MountsHere() then return list end
        local dismount = Slash("SLASH_DISMOUNT1", "/dismount") .. " [mounted]\n"
        -- a Druid leaves cat / bear / travel form first (it cannot ride in one)
        if select(2, UnitClass("player")) == "DRUID" then dismount = dismount .. "/cancelform\n" end
        local icon = IconByPath("Interface\\Icons\\Ability_Mount_RidingHorse", QUESTION_MARK)
        list[1] = { id = 0, pick = "random", name = "Random favorite", texture = icon, macroIcon = icon,
            macro = dismount .. "/amac mount" }
        for i, e in ipairs(UsableMounts()) do
            if i > COLLECTION_MAX then break end
            local spell = SpellName(e.spellID) or e.name
            list[#list + 1] = { id = e.mount, pick = e.mount, name = e.name, texture = e.icon, macroIcon = e.icon,
                macro = dismount .. "/cast [nomounted] " .. spell }
        end
    elseif m.collect == "pets" then
        if not CompanionsHere() then return list end
        local pets, anyFav = UsablePets()
        local icon = IconByPath("Interface\\Icons\\INV_Box_PetCarrier_01", QUESTION_MARK)
        list[1] = { id = 0, pick = "random", name = anyFav and "Random favorite" or "Random pet",
            texture = icon, macroIcon = icon,
            macro = anyFav and Slash("SLASH_RANDOMFAVORITEPET1", "/randomfavoritepet") or Slash("SLASH_RANDOMPET1", "/randompet") }
        local summon = Slash("SLASH_SUMMON_BATTLE_PET1", "/summonpet")
        for i, e in ipairs(pets) do
            if i > COLLECTION_MAX then break end
            list[#list + 1] = { id = i, pick = e.guid, name = e.name, texture = e.icon, macroIcon = e.icon,
                macro = summon .. " " .. e.guid }
        end
    end
    return list
end

-- /amac mount: a random one of your favorite mounts (the bar macro has
-- already dismounted you if you were up)
function RandomMount()
    if IsMounted and IsMounted() then return end
    if InCombatLockdown() then return end
    local list = UsableMounts()
    if #list == 0 then Print("no mount you can ride here") return end
    local e = list[math.random(#list)]
    pcall(C_MountJournal.SummonByID, e.mount)
end

-- a favorite, a new mount or pet: the button's list changes (only while one
-- of these buttons is on a bar: SyncEventFrames)
COLLECTION_EVENTS = { "PET_JOURNAL_LIST_UPDATE", "NEW_MOUNT_ADDED", "MOUNT_JOURNAL_USABILITY_CHANGED" }
collectionQueued = false
CollectionFrame = CreateFrame("Frame")
CollectionFrame:SetScript("OnEvent", function()
    if collectionQueued or not (C_Timer and C_Timer.After) then return end
    collectionQueued = true
    C_Timer.After(1, function()
        collectionQueued = false
        Schedule("collection")
    end)
end)
