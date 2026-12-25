-- AutoMacros 1.16.1 for WoW Forever, Classic Era, TBC Anniversary, MoP Classic and
-- retail (Midnight); one addon for all of them, see the .toc's Interface line.
-- Keeps one macro per category pointed at the best matching item in your bags,
-- so the macro can be dragged onto any action bar. Macros are only rewritten
-- out of combat. There are no built-in item lists: items are sorted by what the
-- game says about them (Learning.lua) and the result is saved.
--
-- The addon is split over the files the .toc lists, loaded in that order. They
-- share one table (the addon's own, ns): a name set at a file's top level, like
-- `function Update()` or `MACROS = {}`, is seen by every file; `local` is for
-- what only one file or function uses. The game's own functions come from _G.
-- This file: shared data and helpers: spell and item lists, saved data, style
-- values, colours, the buttons (CATALOG), on/off per character, chat output.

local ADDON, ns = ...
-- every file shares the addon's own table: names set here are seen by the
-- other files, anything else (the game's API) comes from _G
if not getmetatable(ns) then setmetatable(ns, { __index = _G }) end
setfenv(1, ns)

-- The game's functions that hand back an object (C_ClassColor.GetClassColor
-- gives a color) look up its mixin by name in the calling code's environment
-- without falling back to _G: "unable to find mixin or metatable (ColorMixin)"
-- (0.104.1, Class color mode). So the game's mixins are copied in, once.
for name, value in pairs(_G) do
    if type(name) == "string" and type(value) == "table" and name:sub(-5) == "Mixin" then rawset(ns, name, value) end
end

DATA = {}   -- item lists of your own categories (/amac custom), set name -> { [id] = true }

function ToSet(list)
    local set = {}
    for _, id in ipairs(list) do set[id] = true end
    return set
end

HEARTHSTONE = 6948

-- Mage teleports and portals only one faction can learn, by spell ID (the same
-- IDs on every game; neutral cities such as Dalaran aren't listed). The other
-- faction's are never shown (FactionSpellOK).
FACTION_SPELLS = {
    -- Alliance: Stormwind, Ironforge, Darnassus, Exodar, Theramore, Shattrath,
    -- Tol Barad, Vale of Eternal Blossoms, Stormshield, Boralus (teleport, portal)
    [3561] = "Alliance", [10059] = "Alliance", [3562] = "Alliance", [11416] = "Alliance",
    [3565] = "Alliance", [11419] = "Alliance", [32271] = "Alliance", [32266] = "Alliance",
    [49359] = "Alliance", [49360] = "Alliance", [33690] = "Alliance", [33691] = "Alliance",
    [88342] = "Alliance", [88345] = "Alliance", [132621] = "Alliance", [132620] = "Alliance",
    [176248] = "Alliance", [176246] = "Alliance", [281403] = "Alliance", [281400] = "Alliance",
    -- Horde: Orgrimmar, Undercity, Thunder Bluff, Silvermoon, Stonard, Shattrath,
    -- Tol Barad, Vale of Eternal Blossoms, Warspear, Dazar'alor
    [3567] = "Horde", [11417] = "Horde", [3563] = "Horde", [11418] = "Horde",
    [3566] = "Horde", [11420] = "Horde", [32272] = "Horde", [32267] = "Horde",
    [49358] = "Horde", [49361] = "Horde", [35715] = "Horde", [35717] = "Horde",
    [88344] = "Horde", [88346] = "Horde", [132627] = "Horde", [132626] = "Horde",
    [176242] = "Horde", [176244] = "Horde", [281404] = "Horde", [281402] = "Horde",
}

-- False for a spell only the other faction can learn.
function FactionSpellOK(id)
    local side = FACTION_SPELLS[id]
    if not side then return true end
    local mine = UnitFactionGroup and UnitFactionGroup("player")
    if mine ~= "Alliance" and mine ~= "Horde" then return true end
    return side == mine
end
-- The spell and item ID lists that differ between games (TRAVEL_SPELLS,
-- PROFESSION_SPELLS, TRACKING_SPELLS, PORTAL_SPELLS, PET_SPELLS, ASPECT_SPELLS, BLESSING_SPELLS,
-- GREATER_BLESSINGS, SEAL_SPELLS, JUDGEMENT, SHIELD_SPELLS, SHIELD_REPLACED, CLASS_BUFF_SPELLS, GROUP_BUFFS, HS_RANK, CREATE_HS,
-- MANA_GEM_RANK, CONJURE_GEM, WATER_RANK, CONJURE_WATER, FOOD_RANK,
-- CONJURE_FOOD) are in Games\<game>\Lists.lua; only the running game's file
-- sets them (Game.lua).

-- What a button can make for you, and so makes when you carry none:
-- healthstones (Warlock), mana gems and conjured water and food (Mage).
-- rightClick: a right-click on the button always makes more.
MADE = {
    hpot = { rank = HS_RANK, spells = CREATE_HS },
    mpot = { rank = MANA_GEM_RANK, spells = CONJURE_GEM },
    water = WATER_RANK and { rank = WATER_RANK, spells = CONJURE_WATER, rightClick = true } or nil,
    food = FOOD_RANK and { rank = FOOD_RANK, spells = CONJURE_FOOD, rightClick = true } or nil,
}

QUESTION_MARK = 134400

-- this AutoMacros's version, from its .toc ("0.139.0"), or nil
function AddonVersion()
    local meta = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
    if not meta then return nil end
    local ok, v = pcall(meta, ADDON, "Version")
    return ok and type(v) == "string" and v ~= "" and v or nil
end

-- false for a "secret" value: retail (12.0+) may hand addons text or numbers
-- they can't read, compare or use as a table key (tooltip lines, in combat
-- say). Older clients have no such values.
function Readable(v)
    if issecretvalue and issecretvalue(v) then return false end
    return true
end

-- Shown text is written in US English; a British English (enGB) client gets
-- the British spelling instead.
function Loc(s)
    if type(s) == "string" and GetLocale and GetLocale() == "enGB" then
        s = s:gsub("([Cc])olor", "%1olour")
    end
    return s
end

function DB()
    _G.AutoMacrosDB = _G.AutoMacrosDB or {}   -- (the real global: the game saves it)
    return _G.AutoMacrosDB
end

-- (asked for many times an update: the text is only put together when the name changes)
function CharKey()
    local name, realm = UnitName("player") or "?", GetRealmName and GetRealmName() or "?"
    if name ~= charName or realm ~= charRealm then
        charName, charRealm, charKey = name, realm, name .. "-" .. realm
    end
    return charKey
end

-- What you picked in a flyout is remembered per character, since the shared
-- (general) macros show different items on every character.
function Picks()
    local db = DB()
    db.picks = db.picks or {}
    local key = CharKey()
    db.picks[key] = db.picks[key] or {}
    return db.picks[key]
end

-- Buttons you swap things with (CATALOG lastFirst): macro name -> { now, before },
-- what the button uses and what it used before that, which its popout lists first.
function LastUsed()
    local db = DB()
    if type(db.lastUsed) ~= "table" then db.lastUsed = {} end
    local key = CharKey()
    if type(db.lastUsed[key]) ~= "table" then db.lastUsed[key] = {} end
    return db.lastUsed[key]
end

-- The order of button m's popout, "first" being nearest the button: "best" (best
-- first), "worst" (best last), "low" / "high" (lowest / highest count first), "last"
-- (what it used before first) or "auto" (best first, smallest stack of equals first:
-- AutoOrder). Its own choice (Per-Button Overrides: db.popOrder[key]), else its
-- default (CATALOG lastFirst: the buttons you swap things with).
POP_ORDERS = { best = true, worst = true, low = true, high = true, last = true, auto = true }
function PopOrder(m)
    local t = DB().popOrder
    local own = type(t) == "table" and t[m.key] or nil
    local fits = (own ~= "low" and own ~= "high" or HasCounts(m)) and (own ~= "auto" or (m.set ~= nil and not m.order))
    if POP_ORDERS[own] and fits then return own end
    return m.lastFirst == true and "last" or "best"
