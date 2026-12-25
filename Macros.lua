-- AutoMacros: Items and macros: bag scan, choosing items, macro text, finding,
-- writing and deleting our macros.

local ADDON, ns = ...
-- every file shares the addon's own table: names set here are seen by the
-- other files, anything else (the game's API) comes from _G
if not getmetatable(ns) then setmetatable(ns, { __index = _G }) end
setfenv(1, ns)

-- Item info: this client may return a table or the classic multiple returns.
-- Returns name, required level, link.
function ItemInfo(id)
    local fn = (C_Item and C_Item.GetItemInfo) or GetItemInfo
    if not fn then return nil end
    local ok, a, b, c, d, e = pcall(fn, id)
    if not ok or a == nil then return nil end
    if type(a) == "table" then
        return a.itemName or a.name, a.itemMinLevel or a.minLevel or a.requiredLevel, a.hyperlink or a.itemLink
    end
    return a, e, b
end

-- What the game knows about an item without loading it: class, subclass,
-- icon, the class and subclass names, and where it is worn ("INVTYPE_FINGER",
-- "" for things not worn). nil when there is no data.
-- It never changes while you play, so each item is asked about once (not kept
-- during /amac test, which goes through every item there is).
itemInstant = {}
function ItemInstant(id)
    local seen = id ~= nil and itemInstant[id]
    if seen then return seen[1], seen[2], seen[3], seen[4], seen[5], seen[6] end
    local fn = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
    if not fn then return nil end
    local ok, a, b, c, d, e, f, g = pcall(fn, id)
    if not ok or a == nil then return nil end
    local class, sub, icon, kind, subKind, slot = f, g, e, b, c, d
    if type(a) == "table" then
        class, sub, icon = a.classID, a.subclassID or a.subClassID, a.iconFileID or a.icon
        kind, subKind, slot = a.itemType, a.itemSubType, a.itemEquipLoc or a.equipLoc
    end
    if class ~= nil and not testRun then itemInstant[id] = { class, sub, icon, kind, subKind, slot } end
    return class, sub, icon, kind, subKind, slot
end

-- The last bag you carry: the reagent bag where the client has one.
function LastBag()
    return NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4
end

-- Your target is undead (for items only used on them: LISTED_ITEMS undead).
function TargetUndead()
    local get = UnitCreatureType
    if not (get and UnitExists and UnitExists("target")) then return false end
    local ok, kind = pcall(get, "target")
    if not ok or type(kind) ~= "string" or not Readable(kind) then return false end
    local low = LowerText(kind)
    return low == "undead" or HasLocalWord(low, "undead")
end

-- An item for undead only, and the target isn't one: drawn with NO_USE_ICON over it.
function NoUseHere(id)
    local t = id and LISTED_ITEMS and LISTED_ITEMS[id]
    return t ~= nil and t.undead == true and not TargetUndead()
end

-- Watches the target only while such an item is carried and Explosives is on a
-- bar (SyncEventFrames); redraws the marks when undead-or-not changes.
TargetWatch = CreateFrame("Frame")
TargetWatch:SetScript("OnEvent", function()
    local undead = TargetUndead()
    if undead == targetUndeadSeen then return end
    targetUndeadSeen = undead
    RefreshNoUseMarks()
end)
function UndeadItemCarried()
    if not (LISTED_ITEMS and report.have) then return false end
    for id, t in pairs(LISTED_ITEMS) do
        if t.undead and report.have[id] then return true end
    end
    return false
end

function ItemRef(id)
    local name = ItemInfo(id)
    if type(name) == "string" and name ~= "" then return name end
    return "item:" .. id
end

lastScrolls = {}   -- untranslated scrolls from the last bag scan, in bag order
lastLocs = {}      -- item ID -> { bag, slot } of its first stack in the last scan
flyoutItems = {}  -- macro name -> usable items from the last scan, best first
buttonEntry = {}  -- macro name -> the entry the button uses (left out of flyoutItems)
bestPick = {}     -- macro name -> pick of the best entry ("automatic")

scrollNames = {}   -- item ID -> its name if it is an untranslated scroll, else false
function ScanBags()
    local have, scrolls, seen, locs = {}, {}, {}, {}
    local C = C_Container
    local getSlots = (C and C.GetContainerNumSlots) or GetContainerNumSlots
    local getID = (C and C.GetContainerItemID) or GetContainerItemID
    local getLink = (C and C.GetContainerItemLink) or GetContainerItemLink
    if not (getSlots and getID) then return have, false, scrolls, locs end
    for bag = 0, LastBag() do
        local n = getSlots(bag)
        if type(n) == "table" then n = n.numSlots or n.slots or n[1] end
        for slot = 1, (tonumber(n) or 0) do
            local id = getID(bag, slot)
            if type(id) == "table" then id = id.itemID end
            if type(id) == "number" then
                have[id] = true
                if not locs[id] then locs[id] = { bag, slot } end
                -- untranslated scrolls are named in capitals: "Scroll: KWYJIBO"
                if getLink and not seen[id] and scrollNames[id] ~= false then
                    local name = scrollNames[id]
                    if not name then
                        local link = getLink(bag, slot)
                        name = type(link) == "string" and link:match("%[(.-)%]")
                        if name and name ~= "" then   -- (no name yet: asked again next time)
                            name = name:match("^Scroll: [%u%s'%-]+$") or false
                            scrollNames[id] = name
                        end
                    end
                    if name and name ~= "" then
                        seen[id] = true
                        scrolls[#scrolls + 1] = { id = id, name = name }
                    end
                end
            end
        end
    end
    -- worn items count too: teleport trinkets, rings and cloaks only work equipped
    if GetInventoryItemID then
        for invSlot = 1, 19 do
            local ok, id = pcall(GetInventoryItemID, "player", invSlot)
            if ok and type(id) == "number" then have[id] = true end
        end
    end
    return have, true, scrolls, locs
end

-- true when your bags and gear hold the same items in the same places as at the
-- last update: only a stack size changed, which no button depends on (the
-- popouts count when they open). Not while an item waits for its data, with
-- something to open in your bags (a lockbox just picked is still the same item),
-- or in the first seconds after a loading screen, when the game is still loading.
function BagsUnchanged()
    local before = report.have
    if not before or report.learnWaiting or openablesSeen or GetTime() < (fullUntil or math.huge) then return false end
    local have, scanned, _, locs = ScanBags()
    if not scanned then return false end
    for id in pairs(have) do
        if not before[id] then return false end
        local a, b = locs[id], lastLocs[id]
        if (a == nil) ~= (b == nil) or (a and (a[1] ~= b[1] or a[2] ~= b[2])) then return false end
    end
    for id in pairs(before) do
        if not have[id] then return false end
    end
    return true
end

-- Cooking's name in this client's language (spell 2550, Cooking on every client)
function CookingName()
    return SpellName(2550) or "Cooking"
end

-- the buttons that eat or drink: a cooking ingredient stays off them
COOK_SETS = { food = true, water = true, combo = true, food_buff = true }

-- true for a cooking ingredient you'd rather cook than eat, while you know
-- Cooking: raw fish the game files as Cooking (Trade Goods 7.8: Raw Slitherskin
-- Mackerel, also before you have its recipe), and anything a recipe you know
-- still gives you skill for. Not once every recipe you know for it is gray.
-- From the Cooking window (UI.ScanRecipes): db.cookSkillUp / db.cookGray [char].
function CookingReagent(id)
    local function mine(key)
        local t = DB()[key]
        return type(t) == "table" and type(t[CharKey()]) == "table" and t[CharKey()] or {}
    end
    if mine("cookSkillUp")[id] then return (KnowsSpellName(CookingName())) end
    if mine("cookGray")[id] then return false end
    local class, sub = ItemInstant(id)
    if not ((class == 7 and sub == 8) or COOKING_FISH[id]) then return false end
    return (KnowsSpellName(CookingName()))
end

-- raw fish you cook that the game files as plain food (Consumable 0.5), not as Cooking
COOKING_FISH = {
    [13755] = true,   -- Raw Winter Squid (Grilled Squid)
}

-- What the Openable Items button can open, by bag slot: id -> { bag, slot, locked }.
-- Read from the slot's own tooltip, as only that knows a picked lockbox is open.
-- With several of one item, an unlocked one counts first.
-- Besides what learning sorted here, any slot the bag itself says holds loot
-- (clams, crates, boxes: the game's own flag, no tooltip needed) counts: 1.1.0
-- found no Small Barnacled Clam on Forever by its tooltip alone.
function OpenableSlots()
    local slots = {}
    local C = C_Container
    local getSlots = (C and C.GetContainerNumSlots) or GetContainerNumSlots
    local getID = (C and C.GetContainerItemID) or GetContainerItemID
    local getInfo = (C and C.GetContainerItemInfo) or GetContainerItemInfo
    if not (getSlots and getID) then return slots end
    local function hasLoot(bag, slot)
        if not getInfo then return false end
        -- a table on newer clients; else texture, count, locked, quality, readable, lootable
        local ok, a, _, _, _, _, lootable = pcall(getInfo, bag, slot)
        if not ok then return false end
        if type(a) == "table" then return a.hasLoot == true end
        return lootable == true or lootable == 1
    end
    local word = (LOCKED or "Locked"):lower()
    for bag = 0, LastBag() do
        local n = getSlots(bag)
        if type(n) == "table" then n = n.numSlots or n.slots or n[1] end
        for slot = 1, (tonumber(n) or 0) do
            local id = getID(bag, slot)
            if type(id) == "table" then id = id.itemID end
            if type(id) == "number" and not (slots[id] and not slots[id].locked)
                and (InSet("openable", id) or hasLoot(bag, slot)) then
                local locked = false
                for _, text in ipairs(BagTooltipLines(bag, slot) or {}) do
                    if text:lower() == word then locked = true end
                end
                slots[id] = { bag = bag, slot = slot, locked = locked }
            end
        end
    end
    return slots
end

-- Pick Lock's name, if you know it (Rogues)
function PickLockName()
    local name = SpellName(1804)
    if KnowsSpell(1804) then return name end
    if name and KnowsSpellName(name) then return name end
end

-- The Lockpicking skill each box needs: the game's tooltips don't say. (All
-- games: the same IDs everywhere. A box not listed counts as openable by any.)
LOCK_SKILL = {
    [4632] = 1, [4633] = 25, [4634] = 70, [4636] = 125, [4637] = 175,   -- Ornate Bronze .. Steel Lockbox
    [4638] = 225, [5758] = 225, [5759] = 225, [5760] = 225,             -- Reinforced Steel .. Eternium Lockbox
    [16882] = 1, [16883] = 70, [16884] = 175, [16885] = 250,            -- Battered .. Heavy Junkbox
    [6354] = 1, [6355] = 70, [13875] = 175, [13918] = 250,              -- Small .. Reinforced Locked Chest
    [12033] = 275,                                                      -- Thaurissan Family Jewels
}
-- ... and how much each skeleton key opens: Silver, Golden, Truesilver, Arcanite
KEY_SKILL = { [15869] = 25, [15870] = 125, [15871] = 200, [15872] = 300 }

-- Your Lockpicking skill: from the skill list, else 5 x your level (its cap, and
-- all retail has: the list can have that section collapsed, or be in another language)
function LockSkill()
    if GetNumSkillLines and GetSkillLineInfo then
        for i = 1, GetNumSkillLines() or 0 do
            local name, _, _, rank = GetSkillLineInfo(i)
            if name == "Lockpicking" and tonumber(rank) then return tonumber(rank) end
        end
    end
    return (UnitLevel("player") or 1) * 5
end

-- The cheapest skeleton key you carry that opens a lock needing `need` skill
-- (nil: not known, the cheapest one). keys: from Candidates, any order.
function CheapestKey(keys, need)
    local best, bestCap
    for _, k in ipairs(keys) do
        local cap = KEY_SKILL[k.id] or math.huge   -- (a key we have no number for: last)
        if (not need or cap >= need) and (not best or cap < bestCap) then best, bestCap = k, cap end
    end
    return best
end

-- The Openable Items button's list: what opens as it is first, then locked
-- boxes you can open. entry.unlock = the macro lines that open a locked one:
-- Pick Lock if your skill is enough, else the cheapest skeleton key that fits,
-- on the box in its bag slot.
function OpenableList(have)
    local pick = PickLockName()
    local skill = pick and LockSkill() or 0
    local keys = Candidates(have, "skeleton_key")
    local list = {}
    for id, s in pairs(OpenableSlots()) do
        openablesSeen = true   -- (BagsUnchanged)
        local unlock
        if s.locked then
            local need = LOCK_SKILL[id]
            local key = CheapestKey(keys, need)
            if pick and skill >= (need or 0) then
                unlock = "/cast " .. pick .. "\n/use " .. s.bag .. " " .. s.slot
            elseif key then
                unlock = "/use item:" .. key.id .. "\n/use " .. s.bag .. " " .. s.slot
            end
        end
        if unlock or not s.locked then
            list[#list + 1] = { id = id, unlock = unlock, score = (s.locked and 0 or 1000000000) + id }
        end
    end
    table.sort(list, function(x, y) return x.score > y.score end)
    return list
end

-- ---- Fishing ----
-- A fishing pole: Weapon (2), Fishing Pole (20) on every client.
function IsFishingPole(id)
    if type(id) ~= "number" then return false end
    local class, sub = ItemInstant(id)
    return class == 2 and sub == 20
end

-- The weapons the Fishing button puts back on, kept per character in
-- db.fishWeapons[char] = { main = id, off = id }: what you wore the last time
-- your main hand held something other than a fishing pole.
function FishWeapons()
    local db = DB()
    if type(db.fishWeapons) ~= "table" then db.fishWeapons = {} end
    local t = db.fishWeapons[CharKey()]
    return type(t) == "table" and t or nil
end

-- Remembers the weapons worn now, unless that is a fishing pole (or nothing).
-- Run by the button itself (/amac fish, just before it puts the pole on) and a
-- moment after your gear changes (Events: FishWatch). Returns true when they changed.
function FishRecord()
    if not GetInventoryItemID then return false end
    local main = GetInventoryItemID("player", 16)
    local off = GetInventoryItemID("player", 17)
    if IsFishingPole(main) or (not main and not off) then return false end
    local old = FishWeapons()
    if old and old.main == main and old.off == off then return false end
    DB().fishWeapons[CharKey()] = { main = main, off = off }
    return true
end

-- The Fishing button's popout: your fishing poles (best first; clicking one puts
-- it on, as the button does), then lures (clicking one puts it on the pole you
-- wear: /use 16), then what you use by itself (Forever's Shiny Silver Coin).
-- Lures and the rest are never the button's own item (noPick).
function FishingList(have)
    local level = UnitLevel("player") or 1
    local list = {}
    for id in pairs(have) do
        if IsFishingPole(id) then
            local _, minLevel = ItemInfo(id)
            minLevel = tonumber(minLevel) or 0
            if minLevel <= level then
                list[#list + 1] = { id = id, score = minLevel * 10000000 + id, pole = true,
                    macro = "/amac fish\n/equip item:" .. id }
            end
        end
    end
    table.sort(list, function(x, y) return x.score > y.score end)
    for _, e in ipairs(Candidates(have, "lure")) do
        list[#list + 1] = { id = e.id, noPick = true, macro = "/use item:" .. e.id .. "\n/use 16" }
    end
    for _, e in ipairs(Candidates(have, "fishing_buff")) do
        list[#list + 1] = { id = e.id, noPick = true }
    end
    return list
end

-- The Fishing button's macro for pole id: with no pole in your hands it
-- remembers your weapons and puts the pole on; holding a pole it puts the
-- remembered weapons back (main hand, then off hand). Macro conditions do the
-- choosing, so it works in combat too, where the macro can't be rewritten.
-- (The weapons are only the ones you still carry.)
function FishBody(id, have)
    local _, _, _, _, subName = ItemInstant(id)
    local pole = (type(subName) == "string" and subName ~= "") and subName or "Fishing Poles"
    local w = FishWeapons()
    local main = w and have[w.main] and w.main or nil
    local off = w and have[w.off] and w.off or nil
    local back = ""
    if main then back = back .. "\n/equipslot [equipped:" .. pole .. "] 16 item:" .. main end
    if off then back = back .. "\n/equipslot [equipped:" .. pole .. "] 17 item:" .. off end
    local rest = "\n/amac fish\n/equip [noequipped:" .. pole .. "] item:" .. id .. back
    -- the icon: the weapon a click would put back while you hold the pole
    local show = "#showtooltip " .. (main and ("[equipped:" .. pole .. "] item:" .. main .. "; ") or "") .. "item:" .. id
    if #show + #rest > 255 then show = "#showtooltip item:" .. id end
    return show .. rest
end

-- ---- Trinkets ----
function EquipSlotOf(id)
    if type(id) ~= "number" then return nil end
    local _, _, _, _, _, slot = ItemInstant(id)
    return slot
end

function IsTrinket(id) return EquipSlotOf(id) == "INVTYPE_TRINKET" end

-- Has a "Use:" effect (GetItemSpell gives its spell).
function HasUse(id)
    local fn = (C_Item and C_Item.GetItemSpell) or GetItemSpell
    if not fn then return false end
    local ok, name = pcall(fn, id)
    return ok and name ~= nil
end

function WornIn(slot)
    return GetInventoryItemID and GetInventoryItemID("player", slot) or nil
end

-- The popout of Trinket 1 (slot 13) / Trinket 2 (14): the one worn there
-- first (a click uses it), then every other trinket you carry or wear, those
-- with a Use effect first (a click wears it in this slot; the game allows that
-- out of combat only), leaving out the one worn in the other slot (the other
-- button's). None is ever the button's own item (noPick): the button always
-- uses what is worn there.
function TrinketList(slot, have)
    local worn = WornIn(slot)
    local other = WornIn(slot == 13 and 14 or 13)
    local list = {}
    for id in pairs(have) do
        if IsTrinket(id) and (id == worn or id ~= other) then
            local e = { id = id, noPick = true }
            if id == worn then
                e.worn, e.score, e.macro, e.tip = true, 3e9, "/use " .. slot, "Click to use it"
            else
                e.score = (HasUse(id) and 1e9 or 0) + id
                e.macro = "/equipslot " .. slot .. " item:" .. id
                local after = SwapAfterCombat({ kind = "trinket", key = slot == 13 and "trinket1" or "trinket2" })
                e.tip = after and "Click to wear it in this slot (in combat: when it ends)"
                    or "Click to wear it in this slot (not in combat)"
            end
            list[#list + 1] = e
        end
    end
    table.sort(list, function(x, y) return x.score > y.score end)
    return list, worn
end

-- Rage, energy or focus in a "Use:" line (the word, not "average"; "Instantly
-- restores 100 energy": Thistle Tea). Shared by Classify and the trinkets below.
function NamesPower(low)
    return low:find("%f[%a]rage%f[%A]") ~= nil or HasLocalWord(low, "rage")
        or low:find("%f[%a]energy%f[%A]") ~= nil or HasLocalWord(low, "energy")
        or low:find("%f[%a]focus%f[%A]") ~= nil or HasLocalWord(low, "focus")
end

-- What a trinket's Use effect restores, like a potion: { hpot = true, mpot =
-- true, rage = true } (rage: any power); read from its tooltip once per
-- session, nil until the tooltip has loaded.
RESTORE_SETS = { hpot = true, mpot = true, rage = true }
trinketRestores = {}
function TrinketRestores(id)
    if trinketRestores[id] ~= nil then return trinketRestores[id] end
    if not IsTrinket(id) then return {} end
    local lines = TooltipLines(id)
    if not lines or #lines < 2 then return nil end
    local use, sets = ITEM_SPELL_TRIGGER_ONUSE or "Use:", {}
    for _, text in ipairs(lines) do
        if text:find(use, 1, true) and text:find("%d") then
            local low = LowerText(text)
            local costAt = WordAt(low, "at the cost of")
            if costAt then low = low:sub(1, costAt - 1) end
            local restore = HasWord(low, "restore", "heals")
            if (restore and HasWord(low, "health", HEALTH))
                or HasWord(low, "heals you", "heals the user", "healing yourself", "heal yourself") or HasLocalWord(low, "healself") then
                sets.hpot = true
            end
            if HasWord(low, "restore") and HasWord(low, "mana", MANA) then sets.mpot = true end
            -- ("Instantly increases your energy by 60": Renataki's Charm; not regeneration)
            if (HasWord(low, "restore", "gain", "generate", "instantly increases") or (HasWord(low, "increases your")
                and not HasWord(low, "regenerat"))) and NamesPower(low) then
                sets.rage = true
            end
        end
    end
    trinketRestores[id] = sets
    return sets
end

-- Restore Health / Mana / Power: your worn trinkets that restore it. Ready ->
-- first (the button uses it); cooling down -> after the items, grayed in the
-- popout, and the button looks again when it is ready.
restoreTrinkets = {}   -- worn trinket ID -> whether it was cooling (emptied by ForgetSpells)
trinketWake = {}       -- trinket ID -> its newest wake-up timer
function AddRestoreTrinkets(list, set)
    local listed = {}
    for _, e in ipairs(list) do listed[e.id] = true end
    local items = #list
    for _, slot in ipairs({ 13, 14 }) do
        local id = WornIn(slot)
        local sets = id and not listed[id] and TrinketRestores(id)
        if sets and sets[set] then
            listed[id] = true
            local left = ItemCooldownLeft(id)
            local seen = restoreTrinkets[id]
            restoreTrinkets[id] = left > 0
            local e = { id = id, noPick = true, restoreTrinket = true, cooling = left > 0, score = 0 }
            if left > 0 then
                items = items + 1
                table.insert(list, items, e)
                if seen == nil and C_Timer and C_Timer.After then   -- (once per trinket per update)
                    local mine = (trinketWake[id] or 0) + 1
                    trinketWake[id] = mine
                    C_Timer.After(left + 0.2, function()
                        if mine == trinketWake[id] then Schedule("trinket ready") end
                    end)
                end
            else
                table.insert(list, 1, e)
                items = items + 1
            end
        end
    end
end

-- The trinket button's macro: uses what is worn in the slot; with nothing worn
-- there it puts on the first trinket you carry.
function TrinketBody(slot, list, worn)
    if worn then return "#showtooltip " .. slot .. "\n/use " .. slot, worn end
    local first = list[1]
    if not first then return nil end
    return "#showtooltip item:" .. first.id .. "\n/equipslot " .. slot .. " item:" .. first.id, first.id
end

-- ---- Weapon Swap ----
-- (a fishing pole is a two-hander too, but the Fishing button looks after that)
-- (nor a quest's: Torch of Retribution is armor held in both hands)
function IsTwoHander(id)
    return EquipSlotOf(id) == "INVTYPE_2HWEAPON" and (ItemInstant(id)) == 2
        and not IsFishingPole(id) and not InSet("quest", id)
end

-- A held off hand you click for its Use effect (the Off-hand button's), not one
-- of your weapon sets. What was learned of it counts first: GetItemSpell can
-- be empty right after login.
function IsUseOffHand(id)
    return EquipSlotOf(id) == "INVTYPE_HOLDABLE" and (InSet("offhand", id) or HasUse(id))
end

OFF_HAND_ITEMS = { INVTYPE_SHIELD = true, INVTYPE_HOLDABLE = true, INVTYPE_WEAPONOFFHAND = true }

-- db.weaponSets[char] = { two = id, main = id, off = id }: the two-hander you
-- wore last, and the one-hander and off hand you wore together last.
function WeaponSets()
    local db = DB()
    if type(db.weaponSets) ~= "table" then db.weaponSets = {} end
    local t = db.weaponSets[CharKey()]
    if type(t) ~= "table" then t = {}; db.weaponSets[CharKey()] = t end
    return t
end

-- Notes the weapons worn now (Events: FishWatch, a second after your gear stops
-- changing). Returns true when a set changed.
function WeaponRecord()
    local main, off = WornIn(16), WornIn(17)
    if not main then return false end
    local s = WeaponSets()
    if IsTwoHander(main) then
        if s.two == main then return false end
        s.two = main
        return true
    end
    if off and not IsUseOffHand(off) and not IsFishingPole(main) and EquipSlotOf(main) ~= "INVTYPE_2HWEAPON" then
        if s.main == main and s.off == off then return false end
        s.main, s.off = main, off
        return true
    end
    return false
end

-- The sets you still carry: two-hander, one-hander, off hand (any nil = not ready).
-- The two-hander you wore last gone: the best one you carry.
function SwapSets(have)
    local s = WeaponSets()
    local two = s.two and have[s.two] and IsTwoHander(s.two) and s.two or nil
    if not two then
        local level, best = UnitLevel("player") or 1, -1
        for id in pairs(have) do
            if IsTwoHander(id) and CanWear(id) then
                local _, minLevel = ItemInfo(id)
                minLevel = tonumber(minLevel) or 0
                if minLevel <= level and minLevel * 10000000 + id > best then
                    two, best = id, minLevel * 10000000 + id
                end
            end
        end
    end
    return two, s.main and have[s.main] and s.main or nil,
        s.off and have[s.off] and not IsUseOffHand(s.off) and s.off or nil
end

-- Weapon Swap's macro: holding the two-hander it puts the one-hander and off
-- hand on, otherwise the two-hander. The condition is the two-hander's own
-- kind ("Two-Handed Swords", "Staves", ...), which a one-hander never is, so
-- it works in combat too, where the macro can't be rewritten.
-- With no two-hander in your bags: just the one-hander and off hand.
function SwapBody(have)
    local two, main, off = SwapSets(have)
    if not (main and off) then return nil end
    if not two then
        return "#showtooltip item:" .. off .. "\n/equipslot 16 item:" .. main .. "\n/equipslot 17 item:" .. off, off
    end
    local _, _, _, _, sub = ItemInstant(two)
    if type(sub) ~= "string" or sub == "" then return nil end
    local c = "[equipped:" .. sub .. "]"
    return "#showtooltip " .. c .. " item:" .. off .. "; item:" .. two
        .. "\n/equipslot " .. c .. " 16 item:" .. main
        .. "\n/equipslot " .. c .. " 17 item:" .. off
        .. "\n/equip [noequipped:" .. sub .. "] item:" .. two, two
end

-- Whether you carry both sets (the button only turns itself on then).
function SwapReady(have)
    local two, main, off = SwapSets(have)
    return two ~= nil and main ~= nil and off ~= nil
end

-- Weapon Swap's popout: the two-handers you carry (a click wears it), then your
-- shields and off hands, and the second one-hander you last wore when you dual
-- wield (a click wears it with your one-hander). Worn ones are
-- marked. Off hands with a Use effect are the Off-hand button's. None is the
-- button's own item: the button follows what you wear.
function WeaponList(have)
    local _, main, off = SwapSets(have)
    local same = main ~= nil and main == off   -- (two of the same weapon)
    local now = WornIn(16)
    if now and not IsTwoHander(now) and EquipSlotOf(now) ~= "INVTYPE_2HWEAPON" then main = now end
    local twos, offs = {}, {}
    for id in pairs(have) do
        if IsTwoHander(id) then
            twos[#twos + 1] = { id = id, noPick = true, worn = IsEquipped(id), score = id,
                macro = "/equip item:" .. id, tip = "Click to wear it" }
        elseif main and ((OFF_HAND_ITEMS[EquipSlotOf(id) or ""] and not IsUseOffHand(id))
            or (id == off and (same or id ~= main))) then
            offs[#offs + 1] = { id = id, noPick = true, worn = IsEquipped(id), score = id,
                macro = "/equipslot 16 item:" .. main .. "\n/equipslot 17 item:" .. id,
                tip = "Click to wear it with " .. ItemRef(main) }
        end
    end
    for _, e in ipairs(twos) do e.worn = e.worn and true or false end
    for _, e in ipairs(offs) do e.worn = e.worn and true or false end
    local function order(x, y)
        if (x.worn and 1 or 0) ~= (y.worn and 1 or 0) then return x.worn and true or false end
        return x.score > y.score
    end
    table.sort(twos, order)
    table.sort(offs, order)
    for _, e in ipairs(offs) do twos[#twos + 1] = e end
    return twos
end

-- ---- Main Hand, Ranged Weapon ----
-- Swaps the weapon in slot 16 and leaves the off hand alone: one-handers while
-- you hold a one-hander, two-handers while you hold a two-hander. Ranged Weapon
-- does the same with slot 18 (bows, guns, wands, thrown weapons, relics).
MAIN_HAND_KIND = { INVTYPE_WEAPON = "one", INVTYPE_WEAPONMAINHAND = "one", INVTYPE_2HWEAPON = "two" }
MAIN_HAND_CLASSES = { WARRIOR = true, ROGUE = true, PALADIN = true, SHAMAN = true, DEATHKNIGHT = true,
    DEMONHUNTER = true, MONK = true }   -- (Main Hand only turns itself on for these)

RANGED_KIND = { INVTYPE_RANGED = "ranged", INVTYPE_RANGEDRIGHT = "ranged", INVTYPE_THROWN = "ranged",
    INVTYPE_RELIC = "ranged" }

-- A profession's tool, not a weapon to fight with: Mining Pick, Skinning Knife,
-- Blacksmith Hammer, Arclight Spanner (the game files them as weapon type 14,
-- Miscellaneous), and those on the game's own list (WEAPON_TOOLS).
function IsWeaponTool(id)
    if WEAPON_TOOLS and WEAPON_TOOLS[id] then return true end
    local class, sub = ItemInstant(id)
    return class == 2 and sub == 14
end

function MainHandKind(id, slot)
    if not id or IsFishingPole(id) or IsWeaponTool(id) then return nil end
    if slot == 16 and ((ItemInstant(id)) ~= 2 or InSet("quest", id)) then return nil end   -- (a quest's torch)
    return (slot == 16 and MAIN_HAND_KIND or RANGED_KIND)[EquipSlotOf(id) or ""]
end

-- db.mainHands[char] = { one = { now, before }, two = ..., ranged = ... }: the
-- weapons of each kind you held last in the slot.
function MainHands()
    local db = DB()
    if type(db.mainHands) ~= "table" then db.mainHands = {} end
    local t = db.mainHands[CharKey()]
    if type(t) ~= "table" then t = {}; db.mainHands[CharKey()] = t end
    return t
end

-- Notes the weapon worn now (Events: FishWatch) in the slot of each of these
-- buttons that is on. Returns true when one changed.
function MainHandRecord()
    local changed = false
    for _, m in ipairs(MACROS) do
        local id = m.kind == "mainhand" and WornIn(m.slot)
        local kind = id and MainHandKind(id, m.slot)
        if kind then
            local t = MainHands()
            local last = type(t[kind]) == "table" and t[kind] or nil
            if not last or last[1] ~= id then
                t[kind] = { id, last and last[1] or nil }
                changed = true
            end
        end
    end
    return changed
end

-- slot -> its button; does that one list the weapon held before first?
HAND_BUTTONS = { [16] = { key = "mainhand", lastFirst = true }, [18] = { key = "ranged", lastFirst = true } }
function HandLastFirst(slot)
    return LastFirst(HAND_BUTTONS[slot])
end

-- The popout: the weapon held, the one a click on the button swaps to (the one
-- you held before it, else your highest, a wand of another school first), then the others. Returns the list,
-- the weapon held and the one to swap to.
function MainHandList(slot, have)
    local now = WornIn(slot)
    local kind = MainHandKind(now, slot)
    local off = WornIn(17)
    local level = UnitLevel("player") or 1
    local school = kind and WandSchool(now)
    local recent = MainHands()[kind or (slot == 16 and "one" or "ranged")]
    local list = {}
    for id in pairs(have) do
        local k = MainHandKind(id, slot)
        local _, minLevel = ItemInfo(id)
        if k and (not kind or k == kind) and (id == now or (id ~= off and CanWear(id)))
            and (tonumber(minLevel) or 0) <= level then
            local e = { id = id, noPick = true, score = (tonumber(minLevel) or 0) * 10000000 + id,
                macro = "/equipslot " .. slot .. " item:" .. id, tip = "Click to wield it" }
            e.best = e.score
            if id == now then
                e.worn, e.score, e.best = true, 4e9, 4e9
            elseif type(recent) == "table" and id == recent[1] then
                e.score = 3e9
            elseif type(recent) == "table" and id == recent[2] then
                e.score = 2e9
            elseif school and WandSchool(id) ~= school then
                e.score = e.score + 1e9   -- (wands: another school before the same one)
            end
            list[#list + 1] = e
        end
    end
    table.sort(list, function(x, y) return x.score > y.score end)
    local first = list[1] and (list[1].worn and list[2] or list[1])
    if first then first.tip = "The button swaps to this one - click to do it now" end
    -- (which one the button swaps to stays the same, only the list's order changes)
    if not HandLastFirst(slot) then table.sort(list, function(x, y) return x.best > y.best end) end
    return list, kind and now or nil, first and first.id
end

-- The bar macro clicks its slot's hidden secure button, which swaps between two
-- weapons (attributes ia, ib) and keeps working in combat, where the macro can't
-- be rewritten. Which one is next: by the kind of weapon held (cond) where that
-- tells them apart, else by the weapon held (held<slot>, SWAP_SNIPPET in Popout.lua).
MAIN_HAND_BUTTON = { [16] = "AutoMacrosMainHand", [18] = "AutoMacrosRanged" }
mainHandButtons = {}   -- slot -> its secure button, once made
function MainHandButton(slot, now, other)
    if not mainHandButtons[slot] then
        if not secureHeader then BuildFlyout() end   -- (makes secureHeader)
        if not secureHeader then return false end
        local ok, b = pcall(CreateFrame, "Button", MAIN_HAND_BUTTON[slot], UIParent, "SecureActionButtonTemplate")
        if not ok or not b then return false end
        b:Hide()
        b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        b:SetAttribute("useOnKeyDown", false)
        b:SetAttribute("type", "macro")
        local okW = pcall(SecureHandlerWrapScript, b, "OnClick", secureHeader, [[
            local cond = self:GetAttribute("cond")
            local to
            if cond then
                to = SecureCmdOptionParse(cond)
            else
                to = owner:GetAttribute("held" .. self:GetAttribute("gear")) == self:GetAttribute("ia") and "b" or "a"
            end
            local new, g = self:GetAttribute(to == "b" and "ib" or "ia"), self:GetAttribute("gear")
            -- (another weapon picked in the popout in combat: back to the one before it)
            local a, b = self:GetAttribute("ia"), self:GetAttribute("ib")
            local held, last = owner:GetAttribute("held" .. g), owner:GetAttribute("last" .. g)
            if held and last and held ~= last and ((held ~= a and held ~= b) or (last ~= a and last ~= b)) then
                new = last
            end
            ]] .. SWAP_SNIPPET .. [[
            self:SetAttribute("macrotext", "/equipslot " .. g .. " item:" .. new)
        ]])
        if not okW then return false end
        b:SetAttribute("gear", slot)
        b:SetScript("PostClick", function() RedrawSwaps() end)
        mainHandButtons[slot] = b
    end
    local b = mainHandButtons[slot]
    local cond
    local _, _, _, _, subNow = ItemInstant(now or other)
    local _, _, _, _, subOther = ItemInstant(other)
    local off = slot == 16 and WornIn(17)
    local subOff
    if off then _, _, _, _, subOff = ItemInstant(off) end
    if now and type(subNow) == "string" and subNow ~= "" and subNow ~= subOther and subNow ~= subOff then
        cond = "[equipped:" .. subNow .. "] b; a"
    end
    b:SetAttribute("cond", cond)
    b:SetAttribute("ia", now or other)
    b:SetAttribute("ib", other)
    secureHeader:SetAttribute("held" .. slot, now)
    return true
end

-- The macro: its icon is always the weapon held, in combat too.
function MainHandBody(slot, now, other)
    if not now and not other then return nil end
    local body = "#showtooltip " .. (now and slot or ("item:" .. other))
    if not other then return body end
    -- (in combat the macro isn't written, nor the button touched)
    if InCombatLockdown() or MainHandButton(slot, now, other) then
        return body .. "\n/click " .. MAIN_HAND_BUTTON[slot]
    end
    return body .. "\n/equipslot " .. slot .. " item:" .. other
end

-- ---- Held off hands with a Use effect (Skull of Impending Doom) ----
-- The macro lines that put item id on in the off hand. With a two-hander worn
-- your one-hander goes on first: the game won't put an off hand on over a
-- two-hander, and trying locks the weapon until you log out. nil when it can't
-- go on now (a two-hander worn and no one-hander carried).
function OffHandLines(id, have)
    local now = WornIn(16)
    local lines = ""
    if now and EquipSlotOf(now) == "INVTYPE_2HWEAPON" then   -- (a fishing pole too)
        local _, one = SwapSets(have)
        if not one then
            for other in pairs(have) do
                local slot = EquipSlotOf(other)
                if (slot == "INVTYPE_WEAPON" or slot == "INVTYPE_WEAPONMAINHAND") and not IsWeaponTool(other)
                    and (not one or other > one) then
                    one = other
                end
            end
        end
        if not one then return nil end
        lines = "/equipslot 16 item:" .. one .. "\n"
    end
    return lines .. "/equipslot 17 item:" .. id
end

-- The button's macro for a held off hand: worn, it is used like a potion; not
-- worn, a click puts it on and uses slot 17 (so a click in combat, where the
-- macro can't be rewritten, uses it once it is on). Not /use 17 while another
-- off hand with a Use effect is held there.
function HeldBody(id, entry)
    local body = "#showtooltip " .. ItemRef(id)
    if not entry.wear then return UseBody(id) end
    local other = WornIn(17)
    body = body .. "\n" .. entry.wear
    if not (other and other ~= id and HasUse(other)) then body = body .. "\n/use 17" end
    return body
end

-- Every usable item of a category that is in your bags, best first.
-- Food & Drink while food and water are combined (ComboFood): every food, water
-- and food-and-drink item, each once
function CombinedFood(have)
    local seen, list = {}, {}
    for _, set in ipairs({ "combo", "food", "water" }) do
        for _, e in ipairs(Candidates(have, set)) do
            if not seen[e.id] then
                seen[e.id] = true
                list[#list + 1] = e
            end
        end
    end
    return list
end

function Candidates(have, setName)
    if setName == "openable" then return OpenableList(have) end
    local level = UnitLevel("player") or 1
    local list = {}
    local cook = COOK_SETS[setName]
    -- the tables InSet looks in, found once instead of per item
    local tables = {}
    local function from(set)
        local made = MADE[set]
        for _, t in pairs({ DATA[set] or false, made and made.rank or false, learnedIdx[set] or false }) do
            if t and next(t) ~= nil then tables[#tables + 1] = t end
        end
    end
    if setName == "buff_class" then
        for part in pairs(BuffParts()) do from("buff_" .. part) end
    else
        from(setName)
    end
    if #tables == 0 then return list end
    local function inSet(id)
        for i = 1, #tables do
            if tables[i][id] then return not (setName == "quest" and QuestItemOff(id)) end
        end
        return false
    end
    for id in pairs(have) do
        if inSet(id) and not (cook and CookingReagent(id)) then
            local _, minLevel = ItemInfo(id)
            minLevel = tonumber(minLevel) or 0
            local listed = LISTED_ITEMS and LISTED_ITEMS[id]
            if minLevel <= level then
                local e = { id = id, score = minLevel * 10000000 + id }
                if listed and listed.last then e.score = e.score - 1e9 end
                local gear = setName ~= "travel" and NeedsEquip(id)   -- (gear not worn yet)
                local quest, taken
                if setName == "quest" then quest, taken = QuestFromSlot(lastLocs[id]) end
                if quest and taken and not HasUse(id) then
                    e = nil   -- its quest is taken: nothing left to click
                elseif quest and not taken and gear then
                    -- gear that begins a quest: used from its bag slot, like a right-click
                    -- there (/use item: would put it on)
                    e.starts = true
                    e.macro = "/use " .. lastLocs[id][1] .. " " .. lastLocs[id][2]
                    e.tip = "Click to start its quest"
                elseif gear and not CanWear(id) then
                    e = nil
                elseif OFF_HAND_ITEMS[EquipSlotOf(id) or ""] and setName ~= "travel" then
                    -- an off hand: worn, it counts like a potion; not worn it
                    -- comes last, and a click puts it on (e.macro: the popout's secure click)
                    e.held = true
                    if not IsEquipped(id) then
                        e.wear = OffHandLines(id, have)
                        e.macro = e.wear
                        e.score = e.score - 2e9
                    end
                    if e.wear == nil and not IsEquipped(id) then e = nil end
                elseif gear then
                    e.score = e.score - 2e9   -- last; a click puts it on, the next uses it
                end
                if e then list[#list + 1] = e end
            end
        end
    end
    table.sort(list, function(x, y) return x.score > y.score end)
    return list
end

-- The item a macro uses: the one you picked in the flyout if it is still in
-- your bags, otherwise the best one. Returns its ID and its list entry. An
-- entry's pick (when set) is what the flyout saves, so a spell and an item with
-- the same number stay apart on the Hearth/Teleport button.
function Chosen(m, list)
    if #list == 0 then return nil end
    local want = Picks()[m.name]
    if want then
        for _, e in ipairs(list) do
            if (e.pick or e.id) == want then return e.id, e end
        end
    end
    return list[1].id, list[1]
end

-- The tracking switched on now, as its entry in list (the Tracking button's
-- spells), or nil. Asked the minimap's way where the client has it (by spell
-- ID, else name), else by the active tracking's icon (GetTrackingTexture,
-- Classic).
function ActiveTracking(list)
    if C_Minimap and C_Minimap.GetNumTrackingTypes and C_Minimap.GetTrackingInfo then
        local okN, n = pcall(C_Minimap.GetNumTrackingTypes)
        for i = 1, (okN and tonumber(n)) or 0 do
            local ok, a, _, c, _, _, f = pcall(C_Minimap.GetTrackingInfo, i)
            local name, active, spellID
            if ok and type(a) == "table" then
                name, active, spellID = a.name, a.active, a.spellID
            elseif ok then
                name, active, spellID = a, c, f   -- (name, texture, active, category, nested, spellID)
            end
            if active then
                for _, e in ipairs(list) do
                    if (spellID and e.id == spellID) or (name and SpellName(e.id) == name) then return e.id, e end
                end
            end
        end
    end
    local okT, tex = pcall(function() return GetTrackingTexture and GetTrackingTexture() end)
    if okT and tex then
        for _, e in ipairs(list) do
            if SpellIcon(e.id) == tex then return e.id, e end
        end
    end
    return nil
end

-- What button m uses from list: Chosen, except that on the Tracking button
-- the tracking switched on now is always the one (however it was switched).
function ChosenFor(m, list)
    if m.tracking then
        local id, e = ActiveTracking(list)
        if id then return id, e end
    end
    return Chosen(m, list)
end

-- a spell's name (or nil), on clients with either spell API
spellNameOf = {}   -- spell ID -> name, once the game gave it
function SpellName(id)
    local name = id ~= nil and spellNameOf[id]
    if name then return name end
    name = nil
    if C_Spell and C_Spell.GetSpellInfo then
        local ok, info = pcall(C_Spell.GetSpellInfo, id)
        if ok then name = type(info) == "table" and info.name or info end
    end
    if not name and GetSpellInfo then
        local ok, n = pcall(GetSpellInfo, id)
        if ok then name = n end
    end
    if type(name) ~= "string" then return nil end
    if id ~= nil and Readable(name) and name ~= "" then spellNameOf[id] = name end
    return name
end

-- Which spells you know, asked once per update (ForgetSpells, UpdateCore):
-- several buttons ask about the same ones.
knownSpell, knownName = {}, {}
function ForgetSpells()
    for k in pairs(restoreTrinkets) do restoreTrinkets[k] = nil end
    knownSpell, knownName = {}, {}
    portalByPlace = nil
end

function KnowsSpell(id)
    if id == nil then return false end
    if knownSpell[id] ~= nil then return knownSpell[id] end
    local known = IsPlayerSpell or IsSpellKnown
    if not known then return false end
    local ok, k = pcall(known, id)
    k = ok and k and true or false
    knownSpell[id] = k
    return k
end

-- Does the pet that is out know this spell (the Voidwalker's Sacrifice)?
function PetKnowsSpell(id)
    local ok, k
    if C_SpellBook and C_SpellBook.IsSpellKnown and Enum and Enum.SpellBookSpellBank then
        ok, k = pcall(C_SpellBook.IsSpellKnown, id, Enum.SpellBookSpellBank.Pet)
    elseif IsSpellKnown then
        ok, k = pcall(IsSpellKnown, id, true)
    end
    return ok and k and true or false
end

-- For a button that can make its items (see MADE: Restore Health / Mana, Water,
-- Food): the name of the Create Healthstone / Conjure ... spell this character
-- knows, or nil; whether you carry one already; and the spell ID of your best
-- rank (the lists are best first).
function MadeCreate(set, have)
    local made = MADE[set]
    if not made then return nil, false end
    local carried = false
    for id in pairs(have or {}) do
        if made.rank[id] then carried = true end
    end
    for _, spellID in ipairs(made.spells) do
        local name = KnowsSpell(spellID) and SpellName(spellID)
        if name then return name, carried, spellID end
    end
    -- a client whose spell IDs differ from our list: a spell you know by the
    -- same name (/cast by name takes your best rank)
    for _, spellID in ipairs(made.spells) do
        local name = SpellName(spellID)
        local known, knownID = false, nil
        if name then known, knownID = KnowsSpellName(name) end
        if known then return name, carried, knownID or spellID end
    end
    return nil, carried
end

-- true when a spell of that name is in your spellbook (the game only answers
-- a name for spells you know), and the ID it answers with (your best rank)
function KnowsSpellName(name)
    local get = (C_Spell and C_Spell.GetSpellInfo) or GetSpellInfo
    if not get or name == nil then return false end
    local seen = knownName[name]
    if seen then return seen[1], seen[2] end
    local ok, a, _, _, _, _, _, b = pcall(get, name)
    local known, id = ok and a ~= nil, nil
    if known then id = tonumber(type(a) == "table" and a.spellID or b) end
    knownName[name] = { known, id }
    return known, id
end

function UseBody(id)
    return "#showtooltip " .. ItemRef(id) .. "\n/use item:" .. id
end

-- Weapon stones and oils: use the item, then put it on the main hand (16), or
-- the off hand (17) with Shift held.
function WeaponBody(id)
    return UseBody(id) .. "\n/use [mod:shift] 17; 16"
end

-- An icon: entry.icon, or the icon of item entry.item (a placeholder, say).
function IconFor(entry)
    if not entry then return QUESTION_MARK end
    if entry.icon then return entry.icon end
    local _, _, icon = ItemInstant(entry.item)
    if not icon then
        local getIcon = (C_Item and C_Item.GetItemIconByID) or GetItemIcon
        if getIcon then
            local ok, r = pcall(getIcon, entry.item)
            if ok then icon = r end
        end
    end
    return icon or QUESTION_MARK
end

-- No #showtooltip here, so the macro's own icon (the placeholder) is what shows.
-- Clicking an empty button runs "/amac empty <message>", which prints the
-- message in your own chat only (a plain text line would be said in /say for
-- everyone nearby; /run would need the game's script permission). The tooltip
-- message comes from the tooltip code below, not from the macro.
function EmptyBody(label)
    return "/amac empty No " .. label .. " in inventory."
end

-- Comprehend Scroll (Mage). With untranslated scrolls in your bags the button
-- becomes "cast Comprehend Scroll on that scroll"; with none it just shows the
-- spell. /amac next moves to the next scroll when the current one can't be read.
SCROLL_SPELL = 1296017

function ScrollSpellKnown()
    if KnowsSpell(SCROLL_SPELL) then return true end
    -- ranks have their own spell IDs, so also accept the name being in the spellbook
    if C_Spell and C_Spell.GetSpellInfo then
        local ok, info = pcall(C_Spell.GetSpellInfo, "Comprehend Scroll")
        if ok and info then return true end
    end
    return false
end

function ScrollBody(m, scrolls)
    local _, class = UnitClass("player")
    if class ~= "MAGE" or not ScrollSpellKnown() then return nil, nil end
    local spell = SpellName(SCROLL_SPELL) or "Comprehend Scroll"
    local id = Chosen(m, scrolls)
    if id then
        return "#showtooltip item:" .. id .. "\n/cast " .. spell .. "\n/use item:" .. id, id
    end
    return "#showtooltip " .. spell .. "\n/cast " .. spell, nil
end

function NextScroll()
    if #lastScrolls < 2 then return nil end
    local current = Chosen({ name = "AM_Scroll", special = "scroll" }, lastScrolls)
    local idx = 1
    for i, sc in ipairs(lastScrolls) do
        if sc.id == current then idx = i break end
    end
    local nxt = lastScrolls[idx % #lastScrolls + 1]
    Picks().AM_Scroll = nxt.id
    return nxt.name
end

-- Spell categories (mage teleports and portals): the known spells of a list.
function SpellIcon(id)
    local icon
    if C_Spell and C_Spell.GetSpellTexture then
        local ok, r = pcall(C_Spell.GetSpellTexture, id)
        if ok then icon = r end
    end
    if not icon and GetSpellTexture then
        local ok, r = pcall(GetSpellTexture, id)
        if ok then icon = r end
    end
    return icon or QUESTION_MARK
end

-- Seconds until spell id is ready again, not counting the global cooldown
-- (0 = ready). Retail may hand back secret values in combat: then 0.
function SpellCooldownLeft(id)
    if not id then return 0 end
    local start, duration
    if C_Spell and C_Spell.GetSpellCooldown then
        local ok, info = pcall(C_Spell.GetSpellCooldown, id)
        if ok and type(info) == "table" then start, duration = info.startTime, info.duration end
    end
    if start == nil and GetSpellCooldown then
        local ok, s, d = pcall(GetSpellCooldown, id)
        if ok then start, duration = s, d end
    end
    if not (Readable(start) and Readable(duration)) then return 0 end
    if type(start) ~= "number" or type(duration) ~= "number" then return 0 end
    if start <= 0 or duration <= 1.5 then return 0 end   -- (ready, or only the global cooldown)
    return math.max(0, start + duration - GetTime())
end

function KnowsSpellOrRank(id)
    -- (by name too: a listed rank 1 may count as unknown once a higher rank is learned)
    return KnowsSpell(id) or KnowsSpellName(SpellName(id))
end

-- The spells of button m you know, in its order. byName (Professions): one
-- per spell name, the last known rank in the list (they go up), at the place
-- of the first, so "Alchemy" shows once whatever ranks the game counts as known.
-- Its pick (what the popout saves) is the name, so a rank-up keeps your choice.
function KnownSpells(m)
    local list, at = {}, {}
    for _, id in ipairs(m.spells or {}) do
        local pet = PET_SHIELDS and PET_SHIELDS[id]
        local better = m.set == "shield" and SHIELD_REPLACED and SHIELD_REPLACED[id]
        if FactionSpellOK(id) and ((pet and PetKnowsSpell(id)) or (not pet and KnowsSpellOrRank(id)))
                and not (better and KnowsSpellOrRank(better)) then
            local name = m.byName and SpellName(id)
            if name and at[name] then
                list[at[name]].id = id
            else
                list[#list + 1] = { id = id, pick = name or nil }
                if name then at[name] = #list end
            end
        end
    end
    -- byName: cast the ID the game itself gives for the name (Forever's Alchemy
    -- is 1240943), but show the icon of the one in our list (vanilla's 2259, the
    -- flask: Forever's own has a gem, 134071)
    if m.byName then
        for _, o in ipairs(list) do
            local known, id = KnowsSpellName(o.pick)
            if known and id and id ~= o.id then
                o.icon = SpellIcon(o.id)
                o.id = id
            end
        end
    end
    -- spellNames: spells whose ID we don't know, found by name in your spellbook
    for _, name in ipairs(m.spellNames or {}) do
        local known, id = KnowsSpellName(name)
        if known and id then
            local dup = false
            for _, o in ipairs(list) do if o.id == id then dup = true end end
            if not dup then list[#list + 1] = { id = id } end
        end
    end
    return list
end

-- The names of the spells on your action buttons now shown (plain spells, not
-- macros). Seals: the ones you use most are on your bars already, so the
-- popout leaves them out (SkipOnBars).
function SpellsOnBars()
    local on = {}
    for _, b in ipairs(buttons) do
        if b:IsVisible() then
            local ok, slot = pcall(ButtonSlot, b)
            if ok and slot then
                local kind, id = GetActionInfo(slot)
                if Readable(kind) and Readable(id) and kind == "spell" and id then
                    local name = SpellName(id)
                    if name then on[name] = true end
                end
            end
        end
    end
    return on
end

-- Leave out the spells already on your bars? Per button (Popout page, Per-Button
-- Overrides: db.popSkipBar[key] true / false), else the button's own default
-- (CATALOG skipOnBars: Seals).
function SkipOnBars(m)
    -- (nil when nothing is saved: `type(x) == "table" and ...` would give false)
    local saved = DB().popSkipBar
    local own = nil
    if type(saved) == "table" then own = saved[m.key] end
    if own ~= nil then return own end
    return m.skipOnBars == true
end

-- list without the spells on your bars (when SkipOnBars); all of them are
-- there: the whole list (the button still works)
function LeaveOutOnBars(m, list)
    if not SkipOnBars(m) then return list end
    local on, out = SpellsOnBars(), {}
    for _, e in ipairs(list) do
        local name = e.pick or SpellName(e.id)
        if not (name and on[name]) then out[#out + 1] = e end
    end
    if #out == 0 then return list end
    return out
end

-- What SpellsOnBars finds, for the buttons that use it, as one string: a bar
-- change that alters it updates the buttons (Events: BAR_EVENTS, the bar watcher).
function BarSpellsStamp()
    local any = false
    for _, m in ipairs(MACROS) do
        if m.kind == "spells" and SkipOnBars(m) then any = true end
    end
    if not any then return "" end
    local names = {}
    for name in pairs(SpellsOnBars()) do names[#names + 1] = name end
    table.sort(names)
    return table.concat(names, "|")
end

-- Raid target icons 1 Star .. 8 Skull (icon files 137001 .. 137008).
MARKER_NAMES = { "Star", "Circle", "Diamond", "Triangle", "Moon", "Square", "Cross", "Skull" }
MARKER_FILE = 137000
function MarkerTexture(i) return "Interface\\TargetingFrame\\UI-RaidTargetingIcon_" .. i end
-- World markers in /wm order (1 Square .. 8 Skull): the raid icon each looks like.
WORLD_MARKER_ICON = { 6, 4, 3, 7, 1, 2, 5, 8 }
-- Pings: /ping type, name, its atlas (unverified; checked before use), and the
-- raid icon that stands in for it as the macro's icon (macro icons can't be atlases).
-- Each: key, name, the game's word for it, its Enum.PingSubjectType name, the
-- raid icon standing in for it as the bar macro's icon. /ping matches the game's
-- own (localized) PING_TYPE_* word: "onmyway" would send a plain ping (as
-- AbiMark's notes found on Forever); the key is only the fallback.
-- ("look": /ping with no type, the game's plain ping; its own picture: p[6])
PING_TYPES = {
    { "look", "Look Here", nil, nil, 2, "Interface\\Icons\\INV_Misc_Spyglass_02",
      { "Ping_Marker_Icon_NonThreat", "Ping_Wheel_Icon_NonThreat" } },
    { "attack", "Attack", "PING_TYPE_ATTACK", "Attack", 8 },
    { "warning", "Warning", "PING_TYPE_WARNING", "Warning", 7 },
    { "assist", "Assist", "PING_TYPE_ASSIST", "Assist", 1 },
    { "onmyway", "On My Way", "PING_TYPE_ON_MY_WAY", "OnMyWay", 4 },
}

-- the word a /ping command takes for ping p (a PING_TYPES entry)
function PingToken(p)
    if not p[3] then return "" end
    local word = _G[p[3]]
    if type(word) == "string" and word ~= "" then return word end
    return p[1]
end

-- the ping wheel's own icon for ping p, if the game has it
function PingAtlas(p)
    local kinds = Enum and Enum.PingSubjectType
    local kind = kinds and p[4] and kinds[p[4]]
    if kind ~= nil and C_Ping and C_Ping.GetTextureKitForType then
        local ok, kit = pcall(C_Ping.GetTextureKitForType, kind)
        local atlas = ok and kit and ("Ping_Wheel_Icon_" .. kit)
        if atlas and AtlasExists(atlas) then return atlas end
    end
    for _, atlas in ipairs(p[7] or {}) do
        if AtlasExists(atlas) then return atlas end
    end
    return nil
end
CLEAR_TEXTURE = "Interface\\Buttons\\UI-GroupLoot-Pass-Up"

function AtlasExists(atlas)
    if not (C_Texture and C_Texture.GetAtlasInfo) then return false end
    local ok, info = pcall(C_Texture.GetAtlasInfo, atlas)
    return ok and info ~= nil
end

-- true where the game has world markers (/wm): not on every client
function WorldMarkers()
    return ClearRaidMarker ~= nil or PlaceRaidMarker ~= nil
end

-- A raid icon's macro: left-click marks your target (the game's /tm: an addon
-- may not call SetRaidTarget on Forever, ADDON_ACTION_FORBIDDEN), right-click
-- (where the game has world markers) places the same icon on the ground (/wm,
-- with the targeting circle). The conditions sit on /tm and /stopmacro, so /wm
-- and /cwm run plain. [nobtn:2] also works in the
-- popout's own macros. 0 = Clear: /tm 0 clears the target, /cwm all the ground.
function MarkerMacro(i)
    if not WorldMarkers() then return "/tm " .. i end
    local w = 0
    for k, r in ipairs(WORLD_MARKER_ICON) do if r == i then w = k end end
    -- (/cwm takes a marker number, or the game's word for "all" to clear them all:
    -- "/cwm 0" asks for marker 0, which does nothing; Blizzard's SlashCommands.lua)
    local place = (i == 0) and ("/cwm " .. (type(ALL) == "string" and ALL or "all")) or ("/wm " .. w)
    return "/tm [nobtn:2] " .. i .. "\n/stopmacro [nobtn:2]\n" .. place
end

-- The Raid Marker popout: each entry is a macro (t "macro" in the popout), with
-- its own picture and name: the eight icons, then the pings (where the game has
-- them), then Clear. A click on the bar button runs the picked one; Clear is
-- used, never picked.
function IconList(m)
    local list = {}
    if m.icons == "marker" then
        local world = WorldMarkers()
        for i = 8, 1, -1 do
            list[#list + 1] = { id = i, pick = i, name = MARKER_NAMES[i], texture = MarkerTexture(i),
                macroIcon = MARKER_FILE + i, macro = MarkerMacro(i),
                tip = world and "Left-click: mark your target. Right-click: place it on the ground"
                    or "Click to mark your target" }
        end
        -- pings on your target (both clicks: a ping from a button has no spot on the ground)
        if C_Ping then
            for k, p in ipairs(PING_TYPES) do
                -- left: your target, else the ground under the mouse; right: aim it
                -- at the ground (PING_ARM: the next click on the ground pings there)
                local word = PingToken(p)
                list[#list + 1] = { id = 100 + k, pick = p[1], name = p[2], atlas = PingAtlas(p),
                    texture = p[6] or MarkerTexture(p[5]),
                    macroIcon = p[6] and IconByPath(p[6], MARKER_FILE + p[5]) or (MARKER_FILE + p[5]),
                    macro = "/ping [nobtn:2,@target,exists] " .. word .. "; [nobtn:2] " .. word
                        .. "\n/click [btn:2] " .. PING_ARM .. k,
                    tip = "Left-click: ping your target. Right-click: then click the ground to ping it" }
            end
        end
        list[#list + 1] = { id = 0, pick = 0, name = "Clear", texture = CLEAR_TEXTURE, macro = MarkerMacro(0),
            noPick = true, tip = world and "Left-click: clear your target's mark. Right-click: clear the ground markers"
                or "Click to clear your target's mark" }
    end
    return list
end

function SpellBody(id)
    local name = SpellName(id)
    if not name then return nil end
    return "#showtooltip " .. name .. "\n/cast " .. name
end

-- What a right-click casts on spell button m, if you know it: Blessings the
-- Greater one of spell `name` (by name, so any rank; m.greater = { [listed ID]
-- = greater ID }), Seals Judgement (m.rightSpell, the same for every seal).
function RightSpell(m, name)
    if not m then return nil end
    if m.rightSpell then
        local rname = SpellName(m.rightSpell)
        if rname and KnowsSpellName(rname) then return rname end
        return nil
    end
    if not (m.greater and name) then return nil end
    for base, g in pairs(m.greater) do
        if SpellName(base) == name then
            local gname = SpellName(g)
            if gname and KnowsSpellName(gname) then return gname end
            return nil
        end
    end
    return nil
end

-- What a right-click on popout entry it (a spell, name) of button m casts, or
-- nil: a mage teleport's portal, a Greater Blessing, Judgement.
function RightFor(m, it, name)
    if not m then return nil end
    if m.kind == "travel" then return it.portal end
    if m.greater or m.rightSpell then return RightSpell(m, it.pick or name) end
    return nil
end

-- Gear that only works worn (teleport rings, cloaks, trinkets): shown grey in
-- the flyout until equipped, and equipped by clicking it there.
function IsEquippable(id)
    local fn = (C_Item and C_Item.IsEquippableItem) or IsEquippableItem
    if not fn then return false end
    local ok, r = pcall(fn, id)
    return ok and r == true
end

function IsEquipped(id)
    local fn = (C_Item and C_Item.IsEquippedItem) or IsEquippedItem
    if not fn then return false end
    local ok, r = pcall(fn, id)
    return ok and r == true
end

function NeedsEquip(id)
    return IsEquippable(id) and not IsEquipped(id)
end

-- Whether your class can wear item id (true when the client can't say).
function CanWear(id)
    local fn = C_PlayerInfo and C_PlayerInfo.CanUseItem
    if not fn then return true end
    local ok, can = pcall(fn, id)
    return not ok or can ~= false
end

-- Trinket buttons: a trinket picked in combat goes on when combat ends
-- (Per-Button Overrides, on unless turned off).
function SwapAfterCombat(m)
    if m == nil or m.kind ~= "trinket" then return false end
    local t = DB().popAfterCombat
    return not (type(t) == "table" and t[m.key] == false)
end

pendingSwaps = {}   -- slot -> item ID to put on when combat ends

function QueueSwap(slot, id)
    pendingSwaps[slot] = id
    Note(ItemRef(id) .. " goes on when combat ends")
    pcall(RefreshBandageMarks)
end

-- (PLAYER_REGEN_ENABLED) the trinkets picked in combat, if still carried
function DoPendingSwaps()
    for slot, id in pairs(pendingSwaps) do
        pendingSwaps[slot] = nil
        if WornIn(slot) ~= id and CountOf(id) > 0 then
            local fn = (C_Item and C_Item.EquipItemByName) or EquipItemByName
            if not (fn and pcall(fn, id, slot)) then Print(ItemRef(id) .. ": could not be equipped") end
        end
    end
    pcall(RefreshBandageMarks)
end

function EquipByID(id)
    local fn = (C_Item and C_Item.EquipItemByName) or EquipItemByName
    if not fn then return false end
    return (pcall(fn, id))
end

-- Hearth/Teleport, in this order: hearth items ready to use (Hearthstone
-- first), the teleport spells you know, then gear that has to be put on first,
-- so the automatic choice is always something that works straight away.
-- Spells are saved as negative picks.
function TravelOptions(m, have)
    local ready, gear = {}, {}
    for _, e in ipairs(Candidates(have, m.set)) do
        if NeedsEquip(e.id) then gear[#gear + 1] = e else ready[#ready + 1] = e end
    end
    table.sort(ready, function(x, y)
        if (x.id == HEARTHSTONE) ~= (y.id == HEARTHSTONE) then return x.id == HEARTHSTONE end
        return x.score > y.score
    end)
    -- Hearthstone, then the teleports (a mage's with its portal on right-click),
    -- portals you know without their teleport, then the other items, then gear
    local list, paired = {}, {}
    while ready[1] and ready[1].id == HEARTHSTONE do list[#list + 1] = table.remove(ready, 1) end
    for _, s in ipairs(KnownSpells(m)) do
        local portal = PortalFor(SpellName(s.id))
        if portal then paired[portal] = true end
        list[#list + 1] = { id = s.id, spell = true, pick = -s.id, portal = portal }
    end
    for _, id in ipairs(PORTAL_SPELLS or {}) do
        local name = SpellName(id)
        if name and not paired[name] and FactionSpellOK(id) and KnowsSpellName(name) then
            paired[name] = true
            list[#list + 1] = { id = id, spell = true, pick = -id, isPortal = true }
        end
    end
    for _, e in ipairs(ready) do list[#list + 1] = e end
    for _, e in ipairs(gear) do list[#list + 1] = e end
    return list
end

-- The portal you know to where teleport `name` goes: "Portal: Stormwind" for
-- "Teleport: Stormwind" (the words after the colon, in the client's language).
function PortalFor(name)
    local place = type(name) == "string" and name:match(":%s*(.+)$")
    if not place then return nil end
    if not portalByPlace then   -- (built once per update: ForgetSpells empties it)
        portalByPlace = {}
        for _, id in ipairs(PORTAL_SPELLS or {}) do
            local pname = SpellName(id)
            local where = pname and pname:match(":%s*(.+)$")
            if where and not portalByPlace[where] and FactionSpellOK(id) and KnowsSpellName(pname) then
                portalByPlace[where] = pname
            end
        end
    end
    return portalByPlace[place]
end

-- The macro we remembered at a slot is only trusted if its text still looks like
-- this category's.
function BodyMatches(m, body)
    if type(body) ~= "string" then return false end
    if m.special == "scroll" then
        local spell = SpellName(SCROLL_SPELL)
        return body:find("Comprehend", 1, true) ~= nil or (spell ~= nil and body:find(spell, 1, true) ~= nil)
    end
    if m.kind == "spells" then return body:find("/cast", 1, true) ~= nil end
    if m.kind == "travel" and body:find("/cast", 1, true) then return true end
    if m.kind == "fishing" and body:find("/amac fish", 1, true) then return true end
    if m.kind == "icons" and (body:find("/tm ", 1, true) or body:find("/amac mark", 1, true) or body:find("/wm", 1, true)
        or body:find("/ping", 1, true)) then return true end
    if m.kind == "collection" and (body:find("/amac mount", 1, true) or body:find("/cast [nomounted]", 1, true)
        or body:find("pet", 1, true)) then return true end
    if m.kind == "trinket" and (body:find("/use " .. m.slot, 1, true) or body:find("/equipslot " .. m.slot, 1, true)) then
        return true
    end
    if m.kind == "mainhand" and (body:find(MAIN_HAND_BUTTON[m.slot], 1, true)
        or body:find("#showtooltip " .. m.slot, 1, true) or body:find("/equipslot " .. m.slot, 1, true)) then return true end
    if m.kind == "weapons" and (body:find("/equip", 1, true) or body:find("Weapon Swap:", 1, true)) then return true end
    -- empty-state text, in any of the forms used by different versions
    local stem = m.label:gsub("s$", "")
    if body:find("No " .. stem, 1, true) then return true end
    -- Restore Health / Mana making a healthstone or mana gem; Bandage casting Cannibalize
    if (MADE[m.set] or m.spells or m.spellNames) and body:find("/cast", 1, true) then return true end
    -- Openable Items on a locked box: Pick Lock or a key, then the box's bag slot
    if m.set == "openable" and body:find("/use %d+ %d+") then return true end
    -- (any item named: a held off hand's macro may put your one-hander on first)
    if m.set == nil then return false end
    for id in body:gmatch("item:(%d+)") do
        if InSet(m.set, tonumber(id)) then return true end
        local sets = RESTORE_SETS[m.set] and trinketRestores[tonumber(id)]
        if sets and sets[m.set] then return true end   -- (a worn trinket that restores it)
    end
    return false
end

-- The slot of m's macro, or nil. checked: a macro found by name must also look
-- like this category's (a remembered slot always has to).
-- The game keeps macros in name order, so creating or renaming one ("Water" <->
-- "No Water") moves others to new slots: a remembered slot only counts while
-- the macro there still has one of this category's names.
function FindMacro(m, checked)
    -- its names (the macros are named after their category, or were once)
    local names = { m.title, m.empty, m.name }
    for _, n in ipairs(m.oldNames or {}) do names[#names + 1] = n end
    -- 1. the slot remembered last time, if it still holds this macro
    local saved = MacroSlots()[m.name]
    if saved then
        local name, _, body = GetMacroInfo(saved)
        if name and BodyMatches(m, body) then
            for _, n in ipairs(names) do
                if name == n then return saved end
            end
        end
    end
    -- 2. by name
    for _, n in ipairs(names) do
        local idx = GetMacroIndexByName(n)
        if idx and idx > 0 and (not checked or BodyMatches(m, GetMacroBody(idx))) then return idx end
    end
end

function WantedName(m, active)
    return active and m.title or m.empty
end

function Remember(m, idx)
    if type(idx) == "number" then MacroSlots()[m.name] = idx end
end

function Apply(m, body, icon, active)
    if not body then return "skipped" end
    if #body > 255 then return "too long (" .. #body .. " bytes)" end
    icon = icon or QUESTION_MARK
    local want = WantedName(m, active)
    local idx = FindMacro(m)
    if not idx then
        local perChar = m.scope == "character"   -- class buttons: character tab; the rest: general tab
        local ok, result = pcall(CreateMacro, want, icon, body, perChar)
        if not ok then return "create failed: " .. tostring(result) end
        -- kept for /automacros: macros that had to be made again this session
        -- were not found from last time (lost on reload, or deleted)
        report.created = report.created or {}
        report.created[#report.created + 1] = want
        Remember(m, result)
        return "created"
    end
    local curName, curIcon = GetMacroInfo(idx)
    -- with #showtooltip the shown icon is the item's, and the client may report that
    -- instead of the macro's own, so only the placeholder icons are compared
    local sameIcon = (active and icon == QUESTION_MARK) or type(curIcon) ~= "number" or curIcon == icon
    local sameName = curName == want
    if not sameName or (GetMacroBody(idx) or "") ~= body or not sameIcon then
        local ok, result = pcall(EditMacro, idx, want, icon, body)
        if not ok then return "edit failed: " .. tostring(result) end
        Remember(m, type(result) == "number" and result or idx)
        return "updated"
    end
    Remember(m, idx)
    return "unchanged"
end

-- Buttons switched off whose macro is still to be deleted. Macros cannot be
-- changed in combat, so this waits for the next update out of combat.
toDelete = {}

-- Deletes a category's macro (it also leaves every action bar it was on). Only
-- a macro whose text still looks like the category's is touched, so one of your
-- own that happens to share the name is left alone.
function DeleteManaged(m)
    local idx = FindMacro(m)
    if not idx then return end
    if not BodyMatches(m, GetMacroBody(idx)) then
        Note(m.title .. ": macro " .. tostring(GetMacroInfo(idx)) .. " left alone - it does not look like one of ours")
        return
    end
    local ok, err = pcall(DeleteMacro, idx)
    if not ok then
        Fail("deleting " .. m.title, err)
        return
    end
    -- the macros after it have moved up one place, so every remembered slot is
    -- dropped and found again by name on the next update
    DB().idx = {}
    Note(m.title .. ": macro deleted")
end
