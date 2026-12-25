-- AutoMacros: Switching buttons on, and the update that rewrites the macros.

local ADDON, ns = ...
-- every file shares the addon's own table: names set here are seen by the
-- other files, anything else (the game's API) comes from _G
if not getmetatable(ns) then setmetatable(ns, { __index = _G }) end
setfenv(1, ns)

pending, timerSet, glowTimerSet = false, false, false
-- macro name -> the spell a right-click on it casts (Water, Food: Conjure ...)
rightCast = {}

-- How many different items you carry for a button (travel: also the teleport
-- spells you know; Professions: the profession windows you know); 0 = none.
function Stocked(e, have)
    if e.kind == "travel" then return #TravelOptions(e, have) end
    if e.kind == "fishing" then   -- (poles only: lures alone don't switch it on)
        local n = 0
        for _, f in ipairs(FishingList(have)) do if f.pole then n = n + 1 end end
        return n
    end
    if e.kind == "trinket" then   -- (trinkets with a Use effect: passive ones alone don't switch it on)
        local n = 0
        for _, t in ipairs(TrinketList(e.slot, have)) do if HasUse(t.id) then n = n + 1 end end
        return n
    end
    if e.kind == "mainhand" then   -- (by itself with a second weapon; Main Hand only for melee classes)
        local _, class = UnitClass("player")
        local _, now, other = MainHandList(e.slot, have)
        return ((e.slot == 18 or MAIN_HAND_CLASSES[class]) and now and other) and 1 or 0
    end
    if e.kind == "weapons" then return SwapReady(have) and 1 or 0 end   -- (once both sets are known)
    local n = e.autoSpells and #KnownSpells(e) or 0   -- (spells you know count too)
    if e.set then return n + #Candidates(have, e.set) end
    return n
end

-- Switches on, for good, every item button this character has not set once
-- it carries something for it (Professions: once it knows one), and any of its
-- own (character tab) macros an earlier version already made (so nobody loses
-- a button from their bars). Returns true when one changed.
function AutoEnable(have)
    local on = OnOff()
    local _, class = UnitClass("player")
    local changed = false
    for _, e in ipairs(ALL) do
        if on[e.key] == nil and not e.custom and e.special ~= "scroll" and (e.kind ~= "spells" or e.autoSpells)
            and (not e.class or e.class == class) then
            -- (or it can make something for it: a Warlock's healthstones, a Mage's mana gems)
            local stocked = Stocked(e, have) > 0 or MadeCreate(e.set, have) ~= nil
            local made = e.scope == "character" and FindMacro(e, true) ~= nil
            if stocked or made then
                on[e.key] = true
                changed = true
                if stocked and not made then
                    Note(e.title .. (e.autoSpells and ": turned on (you know some)" or ": turned on (you are carrying some)"))
                end
            end
        end
    end
    return changed
end

-- Buttons with cooldownSwap (Bandage): while the picked spell is cooling down
-- the button uses the first item in its list (your best bandage) instead, and
-- an update is set for the moment the spell is ready, which puts it back.
-- Macros can't be rewritten in combat, so there the swap waits for combat to
-- end like any other change. CooldownWatch notices a cooldown starting.
cooldownSpell = {}   -- macro name -> the picked spell's ID (watched for its cooldown)
cooldownSwapped = {} -- macro name -> true while the button stands in with an item
cooldownSeen = {}    -- macro name -> whether the spell was cooling at the last update
cooldownWake = 0     -- a newer wake-up timer replaces older ones

function CooldownSwap(m, list, id, entry, spellUsed)
    cooldownSpell[m.name] = spellUsed and id or nil
    cooldownSwapped[m.name] = nil
    cooldownSeen[m.name] = nil
    if not spellUsed then return id, entry, spellUsed end
    local left = SpellCooldownLeft(id)
    cooldownSeen[m.name] = left > 0
    if left <= 0 then return id, entry, spellUsed end
    for _, e in ipairs(list) do
        if not e.spell then
            cooldownSwapped[m.name] = true
            -- look again once the spell is ready (a little after, so it reads as ready)
            if C_Timer and C_Timer.After then
                cooldownWake = cooldownWake + 1
                local mine = cooldownWake
                C_Timer.After(left + 0.2, function()
                    if mine == cooldownWake then Schedule("cooldown ready") end
                end)
            end
            return e.id, e, false
        end
    end
    return id, entry, spellUsed   -- no bandages: keep the spell (its cooldown shows)
end

-- A cooldown started or ended: update when a watched button's state no longer
-- matches what it shows (only the few cooldownSwap buttons are looked at).
function CooldownWatch()
    for id, was in pairs(restoreTrinkets) do
        if (ItemCooldownLeft(id) > 0) ~= was then
            Schedule("trinket cooldown")
            return
        end
    end
    for name, spell in pairs(cooldownSpell) do
        local cooling = SpellCooldownLeft(spell) > 0
        if cooling ~= (cooldownSeen[name] == true) then
            Schedule("cooldown")
            return
        end
    end
end

CooldownFrame = CreateFrame("Frame")
-- (comes on every global cooldown in combat: one look a frame later for all)
cooldownQueued = false
function RunCooldownWatch()
    cooldownQueued = false
    if next(cooldownSpell) or next(restoreTrinkets) then pcall(CooldownWatch) end
    pcall(RefreshBandageMarks)   -- (the Bandage button's cooldown icon, Popout.lua)
end
CooldownFrame:SetScript("OnEvent", function(_, event)
    if event == "BAG_UPDATE_COOLDOWN" then healthstoneLook = true end   -- (HealthstoneCooling)
    if cooldownQueued then return end
    if C_Timer and C_Timer.After then
        cooldownQueued = true
        C_Timer.After(0, RunCooldownWatch)
    else
        RunCooldownWatch()
    end
end)

function UpdateCore()
    timerSet = false
    openablesSeen = false   -- (OpenableList says so again; BagsUnchanged)
    healthstoneLook = true  -- (HealthstoneCooling)
    countOrder = false      -- (SortPopout says so again)
    ForgetSpells()
    pcall(RebuildMacros)
    PerfStep("button list")
    local have, scanned, scrolls, locs = ScanBags()
    PerfStep("bags")
    if not scanned then
        report.error = "bag API not available"
        return
    end
    lastScrolls = scrolls
    lastLocs = locs or {}
    report.have = have   -- for the settings page (UI.CouldUse)
    if learnedStale then RebuildLearned() end
    PerfStep("learned index")
    -- what is in your bags, and quietly what your known recipes make (see UI.ScanRecipes)
    local look = have
    local recipes = type(DB().recipes) == "table" and DB().recipes[CharKey()]
    if type(recipes) == "table" and next(recipes) then
        look = {}
        for id in pairs(have) do look[id] = true end
        for id in pairs(recipes) do look[id] = true end
    end
    local okLearn, errLearn = pcall(LearnNew, look, have)
    if not okLearn then
        learnedStale = true
        Fail("learning", errLearn)
    end
    report.learnWaiting = okLearn and errLearn or nil
    local okStart, waitStart = pcall(PickNewStarter, have)
    if not okStart then Fail("quest item", waitStart)
    elseif waitStart then report.learnWaiting = true end
    PerfStep("learning")
    local okAuto, autoChanged = pcall(AutoEnable, have)
    if not okAuto then Fail("switching buttons on", autoChanged)
    elseif autoChanged then pcall(RebuildMacros) end
    PerfStep("auto enable")
    report.error = nil
    local inCombat = InCombatLockdown()
    pending = inCombat   -- macros are only rewritten out of combat
    if not inCombat then
        for key, e in pairs(toDelete) do
            toDelete[key] = nil
            -- skipped if it was switched back on in the meantime. A shared
            -- (general tab) macro stays while another character has it on.
            -- (hidden: a stat button while this character uses the one Buffs
            -- button, or that button while it doesn't; its on/off stays as it was)
            local off = not Enabled(e) or HiddenButton(e)
            local elsewhere = false
            if not e.removed and e.scope ~= "character" then
                for char, t in pairs(DB().enabledBy or {}) do
                    if char ~= CharKey() and type(t) == "table" and t[e.key] then elsewhere = true end
                end
            end
            if elsewhere and off then
                Note(e.title .. ": off on this character (its macro stays: another character uses it)")
            elseif off or e.removed then
                DeleteManaged(e)
            end
        end
    end
    PerfStep("deleting")
    local emptyState = {}
    for _, m in ipairs(MACROS) do
        local body, id, spellUsed, making, fixedIcon
        if m.special == "scroll" then
            flyoutItems[m.name] = scrolls
            body, id = ScrollBody(m, scrolls)
        elseif m.kind == "spells" then
            -- (Seals: without the ones on your bars, SkipOnBars)
            local list = LeaveOutOnBars(m, KnownSpells(m))
            flyoutItems[m.name] = list
            id = ChosenFor(m, list)   -- (Tracking: the one switched on)
            body = id and SpellBody(id) or nil
            -- a spell whose name finds another ID than ours (Forever's Alchemy,
            -- 1240943, has a gem icon): the macro's own icon is our spell's (the
            -- flask), in place of the "?" that lets the game pick
            local _, entry = ChosenFor(m, list)
            if entry and entry.icon then fixedIcon = entry.icon end
            -- Blessings: right-click casts the Greater one (on your target, as /cast
            -- does); Seals: Judgement
            if m.greater or m.rightSpell then
                local name = id and SpellName(id)
                local g = RightSpell(m, (entry and entry.pick) or name)
                if g and name then
                    body = "#showtooltip " .. name .. "\n/cast [btn:2] " .. g .. "; " .. name
                end
                rightCast[m.name] = (g and name) and g or nil   -- (for its tooltip, see RightClickHint)
            end
        elseif m.order then
            -- a button of your own: what you carry or know of it, in your order
            local list = {}
            for _, t in ipairs(m.order) do
                if t.kind == "spell" then
                    if KnowsSpell(t.id) then list[#list + 1] = { id = t.id, spell = true, pick = -t.id } end
                elseif have[t.id] then
                    list[#list + 1] = { id = t.id }
                end
            end
            flyoutItems[m.name] = list
            local entry
            id, entry = Chosen(m, list)
            spellUsed = entry ~= nil and entry.spell == true
            if not id then
                body = EmptyBody(m.label)
            elseif spellUsed then
                body = SpellBody(id)
            else
                body = UseBody(id)
            end
        elseif m.kind == "fishing" then
            -- your fishing pole on and off (FishBody); lures and the rest are only in the popout
            local list = FishingList(have)
            flyoutItems[m.name] = list
            local poles = {}
            for _, e in ipairs(list) do if e.pole then poles[#poles + 1] = e end end
            id = Chosen(m, poles)
            body = id and FishBody(id, have) or EmptyBody(m.label)
        elseif m.kind == "icons" then
            -- Raid Marker: always the skull (the list's first); the popout's other
            -- icons and pings are used from there, never made the button's
            local list = IconList(m)
            flyoutItems[m.name] = list
            local entry = list[1]
            id = entry and entry.id
            body = entry and entry.macro
            -- (Raid Marker: always the skull, whichever icon or ping is picked)
            fixedIcon = (m.icons == "marker") and (MARKER_FILE + 8) or (entry and entry.macroIcon)
            -- (its tooltip says what a right-click does, see RightClickHint; not for a ping)
            local isIcon = entry and type(entry.pick) == "number"
            rightCast[m.name] = (isIcon and WorldMarkers()) and "place it on the ground"
                or ((not isIcon and entry) and "ping the ground") or nil
        elseif m.kind == "collection" then
            -- Companion, Mount: the picked one (Random favorite until you pick)
            local list = CollectionList(m)
            flyoutItems[m.name] = list
            local entry
            id, entry = Chosen(m, list)
            body = entry and entry.macro
            fixedIcon = entry and entry.macroIcon
        elseif m.kind == "trinket" then
            -- uses the trinket worn in its slot; the popout wears another there
            local list, worn = TrinketList(m.slot, have)
            flyoutItems[m.name] = list
            body, id = TrinketBody(m.slot, list, worn)
            body = body or EmptyBody(m.label)
        elseif m.kind == "mainhand" then
            -- swaps between the weapon held and the one before it
            local list, now, other = MainHandList(m.slot, have)
            flyoutItems[m.name] = list
            id = now or other
            body = MainHandBody(m.slot, now, other) or EmptyBody(m.label)
        elseif m.kind == "weapons" then
            -- two-hander <-> one-hander and off hand; until both are known it says how to teach it
            flyoutItems[m.name] = WeaponList(have)
            body, id = SwapBody(have)
            body = body or ("/amac empty " .. m.emptyText)
        elseif m.kind == "travel" then
            -- always the first one (your Hearthstone): its popout only uses, never picks
            local list = TravelOptions(m, have)
            flyoutItems[m.name] = list
            local entry = list[1]
            id = entry and entry.id
            spellUsed = entry ~= nil and entry.spell == true
            rightCast[m.name] = nil
            if not id then
                body = EmptyBody(m.label)
            elseif spellUsed then
                body = SpellBody(id)
                local name = SpellName(id)
                if entry.portal and name then
                    body = "#showtooltip " .. name .. "\n/cast [btn:2] " .. entry.portal .. "; " .. name
                    rightCast[m.name] = entry.portal
                end
            else
                body = UseBody(id)
            end
        else
            local list = (m.set == "combo" and ComboFood()) and CombinedFood(have) or Candidates(have, m.set)
            local made = MADE[m.set]
            local create, carried, createID = MadeCreate(m.set, have)
            -- out of food (water): use Food & Drink instead, unless switched off.
            -- Combo items only ever show on Food / Water this way. A mage who
            -- could conjure eats the combo item; right-click still conjures.
            if #list == 0 and (m.set == "food" or m.set == "water") and not DB().noComboFallback then
                list = Candidates(have, "combo")
                if #list > 0 then carried = true end
            end
            if made then
                -- what you make (healthstone, mana gem, conjured water / food) first,
                -- best rank first, then the rest best first
                table.sort(list, function(x, y)
                    local rx, ry = made.rank[x.id] or 0, made.rank[y.id] or 0
                    if rx ~= ry then return rx > ry end
                    return x.score > y.score
                end)
            end
            if PopOrder(m) == "auto" then AutoOrder(list, made) end
            if RESTORE_SETS[m.set] then AddRestoreTrinkets(list, m.set) end
            -- the button's spells you know, after the items (Shields: before them),
            -- saved as negative picks, or by name
            for i, s in ipairs(KnownSpells(m)) do
                table.insert(list, m.spellsFirst and i or #list + 1, { id = s.id, spell = true, pick = s.pick or -s.id })
            end
            -- the spell that makes them (Conjure Water, Create Healthstone, ...)
            -- whenever you know it, your best rank only, last; picked by name,
            -- so learning a new rank keeps it picked
            if create and createID then
                list[#list + 1] = { id = createID, spell = true, pick = create }
            end
            flyoutItems[m.name] = list
            local entry
            id, entry = Chosen(m, list)
            -- a worn trinket that restores it and is ready comes before any choice
            local trinketFirst = list[1] ~= nil and list[1].restoreTrinket and not list[1].cooling
            if trinketFirst then id, entry = list[1].id, list[1] end
            spellUsed = entry ~= nil and entry.spell == true
            -- Bandage: the picked spell (Cannibalize, Rapid Regeneration) cooling
            -- down -> your best bandage until it is ready (CooldownSwap)
            if m.cooldownSwap then
                id, entry, spellUsed = CooldownSwap(m, list, id, entry, spellUsed)
            end
            -- Water and Food (made.rightClick): a right-click always makes more
            local right = create and made and made.rightClick
            rightCast[m.name] = right and create or nil   -- (for its tooltip, see RightClickHint)
            if create and not carried and not trinketFirst then
                -- you can make one and carry none: the button makes one, Shift+click
                -- uses the item chosen from what you do carry
                making = true
                body = "#showtooltip " .. create .. "\n/cast " .. (right and "[btn:2][nomod] " or "[nomod] ") .. create
                if id and not spellUsed then
                    body = body .. "\n/use " .. (right and "[mod:shift,nobtn:2] " or "[mod:shift] ") .. "item:" .. id
                end
            elseif right and id and not spellUsed then
                -- left-click uses the chosen item, right-click makes more
                body = "#showtooltip " .. ItemRef(id) .. "\n/cast [btn:2] " .. create .. "\n/use [nobtn:2] item:" .. id
            elseif not id then
                body = m.emptyText and ("/amac empty " .. m.emptyText) or EmptyBody(m.label)
            elseif spellUsed then
                body = SpellBody(id)
            elseif entry and entry.unlock then
                body = "#showtooltip " .. ItemRef(id) .. "\n" .. entry.unlock   -- a locked box (OpenableList)
            elseif entry and entry.starts then
                body = "#showtooltip item:" .. id .. "\n" .. entry.macro   -- gear that begins a quest
            elseif entry and entry.held then
                body = HeldBody(id, entry)   -- a held off hand (Skull of Impending Doom)
            elseif m.weapon then
                body = WeaponBody(id)
            else
                body = UseBody(id)
            end
        end
        LeaveOutOwn(m, id, spellUsed)
        -- spell and scroll buttons show the spell when there is nothing to use, so they are never "empty"
        -- (nor is one that makes a healthstone, mana gem or conjured water / food)
        emptyState[m.name] = (id == nil) and not making and m.kind ~= "spells" and m.kind ~= "icons" and m.kind ~= "collection" and m.special ~= "scroll"
        if not inCombat then
            -- "?" and the real name while #showtooltip drives the icon; the
            -- placeholder icon and "No ..." name when it is not used.
            local active = body ~= nil and body:sub(1, 12) == "#showtooltip"
            local icon = QUESTION_MARK
            if body and not active then
                icon = fixedIcon or IconFor(m.placeholder)
            elseif body and fixedIcon and fixedIcon ~= QUESTION_MARK then
                icon = fixedIcon
            end
            PerfStep(m.title)
            local result = Apply(m, body, icon, active)
            PerfStep(m.title .. " macro")
            report[m.name] = { id = id, spell = spellUsed, result = result, size = body and #body or 0,
                making = making or nil }   -- (making: the button makes one, e.g. Create Healthstone)
        else
            PerfStep(m.title)
        end
    end
    local ok, err = pcall(SetEmpty, emptyState)
    if not ok then Fail("highlight/popout", err) end
end

-- The popout lists only the others: the entry the button itself uses (id) goes
-- into buttonEntry, and the list's best (the "automatic" pick) into bestPick.
function LeaveOutOwn(m, id, spellUsed)
    local full = flyoutItems[m.name]
    buttonEntry[m.name] = nil
    bestPick[m.name] = nil
    if type(full) ~= "table" then return end
    bestPick[m.name] = full[1] and (full[1].pick or full[1].id) or nil
    if HasOrder(m) then SortPopout(m) end
    full = flyoutItems[m.name]
    if id == nil then return end
    local wantSpell = spellUsed == true or m.kind == "spells"
    for i, e in ipairs(full) do
        if e.id == id and ((e.spell == true or m.kind == "spells") == wantSpell) then
            local others = {}
            for j, o in ipairs(full) do
                if j ~= i then others[#others + 1] = o end
            end
            flyoutItems[m.name] = others
            buttonEntry[m.name] = e
            if m.kind ~= "mainhand" and HasOrder(m) and LastFirst(m) then PutLastFirst(m, e.pick or e.id, others) end
            return
        end
    end
end

-- Item order Automatic: best first, but of items as good as each other (the same
-- required level, or the same rank of what you make) the smallest stack first, to
-- free bag space. Decides which one the button uses, too.
function AutoOrder(list, made)
    countOrder = true   -- (stack counts now matter: ScheduledUpdate)
    local rank, tier, count = {}, {}, {}   -- (worked out once per entry, not per compare)
    for _, e in ipairs(list) do
        rank[e] = made and made.rank[e.id] or 0
        tier[e] = math.floor((e.score or 0) / 10000000)
        count[e] = CountOf(e.id) or 0
    end
    table.sort(list, function(x, y)
        if rank[x] ~= rank[y] then return rank[x] > rank[y] end
        if tier[x] ~= tier[y] then return tier[x] > tier[y] end
        if count[x] ~= count[y] then return count[x] < count[y] end
        return (x.score or 0) > (y.score or 0)
    end)
end

-- Button m's popout list in the order it is set to, other than best first (as
-- built) and last used (PutLastFirst): best last, or by count. Sorts a copy.
function SortPopout(m)
    local how = PopOrder(m)
    if how ~= "worst" and how ~= "low" and how ~= "high" then return end
    local full, list = flyoutItems[m.name], {}
    for i, e in ipairs(full) do list[i] = e; e.rank = i end
    if how == "worst" then
        table.sort(list, function(x, y) return x.rank > y.rank end)
    else
        countOrder = true   -- (stack counts now matter: ScheduledUpdate)
        local count = {}   -- (spells: none, so they sort last)
        for _, e in ipairs(list) do
            if e.spell ~= true then count[e] = CountOf(e.id) or 0 end
        end
        table.sort(list, function(x, y)
            local a, b = count[x], count[y]
            if a == nil or b == nil or a == b then
                if (a == nil) ~= (b == nil) then return b == nil end   -- (spells last)
                return x.rank < y.rank
            end
            if how == "low" then return a < b end
            return a > b
        end)
    end
    for _, e in ipairs(list) do e.rank = nil end
    flyoutItems[m.name] = list
end

-- Notes that swap button m now uses `key`, and moves what it used before that to
-- the front of its popout's list (nearest the button).
function PutLastFirst(m, key, list)
    local t = LastUsed()[m.name]
    if not t then t = {}; LastUsed()[m.name] = t end
    if t.now ~= key and report.bagsReady then   -- (not while logging in)
        t.now, t.before = key, t.now
    end
    for i, e in ipairs(list) do
        if (e.pick or e.id) == t.before then
            table.insert(list, 1, table.remove(list, i))
            return
        end
    end
end

-- The update Schedule asked for. Only the bags' doing (fullUpdate unset) and the
-- same items in them: nothing to do, except a settings page that is open.
fullUpdate = false
function ScheduledUpdate()
    local full = fullUpdate
    fullUpdate = false
    if not full and not countOrder then
        local ok, same = pcall(BagsUnchanged)
        if ok and same then
            timerSet = false
            perfWhy = nil
            if report.afterUpdate then pcall(report.afterUpdate) end
            return
        end
    end
    Update()
end

function Update()
    PerfBegin()
    local ok, err = pcall(UpdateCore)
    if not ok then Fail("update", err) end
    if report.afterUpdate then pcall(report.afterUpdate) end   -- the settings page, if open
    PerfStep("settings page")
    pcall(RefreshBandageMarks)   -- (small icons and the healthstone flash follow the macros)
    PerfStep("mini cooldowns")
    PerfEnd("update")
    perfWhy = nil
    -- items still waiting for their data: look again in a second
    if report.learnWaiting and not report.learnRetry and C_Timer and C_Timer.After then
        report.learnRetry = true
        C_Timer.After(1, function() report.learnRetry = nil; perfWhy = "item data"; Update() end)
    end
end
