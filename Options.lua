-- AutoMacros: Settings, part 1: the Buttons page (available counts, recipes, the
-- not-on-your-bars glow), popout directions, the preview strips.

local ADDON, ns = ...
-- every file shares the addon's own table: names set here are seen by the
-- other files, anything else (the game's API) comes from _G
if not getmetatable(ns) then setmetatable(ns, { __index = _G }) end
setfenv(1, ns)

-- ---------------------------------------------------------------------------
-- Settings: tabs laid out after EllesmereUI's Cooldown Manager pages. Each tab
-- has a preview strip at the top and its settings below, two to a row on the
-- EllesmereUI page (one to a row on our page in Blizzard's options window).
-- ---------------------------------------------------------------------------
UI = {}   -- the settings code's own helpers, kept together in one table

-- Re-reads the values shown on our EllesmereUI page while it is on screen;
-- rebuild: builds the page again (rows added or gone, e.g. your own buttons).
function RefreshEUIPage(rebuild)
    if RefreshDUIPage then RefreshDUIPage() end   -- (DaylightUI's window too, DaylightUI.lua)
    local E = EllesmereUI
    if not (E and E.RefreshPage) then return end
    pcall(function()
        if UI.EUIShowingOurs() then E:RefreshPage(rebuild) end
    end)
end

-- Dresses a preview button like a real action button (see EUIButtonLook).
-- Run again on every refresh, so switching EllesmereUI styling shows at once.
function UI.StyleSample(b)
    StyleButtonArt(b, ApplyHover({ look = ButtonLook() }))
end

-- A preview button the size of an action button, drawn like the real ones.
function UI.SampleButton(parent, size, icon)
    local f = ItemButton(parent)
    f.want = size
    f.icon:SetTexture(icon or QUESTION_MARK)
    UI.StyleSample(f)
    return f
end

function UI.SmallText(parent, text)
    local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:SetText(Loc(text))
    return fs
end

-- ---- the buttons (categories) ----

-- every button this character can have (class buttons only on that class)
function UI.AvailableButtons()
    pcall(RebuildMacros)
    local _, class = UnitClass("player")
    local list = {}
    for _, e in ipairs(ALL) do
        if not e.class or e.class == class then list[#list + 1] = e end
    end
    return list
end

-- The icon a button shows now: its current item or spell, or its placeholder.
function UI.CategoryIcon(e)
    local list = flyoutItems[e.name]
    local first = buttonEntry[e.name] or (list and list[1])
    if first then
        if first.macroIcon then return first.macroIcon end
        if first.icon then return first.icon end
        if e.kind == "spells" or first.spell then return SpellIcon(first.id) end
        return IconFor({ item = first.id })
    end
    if e.special == "scroll" then return SpellIcon(SCROLL_SPELL) end
    if e.kind == "spells" and e.spells and e.spells[1] then return SpellIcon(e.spells[1]) end
    local known = e.autoSpells and KnownSpells(e)[1]   -- (only a spell you know: Weapon Buff is every class's)
    if known then return known.icon or SpellIcon(known.id) end
    return IconFor(e.placeholder)
end

-- (RefreshHeaders, RefreshOptions: defined below)

-- Turns a button on or off, the same as /amac add and /amac remove.
function UI.SetEnabled(e, on)
    -- the Buffs button: on and off with combining (its icon, /amac add buffs)
    if e.oneBuff then return UI.SetOneBuff(on) end
    OnOff()[e.key] = on and true or false
    if not on then
        toDelete[e.key] = e   -- its macro goes on the next update
        if InCombatLockdown() then Note(e.title .. ": macro will be deleted when combat ends") end
    end
    Refresh()   -- (our pages and the previews too: report.afterUpdate)
    RefreshEUIPage()
end

-- How many different things a button that is off could use (0 when it is on):
-- the settings show it as "N available", so you know it is worth turning on.
function UI.CouldUse(e)
    if Enabled(e) or not report.have then return 0 end
    return UI.Counted("could", UI.Available, e)
end

-- count(e, bags), kept until the next update (report.afterUpdate empties it)
UI.counts = { could = {}, stocked = {} }
function UI.Counted(kind, count, e)
    local kept = UI.counts[kind]
    local n = kept[e]
    if not n then
        local ok, found = pcall(count, e, report.have)
        n = ok and found or 0
        kept[e] = n
    end
    return n
end

-- The things counted, and where they come from (the second result): bags =
-- items you carry; spells = spells of the button you know (teleports,
-- Cannibalize); create = a healthstone or mana gem you can conjure and carry
-- none of; craft = what your known recipes make when you carry every reagent
-- (First Aid's bandages and potions, Alchemy, Cooking, ...).
function UI.Available(e, have)
    local parts = { bags = 0, spells = 0, create = 0, craft = 0 }
    if e.kind == "travel" then
        for _, o in ipairs(TravelOptions(e, have)) do
            if o.spell then parts.spells = parts.spells + 1 else parts.bags = parts.bags + 1 end
        end
    elseif e.kind == "fishing" then
        parts.bags = #FishingList(have)
    elseif e.kind == "trinket" then
        parts.bags = #TrinketList(e.slot, have)
    elseif e.kind == "mainhand" then
        parts.bags = #(MainHandList(e.slot, have))
    elseif e.kind == "weapons" then
        parts.bags = SwapReady(have) and 1 or 0
    elseif e.kind == "collection" then
        parts.spells = math.max(0, #CollectionList(e) - 1)
    elseif e.kind == "spells" then   -- (Portals, Professions)
        parts.spells = #KnownSpells(e)
    elseif e.set then
        local counted = {}
        for _, c in ipairs(Candidates(have, e.set)) do
            counted[c.id] = true
            parts.bags = parts.bags + 1
        end
        parts.spells = #KnownSpells(e)
        local create, carried = MadeCreate(e.set, have)
        if create and not carried then parts.create = 1 end
        local recipes = type(DB().recipes) == "table" and DB().recipes[CharKey()]
        for id, need in pairs(type(recipes) == "table" and recipes or {}) do
            if not counted[id] and InSet(e.set, id) and UI.CanCraft(need) then parts.craft = parts.craft + 1 end
        end
    end
    return parts.bags + parts.spells + parts.create + parts.craft, parts
end

-- "1 available in bags", "3 available as spells", "4 available: 1 in bags, 3 spells"
function UI.AvailableText(n, parts)
    local list = {}
    if parts.bags > 0 then list[#list + 1] = { parts.bags, "in bags", parts.bags .. " in bags" } end
    if parts.spells > 0 then
        list[#list + 1] = { parts.spells, "as spells", parts.spells .. (parts.spells == 1 and " spell" or " spells") }
    end
    if parts.create > 0 then list[#list + 1] = { parts.create, "to create", parts.create .. " to create" } end
    if parts.craft > 0 then list[#list + 1] = { parts.craft, "to craft", parts.craft .. " to craft" } end
    if #list == 1 then
        local kind = list[1][2]
        if kind == "as spells" and n == 1 then kind = "as a spell" end
        return n .. " available " .. kind
    end
    local shown = {}
    for _, p in ipairs(list) do shown[#shown + 1] = p[3] end
    return n .. " available: " .. table.concat(shown, ", ")
end

-- true when your bags hold every reagent a recipe needs (need: see UI.ScanRecipes)
function UI.CanCraft(need)
    if type(need) ~= "table" then return false end
    for _, r in ipairs(need) do
        local got = 0
        for _, id in ipairs(r.ids or {}) do got = got + (CountOf(id) or 0) end
        if got < (r.n or 1) then return false end
    end
    return true
end

-- Your recipes, read while a profession window is open (the game shows them
-- nowhere else), kept per character: db.recipes[char][made item ID] = list of
-- { ids = { reagent item IDs, any of them }, n = how many }. Updated each time
-- a window is open; recipes you know only (retail lists the rest too).
-- A profession window's events (retail sends many while one is open, the
-- first before its list is filled in): one read a second after the last.
function UI.QueueScan()
    if UI.scanQueued then return end
    UI.scanQueued = true
    local function run()
        UI.scanQueued = nil
        local ok, err = pcall(UI.ScanRecipes)
        if not ok then Fail("reading your recipes", err) end
        perfWhy = "recipes"
        Update()   -- the settings' "available" counts
    end
    if C_Timer and C_Timer.After then C_Timer.After(1, run) else run() end
end

-- the name of the profession whose window is open, or nil
function UI.OpenProfession()
    local T = C_TradeSkillUI
    if T and T.GetBaseProfessionInfo then
        local ok, info = pcall(T.GetBaseProfessionInfo)
        if ok and type(info) == "table" and info.professionName then return info.professionName end
    end
    if GetTradeSkillLine then
        local ok, name = pcall(GetTradeSkillLine)
        if ok and type(name) == "string" then return name end
    end
end

function UI.ScanRecipes()
    local db = DB()
    if type(db.recipes) ~= "table" then db.recipes = {} end
    local mine = type(db.recipes[CharKey()]) == "table" and db.recipes[CharKey()] or {}
    db.recipes[CharKey()] = mine
    -- the Cooking window: also every ingredient of a recipe that still gives
    -- you skill (orange, yellow or green), kept off the food buttons (CookingReagent)
    local skillUp = UI.OpenProfession() == CookingName() and {} or nil
    local gray = skillUp and {}   -- (and of a gray recipe: no skill left in it)
    local function ItemOf(link) return type(link) == "string" and tonumber(link:match("item:(%d+)")) or nil end
    local T = C_TradeSkillUI
    if T and T.GetAllRecipeIDs and T.GetRecipeSchematic and T.GetRecipeInfo then
        -- retail: recipe IDs, each with its made item and reagent slots
        for _, recipeID in ipairs(T.GetAllRecipeIDs() or {}) do
            local info = T.GetRecipeInfo(recipeID)
            local s = info and info.learned and T.GetRecipeSchematic(recipeID, false)
            if s and s.outputItemID then
                -- (relativeDifficulty 3 = trivial, gray: no skill)
                local gives = skillUp and info.relativeDifficulty ~= nil and info.relativeDifficulty ~= 3
                local need = {}
                for _, slot in ipairs(s.reagentSlotSchematics or {}) do
                    if slot.required ~= false then   -- (not optional or finishing reagents)
                        local ids = {}
                        for _, r in ipairs(slot.reagents or {}) do
                            if r.itemID then
                                ids[#ids + 1] = r.itemID
                                if gives then skillUp[r.itemID] = true
                                elseif gray and info.relativeDifficulty == 3 then gray[r.itemID] = true end
                            end
                        end
                        if #ids > 0 then need[#need + 1] = { ids = ids, n = slot.quantityRequired or 1 } end
                    end
                end
                mine[s.outputItemID] = need
            end
        end
    elseif GetNumTradeSkills and GetTradeSkillInfo then
        -- the older clients: the window's list, headers skipped
        for i = 1, GetNumTradeSkills() or 0 do
            local _, kind = GetTradeSkillInfo(i)
            local made = kind and kind ~= "header" and kind ~= "subheader" and ItemOf(GetTradeSkillItemLink(i))
            if made then
                local gives = skillUp and (kind == "optimal" or kind == "medium" or kind == "easy")
                local need = {}
                for r = 1, GetTradeSkillNumReagents(i) or 0 do
                    local _, _, count = GetTradeSkillReagentInfo(i, r)
                    local reagent = ItemOf(GetTradeSkillReagentItemLink(i, r))
                    if reagent and count then
                        need[#need + 1] = { ids = { reagent }, n = count }
                        if gives then skillUp[reagent] = true
                        elseif gray and kind == "trivial" then gray[reagent] = true end
                    end
                end
                mine[made] = need
            end
        end
    end
    if skillUp then
        -- (the whole list again each time: a recipe gone gray lets its ingredients back)
        if type(db.cookSkillUp) ~= "table" then db.cookSkillUp = {} end
        db.cookSkillUp[CharKey()] = skillUp
        -- gray: only in gray recipes (one that still gives skill keeps it off the food buttons)
        for id in pairs(gray) do
            if skillUp[id] then gray[id] = nil end
        end
        if type(db.cookGray) ~= "table" then db.cookGray = {} end
        db.cookGray[CharKey()] = gray
    end
end

UI.HAVE_COLOR = "|cff40ff40"   -- the "in bags" note

-- true when you carry items for a button but it is on none of the action bars
-- on screen (as the spellbook marks spells missing from your bars)
function UI.NotOnBars(e)
    if not report.have then return false end
    if ((report.onBar or {})[e.name] or 0) > 0 then return false end
    return UI.Counted("stocked", Stocked, e) > 0
end

-- The spellbook's "not on your action bars" glow on settings icon b: its
-- atlas, added on, a little past the button, pulsing between half and full
-- (Blizzard_SpellBookItem.xml, ActionBarHighlight). Older clients without that
-- art get the classic checked-button highlight.
function UI.UnplacedGlow(b)
    if b.unplaced then return b.unplaced end
    local g = b:CreateTexture(nil, "OVERLAY", nil, 7)
    -- (asked first: Classic Era's SetAtlas says nothing for an atlas it lacks,
    -- which left an empty, invisible glow there before 0.117.2)
    local atlas = "spellbook-item-unassigned-glow"
    local okInfo, info = pcall(function() return C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(atlas) end)
    local ok, found = false, false
    if okInfo and info then ok, found = pcall(g.SetAtlas, g, atlas) end
    if not ok or found == false or not (g.GetAtlas and g:GetAtlas()) then
        g:SetTexture("Interface\\Buttons\\CheckButtonHilight")
    end
    g:SetBlendMode("ADD")
    g:SetPoint("TOPLEFT", b, "TOPLEFT", -4, 3)
    g:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 3, -3)
    -- bright even on a button that is off (drawn at half alpha)
    if g.SetIgnoreParentAlpha then pcall(g.SetIgnoreParentAlpha, g, true) end
    local anim = g:CreateAnimationGroup()
    anim:SetLooping("REPEAT")
    for i, step in ipairs({ { 0.5, 1, "OUT" }, { 1, 0.5, "IN" } }) do
        local a = anim:CreateAnimation("Alpha")
        pcall(a.SetFromAlpha, a, step[1])
        pcall(a.SetToAlpha, a, step[2])
        a:SetDuration(0.5)
        a:SetOrder(i)
        pcall(a.SetSmoothing, a, step[3])
    end
    g.anim = anim
    g:Hide()
    b.unplaced = g
    return g
end

-- the tooltip line for it, in the spellbook's light blue
function UI.AddNotOnBarsLine(tip)
    local c = LIGHTBLUE_FONT_COLOR
    local r, g, b = 0.53, 0.67, 1
    if c and c.GetRGB then r, g, b = c:GetRGB() end
    tip:AddLine("Not on your action bars - drag it onto one", r, g, b)
end

-- Puts a button's macro on the cursor, to drop on any action bar (Blizzard's,
-- EllesmereUI's, ...). A button that is off is switched on first, which makes
-- its macro straight away. Bars cannot be changed in combat, so not then.
function UI.PickUp(e)
    if not e then return end
    if InCombatLockdown() then
        Print("buttons cannot be placed on action bars in combat")
        return
    end
    if not Enabled(e) then UI.SetEnabled(e, true) else Update() end
    local idx = FindMacro(e)
    if not idx then
        Print(e.title .. ": its macro could not be made (are your macro slots full?)")
        return
    end
    local ok, err = pcall(PickupMacro, idx)
    if not ok then Fail("picking up " .. e.title, err) end
end

-- Names on the settings pages, where the section already says what kind of
-- button it is (Recovery, Buffs): "Agility", not "Agility Buff". The macros
-- keep their full names (title): a bare "Agility" or "Health" could clash with
-- a macro of your own.
UI.SHORT = {
    healthpot = "Health", manapot = "Mana", ragepot = "Power",
    agility = "Agility", intellect = "Intellect", stamina = "Stamina", strength = "Strength",
    spirit = "Spirit", armor = "Armor", otherbuff = "Other", weaponbuff = "Weapon", cure = "Cure",
    haste = "Haste",
}
function UI.Name(e)
    return UI.SHORT[e.key] or e.title
end

-- How the Buttons tab groups them (each group is shown A-Z, see
-- UI.ButtonSections). Anything not listed goes under Other.
UI.BUTTON_GROUPS = {
    { name = "Recovery", keys = { "healthpot", "manapot", "ragepot", "bandage", "cure" } },
    { name = "Food & Drink", food = true, keys = { "food", "water", "combo", "bufffood" } },
    { name = "Buffs and Debuffs", buffs = true, keys = { "agility", "intellect", "stamina", "strength", "spirit",
        "armor", "resistance", "haste", "spellpower", "otherbuff", "buffs", "flask", "weaponbuff", "enemydebuff" } },
    { name = "Utility", keys = { "travel", "questitem", "explosives", "professions", "tracking", "utility",
        "openable", "fishing", "camping", "offhand", "companion", "mount" } },
    { name = "Gear", keys = { "trinket1", "trinket2", "weaponswap", "mainhand", "ranged" } },
    { name = "Class", keys = { "comprehend", "pets", "aspects", "blessings", "classbuffs", "seals", "shields" } },
    { name = "Group", keys = { "marker" } },
}

-- the buttons switched on for this character
function UI.EnabledButtons()
    local list = {}
    for _, e in ipairs(UI.AvailableButtons()) do
        if Enabled(e) then list[#list + 1] = e end
    end
    return list
end

-- which buttons the Buttons page lists (your own included, with their names):
-- it is built again when this changes (see UI.ShowPanel)
function UI.ButtonsStamp()
    local keys = {}
    for _, e in ipairs(UI.AvailableButtons()) do keys[#keys + 1] = e.key .. "=" .. tostring(e.title) end
    return table.concat(keys, ",")
end

-- One Buffs button instead of the stat / armor / resistance / other buttons,
-- for this character. Their macros go (their on/off is kept, so switching
-- back brings them back); the Buffs button is on while this is (Enabled).
function UI.SetOneBuff(on)
    local db = DB()
    if type(db.oneBuff) ~= "table" then db.oneBuff = {} end
    db.oneBuff[CharKey()] = on and true or nil
    for _, e in ipairs(CATALOG) do
        if (on and e.buffPart) or (not on and e.oneBuff) then toDelete[e.key] = e end
    end
    if InCombatLockdown() then Note("buff buttons will change when combat ends") end
    UI.CustomChanged()   -- (macros, the Buttons page and EllesmereUI's page built again)
end

-- Food, Water and Food & Drink as one button (ComboFood). The Food and Water
-- macros go; switching back brings them back with their own on/off.
function UI.SetComboFood(on)
    DB().comboFood = on and true or nil
    if on then
        for _, e in ipairs(CATALOG) do
            if e.key == "food" or e.key == "water" then toDelete[e.key] = e end
        end
    end
    if InCombatLockdown() then Note("food and water buttons will change when combat ends") end
    UI.CustomChanged()
end

-- a part on or off for this character's Buffs button; saved as true or false
-- (the rest keep following the class's defaults, see BuffParts)
-- (on nil: back to the default)
function UI.SetBuffPart(part, on)
    local db = DB()
    if type(db.buffStats) ~= "table" then db.buffStats = {} end
    local mine = db.buffStats[CharKey()]
    if type(mine) ~= "table" then mine = {}; db.buffStats[CharKey()] = mine end
    if on ~= nil then on = on and true or false end
    mine[part] = on
    Refresh()
    RefreshEUIPage()
end

-- is this part (nil: any of them) away from the class's default?
function UI.BuffPartChanged(part)
    local now, was = BuffParts(), BuffParts(true)
    for _, p in ipairs(BUFF_PARTS) do
        if (not part or p == part) and now[p] ~= was[p] then return true end
    end
    return false
end

UI.PART_NAMES = { agility = "Agility", intellect = "Intellect", spirit = "Spirit", stamina = "Stamina",
    strength = "Strength", armor = "Armor", resistance = "Resistance", haste = "Haste",
    spellpower = "Spell Power", other = "Other" }

-- "Intellect, Spirit, Stamina +4": what the Buffs button takes, short
function UI.BuffSummary()
    local on, names = BuffParts(), {}
    for _, part in ipairs(BUFF_PARTS) do
        if on[part] then names[#names + 1] = UI.PART_NAMES[part] end
    end
    if #names == 0 then return "None" end
    if #names <= 3 then return table.concat(names, ", ") end
    return names[1] .. ", " .. names[2] .. ", " .. names[3] .. " +" .. (#names - 3)
end

-- the top of the Buffs section: the toggle (it is the Buffs button's on/off,
-- see Enabled), and while it is on, which kinds of buff the button takes:
-- filters, in one dropdown where each is ticked or not
function UI.BuffChoiceItems()
    local items = {
        -- (half while it is alone: on EllesmereUI's page its switch then sits in a
        -- half-width row, by its label; while on, the Buff types dropdown shares its row)
        { type = "toggle", label = "Combine class-related buffs into one button", half = not OneBuff(), rowStyle = true,
          default = false,
          get = function() return OneBuff() end, set = function(v) UI.SetOneBuff(v) end },
    }
    if OneBuff() then
        items[#items + 1] = { type = "multi", label = "Buff types",
            list = function()
                local list = {}
                for _, part in ipairs(BUFF_PARTS) do list[#list + 1] = { key = part, label = UI.PART_NAMES[part] } end
                return list
            end,
            isOn = function(part) return BuffParts()[part] == true end,
            set = function(part, on) UI.SetBuffPart(part, on) end,
            isSet = function() return UI.BuffPartChanged() end,
            reset = function() for _, part in ipairs(BUFF_PARTS) do UI.SetBuffPart(part, nil) end end,
            summary = UI.BuffSummary }
    end
    return items
end

UI.ROWS_NOTE = "Drag an icon onto an action bar to place it. Click it to turn the button on or off, right-click it to"
    .. " change which way its popout opens. The arrow opens the button's own settings. A glowing icon has items but"
    .. " isn't on any of your bars yet."

-- The Buttons tab: one section per group, its buttons one to a row in
-- alphabetical order of the names shown (UI.BuildButtonRows).
function UI.ButtonSections()
    local byKey, placed = {}, {}
    for _, e in ipairs(UI.AvailableButtons()) do byKey[e.key] = e end
    local sections = { { items = { { type = "text", height = 44, text = function() return UI.ROWS_NOTE end } } } }
    local function add(name, list)
        table.sort(list, function(a, b)
            return tostring(Loc(UI.Name(a))):lower() < tostring(Loc(UI.Name(b))):lower()
        end)
        if #list > 0 then sections[#sections + 1] = { name = name, items = { { type = "buttonrows", entries = list } } } end
    end
    for _, g in ipairs(UI.BUTTON_GROUPS) do
        local list = {}
        for _, key in ipairs(g.keys) do
            local e = byKey[key]
            if e and not e.custom then
                list[#list + 1] = e
                placed[key] = true
            end
        end
        add(g.name, list)
        -- Food & Drink: Buff Food, the switch combining food and water, then Food,
        -- Water and Food & Drink in that order, with a note on what the last takes
        if g.food and sections[#sections] and sections[#sections].name == g.name then
            local buff, rest = {}, {}
            for _, key in ipairs(g.keys) do
                local e = byKey[key]
                if e then
                    if key == "bufffood" then buff[#buff + 1] = e else rest[#rest + 1] = e end
                end
            end
            local note = "Food & Drink: items that restore health and mana at once, such as %s."
            local items = {}
            -- (Blizzard's page grows one list of buttons per section as drawers open:
            -- there the switch goes first and the buttons stay in one list)
            if #buff > 0 then items[#items + 1] = { type = "buttonrows", entries = buff, euiOnly = true } end
            items[#items + 1] = { type = "toggle",
                label = "Combine food and water into one button", half = true, rowStyle = true, default = false,
                get = function() return ComboFood() end, set = function(v) UI.SetComboFood(v) end }
            if #rest > 0 then
                items[#items + 1] = { type = "buttonrows", entries = rest, euiOnly = true, noteItem = 13724, note = note }
            end
            local all = {}
            for _, e in ipairs(buff) do all[#all + 1] = e end
            for _, e in ipairs(rest) do all[#all + 1] = e end
            items[#items + 1] = { type = "buttonrows", entries = all, blizzOnly = true, noteItem = 13724, note = note }
            sections[#sections].items = items
        end
        -- Buffs: the choice between the stat buttons and one Buffs button first
        if g.buffs and sections[#sections] and sections[#sections].name == g.name then
            local items = sections[#sections].items
            for i, item in ipairs(UI.BuffChoiceItems()) do table.insert(items, i, item) end
            -- and under the buttons, what Other Buffs (and the Other buff type) takes
            items[#items].note = "Other: buffs that fit none of the above, such as attack power, regeneration or crit."
        end
    end
    local custom, other = {}, {}
    for _, e in ipairs(UI.AvailableButtons()) do
        if e.custom then custom[#custom + 1] = e
        elseif not placed[e.key] then other[#other + 1] = e end
    end
    add("Other", other)
    -- your own buttons last, one editable row each (Custom.lua)
    local items = { { type = "customrows" } }
    if #custom > 0 then items[2] = { type = "buttonrows", entries = custom } end
    sections[#sections + 1] = { name = "Custom", items = items }
    return sections
end

-- ---- preview strips (the top of each tab) ----
-- Each builder fills frame f (width wide) and returns its height. They are run
-- again to refresh, so they only create their parts the first time.
UI.HEADERS = {}

-- the flyout preview's note: under it, or across the bottom of its page
UI.FLYOUT_NOTE = "Hover an item to see the hover color. The highlighted border marks the one in use."

-- The way button e's popout opens: the direction you chose, or on Automatic
-- the way it opens on your bars (nil when it is on none, or off).
function UI.DirShown(e)
    local dir = POPOUT.Chosen(e)
    if dir ~= "auto" then return dir, false end
    return Enabled(e) and report.barDir and report.barDir[e.name] or nil, true
end

UI.DIR_NAMES = { auto = "Automatic", up = "up", down = "down", left = "left", right = "right" }

-- ---- a button's own popout settings (Per-Button Overrides) ----
-- UI.popoutKey: the button they are read and saved for right now (see UI.With;
-- also the one picked where a window still has a picker).
UI.popoutKey = nil

-- this button, or nil (asked by every row: no RebuildMacros here)
function UI.EntryFor(key)
    if not key then return nil end
    local _, class = UnitClass("player")
    for _, e in ipairs(ALL) do
        if e.key == key and (not e.class or e.class == class) then return e end
    end
end

-- the button picked, or nil
function UI.PopoutEntry()
    return UI.EntryFor(UI.popoutKey)
end

-- Each button's overrides open under its row on the Buttons page (a drawer):
-- button key -> open, on every settings window alike.
UI.openKeys = {}

-- how many of these buttons are there, and how many of their drawers are open
function UI.CountOpen(keys)
    local n, open = 0, 0
    for _, key in ipairs(keys) do
        if UI.EntryFor(key) then
            n = n + 1
            if UI.openKeys[key] then open = open + 1 end
        end
    end
    return n, open
end

-- opens these buttons' drawers, or closes them once all are open
function UI.ToggleDrawers(keys)
    local n, open = UI.CountOpen(keys)
    for _, key in ipairs(keys) do UI.openKeys[key] = (open < n) or nil end
    UI.RefreshPanels()
    RefreshEUIPage(true)   -- (its rows change; DaylightUI's window too)
end

local function Restore(was, ok, ...)
    UI.popoutKey = was
    if not ok then error((...), 0) end
    return ...
end

-- fn, run with keyOf()'s button as the picked one (what an override reads and saves)
function UI.With(keyOf, fn)
    return function(...)
        local was = UI.popoutKey
        UI.popoutKey = keyOf()
        return Restore(was, pcall(fn, ...))
    end
end

-- button key's own popout settings, whatever button is picked
function UI.OwnItems(key)
    local function keyOf() return key end
    local items = UI.With(keyOf, UI.OwnPopoutItems)()
    for _, item in ipairs(items) do
        for field, v in pairs(item) do
            if type(v) == "function" then item[field] = UI.With(keyOf, v) end
        end
    end
    return items
end

UI.DIR_CHOICES = {
    { key = "auto", label = "Automatic" }, { key = "up", label = "Up" }, { key = "right", label = "Right" },
    { key = "down", label = "Down" }, { key = "left", label = "Left" },
}

-- after a change here: the popouts, the Buttons page's tabs, and this page
function UI.PopoutChanged()
    if InCombatLockdown() then secureStale = true end   -- (PrepareSecure, after it)
    Refresh()   -- (PrepareSecure, our pages and the previews too)
    RefreshEUIPage()
end

-- the button choice itself (the DaylightUI page uses it too)
function UI.PickItem()
    return { type = "choice", label = "Button",
        list = function()
            local list = { { key = "_none", label = "Pick a button" } }
            for _, e in ipairs(UI.EnabledButtons()) do list[#list + 1] = { key = e.key, label = e.title } end
            local e = UI.PopoutEntry()   -- (picked, but off)
            if e and not Enabled(e) then list[#list + 1] = { key = e.key, label = e.title } end
            return list
        end,
        get = function() local e = UI.PopoutEntry(); return e and e.key or "_none" end,
        set = function(v)
            UI.popoutKey = (v ~= "_none") and v or nil
            UI.PopoutChanged()
            RefreshEUIPage(true)   -- (its rows change)
        end }
end

UI.PICK_NOTE = "Pick one of your buttons to give its popout its own settings."

-- One of the picked button's own settings, saved in db[dbKey][button key]:
-- fills in item's get, set, isSet and reset. read(e) = what applies now;
-- write(v, e) = what to save for a choice (nil: follow the default again).
function UI.OwnSetting(item, dbKey, read, write, after)
    after = after or UI.PopoutChanged
    local function saveFor(e, v)
        local db = DB()
        if type(db[dbKey]) ~= "table" then db[dbKey] = {} end
        db[dbKey][e.key] = v
        after()
    end
    item.get = function()
        local e = UI.PopoutEntry()
        if e then return read(e) end
        return item.list and item.list()[1].key or nil   -- (DaylightUI asks hidden rows too)
    end
    item.set = function(v)
        local e = UI.PopoutEntry()
        if e then saveFor(e, write(v, e)) end
    end
    item.isSet = function()
        local e, t = UI.PopoutEntry(), DB()[dbKey]
        return e ~= nil and type(t) == "table" and t[e.key] ~= nil
    end
    item.reset = function()
        local e = UI.PopoutEntry()
        if e then saveFor(e, nil) end
    end
    return item
end

-- "first" = nearest the button. Your own buttons keep the order you gave them;
-- counts only where it lists items.
function UI.OrderChoices()
    local e = UI.PopoutEntry()
    local own = e and e.custom
    local list = {}
    if e and e.set and not own then list[1] = { key = "auto", label = "Automatic" } end
    list[#list + 1] = { key = "best", label = own and "Your order" or "Best first" }
    list[#list + 1] = { key = "worst", label = own and "Your order, reversed" or "Best last" }
    if not e or HasCounts(e) then
        list[#list + 1] = { key = "low", label = "Lowest count first" }
        list[#list + 1] = { key = "high", label = "Highest count first" }
    end
    list[#list + 1] = { key = "last", label = "Last used first" }
    return list
end

-- the picked button's own popout settings. Each shows what
-- applies to that button now; picking its default again drops its own choice.
function UI.OwnPopoutItems()
    local function picked(test)
        return function() local e = UI.PopoutEntry(); return e ~= nil and test(e) end
    end
    return {
        UI.OwnSetting({ type = "choice", label = "Popout direction", list = function() return UI.DIR_CHOICES end },
            "popDir", function(e) return POPOUT.Chosen(e) end,
            function(v) return (v ~= "auto") and v or nil end),
        -- what a click on an item in it does
        UI.OwnSetting({ type = "choice", label = "On-Click Action", list = function() return POPOUT_CLICKS end,
                when = picked(function(e) return not FixedClick(e) end) },
            "popClick", function(e) return PopoutClick(e) end,
            function(v) return (v ~= PopoutClick()) and v or nil end),
        { type = "text", height = 30, when = picked(FixedClick),
            text = function() return "On-Click Action: Use only. A click in this popout always acts right away." end },
        -- which item is nearest the button
        UI.OwnSetting({ type = "choice", label = "Item order", list = UI.OrderChoices, when = picked(HasOrder) },
            "popOrder", function(e) return PopOrder(e) end,
            function(v, e) return (v ~= (e.lastFirst == true and "last" or "best")) and v or nil end),
        -- its own Mini cooldowns, only on the buttons that have them
        UI.OwnSetting({ type = "toggle", label = "Mini cooldowns",
                when = picked(function(e) return MINI_BUTTONS[e.key] == true end) },
            "popMini", function(e) return MiniCooldownsOn(e) end,
            function(v)
                v = v and true or false
                if v == (not DB().noMiniCooldowns) then return nil end
                return v
            end,
            function() pcall(RefreshBandageMarks) end),
        -- trinkets: a pick in combat goes on when combat ends
        UI.OwnSetting({ type = "toggle", label = "Swap after combat",
                when = picked(function(e) return e.kind == "trinket" end) },
            "popAfterCombat", function(e) return SwapAfterCombat(e) end,
            function(v) return (not v) and false or nil end),
        -- spell buttons: leave out the spells already on your bars (Seals: on)
        UI.OwnSetting({ type = "toggle", label = "Leave out spells on your bars",
                when = picked(function(e) return e.kind == "spells" end) },
            "popSkipBar", function(e) return SkipOnBars(e) end,
            function(v, e)
                v = v and true or false
                if v == (e.skipOnBars == true) then return nil end
                return v
            end,
            function() Schedule("settings") end),
        -- its own hover color ("Global" = the one on the Popout page)
        { type = "color", label = "Hover", key = "entryHover_" .. UI.PopoutEntry().key, alpha = true },
        -- (100 in the middle: half size left, double right, stops at 50)
        (function()
            local it = UI.OwnPopoutNumber("Item size", "popSize", "itemScale", 0, 200, 10, "%d%%")
            it.floor = 50
            return it
        end)(),
        UI.OwnPopoutNumber("Item spacing", "popGap", "entrySpacing", 0, 10, 1, nil,
            function() return BLIZZ_ART.PopupArt() end),   -- (as the global one: the bar's gap with the background on)
        -- (euiOnly: the other windows have a reset arrow on each row)
        { type = "button", label = "Use global size and spacing", euiOnly = true,
            action = function()
                local e = UI.PopoutEntry()
                if not e then return end
                for _, dbKey in ipairs({ "popSize", "popGap" }) do
                    local t = DB()[dbKey]
                    if type(t) == "table" then t[e.key] = nil end
                end
                UI.PopoutChanged()
            end },
    }
end

-- a slider for one of the picked button's own popout numbers (read by
-- PopoutSize / PopoutGap). It shows the button's own value, or the global one
-- (styleKey) until it is moved.
function UI.OwnPopoutNumber(label, dbKey, styleKey, lo, hi, step, fmt, disabled)
    return UI.OwnSetting({ type = "range", label = label, min = lo, max = hi, step = step, fmt = fmt, disabled = disabled },
        dbKey, function(e)
            local t = DB()[dbKey]
            return type(t) == "table" and tonumber(t[e.key]) or tonumber(Style(styleKey)) or lo
        end,
        function(v) return tonumber(v) end,
        function()
            pcall(PrepareSecure)   -- (the popouts and the preview; the page stays as it is while you drag)
            RefreshHeaders(UI.popoutKey)
        end)
end

-- A color setting away from its default (mode, or opacity where it applies),
-- and back to it.
function UI.ColorChanged(key)
    local own = OwnHoverKey(key)
    local mode = ColorMode(key)
    if mode ~= (own and "global" or "default") then return true end
    return UI.AlphaChanged(key)
end

-- just its opacity (a button's own hover: away from the global one's)
function UI.AlphaChanged(key)
    local d
    if OwnHoverKey(key) then d = Style("entryHover") else d = StyleDefault(key) end
    local c = Style(key)
    if type(c) ~= "table" or type(d) ~= "table" then return false end
    return math.abs((c[4] or 1) - (d[4] or 1)) > 0.005
end

function UI.ColorReset(key)
    local s = DB().style
    if type(s) == "table" then s[key], s[key .. "Mode"] = nil, nil end
    if ApplyStyle then ApplyStyle() end
end

-- "On-Click Action: Use only (set by you)"
function UI.ClickText(e)
    local label = {}
    for _, c in ipairs(POPOUT_CLICKS) do label[c.key] = c.label end
    return "On-Click Action: " .. label[PopoutClick(e)] .. ((OwnPopoutClick(e) and not FixedClick(e)) and " (set by you)" or "")
end

-- "Popout: opens up (Automatic)", "Popout: opens left (set by you)"
function UI.DirText(e)
    local dir, auto = UI.DirShown(e)
    if auto and not dir then return "Popout: Automatic (toward the middle of the screen)" end
    return "Popout: opens " .. UI.DIR_NAMES[dir] .. (auto and " (Automatic)" or " (set by you)")
end

-- On an icon of the Buttons page: a tab on the edge its popout opens from, as
-- on your bars (in the popout indicator's color), a little fainter while it is
-- on Automatic (the tooltip says which).
function UI.DirMark(b, e, size)
    if not b.dirTab then
        b.dirTab = b:CreateTexture(nil, "OVERLAY", nil, 7)
        if b.dirTab.SetIgnoreParentAlpha then pcall(b.dirTab.SetIgnoreParentAlpha, b.dirTab, true) end
    end
    local dir, auto = UI.DirShown(e)
    local t = b.dirTab
    t:ClearAllPoints()
    if not dir then t:Hide() return end
    local c = StyleColor("tabColor")
    t:SetColorTexture(c[1], c[2], c[3], auto and 0.6 or 1)
    local len, thick = math.floor(size * 0.5), 3
    local point = { up = "TOP", down = "BOTTOM", left = "LEFT", right = "RIGHT" }
    t:SetPoint(point[dir], b, point[dir], 0, 0)
    if dir == "up" or dir == "down" then t:SetSize(len, thick) else t:SetSize(thick, len) end
    t:Show()
end

-- A button's own icon on its row of the Buttons page: gray while it is off.
-- Click it to turn it on or off, drag it onto an action bar, right-click to change
-- which way its popout opens; dropping an item on it adds it there. With the row
-- open its popout hangs under it (UI.Hang). One per settings window (slot) and
-- button, used again when a page is built again. b.at = where it goes:
-- { point, frame, its point, x, y }.
UI.rowIcons = {}
UI.ROW_ICON = 28

-- A button whose kind of item is named by example in its row icon's tooltip.
UI.EXAMPLE_ITEM = {
    combo = { text = "Takes items that restore health and mana at once, such as Enriched Manna Biscuit" },
}
function UI.RowIcon(slot, key, parent)
    local id = slot .. ":" .. key
    local b = UI.rowIcons[id]
    if b or not parent then   -- (no parent: just the icon, if it was made)
        if b and parent then
            b:SetParent(parent)
            b.drawn = nil
        end
        return b
    end
    local size = UI.ROW_ICON
    b = UI.SampleButton(parent, size)
    UI.rowIcons[id] = b
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:SetScript("OnClick", function(self, button)
        if button == "RightButton" and IsShiftKeyDown() then   -- its On-Click Action
            NextPopoutClick(self.entry)
            RefreshOptions()   -- (its dropdowns below)
            if GameTooltip:GetOwner() == self then self:GetScript("OnEnter")(self) end   -- (its line)
            return
        end
        if button == "RightButton" then   -- the next popout direction
            POPOUT.Next(self.entry)
            Refresh()          -- (the tabs on your bars move)
            RefreshEUIPage()   -- (its dropdown)
            if GameTooltip:GetOwner() == self then self:GetScript("OnEnter")(self) end   -- (its Popout line)
            return
        end
        if UI.CursorThing() and (self.entry.custom or self.entry.set) then return UI.AddToIcon(self) end
        UI.SetEnabled(self.entry, not Enabled(self.entry))
    end)
    b:SetScript("OnReceiveDrag", function(self) UI.AddToIcon(self) end)
    b:RegisterForDrag("LeftButton")
    b:SetScript("OnDragStart", function(self) UI.PickUp(self.entry) end)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine(self.entry.title)
        GameTooltip:AddLine(Enabled(self.entry) and "On - click to turn off" or "Off - click to turn on", 1, 0.82, 0)
        if UI.CouldUse(self.entry) > 0 then   -- (off, with something available)
            local ok, n, parts = pcall(UI.Available, self.entry, report.have)
            if ok then GameTooltip:AddLine(UI.AvailableText(n, parts), 0.25, 1, 0.25) end
        end
        if UI.NotOnBars(self.entry) then UI.AddNotOnBarsLine(GameTooltip) end
        GameTooltip:AddLine(UI.DirText(self.entry), 1, 1, 1)
        GameTooltip:AddLine(UI.ClickText(self.entry), 1, 1, 1)
        GameTooltip:AddLine("Drag onto an action bar to place it", 0.7, 0.7, 0.7)
        GameTooltip:AddLine("Right-click to change which way its popout opens", 0.7, 0.7, 0.7)
        if not FixedClick(self.entry) then
            GameTooltip:AddLine("Shift+right-click to change its On-Click Action", 0.7, 0.7, 0.7)
        end
        if self.entry.custom then
            GameTooltip:AddLine("Drop an item or spell on it to add it", 0.7, 0.7, 0.7)
        elseif self.entry.set then
            GameTooltip:AddLine("Drop an item on it to add it to this button", 0.7, 0.7, 0.7)
        end
        local example = UI.EXAMPLE_ITEM[self.entry.key]
        if example then GameTooltip:AddLine(example.text, 0.25, 1, 0.25, true) end
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    b.key = key
    -- for the page's refresh: drawn at once the first time, then with all the others
    function b.Refresh()
        if not b.drawn then return b.Update() end
        if not UI.openKeys[key] and b.dropped then b.Place(0) end
        UI.QueueIcons()
    end
    -- drop: how far under its place on the row, dx: to the right (UI.LayoutHang)
    function b.Place(drop, dx)
        b.dropped = drop > 0
        if b.hang and not UI.openKeys[key] then b.hang.laid = nil end
        local at = b.at
        b:SetFrameLevel((b:GetParent():GetFrameLevel() or 1) + 10)   -- (over its drawer)
        BLIZZ_ART.Point(b, at[1], at[2], at[3], at[4] + (dx or 0), at[5] - drop)
    end
    function b.Update()
        local e = UI.EntryFor(key)
        b.entry, b.drawn = e, true
        b:SetShown(e ~= nil)
        if not e then return end
        b.icon:SetTexture(UI.CategoryIcon(e))
        UI.StyleSample(b)   -- (sizes it, so before placing)
        b.Place(0)
        local on = Enabled(e)
        pcall(b.icon.SetDesaturated, b.icon, not on)
        b:SetAlpha(on and 1 or 0.5)
        -- off, but you carry items for it: a green count in the corner
        local n = UI.CouldUse(e)
        if not b.have then
            b.have = b:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
            b.have:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 1)
            b.have:SetTextColor(0.25, 1, 0.25)
            -- the button is at half alpha when off: keep the count bright
            if b.have.SetIgnoreParentAlpha then pcall(b.have.SetIgnoreParentAlpha, b.have, true) end
        end
        b.have:SetText(n > 0 and n or "")
        -- you carry items for it but it is on none of your bars: the spellbook's glow
        local g = UI.UnplacedGlow(b)
        local loose = UI.NotOnBars(e)
        g:SetShown(loose)
        if loose and not g.anim:IsPlaying() then g.anim:Play() elseif not loose then g.anim:Stop() end
        UI.DirMark(b, e, size)
        if UI.openKeys[key] and b.hang then
            UI.LayoutHang(b)
        end
    end
    return b
end

-- Shows button b's popout beside its icon the way it opens, in host (the open
-- drawer), at most room high (under the icon's row), sideways in the column edge()
-- gives (its right edge and width, screen px): as many of its items as fit, in scale to the icon. The
-- two together sit in the middle of the row and its drawer.
function UI.Hang(b, host, room, edge)
    local was = host.amIcon
    if was and was ~= b and was.hang and was.hang:GetParent() == host then was.hang:Hide() end
    host.amIcon = b
    local h = b.hang
    if not h then
        h = CreateFrame("Frame", nil, host)
        h.btn = CreateFrame("Frame", nil, h)   -- (stands for the icon, at your action buttons' size)
        h.pop = CreateFrame("Frame", nil, h)
        h.pop.items = {}
        h.arrow = ArrowFor(h.btn)
        b.hang = h
    end
    -- (there already: what it shows changes with the icon, b.Update)
    h.edge = edge
    if h.laid and h.laid == host:GetEffectiveScale() and h.room == room and h.dir == UI.HangDir(b.entry)
        and h:GetParent() == host and h:IsShown() then
        return
    end
    h:SetParent(host)
    h:SetFrameLevel((host:GetFrameLevel() or 1) + 5)
    h:ClearAllPoints()
    h:SetPoint("TOPLEFT", host, "TOPLEFT", 0, 0)
    h:SetSize(1, 1)
    h:Show()
    h.room = room
    UI.LayoutHang(b)
end

-- the way button e's preview opens: as on your bars, else up
function UI.HangDir(e)
    return e and UI.DirShown(e) or "up"
end

-- edge() for UI.Hang: the column left of frame f (UI.DRAWER_SIDE wide)
function UI.ColumnLeftOf(f)
    return function()
        local l, s = f:GetLeft(), f:GetEffectiveScale()
        if l then return l * s, UI.DRAWER_SIDE * s end
    end
end

function UI.LayoutHang(b)
    local h, e = b.hang, b.entry
    if not (h and e) then return end
    h:SetScale(1)   -- (laid out at its real size, then scaled)
    local bw = BarUnits(h, (UI.ButtonSize()))
    local scale = (b:GetWidth() * b:GetEffectiveScale()) / (bw * h:GetEffectiveScale())
    h.btn:SetSize(bw, bw)
    h.btn:ClearAllPoints()
    h.btn:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
    local dir = UI.HangDir(e)
    local across = dir == "left" or dir == "right"
    h.dir = dir
    -- sideways: the column's width and right edge, in the host's units
    local host = h:GetParent()
    local hs = host:GetEffectiveScale()
    local colR, colW, centered
    if h.edge then colR, colW, centered = h.edge() end
    colR, colW = colR and colR / hs, (colW or UI.DRAWER_SIDE * hs) / hs
    local iconW = b:GetWidth() * b:GetEffectiveScale() / hs
    local used, wide = h.room, 0
    local ok, err = pcall(UI.WithLook, e, function()
        local pop, a = h.pop, h.arrow
        local shown = UI.DemoPopout(e)
        UI.FillDemo(pop, shown)
        if a then
            a.dir = dir
            a:Show()
            StyleArrow(a)
        end
        StyleFlyout(pop)
        for i = 1, #shown do StyleEntry(pop.items[i]) end
        local n = #shown
        while true do
            local plan = FlyoutPlan(pop, n, h.btn, a, dir)
            if across then
                wide = (plan.w + math.abs(plan.x or 0)) * scale
                if n <= 1 or iconW + wide <= colW then break end
            else
                used = (plan.h + math.abs(plan.y or 0)) * scale
                if n <= 1 or used <= h.room then break end
            end
            n = n - 1
        end
        for i = n + 1, #shown do pop.items[i]:Hide() end
        LayoutFlyout(pop, pop.items, n, h.btn, a, dir)
    end)
    h:SetScale(scale)
    if across then
        -- the icon and its row in the middle of the column, level with the drawer's middle
        local dx = 0
        b.Place(0)
        local left = b:GetLeft()
        if colR and left then
            local want = colR - colW + (colW - iconW - wide) / 2 + (dir == "left" and wide or 0)
            dx = want - left * b:GetEffectiveScale() / hs
        end
        b.Place(math.max(0, h.room / 2), dx)
    else
        -- (centered: the stack in the middle of the column too, edge's third value)
        local dx = 0
        if centered and colR then
            b.Place(0)
            local left = b:GetLeft()
            if left then dx = colR - colW + (colW - iconW) / 2 - left * b:GetEffectiveScale() / hs end
        end
        if dir == "up" then
            b.Place(math.max(0, (h.room + used) / 2), dx)   -- (the items above it)
        else
            b.Place(math.max(0, (h.room - used) / 2), dx)
        end
    end
    if b.dirTab then b.dirTab:Hide() end   -- (the popout shows its own)
    h.laid = h:GetParent():GetEffectiveScale()
    if not ok then Fail("options preview", err) end
end

-- Highlight: an empty button with the highlight next to one in stock.
UI.HEADERS.glow = function(f, width)
    if not f.samples then
        f.samples = {}
        local defs = { { "Empty", 3371, true }, { "In stock", 929, false } }
        for i, d in ipairs(defs) do
            local b = UI.SampleButton(f, 40, IconFor({ item = d[2] }))
            b.label = UI.SmallText(f, d[1])
            b.label:SetPoint("TOP", b, "BOTTOM", 0, -6)
            if d[3] then ShowGlow(b, true) end
            f.samples[i] = b
        end
        f.hint = UI.SmallText(f, "Buttons whose category is empty get this border. Changes show here straight away.")
    end
    local left = width / 2 - 70
    for i, b in ipairs(f.samples) do
        UI.StyleSample(b)
        BLIZZ_ART.Point(b, "TOPLEFT", f, "TOPLEFT", left + (i - 1) * 100, -20)
    end
    f.hint:ClearAllPoints()
    f.hint:SetPoint("TOP", f, "TOP", 0, -90)
    return 116
end

-- What a popout preview shows: button e's popout as it is now (its first
-- UI.DEMO_MAX items), or without one a made-up popout. Returns the list of
-- { icon, count, selected } and the button's icon.
UI.DEMO_MAX = 5
UI.DEMO_ITEMS = { 929, 1710, 3928 }   -- (healing potions)

function UI.DemoPopout(e)
    local list = e and flyoutItems[e.name]
    if e and type(list) == "table" and #list > 0 then
        local own = buttonEntry[e.name]
        local shown, icon = {}, nil
        if own then
            icon = own.macroIcon or ((e.kind == "spells" or own.spell == true) and SpellIcon(own.id) or IconFor({ item = own.id }))
        end
        for i = 1, math.min(#list, UI.DEMO_MAX) do
            local it = list[i]
            local isSpell = e.kind == "spells" or it.spell == true
            local count = (not isSpell) and CountOf(it.id) or nil
            local s = { icon = it.macroIcon or (isSpell and SpellIcon(it.id) or IconFor({ item = it.id })),
                count = (count and count > 1) and tostring(count) or "",
                selected = false }
            shown[i] = s
            if not icon then icon = s.icon end
        end
        return shown, icon
    end
    if e then   -- (nothing for its popout now: its own icon, so you still see size and spacing)
        local icon = UI.CategoryIcon(e)
        return { { icon = icon, count = "" }, { icon = icon, count = "" }, { icon = icon, count = "" } }, icon
    end
    local shown = {}
    for i, id in ipairs(UI.DEMO_ITEMS) do
        shown[i] = { icon = IconFor({ item = id }), count = i == 1 and "5" or "", selected = false }
    end
    return shown, shown[1].icon
end

-- A button with its tab and an open popout in the current look: on the Popout
-- page a made-up one with the global settings, under Per-Button Overrides the
-- picked button's with its own (see UI.DemoPopout).
UI.HEADERS.flyout = function(f, width) return UI.PopoutPreview(f, width, nil) end
UI.HEADERS.override = function(f, width) return UI.PopoutPreview(f, width, UI.EntryFor(f.previewKey or UI.popoutKey)) end

function UI.PopoutPreview(f, width, e)
    if not f.btn then
        f.btn = UI.SampleButton(f, 40, IconFor({ item = UI.DEMO_ITEMS[1] }))
        local a = ArrowFor(f.btn)
        if a then a:Show() end
        f.arrow = a
        local pop = CreateFrame("Frame", nil, f)
        pop.items = {}
        f.pop = pop
        f.hint = UI.SmallText(f, UI.FLYOUT_NOTE)
    end
    return UI.WithLook(e, UI.LayoutDemo, f, width, e)
end

-- fn(...), drawing popouts with button e's own size, spacing and hover color
function UI.WithLook(e, fn, ...)
    BLIZZ_ART.scaleFor, BLIZZ_ART.gapFor = PopoutSize(e), PopoutGap(e)
    BLIZZ_ART.hoverFor = e and ("entryHover_" .. e.key)
    local ok, r = pcall(fn, ...)
    BLIZZ_ART.scaleFor, BLIZZ_ART.gapFor, BLIZZ_ART.hoverFor = nil, nil, nil
    if not ok then error(r, 0) end
    return r
end

-- puts UI.DemoPopout's items into popout pop (made as needed)
function UI.FillDemo(pop, shown)
    for i, s in ipairs(shown) do
        local e = pop.items[i]
        if not e then
            e = ItemButton(pop)
            pop.items[i] = e
        end
        e.icon:SetTexture(s.icon)
        e.count:SetText(s.count)
        e.selected = s.selected
        e:Show()
    end
    for i = #shown + 1, #pop.items do pop.items[i]:Hide() end
end

function UI.LayoutDemo(f, width, entry)
    local shown, btnIcon = UI.DemoPopout(entry)
    UI.FillDemo(f.pop, shown)
    if f.btn.icon and btnIcon then f.btn.icon:SetTexture(btnIcon) end
    -- the sample is the size of your action buttons on screen (whatever the
    -- settings window's scale), so the indicator and items compare
    local px = PixelSize(f)
    local bw, bh = UI.ButtonSize()
    bw, bh = BarUnits(f, bw), BarUnits(f, bh)
    -- the hint at the bottom, under the sample button; a preview in a side
    -- column has it as a note across the bottom of the page instead (MakePanel),
    -- and one button's preview just says what it is
    local base = 12
    f.hint:ClearAllPoints()
    local own = f.key == "override"
    if not own and f:GetParent() and f:GetParent().noteBelow then
        f.hint:Hide()
    else
        if own then f.hint:SetText("Preview") end
        f.hint:SetWidth(width - 10)
        f.hint:SetPoint("BOTTOM", f, "BOTTOM", 0, 10)
        f.hint:Show()
        base = 10 + (f.hint:GetStringHeight() or 12) + (own and 5 or 12)
    end
    f.btn.want = bw
    UI.StyleSample(f.btn)
    BLIZZ_ART.Point(f.btn, "BOTTOMLEFT", f, "BOTTOMLEFT", Snap(f, (width - bw) / 2), Snap(f, base))
    if f.arrow then StyleArrow(f.arrow) end
    local pop = f.pop
    StyleFlyout(pop)
    for i = 1, #shown do StyleEntry(pop.items[i]) end
    LayoutFlyout(pop, pop.items, #shown, f.btn, f.arrow)   -- same layout as the real popup
    local extra = 0
    if BLIZZ_ART.PopupArt() then   -- the art reaches past the popup above and below
        local _, top, _, below = BLIZZ_ART.BarInsets(pop)
        extra = (top + 2 * below) * BLIZZ_ART.ArtScale(pop)
    end
    return base + bh + BLIZZ_ART.TabHeight() * px + 3 + pop:GetHeight() + extra + 16
end

-- The picked button's preview inside a page: its own holder, always UI.PREVIEW_H
-- high (a taller popout is shrunk to fit), so nothing moves while you change it.
UI.PREVIEW_H = 220
-- (height: another fixed height)
function UI.PreviewBox(holder, key, width, height)
    holder.fixedH, holder.noteBelow = height or UI.PREVIEW_H, true
    UI.ShowHeader(key, holder, width)
    return holder.fixedH
end

UI.headerFrames = {}   -- one per preview and width it is shown at (and host.slot, if it has one)

-- Shows the preview strip key in host. onResize(h) is called when a later
-- refresh changes its height (a bigger popup, say).
function UI.ShowHeader(key, host, width, onResize)
    width = math.floor(width or 500)
    local id = key .. ":" .. width .. (host.slot and (":" .. host.slot) or "")
    local f = UI.headerFrames[id]
    if not f then
        f = CreateFrame("Frame", nil, host)
        f.key, f.width = key, width
        UI.headerFrames[id] = f
    end
    f.onResize = onResize
    f.previewKey = host.previewKey   -- (the button it shows; nil: the one picked)
    f:SetParent(host)
    f:SetScale(1)   -- (measured at its real size; UI.FitHeader shrinks it)
    f:SetWidth(width)
    local ok, h = pcall(UI.HEADERS[key], f, width)
    if not ok then
        Fail("options preview", h)
        h = 1
    end
    f.h = h
    f:SetHeight(h)
    UI.FitHeader(f)
    f:Show()
    return h
end

-- A host with fixedH (our Blizzard pages) keeps its height: a preview taller
-- than that is shrunk to fit, centred, so changing a setting never moves the
-- settings below it. Other hosts take the preview at its own size.
function UI.FitHeader(f)
    local host = f:GetParent()
    local fixed = host and host.fixedH
    f:ClearAllPoints()
    if fixed then
        f:SetScale(math.min(1, fixed / math.max(1, f.h or 1)))
        f:SetPoint("TOP", host, "TOP", 0, 0)
    else
        f:SetScale(1)
        f:SetPoint("TOPLEFT", host, "TOPLEFT", 0, 0)
    end
end

-- Draws the icons on the Buttons page's rows that are on screen, and the popouts
-- under them; only button key's when given.
function UI.DrawIcons(key)
    for _, b in pairs(UI.rowIcons) do
        if not key or b.key == key then
            local p = b:GetParent()
            if p and p:IsVisible() then pcall(b.Update) end
        end
    end
end

-- All of them, once, however many changes ask for it in this frame.
function UI.QueueIcons()
    if UI.iconsQueued then return end
    if not (C_Timer and C_Timer.After) then return UI.DrawIcons() end
    UI.iconsQueued = true
    C_Timer.After(0, function()
        UI.iconsQueued = nil
        UI.DrawIcons()
    end)
end

-- The previews on screen, and the Buttons page's icons (key: just that button's).
RefreshHeaders = function(key)
    for _, f in pairs(UI.headerFrames) do
        if f:IsVisible() then
            f:SetScale(1)
            local ok, h = pcall(UI.HEADERS[f.key], f, f.width)
            local changed = ok and h ~= f.h
            if changed then
                f.h = h
                f:SetHeight(h)
            end
            UI.FitHeader(f)
            if changed and f.onResize then pcall(f.onResize, h) end
        end
    end
    if key then UI.DrawIcons(key) elseif next(UI.rowIcons) then UI.QueueIcons() end
end