end

function LastFirst(m)
    return PopOrder(m) == "last"
end

-- Does button m list items (with a count to sort by), not only spells?
function HasCounts(m)
    return m.kind ~= "spells" and m.kind ~= "collection" and m.kind ~= "icons"
end

-- Weapon Swap and Raid Marker have an order of their own.
function HasOrder(m)
    return m.kind ~= "weapons" and m.kind ~= "icons" and m.kind ~= "travel"
end

-- The macro slot each button's macro was last found at, per character (macro
-- name -> index). Wiped after a macro is deleted, as the slots after it move up.
function MacroSlots()
    local db = DB()
    if type(db.idx) ~= "table" then db.idx = {} end
    local key = CharKey()
    if type(db.idx[key]) ~= "table" then db.idx[key] = {} end
    return db.idx[key]
end

-- Which buttons are on, per character (button key -> true / false; nil = not
-- set yet, see Enabled). Before 0.89.0 it was one list for the whole account
-- (db.enabled): the first time this runs it is copied to every character the
-- addon knows (from idx and picks), then dropped.
function OnOff()
    local db = DB()
    if type(db.enabledBy) ~= "table" then db.enabledBy = {} end
    if type(db.enabled) == "table" then
        local chars = { [CharKey()] = true }
        for _, t in ipairs({ db.idx, db.picks }) do
            if type(t) == "table" then for k in pairs(t) do chars[k] = true end end
        end
        for k in pairs(chars) do
            if type(db.enabledBy[k]) ~= "table" then
                local copy = {}
                for key, v in pairs(db.enabled) do copy[key] = v end
                db.enabledBy[k] = copy
            end
        end
        db.enabled = nil
    end
    local key = CharKey()
    if type(db.enabledBy[key]) ~= "table" then db.enabledBy[key] = {} end
    return db.enabledBy[key]
end

-- ---------------------------------------------------------------------------
-- Saved data. AutoMacrosDB is the saved-variables table. The game fills it in
-- after this file has run, so it is always read through DB() and never kept in
-- a local. Layout:
--   schema            data version (see Init)
--   sessions          how many times this data has been loaded (/amac status)
--   style             look and feel, shared by all characters (only changed values)
--   idx / picks       macro slot and flyout choice, per character
--   enabledBy         which categories are on, per character (was enabled, account-wide)
--   custom            your own categories
--   learned           items sorted into categories, by the addon or by hand
--   recipes           per character: what its known recipes make and need (UI.ScanRecipes)
--   ignored           consumables checked and found to belong nowhere (see LearnNew)
--   glow, noFlyout, stockTooltip, showNames, quiet, noEmptyMsg   on/off options
--   noComboFallback   Food / Water do not borrow Food & Drink items when out (0.136.0)
-- ---------------------------------------------------------------------------
SCHEMA = 2
CLASSIFIER = 46 -- (46: Forever's Morning Glory Dew listed as water; 45: energy and focus items on Restore Power; 44: Stratholme Holy Water; 43: Forever's mage imbue scrolls; 40 to 42: the built-in LISTED_ITEMS; 39: gear that begins a quest; 38: gear with a Use effect; 37: every usable quest item on Quest Item only; 34: more quest items; 33: the Off-hand button; 32: held off hands with a Use effect; 31: words in the client's language; 30: sleeping bags on Camping; 29: Forever's camping items; 28: the built-in quest item lists; 27: items that steal life; 26: items that begin a quest; 25: fishing lures; 23 was a build never released, skipped so its saved results are redone) raise when the learning rules change, so items are checked again

STYLE_DEFAULTS = {
    glowColor = { 1, 0.15, 0.15, 1 }, glowThickness = 3, glowTexture = "solid",
    glowPulse = true, glowSpeed = 0.7,
    tabColor = { 1, 0.82, 0, 0.95 },
    tabWidth = 18, tabHeight = 3, tabTexture = "solid",
    flyoutArt = true,   -- the popup's background: Blizzard's action bar art
    entrySpacing = 2, itemScale = 100,   -- itemScale: Item size in percent, like Edit Mode's Icon Size
    selectedSize = 2, selectedColor = { 1, 0.82, 0, 1 },
    -- entryHover (the hover color) follows your action bars: set below EUIButtonLook
    closeDelay = 0.3,
    tooltipColor = { 1, 0.3, 0.3, 1 },
    euiSkin = true,
    duiSkin = true,   -- DaylightUI's button look on the popout (1.5.0)
}

-- A button's own hover color (Per-Button Overrides) is the style key
-- "entryHover_<button key>": mode "global" (until set) = the global Hover color.
function OwnHoverKey(key)
    return type(key) == "string" and key:find("^entryHover_") ~= nil
end

function Style(key)
    local s = DB().style
    local v
    if type(s) == "table" then v = s[key] end   -- (a false value must survive, so no "and/or" here)
    if v == nil and OwnHoverKey(key) then return StyleColor("entryHover") end   -- (none of its own yet)
    if v == nil then v = STYLE_DEFAULTS[key] end
    if type(v) == "function" then v = v() end   -- a default worked out when asked (entryHover)
    return v
end

-- EllesmereUI styling. skin is the table EllesmereUI hands to RegisterSkin; it
-- stays nil when EllesmereUI is not installed or skinning is off for this addon.
-- (skin)
-- (ApplyStyle: defined with the flyout code)

function SkinActive()
    return skin ~= nil and Style("euiSkin") ~= false
end

-- EllesmereUI's accent colour: its custom or class colour, whichever is chosen
-- in its Global Settings. nil when EllesmereUI is not loaded. The skin hands it
-- over when skinning is on; otherwise it is read from EllesmereUI directly.
function EUIAccent()
    if skin and skin.GetAccentColor then
        local ok, r, g, b = pcall(skin.GetAccentColor)
        if ok and type(r) == "number" and type(g) == "number" and type(b) == "number" then return r, g, b end
    end
    local c = EllesmereUI and EllesmereUI.ELLESMERE_GREEN
    if type(c) == "table" and type(c.r) == "number" and type(c.g) == "number" and type(c.b) == "number" then
        return c.r, c.g, c.b
    end
    -- without EllesmereUI: DaylightUI's accent (its public API), read each time
    local API = DaylightUI and DaylightUI.API
    if type(API) == "table" and API.major == 1 and API.Accent then
        local ok, r, g, b = pcall(API.Accent)
        if ok and type(r) == "number" and type(g) == "number" and type(b) == "number" then return r, g, b end
    end
    return nil
end

-- Whose accent the "accent" color mode uses, for its label.
function AccentLabel()
    if EllesmereUI then return "EllesmereUI accent" end
    if DaylightUI and DaylightUI.API then return "DaylightUI accent" end
    return "Accent"
end

function AccentRGB()
    local r, g, b = EUIAccent()
    if r then return r, g, b end
    return 1, 0.82, 0
end

-- a style setting's built-in value
function StyleDefault(key)
    local v = STYLE_DEFAULTS[key]
    if type(v) == "function" then v = v() end
    return v
end

-- Every colour setting has a mode, saved as style[<key>Mode]:
--   default  the built-in colour (STYLE_DEFAULTS)
--   accent   EllesmereUI's accent colour (falls back to default without it)
--   custom   picked by hand, saved as style[<key>]
--   class    the logged-in character's class color
-- Opacity is shared by all of them and comes from style[<key>] or the default.
COLOR_MODES = {
    { key = "default", label = "Default" },
    { key = "accent", label = "EllesmereUI accent" },
    { key = "custom", label = "Custom" },
    { key = "class", label = "Class" },
}

function ColorMode(key)
    local s = DB().style
    local m = type(s) == "table" and s[key .. "Mode"] or nil
    -- EllesmereUI accent without EllesmereUI: drawn as Default, so it reads
    -- Default too (the dropdown has no accent choice then, and showed nothing);
    -- the saved choice stays for when EllesmereUI is back
    if m == "accent" and not EUIAccent() then return "default" end
    if m then return m end
    if OwnHoverKey(key) then return "global" end   -- (a button's own hover: the global one until set)
    if type(s) == "table" and s[key] ~= nil then return "custom" end   -- picked before modes existed
    return "default"
end

function ColorModeChoices(key)
    local list = {}
    if OwnHoverKey(key) then list[1] = { key = "global", label = "Global" } end
    for _, m in ipairs(COLOR_MODES) do
        if m.key == "accent" then
            if EUIAccent() then list[#list + 1] = { key = "accent", label = AccentLabel() } end
        else
            list[#list + 1] = m
        end
    end
    return list
end

-- the colour actually drawn for a colour setting, as { r, g, b, a }
function StyleColor(key)
    local mode = ColorMode(key)
    if mode == "global" then return StyleColor("entryHover") end
    local c = Style(key)
    if mode == "accent" then
        local r, g, b = EUIAccent()
        if r then return { r, g, b, c[4] or 1 } end
    elseif mode == "class" then
        local _, class = UnitClass("player")
        local cc
        if class and C_ClassColor and C_ClassColor.GetClassColor then
            local ok, r = pcall(C_ClassColor.GetClassColor, class)
            if ok then cc = r end
        end
        cc = cc or (class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class])
        if cc then return { cc.r, cc.g, cc.b, c[4] or 1 } end
    end
    if mode ~= "custom" then
        local d = STYLE_DEFAULTS[key] or (OwnHoverKey(key) and STYLE_DEFAULTS.entryHover)
        if type(d) == "function" then d = d() end   -- worked out when asked (entryHover)
        return { d[1], d[2], d[3], c[4] or d[4] or 1 }
    end
    return c
end

-- A colour setting's mode (Default / Accent / Class / Custom / Global) picked:
-- its opacity goes back to full (Lewis: an opacity lowered for one mode carried
-- over to the others, which all share the one saved alpha).
function SetColorMode(key, mode)
    local s = DB().style
    local c = type(s) == "table" and s[key]
    if type(c) == "table" then
        s[key] = { c[1], c[2], c[3], 1 }
    end
    SetStyle(key .. "Mode", mode)
end

function SetStyle(key, value)
    local db = DB()
    if type(db.style) ~= "table" then db.style = {} end
    if type(value) == "table" then value = { value[1], value[2], value[3], value[4] } end
    db.style[key] = value
    if ApplyStyle then ApplyStyle() end
end

-- Saves the mode a colour has now, so that saving its value (opacity, say)
-- does not turn it into a custom colour.
function PinMode(key)
    local s = DB().style
    if type(s) ~= "table" or s[key .. "Mode"] == nil then SetStyle(key .. "Mode", ColorMode(key)) end
end

-- Saves a picked colour. It becomes the custom colour, unless only the opacity
-- changed (or a picker was cancelled), which keeps the mode as it was.
function SetColor(key, r, g, b, a)
    PinMode(key)
    local c = Style(key)
    local same = math.abs(c[1] - r) < 0.002 and math.abs(c[2] - g) < 0.002 and math.abs(c[3] - b) < 0.002
    SetStyle(key, { r, g, b, a or c[4] or 1 })
    if not same then SetStyle(key .. "Mode", "custom") end
end

function ResetStyle()
    DB().style = nil
    if ApplyStyle then ApplyStyle() end
end

-- Textures for borders and tabs. "solid" is a plain colour; the others are
-- picture files tinted with the colour. LibSharedMedia status bars are offered
-- too when that library is loaded.
TEXTURES = {
    { key = "solid", label = Loc("Solid color") },
    { key = "glow", label = "Soft glow", glow = true },   -- drawn by StyleGlow (Blizzard's item-border glow)
    { key = "bar", label = "Status bar", path = "Interface\\TargetingFrame\\UI-StatusBar" },
}

-- forGlow: the highlight's choices, solid or soft glow (a picture border makes
-- no sense there); otherwise the flyout indicator's, every texture but the glow
function TextureChoices(forGlow)
    if forGlow then return { TEXTURES[1], TEXTURES[2] } end
    local list = {}
    for _, t in ipairs(TEXTURES) do
        if not t.glow then list[#list + 1] = t end
    end
    local LSM = LibStub and LibStub("LibSharedMedia-3.0", true)
    if LSM and LSM.HashTable then
        local ok, tbl = pcall(LSM.HashTable, LSM, "statusbar")
        if ok and type(tbl) == "table" then
            local names = {}
            for n in pairs(tbl) do names[#names + 1] = n end
            table.sort(names)
            for _, n in ipairs(names) do list[#list + 1] = { key = "lsm:" .. n, label = n, path = tbl[n] } end
        end
    end
    return list
end

function TextureInfo(key)
    for _, t in ipairs(TEXTURES) do
        if t.key == key then return t end
    end
    local name = type(key) == "string" and key:match("^lsm:(.+)$")
    if name then
        local LSM = LibStub and LibStub("LibSharedMedia-3.0", true)
        if LSM and LSM.Fetch then
            local ok, path = pcall(LSM.Fetch, LSM, "statusbar", name, true)
            if ok and path then return { key = key, path = path } end
        end
    end
    return TEXTURES[1]
end

function Paint(tex, key, c)
    local info = TextureInfo(key)
    c = c or { 1, 1, 1, 1 }
    if info.path and not info.glow then
        pcall(tex.SetTexture, tex, info.path)
        pcall(tex.SetVertexColor, tex, c[1], c[2], c[3], c[4] or 1)
    else
        pcall(tex.SetVertexColor, tex, 1, 1, 1, 1)
        tex:SetColorTexture(c[1], c[2], c[3], c[4] or 1)
    end
end

-- four textures drawn as a rectangle border just inside a frame
function MakeEdges(frame, layer)
    local e = {}
    for i = 1, 4 do e[i] = frame:CreateTexture(nil, layer or "OVERLAY") end
    return e
end

-- One physical screen pixel in frame's own units. Sizes the player sets as
-- pixels (borders, spacing, the flyout indicator) go through this, so a 1 is
-- exactly one pixel whatever the UI scale.
function PixelSize(frame)
    local h
    if GetPhysicalScreenSize then
        local ok, _, ph = pcall(GetPhysicalScreenSize)
        if ok then h = ph end
    end
    if type(h) ~= "number" or h <= 0 then return 1 end
    local s = frame and frame.GetEffectiveScale and frame:GetEffectiveScale() or 1
    if type(s) ~= "number" or s <= 0 then s = 1 end
    return 768 / h / s
end

-- v (in frame's units) rounded to whole screen pixels
function Snap(frame, v)
    local px = PixelSize(frame)
    return math.floor(v / px + 0.5) * px
end

-- v in UI units (the units EllesmereUI's Icon Size and the action bars use),
-- in frame's own units and on whole pixels. Sizes that go with the button (item
-- size, indicator width) use these; thicknesses are screen pixels.
function BarUnits(frame, v)
    local s = frame and frame.GetEffectiveScale and frame:GetEffectiveScale() or 1
    local u = UIParent and UIParent:GetEffectiveScale() or 1
    if type(s) ~= "number" or s <= 0 then s = 1 end
    return Snap(frame, v * u / s)
end

-- the four edge textures as a border t screen pixels thick
function PlaceEdges(e, frame, t)
    if not t or t <= 0 then
        for i = 1, 4 do e[i]:Hide() end
        return
    end
    t = t * PixelSize(frame)
    for i = 1, 4 do e[i]:ClearAllPoints(); e[i]:Show() end
    e[1]:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
    e[1]:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
    e[1]:SetHeight(t)
    e[2]:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)
    e[2]:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
    e[2]:SetHeight(t)
    e[3]:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -t)
    e[3]:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, t)
    e[3]:SetWidth(t)
    e[4]:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, -t)
    e[4]:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, t)
    e[4]:SetWidth(t)
end

-- Items sorted into categories: db.learned (see "Learning new items" below),
-- plus DATA for your own categories.
learnedIdx = {}   -- set name -> { [itemID] = true }

-- ---- the one Buffs button ----
-- Per character (db.oneBuff[char]): one Buffs button instead of the stat,
-- armor, resistance and other-buff buttons. It takes the stats the character
-- chose (db.buffStats[char] = { intellect = true, ... }), else its class's.
BUFF_STATS = { "agility", "intellect", "spirit", "stamina", "strength" }
CLASS_BUFF_STATS = {
    MAGE = { "intellect", "spirit", "stamina" },
    WARLOCK = { "intellect", "spirit", "stamina" },
    PRIEST = { "intellect", "spirit", "stamina" },
    WARRIOR = { "strength", "agility", "stamina" },
    ROGUE = { "strength", "agility", "stamina" },
    HUNTER = { "agility", "intellect", "stamina" },
    PALADIN = BUFF_STATS, SHAMAN = BUFF_STATS, DRUID = BUFF_STATS,   -- (either kind)
    DEATHKNIGHT = { "strength", "stamina" },
    DEMONHUNTER = { "agility", "stamina" },
    MONK = { "agility", "stamina" },
    EVOKER = { "intellect", "stamina" },
}

function OneBuff()
    local t = DB().oneBuff
    return type(t) == "table" and t[CharKey()] == true
end

-- One Food & Drink button for food, water and both (db.comboFood): Food and
-- Water are then hidden and off, and Food & Drink takes all three (CombinedFood).
function ComboFood()
    return DB().comboFood == true
end

-- Every kind of buff the Buffs button can take, in the order of its
-- checkboxes (a part p is the set buff_<p>, and the separate button with that
-- part). Besides its stats, every class starts with armor, resistance, haste
-- and other buffs; spell power only the classes that cast (SPELL_CLASSES).
BUFF_PARTS = { "agility", "intellect", "spirit", "stamina", "strength",
    "armor", "resistance", "haste", "spellpower", "other" }
SPELL_CLASSES = { MAGE = true, WARLOCK = true, PRIEST = true, PALADIN = true, SHAMAN = true,
    DRUID = true, EVOKER = true }

-- the parts the Buffs button takes for this character: { part = true }. The
-- class's start, then what this character ticked or unticked
-- (db.buffStats[char][part] = true / false).
function BuffParts(defaults)   -- (defaults: without your own choices)
    local _, class = UnitClass("player")
    local out = {}
    for _, s in ipairs(CLASS_BUFF_STATS[class] or BUFF_STATS) do out[s] = true end
    out.armor, out.resistance, out.haste, out.other = true, true, true, true
    if SPELL_CLASSES[class] then out.spellpower = true end
    local t = DB().buffStats
    local mine = type(t) == "table" and t[CharKey()]
    if type(mine) == "table" and not defaults then
        for part, on in pairs(mine) do out[part] = on and true or nil end
    end
    return out
end

-- not offered while the other kind of buff button is in use
function HiddenButton(e)
    if e.retired then return true end
    if e.needs and not e.needs() then return true end   -- (World Marker, Ping: only where the game has them)
    if e.buffPart then return OneBuff() end
    if e.oneBuff then return not OneBuff() end
    if (e.key == "food" or e.key == "water") and ComboFood() then return true end
    return false
end

-- Whether a quest is in your quest log (nil when the game can't say).
function OnQuest(questID)
    if C_QuestLog and C_QuestLog.IsOnQuest then
        local ok, on = pcall(C_QuestLog.IsOnQuest, questID)
        if ok then return on and true or false end
    end
    if GetQuestLogIndexByID then
        local ok, index = pcall(GetQuestLogIndexByID, questID)
        if ok then return (tonumber(index) or 0) > 0 end
    end
end

-- Items on the built-in quest list (Games\<game>\Lists.lua) that name their
-- quest: off the Quest Item button while that quest isn't in your log. An item
-- you put there by hand stays.
function QuestItemOff(id)
    local quest = QUEST_ITEMS and QUEST_ITEMS[id]
    if type(quest) ~= "number" then return false end
    local rec = type(DB().learned) == "table" and DB().learned[id]
    if type(rec) == "table" and rec.how == "manual" then return false end
    return OnQuest(quest) == false
end

-- The quest the item in a bag slot begins (nil: none, or the game can't say),
-- and whether you have taken or done it already.
starterQuests = {}   -- quest ID -> true, for QuestItemsChanged
function QuestFromSlot(loc)
    if not loc then return nil end
    local quest, active
    if C_Container and C_Container.GetContainerItemQuestInfo then
        local ok, info = pcall(C_Container.GetContainerItemQuestInfo, loc[1], loc[2])
        if ok and type(info) == "table" then quest, active = info.questID, info.isActive end
    elseif GetContainerItemQuestInfo then
        local ok, _, q, a = pcall(GetContainerItemQuestInfo, loc[1], loc[2])
        if ok then quest, active = q, a end
    end
    if type(quest) ~= "number" or quest == 0 then return nil end
    starterQuests[quest] = true
    local flagged = (C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted) or IsQuestFlaggedCompleted
    local okF, done = false, false
    if flagged then okF, done = pcall(flagged, quest) end
    return quest, (active or OnQuest(quest) or (okF and done)) and true or false
end

-- The state of those quests, and of the ones your items begin, so a quest log
-- update only redoes the buttons when one of them was taken or finished.
questSeen = {}   -- quest ID -> whether it was in your log at the last look
function QuestItemsChanged()
    local changed = false
    local function look(quest)
        local on = tostring(OnQuest(quest))
        if questSeen[quest] ~= on then questSeen[quest] = on; changed = true end
    end
    for _, quest in pairs(QUEST_ITEMS or {}) do
        if type(quest) == "number" then look(quest) end
    end
    for quest in pairs(starterQuests) do look(quest) end
    return changed
end

function InSet(setName, id)
    if setName == "quest" and QuestItemOff(id) then return false end
    if setName == "buff_class" then   -- the Buffs button: every part this character takes
        for part in pairs(BuffParts()) do
            if InSet("buff_" .. part, id) then return true end
        end
        return false
    end
    local set = DATA[setName]
    if set and set[id] then return true end
    local made = MADE[setName]   -- healthstones and mana gems, whatever learning made of them
    if made and made.rank[id] then return true end
    local l = learnedIdx[setName]
    return l ~= nil and l[id] == true
end

-- An item put on a button by hand (/amac assign, or Shift+dropping it on the
-- button): a manual learned record, which the rules never change (not after a
-- patch either). /amac unassign takes it off again.
function AssignItem(id, e)
    local db = DB()
    if type(db.learned) ~= "table" then db.learned = {} end
    local rec = db.learned[id]
    if type(rec) ~= "table" or rec.how ~= "manual" then rec = { sets = {}, how = "manual" } end
    local have = false
    for _, s in ipairs(rec.sets) do if s == e.set then have = true end end
    if not have then rec.sets[#rec.sets + 1] = e.set end
    db.learned[id] = rec
    if type(db.ignored) == "table" then db.ignored[id] = nil end
    RebuildLearned()
    if Schedule then Schedule("item assigned") end   -- (the button picks it up)
end

learnedStale = true   -- the index no longer matches db.learned (UpdateCore rebuilds it then)
function RebuildLearned()
    learnedStale = false
    for k in pairs(learnedIdx) do learnedIdx[k] = nil end
    local learned = DB().learned
    if type(learned) ~= "table" then return end
    for id, rec in pairs(learned) do
        if type(rec) == "table" and type(rec.sets) == "table" then
            -- an item on both Food and Water (sorted by hand, or saved before
            -- 0.136.0) restores health and mana: it is Food & Drink's
            local food, water = false, false
            for _, s in ipairs(rec.sets) do
                if s == "food" then food = true elseif s == "water" then water = true end
            end
            for _, s in ipairs(rec.sets) do
                if food and water and (s == "food" or s == "water") then s = "combo" end
                learnedIdx[s] = learnedIdx[s] or {}
                learnedIdx[s][id] = true
            end
        end
    end
end

-- Every button the addon can make. A button only exists once its category is
-- switched on (/amac add <key>, the settings, or by itself the first time you
-- carry its items: see Enabled and AutoEnable).
--   scope "character": goes in the character-specific macro tab (class buttons)
--   scope "general":   goes in the general macro tab, shared by all characters
--                      (the addon rewrites it for whoever is logged in)
--   name:   the id used in saved data; title / empty: the macro name when it has
--           an item / when it is empty (16 characters at most)
--   placeholder: the icon shown when nothing is in your bags, { item = <itemID> }
--           for an item's icon or { icon = <iconFileID> } (1339440 is a red X)
CATALOG = {
    -- Anything that restores health / mana: potions, healthstones, mana gems,
    -- runes, Whipper Root Tuber, ... (Rejuvenation Potions are on both). A
    -- Warlock / Mage who carries no healthstone / mana gem makes one (see MADE).
    -- Were Health Potion + Healthstone and Mana Potion until 0.95.0: the potion
    -- macros carry on (renamed), the Healthstone one is deleted.
    { key = "healthpot", alias = "healthstone", name = "AM_HealthPot", title = "Restore Health", empty = "No Health Items",
      label = "health potions or stones", set = "hpot", oldNames = { "Health Potion", "No Health Potion" },
      default = true, placeholder = { item = 3371 } },   -- Empty Vial
    { key = "manapot", name = "AM_ManaPot", title = "Restore Mana", empty = "No Mana Items",
      label = "mana potions or gems", set = "mpot", oldNames = { "Mana Potion", "No Mana Potion" },
      default = true, placeholder = { item = 3371 } },
    { key = "food", name = "AM_Food", title = "Food", empty = "No Food", label = "food", set = "food", default = true,
      placeholder = { item = 4540 } },   -- Tough Hunk of Bread
    { key = "water", name = "AM_Water", title = "Water", empty = "No Water", label = "water", set = "water", default = true,
      placeholder = { item = 159 } },    -- Refreshing Spring Water
    -- food and drink in one, restores health and mana while you sit (Enriched
    -- Manna Biscuit, ...): its own button, never on Food or Water, except that
    -- when you carry no food (water) those buttons use it instead (the fallback,
    -- on unless noComboFallback; see UpdateCore). Since 0.136.0.
    { key = "combo", name = "AM_Combo", title = "Food & Drink", empty = "No Food & Drink", label = "food & drink",
      set = "combo", default = true, placeholder = { item = 13724 } },   -- Enriched Manna Biscuit
    { key = "comprehend", name = "AM_Scroll", title = "Comprehend", empty = "Comprehend", label = "scrolls",
      special = "scroll", class = "MAGE", scope = "character", default = true },
    -- spells: after the bandages, for whoever knows them (Undead: Cannibalize;
    -- Troll: Rapid Regeneration, by name: its ID isn't known here).
    -- cooldownSwap: while the picked spell cools down the button uses your best
    -- bandage, and goes back to the spell once it is ready (CooldownSwap, Update.lua)
    { key = "bandage", name = "AM_Bandage", title = "Bandage", empty = "No Bandage", label = "bandages",
      set = "bandage", spells = { 20577 }, spellNames = { "Rapid Regeneration" }, cooldownSwap = true,
      placeholder = { item = 1251 } },
    -- Anything whose "Use:" cures or removes a debuff: poison, disease, bleeding,
    -- curse, magic, stuns and snares. Potions, First Aid's Anti-Venom, poultices
    -- and tourniquets (Forever), quest rewards like Jungle Remedy. Was the
    -- Anti-Venom button (same macro, renamed; 0.97.0 briefly had separate
    -- disease and bleed buttons too).
    { key = "cure", alias = "antivenom", name = "AM_AntiVenom", title = "Debuff Cure", empty = "No Debuff Cure",
      label = "debuff cures", set = "cure",
      oldNames = { "Anti-Venom", "No Anti-Venom", "Disease Cure", "No Disease Cure", "Bleed Cure", "No Bleed Cure" },
      placeholder = { item = 9030 } },   -- Restorative Potion
    -- One button per buff, whatever the item is (elixir, scroll, potion, Juju,
    -- E'ko, Blasted Lands quest rewards, ...). Until 0.92.0 scrolls and elixirs
    -- had a button each; the elixir buttons' macros carry on as these (same
    -- saved name, renamed: oldNames), the scroll buttons' are deleted (see
    -- UI.MergeBuffButtons).
    -- buffPart: hidden while the character uses the one Buffs button instead
    -- (OneBuff, see below); part: its checkbox there (BUFF_PARTS, set buff_<part>)
    { key = "agility", alias = "agielixir", name = "AM_ElxAgi", title = "Agility Buff", empty = "No Agi Buff",
      label = "agility buffs", set = "buff_agility", oldNames = { "Agility Elixir", "No Agi Elixir" },
      buffPart = true, part = "agility", placeholder = { item = 2457 } },
    { key = "intellect", alias = "intelixir", name = "AM_ElxInt", title = "Intellect Buff", empty = "No Int Buff",
      label = "intellect buffs", set = "buff_intellect", oldNames = { "Intellect Elixir", "No Int Elixir" },
      buffPart = true, part = "intellect", placeholder = { item = 3383 } },
    { key = "stamina", alias = "staelixir", name = "AM_ElxSta", title = "Stamina Buff", empty = "No Sta Buff",
      label = "stamina buffs", set = "buff_stamina", oldNames = { "Stamina Elixir", "No Sta Elixir" },
      buffPart = true, part = "stamina", placeholder = { item = 13453 } },
    { key = "strength", alias = "strelixir", name = "AM_ElxStr", title = "Strength Buff", empty = "No Str Buff",
      label = "strength buffs", set = "buff_strength", oldNames = { "Strength Elixir", "No Str Elixir" },
      buffPart = true, part = "strength", placeholder = { item = 2454 } },
    { key = "spirit", name = "AM_Spirit", title = "Spirit Buff", empty = "No Spirit Buff", label = "spirit buffs",
      set = "buff_spirit", buffPart = true, part = "spirit", placeholder = { item = 1181 } },   -- Scroll of Spirit
    -- raises Armor or Defense (Scroll of Protection, Elixirs of Defense). Was
    -- "Protection" in 0.92.0, with the resistance items in it too.
    { key = "armor", alias = "protection", name = "AM_Protection", title = "Armor Buff", empty = "No Armor Buff",
      label = "armor buffs", set = "buff_armor", oldNames = { "Protection", "No Protection" },
      buffPart = true, part = "armor", placeholder = { item = 3013 } },   -- Scroll of Protection
    -- raises a resistance, or absorbs one school's damage (the Fire, Frost,
    -- Nature, Shadow, Arcane and Holy Protection Potions)
    { key = "resistance", name = "AM_Resist", title = "Resistance", empty = "No Resistance",
      label = "resistance", set = "buff_resistance", buffPart = true, part = "resistance",
      placeholder = { item = 6049 } },   -- Fire Protection Potion
    -- raises spell damage or healing (Greater Arcane Elixir, Shadow Power,
    -- Firepower), and haste (attack or casting speed): own buttons since
    -- 0.139.0, they were Other Buffs before
    { key = "spellpower", name = "AM_SpellPower", title = "Spell Power", empty = "No Spell Power",
      label = "spell power buffs", set = "buff_spellpower", buffPart = true, part = "spellpower",
      placeholder = { item = 13454 } },   -- Greater Arcane Elixir
    { key = "haste", name = "AM_Haste", title = "Haste Buff", empty = "No Haste Buff", label = "haste buffs",
      set = "buff_haste", buffPart = true, part = "haste", placeholder = { item = 2459 } },   -- Swiftness Potion
    -- movement, immunity and escapes (Swiftness, Free Action, invisibility, water
    -- breathing): not a buff kind, so never on the one Buffs button
    { key = "utility", name = "AM_Utility", title = "Utility Buff", empty = "No Utility Buff",
      label = "utility buffs", set = "buff_utility", placeholder = { item = 5634 } },   -- Free Action Potion
    -- opens with a right-click: clams, crates, unlocked boxes, and locked ones you
    -- can open (Pick Lock, skeleton keys: OpenableList). (Macro names stop at 16
    -- letters: "No Openable Items" would not fit.)
    { key = "openable", name = "AM_Openable", title = "Openable Items", empty = "No Openables",
      label = "openable items", set = "openable", placeholder = { item = 5523 } },   -- Small Barnacled Clam
    -- Forever's camp features: campfire kits and what goes round the fire (First
    -- Aid Kit, Lodestone, Fish Bowl, Mana Well, Faction Banner, ...); Classify
    -- knows them by "camping features" / "camp features" in their tooltip
    { key = "camping", name = "AM_Camping", title = "Camping", empty = "No Camp Items",
      label = "camping items", set = "camping", placeholder = { item = 279968 } },   -- First Aid Kit (Forever)
    -- puts your fishing pole on, and the weapons you wore back on the next click
    -- (FishBody); the popout also has your lures and fishing items (FishingList).
    -- Character tab: the weapons in its text are this character's.
    { key = "fishing", name = "AM_Fishing", title = "Fishing", empty = "No Fishing Pole", label = "fishing poles",
      kind = "fishing", scope = "character", placeholder = { item = 6256 } },   -- Fishing Pole
    -- the trinket worn in slot 13 / 14: used by a click; the popout has every
    -- trinket you carry, a click wears it in that slot (TrinketList, TrinketBody)
    { key = "trinket1", lastFirst = true, name = "AM_Trinket1", title = "Trinket 1", empty = "No Trinket 1", label = "trinkets",
      kind = "trinket", slot = 13, scope = "character", placeholder = { item = 11122 } },   -- Carrot on a Stick
    { key = "trinket2", lastFirst = true, name = "AM_Trinket2", title = "Trinket 2", empty = "No Trinket 2", label = "trinkets",
      kind = "trinket", slot = 14, scope = "character", placeholder = { item = 11122 } },
    -- every off hand with a Use effect, whatever it does (Classify); each is
    -- also on the button its effect fits. Character tab: the macro may name your
    -- one-hander (OffHandLines)
    { key = "offhand", name = "AM_OffHand", title = "Off-hand", empty = "No Off-hand", label = "usable off-hand items",
      set = "offhand", scope = "character", placeholder = { item = 4984 } },   -- Skull of Impending Doom
    -- two-hander <-> one-hander and shield (or other off hand), the sets learned
    -- from what you wear (WeaponRecord, SwapBody); works in combat
    { key = "weaponswap", name = "AM_WeaponSwap", title = "Weapon Swap", empty = "No Weapon Swap", label = "weapon sets",
      kind = "weapons", scope = "character", placeholder = { item = 12784 },   -- Arcanite Reaper
      emptyText = "Weapon Swap: wear your two-hander once, and your one-hander and shield once, and the button learns them." },
    -- swaps the main hand between the two weapons you held last, off hand left
    -- alone; the popout has the others. Works in combat (MainHandButton)
    { key = "mainhand", lastFirst = true, name = "AM_MainHand", title = "Main Hand", empty = "No Main Hand", label = "main-hand weapons",
      kind = "mainhand", slot = 16, scope = "character", placeholder = { item = 2092 } },   -- Worn Dagger
    -- the same for the ranged slot, where the game has one (RANGED_SLOT): a Hunter's
    -- spare for Nefarian's class call, a caster's wands, thrown weapons, relics
    { key = "ranged", lastFirst = true, name = "AM_Ranged", title = "Ranged Weapon", empty = "No Ranged Weapon", label = "ranged weapons",
      kind = "mainhand", slot = 18, scope = "character",
      needs = function() return RANGED_SLOT == true end, placeholder = { item = 2504 } },   -- Worn Shortbow
    -- used on an enemy: nets, glue, Bag of Marbles, Magic Dust, Glowing Wax Stick
    { key = "enemydebuff", name = "AM_EnemyDebuff", title = "Enemy Debuff", empty = "No Enemy Debuff",
      label = "enemy debuff items", set = "enemy_debuff", placeholder = { item = 835 } },   -- Large Rope Net
    -- anything else a "Use:" line raises: attack power, crit, ...
    { key = "otherbuff", name = "AM_OtherBuff", title = "Other Buffs", empty = "No Other Buffs", label = "other buffs",
      set = "buff_other", buffPart = true, part = "other", placeholder = { item = 12820 } },   -- Winterfall Firewater
    -- All of the above that suits this character, on one button, instead of
    -- them (only while OneBuff() is on): the parts it ticked (BuffParts).
    -- Character tab: what it holds is per character.
    { key = "buffs", name = "AM_Buffs", title = "Buffs", empty = "No Buffs", label = "buffs",
      set = "buff_class", oneBuff = true, scope = "character", placeholder = { item = 2458 } },
    { key = "explosives", name = "AM_Explosive", title = "Explosive", empty = "No Explosives", label = "explosives",
      set = "explosives", placeholder = { item = 4358 } },
    { key = "ragepot", name = "AM_RagePot", title = "Restore Power", empty = "No Power Items",
      label = "rage, energy or focus items", oldNames = { "Rage Potion", "No Rage Potion" },
      set = "rage", placeholder = { item = 5631 } },
    { key = "bufffood", name = "AM_BuffFood", title = "Buff Food", empty = "No Buff Food", label = "buff food",
      set = "food_buff", placeholder = { item = 2680 } },
    { key = "flask", name = "AM_Flask", title = "Flask", empty = "No Flask", label = "flasks",
      set = "flask", placeholder = { item = 13510 } },
    -- weapon: the macro also applies it to the main hand (off hand with Shift).
    -- Shaman weapon imbues (WEAPON_SPELLS) come first.
    { key = "weaponbuff", name = "AM_WeaponBuff", title = "Weapon Buff", empty = "No Weapon Buff",
      label = "weapon stones or oils", set = "weapon_buff", weapon = true, spells = WEAPON_SPELLS,
      byName = true, spellsFirst = true, autoSpells = true, placeholder = { item = 2862 } },
    -- One button for every class: hearth items and the class's teleport spells.
    -- It took over the mage-only Teleports button (same name in saved data, so
    -- that macro is kept); alias lets "/amac add teleports" still work.
    { key = "travel", alias = "teleports", name = "AM_Teleport", title = "Hearth/Teleport", empty = "No Hearthstone",
      label = "hearthstone or teleport", kind = "travel", set = "travel", spells = TRAVEL_SPELLS,
      oldNames = { "Teleports" }, placeholder = { item = HEARTHSTONE }, default = true },
    -- quest items you use to do the quest ("Use: Place the totem at ..."): a quest
    -- item, or one marked "Quest Item", with a "Use:" line and no other button
    { key = "questitem", name = "AM_QuestItem", title = "Quest Item", empty = "No Quest Item",
      label = "usable quest items", set = "quest", placeholder = { item = 1307 } },   -- Gold Pickup Schedule
    -- (on Hearth/Teleport now: right-click a teleport casts its portal;
    -- retired, so its old macro is deleted)
    { key = "portals", name = "AM_Portal", title = "Portals", empty = "Portals", label = "portals",
      kind = "spells", spells = PORTAL_SPELLS, class = "MAGE", scope = "character", retired = true },
    -- Warlock demons you can summon; the popout picks which one a click summons.
    -- On by itself once you know one (autoSpells).
    { key = "pets", lastFirst = true, name = "AM_Pet", title = "Summon Demon", empty = "Summon Demon", label = "demons",
      kind = "spells", spells = PET_SPELLS, byName = true, autoSpells = true, class = "WARLOCK",
      scope = "character" },
    -- Hunter aspects; the popout picks which one a click casts. On by itself once
    -- you know one (autoSpells).
    { key = "aspects", lastFirst = true, name = "AM_Aspect", title = "Aspects", empty = "Aspects", label = "aspects",
      kind = "spells", spells = ASPECT_SPELLS, byName = true, autoSpells = true, class = "HUNTER",
      scope = "character" },
    -- Paladin blessings; the popout picks which one. Left-click casts it,
    -- right-click its Greater one (GREATER_BLESSINGS) when you know that.
    -- On by itself once you know one (autoSpells).
    { key = "blessings", lastFirst = true, name = "AM_Blessing", title = "Blessings", empty = "Blessings", label = "blessings",
      kind = "spells", spells = BLESSING_SPELLS, byName = true, autoSpells = true, class = "PALADIN",
      greater = GREATER_BLESSINGS, scope = "character" },
    -- Druid, Mage and Priest buffs; left-click casts it on your target, right-click
    -- the group one (Gift of the Wild ...).
    { key = "classbuffs", name = "AM_ClassBuff", title = "Class Buffs", empty = "Class Buffs", label = "class buffs",
      kind = "spells", spells = CLASS_BUFF_SPELLS and CLASS_BUFF_SPELLS[select(2, UnitClass("player"))] or {},
      byName = true, autoSpells = true, greater = GROUP_BUFFS,
      scope = "character",
      needs = function() return CLASS_BUFF_SPELLS ~= nil and CLASS_BUFF_SPELLS[select(2, UnitClass("player"))] ~= nil end },
    -- Paladin seals; the popout picks which one. Left-click puts it on,
    -- right-click casts Judgement (rightSpell) when you know it.
    { key = "seals", lastFirst = true, name = "AM_Seal", title = "Seals", empty = "Seals", label = "seals",
      kind = "spells", spells = SEAL_SPELLS, byName = true, autoSpells = true, class = "PALADIN",
      rightSpell = JUDGEMENT, skipOnBars = true, scope = "character" },
    -- spells that absorb damage or make you immune, for the classes that have them
    -- (SHIELD_SPELLS), best first; then a Limited Invulnerability Potion, if carried.
    -- On by itself once you know one (autoSpells).
    { key = "shields", name = "AM_Shield", title = "Shields", empty = "No Shields", label = "shields",
      set = "shield", spells = SHIELD_SPELLS and SHIELD_SPELLS[select(2, UnitClass("player"))] or {},
      byName = true, spellsFirst = true, autoSpells = true, scope = "character",
      needs = function() return SHIELD_SPELLS ~= nil and SHIELD_SPELLS[select(2, UnitClass("player"))] ~= nil end,
      emptyText = "No shields available.", placeholder = { item = 3387 } },
    -- Raid target icons: left-click marks your target (/tm), right-click
    -- places it as a world marker (/wm, where the game has them); pings (/ping)
    -- in the same popout. The popout picks which one a click uses. Off until
    -- switched on.
    { key = "marker", name = "AM_Marker", title = "Raid Marker", empty = "Raid Marker", label = "markers",
      kind = "icons", icons = "marker", placeholder = { icon = 137008 } },
    -- your companions and mounts: the popout picks one (or Random favorite, the
    -- default); the bar button calls it out / rides it (a click while mounted
    -- dismounts). Off until switched on.
    { key = "companion", name = "AM_Companion", title = "Companion", empty = "Companion", label = "companions",
      kind = "collection", collect = "pets", needs = function() return CompanionsHere() end,
      placeholder = { icon = QUESTION_MARK } },
    { key = "mount", name = "AM_Mount", title = "Mount", empty = "Mount", label = "mounts",
      kind = "collection", collect = "mounts", needs = function() return MountsHere() end,
      placeholder = { icon = QUESTION_MARK } },
    -- every profession window you know (each at its highest rank); clicking one
    -- in the popout opens it. On by itself once you know one (autoSpells).
    { key = "professions", name = "AM_Profession", title = "Professions", empty = "Professions",
      label = "professions", kind = "spells", spells = PROFESSION_SPELLS, byName = true, autoSpells = true,
      scope = "character" },
    -- every tracking spell you know (your class's, your race's, gathering);
    -- clicking one in the popout switches to it. On by itself once you know one.
    -- tracking: the one switched on is always the button's (ChosenFor).
    { key = "tracking", lastFirst = true, name = "AM_Tracking", title = "Tracking", empty = "Tracking",
      label = "tracking", kind = "spells", spells = TRACKING_SPELLS, byName = true, autoSpells = true,
      tracking = true, scope = "character" },
}

MACROS = {}            -- the categories in use for this character (rebuilt by RebuildMacros)
ALL = {}               -- every category, built-in and custom, for /amac list
EMPTY_MESSAGE = {}     -- macro name when empty -> tooltip message

-- On or off as you set it on this character. Untouched, your own categories
-- and the mage scroll button are on; item buttons stay off until you first
-- carry their items (AutoEnable then switches them on for good).
function Enabled(e)
    if e.oneBuff then return OneBuff() end   -- (the Buffs button is on exactly while buffs are combined)
    if ComboFood() then
        if e.key == "food" or e.key == "water" then return false end
        if e.key == "combo" then return true end
    end
    local on = OnOff()
    if on[e.key] ~= nil then return on[e.key] end
    if e.custom or e.special == "scroll" then return e.default == true end
    return false
end

-- What a button of your own holds, in your order: { { kind = "item" | "spell",
-- id = n }, ... } (c.list). Before 0.112.0 a button held one kind only (c.kind
-- = items | spells, c.ids); those are turned into a list here, once, keeping
-- the macro tab they were in (spells went in the character tab).
function CustomThings(c)
    if type(c.list) ~= "table" then
        local kind = c.kind == "spells" and "spell" or "item"
        c.list = {}
        for _, id in ipairs(type(c.ids) == "table" and c.ids or {}) do c.list[#c.list + 1] = { kind = kind, id = id } end
        if kind == "spell" and not c.scope then c.scope = "character" end
        c.kind, c.ids = nil, nil
    end
    return c.list
end

-- Categories you made yourself (the Buttons page, /amac custom): kept in the saved data.
function CustomEntries()
    local list = {}
    local custom = DB().custom
    if type(custom) ~= "table" then return list end
    local keys = {}
    for k in pairs(custom) do keys[#keys + 1] = k end
    table.sort(keys)
    for _, k in ipairs(keys) do
        local c = custom[k]
        local things = type(c) == "table" and CustomThings(c) or {}
        if #things > 0 then
            local title = tostring(c.title or k):sub(1, 16)
            -- order: its items and spells as you arranged them (UpdateCore goes by it);
            -- set and spells: the same split up, for counting and recognising its macro
            local e = {
                key = k, custom = true, name = "AM_C_" .. k, title = title,
                empty = ("No " .. title):sub(1, 16), label = tostring(c.title or k):lower(), default = true,
                oldNames = type(c.oldNames) == "table" and c.oldNames or nil,   -- (renamed on the Buttons page)
                order = things, set = "custom_" .. k, spells = {}, scope = c.scope,
            }
            local items = {}
            for _, t in ipairs(things) do
                if t.kind == "spell" then e.spells[#e.spells + 1] = t.id else items[#items + 1] = t.id end
            end
            DATA[e.set] = ToSet(items)
            if #e.spells == 0 then e.spells = nil end   -- (BodyMatches: only then does /cast count as ours)
            local first = things[1]
            e.placeholder = first.kind == "spell" and { icon = SpellIcon(first.id) } or { item = first.id }
            list[#list + 1] = e
        end
    end
    return list
end

function RebuildMacros()
    for i = #MACROS, 1, -1 do MACROS[i] = nil end
    for i = #ALL, 1, -1 do ALL[i] = nil end
    for k in pairs(EMPTY_MESSAGE) do EMPTY_MESSAGE[k] = nil end
    local _, class = UnitClass("player")
    -- (the stat buttons or the one Buffs button, whichever this character uses)
    for _, e in ipairs(CATALOG) do
        if not HiddenButton(e) then ALL[#ALL + 1] = e end
    end
    for _, e in ipairs(CustomEntries()) do ALL[#ALL + 1] = e end
    for _, e in ipairs(ALL) do
        if e.emptyText then EMPTY_MESSAGE[e.empty] = e.emptyText
        elseif e.set or e.kind == "fishing" or e.kind == "trinket" or e.kind == "mainhand" then EMPTY_MESSAGE[e.empty] = "No " .. e.label .. " in inventory." end
        if Enabled(e) and (not e.class or e.class == class) then MACROS[#MACROS + 1] = e end
    end
end
pcall(RebuildMacros)

report = {}   -- last result per macro name, for /automacros

function Print(msg)
    print("|cff66ccffAutoMacros:|r " .. Loc(tostring(msg)))
end

-- What the addon tells you by itself (items learned, buttons turned on, macros
-- removed): hidden with General > Chat > "Show info messages" off (db.quiet).
-- Replies to /amac commands and problems you need to act on always use Print.
function Note(msg)
    if not DB().quiet then Print(msg) end
end

-- /amac perf: times the steps of each update (debugprofilestop, ms) and prints
-- any update slower than PERF_MIN with its slowest steps. Off: PerfStep returns
-- at once.
perfOn, perfSteps, perfLast, perfWhy = false, nil, 0, nil
PERF_MIN = 5
function PerfBegin()
    perfSteps = nil
    if not (perfOn and debugprofilestop) then return end
    perfSteps = {}
    perfLast = debugprofilestop()
end
function PerfStep(label)
    if not perfSteps then return end
    local now = debugprofilestop()
    perfSteps[#perfSteps + 1] = { label, now - perfLast }
    perfLast = now
end
function PerfEnd(what)
    local steps = perfSteps
    perfSteps = nil
    if not steps then return end
    local total = 0
    for _, s in ipairs(steps) do total = total + s[2] end
    if total < PERF_MIN then return end
    table.sort(steps, function(a, b) return a[2] > b[2] end)
    local parts = {}
    for i = 1, math.min(6, #steps) do
        parts[i] = string.format("%s %.1f", steps[i][1], steps[i][2])
    end
    Print(string.format("%s (%s) %.1f ms: %s", what, perfWhy or "?", total, table.concat(parts, ", ")))
end

-- A failure in one part (button scan, highlight, flyout) is reported once and
-- never stops the rest of the addon.
-- (lastErrorText)
function Fail(where, err)
    err = tostring(err)
    report.lastError = where .. ": " .. err
    if err ~= lastErrorText then
        lastErrorText = err
        Print("error in " .. where .. ": " .. err)
    end
end
