-- AutoMacros: The action bars: popout direction, finding action buttons, the empty
-- highlight on them, the empty-button tooltip.

local ADDON, ns = ...
-- every file shares the addon's own table: names set here are seen by the
-- other files, anything else (the game's API) comes from _G
if not getmetatable(ns) then setmetatable(ns, { __index = _G }) end
setfenv(1, ns)

-- ---- popout direction ----
-- Which way a button's popout opens: up, down, left or right. Chosen per
-- button in the settings (db.popDir[key]), or on Automatic worked out from
-- where the button is on screen.
POPOUT = {
    DIRS = { { key = "auto", label = "Automatic" }, { key = "up", label = "Up" },
        { key = "down", label = "Down" }, { key = "left", label = "Left" }, { key = "right", label = "Right" } },
    AWAY = { left = "right", right = "left", bottom = "up", top = "down" },   -- from the nearest edge
}

-- a button's centre and size in screen pixels (nil when it is not laid out)
function POPOUT.Rect(b)
    local l, bottom, w, h = b:GetRect()
    if not l then return nil end
    local s = b:GetEffectiveScale()
    return (l + w / 2) * s, (bottom + h / 2) * s, w * s, h * s
end

-- Every visible action button with its rect ({ button, x, y, w, h }), read
-- once a frame: Automatic looks at all of them for each popout, and an update
-- works out many popouts at once.
function POPOUT.Rects()
    local now = GetTime()
    if POPOUT.rectsAt ~= now then
        local list = {}
        for _, o in ipairs(buttons) do
            if o:IsVisible() then
                local x, y, w, h = POPOUT.Rect(o)
                if x then list[#list + 1] = { o, x, y, w, h } end
            end
        end
        POPOUT.rects, POPOUT.rectsAt, POPOUT.autoSeen = list, now, {}
    end
    return POPOUT.rects
end

-- How action button b sits: "column" (a vertical bar), "row" (a horizontal
-- bar), or nil (a grid, a lone button, not laid out); and its centre in
-- screen pixels.
function POPOUT.Layout(b)
    local x, y, w, h = POPOUT.Rect(b)
    if not x then return nil end
    local column, row = false, false
    -- (visible ones only: 1.2.0 briefly counted a bar's hidden slots too, and
    -- Automatic stopped finding vertical bars on Forever)
    for _, r in ipairs(POPOUT.Rects()) do
        if r[1] ~= b then
            local dx, dy = math.abs(r[2] - x), math.abs(r[3] - y)
            if dx < w * 0.5 and dy > h * 0.5 and dy < h * 1.8 then column = true end
            if dy < h * 0.5 and dx > w * 0.5 and dx < w * 1.8 then row = true end
        end
    end
    local layout = (column and not row and "column") or (row and not column and "row") or nil
    return layout, x, y
end

-- Whether a popout of n items opening `dir` from button b would stay clear of
-- every other visible action button and on the screen.
function POPOUT.Clear(b, dir, n)
    local x, y, w, h = POPOUT.Rect(b)
    if not x then return false end
    local s = UIParent:GetEffectiveScale()
    local sw, sh = UIParent:GetWidth() * s, UIParent:GetHeight() * s
    local across = dir == "left" or dir == "right"
    local size = across and w or h
    local reach = n * size + size * 0.5   -- (its items, and the gap to the button)
    local room = ({ left = x - w / 2, right = sw - x - w / 2, down = y - h / 2, up = sh - y - h / 2 })[dir]
    if room < reach then return false end
    for _, r in ipairs(POPOUT.Rects()) do
        if r[1] ~= b then
            local ox, oy, ow, oh = r[2], r[3], r[4], r[5]
            local along = (dir == "left" and x - ox) or (dir == "right" and ox - x) or (dir == "down" and y - oy) or oy - y
            local side = across and math.abs(oy - y) or math.abs(ox - x)
            local half = across and (h + oh) / 2 or (w + ow) / 2
            if along > 0 and along < reach + size / 2 and side < half * 0.9 then return false end
        end
    end
    return true
end

-- Automatic for button b with a popout of n items (default 4): the first of
-- these ways it can open clear of other action buttons and on screen (see
-- POPOUT.Clear), else the first of them anyway.
-- In a column (a vertical bar): sideways, toward the middle of the screen
-- first, then the other side, then up or down. In a row (a horizontal bar): up
-- or down, toward the middle first, then sideways. A grid or lone button: away
-- from the nearest screen edge first.
-- (Lewis, 1.2.0: bars not at the screen's edge, popouts should go sideways
-- rather than over another bar's buttons.)
function POPOUT.Auto(b, n)
    n = tonumber(n) or 4
    POPOUT.Rects()   -- (the same answer again within a frame: autoSeen)
    local byN = POPOUT.autoSeen[b]
    if not byN then byN = {}; POPOUT.autoSeen[b] = byN end
    if byN[n] then return byN[n] end
    local order = POPOUT.Order(b)
    local dir = order and order[1] or "up"
    for _, d in ipairs(order or {}) do
        local ok, clear = pcall(POPOUT.Clear, b, d, n)
        if ok and clear then dir = d break end
    end
    byN[n] = dir
    return dir
end

-- The ways Automatic tries for button b, best first, by the shape of its bar
-- and where it is on screen (nil when b is not laid out). order[1] alone, with
-- no look at what is in the way, is what POPOUT.CheckLayout compares.
function POPOUT.Order(b)
    local layout, x, y = POPOUT.Layout(b)
    if not x then return nil end
    local s = UIParent:GetEffectiveScale()
    local sw, sh = UIParent:GetWidth() * s, UIParent:GetHeight() * s
    local inX = x < sw / 2 and "right" or "left"   -- toward the middle, sideways
    local inY = y < sh / 2 and "up" or "down"      -- toward the middle, up or down
    local outX = inX == "right" and "left" or "right"
    local outY = inY == "up" and "down" or "up"
    local order
    if layout == "column" then
        order = { inX, outX, inY, outY }
    elseif layout == "row" then
        order = { inY, outY, inX, outX }
    else
        local near, best
        for edge, d in pairs({ left = x, right = sw - x, bottom = y, top = sh - y }) do
            if not best or d < best then near, best = edge, d end
        end
        local away = POPOUT.AWAY[near]
        if away == "left" or away == "right" then order = { away, inY, outY, outX }
        else order = { away, inX, outX, outY } end
    end
    return order
end

-- What right-clicking a button on the Buttons page goes through.
POPOUT.CYCLE = { "auto", "up", "right", "down", "left" }

-- button e's direction as you set it: up / down / left / right, or "auto"
function POPOUT.Chosen(e)
    local set = type(DB().popDir) == "table" and DB().popDir[e.key]
    if set == "up" or set == "down" or set == "left" or set == "right" then return set end
    return "auto"
end

-- the next one after the current (Automatic is not saved)
function POPOUT.Next(e)
    local now, nxt = POPOUT.Chosen(e), "auto"
    for i, d in ipairs(POPOUT.CYCLE) do
        if d == now then nxt = POPOUT.CYCLE[i % #POPOUT.CYCLE + 1] end
    end
    local db = DB()
    if type(db.popDir) ~= "table" then db.popDir = {} end
    db.popDir[e.key] = (nxt ~= "auto") and nxt or nil
    return nxt
end

-- Button m is on action button b (the first of its on your bars): when it has
-- gone from a vertical bar to a horizontal one or back since last time, a
-- direction set by hand (which suited the old bar) goes back to Automatic.
-- The bar's kind is Automatic's first choice there (POPOUT.Order, by shape and
-- place, not by what is in the way): sideways = "column", up / down = "row".
-- (POPOUT.Layout alone has no answer for a bar it can't tell, so a move from
-- such a bar went unnoticed: Lewis's Food button.) db.popLayout[key] = the last one seen.
function POPOUT.CheckLayout(b, m)
    -- (the bar's shape only: something else in the way of the popout is no move)
    local ok, order = pcall(POPOUT.Order, b)
    local pref = ok and order and order[1]
    local layout = pref and ((pref == "left" or pref == "right") and "column" or "row") or nil
    local okA, auto = pcall(POPOUT.Auto, b, POPOUT.Count(m))
    report.barLayout = report.barLayout or {}
    report.barLayout[m.name] = layout and (layout .. ", opens " .. tostring(okA and auto)) or ("? " .. tostring(order))   -- (/amac debug)
    if not layout or not POPOUT.Rect(b) then return end   -- (not laid out: no answer)
    local db = DB()
    if type(db.popLayout) ~= "table" then db.popLayout = {} end
    local was = db.popLayout[m.key]
    db.popLayout[m.key] = layout
    if was and was ~= layout and type(db.popDir) == "table" and db.popDir[m.key] then
        db.popDir[m.key] = nil
        Note(m.title .. ": moved to a " .. (layout == "column" and "vertical" or "horizontal")
            .. " bar, popout direction back to Automatic")
    end
end

-- The direction for our button m's popout on action button b.
function POPOUT.Direction(b, m)
    local set = m and type(DB().popDir) == "table" and DB().popDir[m.key]
    if set == "up" or set == "down" or set == "left" or set == "right" then return set end
    local ok, dir = pcall(POPOUT.Auto, b, POPOUT.Count(m))
    return ok and dir or "up"
end

-- How many items button m's popout shows (at most 10), for POPOUT.Auto
function POPOUT.Count(m)
    local list = m and flyoutItems[m.name]
    return list and math.max(1, math.min(#list, MAX_ENTRIES or 10)) or nil
end

-- The popup items' size in frame f's units: Item size, a percentage like Edit
-- Mode's Icon Size, of a stock action button (Blizzard's template at its own
-- size); with EllesmereUI's look, of your EllesmereUI buttons.
function BLIZZ_ART.ItemSize(f)
    -- 100% = your action bar buttons' size (the one the popout opens from, while
    -- it is worked out: BLIZZ_ART.barFor), with either look: EllesmereUI's 32 px
    -- buttons give 32 px items, not Blizzard's template size
    local base = BLIZZ_ART.BarButtonSize(BLIZZ_ART.barFor) or BLIZZ_ART.native or 36
    -- (BLIZZ_ART.scaleFor: one button's own Item size while its popout is worked out, see PopoutLook)
    return BarUnits(f, base * (tonumber(BLIZZ_ART.scaleFor or Style("itemScale")) or 100) / 100)
end
glows = {}          -- button -> border frame
macroAt = {}        -- macro index -> macro, for every macro we manage
macroByName = {}    -- its name now -> macro (MacroOnButton; one lookup, not one per macro)
-- (RefreshArrows, MacroOnButton: defined with the flyout, below)
emptyName = {}      -- macro name -> true while its category is empty

-- Which action slot a button shows. Handles Blizzard bars and the common bar
-- addons (Bartender, ElvUI, Dominos), which use LibActionButton.
function ButtonSlot(f)
    local t = f:GetObjectType()
    if t ~= "CheckButton" and t ~= "Button" then return nil end
    if f.GetAction then
        local ok, a, b = pcall(f.GetAction, f)
        if ok then
            if type(a) == "number" then return a end
            if a == "action" and type(b) == "number" then return b end
        end
    end
    if type(f.action) == "number" then return f.action end
    if f.GetAttribute then
        local ok, a = pcall(f.GetAttribute, f, "action")
        if ok and type(a) == "number" and a > 0 then return a end
    end
    return nil
end

-- Buttons are found two ways: by walking every frame, and by the global names
-- the Blizzard bars and common bar addons use, in case the walk is unavailable
-- or incomplete (some simulators).
BUTTON_NAMES = {
    { "ActionButton%d", 12 }, { "MultiBarBottomLeftButton%d", 12 }, { "MultiBarBottomRightButton%d", 12 },
    { "MultiBarRightButton%d", 12 }, { "MultiBarLeftButton%d", 12 },
    { "MultiBar5Button%d", 12 }, { "MultiBar6Button%d", 12 }, { "MultiBar7Button%d", 12 },
    { "BT4Button%d", 180 }, { "DominosActionButton%d", 180 },
}

function CollectButtons()
    local list, seen = {}, {}
    report.enumerated = 0
    local function add(f)
        if type(f) ~= "table" or seen[f] or not f.GetObjectType then return end
        local ok, slot = pcall(ButtonSlot, f)
        if ok and slot then
            seen[f] = true
            list[#list + 1] = f
        end
    end
    if EnumerateFrames then
        local ok, err = pcall(function()
            local f = EnumerateFrames()
            while f do
                report.enumerated = report.enumerated + 1
                local skip = f.IsForbidden and f:IsForbidden()
                if not skip then add(f) end
                f = EnumerateFrames(f)
            end
        end)
        if not ok then Fail("frame walk", err) end
    end
    for _, def in ipairs(BUTTON_NAMES) do
        for i = 1, def[2] do add(_G[def[1]:format(i)]) end
    end
    for bar = 1, 15 do
        for i = 1, 12 do add(_G["ElvUI_Bar" .. bar .. "Button" .. i]) end
    end
    return list
end

function SafeCollect()
    local ok, res = pcall(CollectButtons)
    if ok then buttons = res else Fail("button scan", res) end
end

function GlowFor(button)
    local g = glows[button]
    if g then return g end
    g = CreateFrame("Frame", nil, button)
    g:SetFrameLevel((button:GetFrameLevel() or 1) + 10)
    g.edges = MakeEdges(g, "OVERLAY")
    pcall(function()   -- pulse; if the animation API differs it just stays solid
        local ag = g:CreateAnimationGroup()
        local anim = ag:CreateAnimation("Alpha")
        if anim.SetFromAlpha then
            anim:SetFromAlpha(1)
            anim:SetToAlpha(0.25)
        else
            anim:SetChange(-0.75)
        end
        anim:SetDuration(0.7)
        ag:SetLooping("BOUNCE")
        g.pulse = ag
        g.anim = anim
    end)
    g:Hide()
    glows[button] = g
    StyleGlow(g, button)
    return g
end

function ShowGlow(button, on)
    if not on then
        local g = glows[button]
        if g and g:IsShown() then
            if g.pulse then g.pulse:Stop() end
            g:Hide()
        end
        return
    end
    local g = GlowFor(button)
    if not g:IsShown() then
        g:Show()
        if g.pulse and Style("glowPulse") then
            g.pulse:Play()
        else
            g:SetAlpha(1)
        end
    end
end

macroOn = {}   -- action button -> our macro on it (RefreshArrows goes by it right after)
function RefreshGlow()
    local enabled = DB().glow ~= false
    local count = 0
    macroOn = {}
    for _, b in ipairs(buttons) do
        local m = MacroOnButton(b)
        macroOn[b] = m
        local on = enabled and m ~= nil and emptyName[m.name] == true
        ShowGlow(b, on)
        if on then count = count + 1 end
    end
    report.glowing = count
    PerfStep("highlight")
    if RefreshArrows then RefreshArrows() end
end

function SetEmpty(emptyState)
    emptyName = {}
    macroAt = {}
    macroByName = {}
    -- found again rather than read from the remembered slots: renaming a macro
    -- earlier in this update may have moved the others (see FindMacro)
    for _, m in ipairs(MACROS) do
        local idx = FindMacro(m)
        if idx then
            Remember(m, idx)
            macroAt[idx] = m
            local name = GetMacroInfo(idx)
            if name then macroByName[name] = m end
            if emptyState[m.name] then emptyName[m.name] = true end
        end
    end
    PerfStep("finding macros")
    RefreshGlow()
end

-- (GameTooltip's text lines, by number: the names are only put together once)
tipLines = {}
function TipLine(tip, i)
    if tip ~= GameTooltip then
        local name = tip.GetName and tip:GetName()
        return name and _G[name .. "TextLeft" .. i]
    end
    local fs = tipLines[i]
    if not fs then
        fs = _G["GameTooltipTextLeft" .. i]
        tipLines[i] = fs
    end
    return fs
end

-- Tooltip: a clean red message for an empty category. The empty macros have no
-- text, so the tooltip is recognised by the macro's name ("No Water" and so on)
-- and replaced.
--
-- The game rebuilds an action button's tooltip many times a second, and not
-- always through SetAction, so a one-off edit gets overwritten and the tooltip
-- flickers between the two. The replacement is therefore done every time the
-- tooltip is built, with a per-frame check as a backstop.
--
-- filling = the game is in the middle of building it and calls Show itself right
-- after (TooltipDataProcessor's post-calls). Calling Show there too made
-- DaylightUI's tooltip draw it twice per rebuild and fade the text in again each
-- time, five times a second: text blinking. So: no Show then, and the line's
-- text is changed in place rather than cleared and added again.
function CleanTooltip(tip, filling)
    if DB().stockTooltip then return end
    local name = tip.GetName and tip:GetName()
    if not name then return end
    local message
    local lines = tip:NumLines()
    for i = 1, lines do
        local fs = TipLine(tip, i)
        local text = fs and fs:GetText()
        -- (a secret line can't be looked up, and isn't one of ours anyway)
        if type(text) == "string" and Readable(text) and EMPTY_MESSAGE[text] then
            message = EMPTY_MESSAGE[text]
            break
        end
    end
    if not message then
        -- no readable name (blank macro names): go by the button the mouse is on
        local owner = tip.GetOwner and tip:GetOwner()
        if owner and owner ~= UIParent then
            local ok, m = pcall(MacroOnButton, owner)
            if ok and m and not m.special and emptyName[m.name] then
                message = "No " .. m.label .. " in inventory."
            end
        end
    end
    if not message then return end
    local first = TipLine(tip, 1)
    local firstText = first and first:GetText()
    -- (done already; lines below it are another addon's)
    if Readable(firstText) and firstText == message then return end
    local tc = StyleColor("tooltipColor")
    if lines == 1 and first then
        first:SetText(message)
        first:SetTextColor(tc[1], tc[2], tc[3])
    else
        tip:ClearLines()
        tip:AddLine(message, tc[1], tc[2], tc[3])
    end
    if not filling then tip:Show() end
end

-- Tooltip: on a Water or Food button whose right-click conjures (rightCast, set
-- by UpdateCore), a last line saying so. Added once per build (the game builds
-- an action tooltip afresh each time), skipped if it is there already.
function RightClickHint(tip, filling)
    local owner = tip.GetOwner and tip:GetOwner()
    if not owner or owner == UIParent then return end
    local ok, m = pcall(MacroOnButton, owner)
    if not (ok and m) then return end
    local spell = rightCast[m.name]
    local text, r, g, b
    if spell then text, r, g, b = RightLine(spell, UsesReagents(m)) end
    local added = TipLineOnce(tip, text, r, g, b)
    if added and not filling then tip:Show() end   -- see CleanTooltip
end

-- Adds line to tip unless it is there already; true when added.
function TipLineOnce(tip, line, r, g, b)
    if not line then return false end
    for i = 1, tip:NumLines() do
        local fs = TipLine(tip, i)
        local text = fs and fs:GetText()
        if Readable(text) and text == line then return false end
    end
    tip:AddLine(line, r, g, b)
    return true
end

if GameTooltip then
    -- every time the tooltip is (re)built from data
    -- (each call pcall'd: whatever the game puts in a tooltip, our tidy-up must
    -- never throw an error into the game's own tooltip code)
    -- (runs every frame any tooltip is up: one look at whose it is, and nothing
    -- more unless that is an empty button of ours)
    local function backstop(tip)
        local owner = tip:GetOwner()
        local m = owner and ourButtons[owner]
        if m and emptyName[m.name] then CleanTooltip(tip) end
    end
    local function clean(tip) pcall(backstop, tip) end
    -- (a build: the tidy-up, then the right-click line; not on every frame)
    local function built(tip, filling)
        pcall(CleanTooltip, tip, filling)
        pcall(RightClickHint, tip, filling)
    end
    if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall then
        pcall(TooltipDataProcessor.AddTooltipPostCall, TooltipDataProcessor.AllTypes,
            function(tip) if tip == GameTooltip then built(tip, true) end end)
    end
    -- older style tooltip building
    if hooksecurefunc then
        pcall(hooksecurefunc, GameTooltip, "SetAction", function(tip) built(tip) end)
    end
    -- backstop: undo it if the stock text comes back between rebuilds
    pcall(GameTooltip.HookScript, GameTooltip, "OnUpdate", clean)
end

-- ForeverPlusPlus writes an icon and name on an action tooltip's first line, and
-- reads the slot's macro number as a spell ID when the macro shows an item: the
-- name of some other spell. Puts the item's own icon and name there instead.
function FixTooltipName(tip)
    local owner = tip:GetOwner()
    local m = owner and ourButtons[owner]
    if not m then return end
    if emptyName[m.name] then return CleanTooltip(tip) end
    local first = TipLine(tip, 1)
    local text = first and first:GetText()
    if type(text) ~= "string" or not Readable(text) or text:sub(1, 2) ~= "|T" then return end
    local idx = FindMacro(m)
    local name, link
    if idx and GetMacroItem then name, link = GetMacroItem(idx) end
    if not (Readable(name) and type(name) == "string" and name ~= "") then return end
    if text:find(name, 1, true) then return end   -- (right already; also ends the Show below)
    local getInstant = C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant
    local icon = getInstant and select(5, getInstant(Readable(link) and link or name))
    first:SetText((icon and ("|T" .. icon .. ":0|t ") or "") .. name)
    tip:Show()   -- (sized for the new name)
end

-- (at login, once every addon is in; no hook without that addon. It calls Show
-- after each of its writes, so this has the last word)
function WatchTooltipNames()
    local loaded = C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded
    if not (loaded and GameTooltip and hooksecurefunc) or not loaded("ForeverPlusPlus") then return end
    hooksecurefunc(GameTooltip, "Show", function(tip) pcall(FixTooltipName, tip) end)
end

-- Shift+drop an item from your bags onto one of our buttons on an action bar:
-- the item goes on that button's list (your own buttons: added to it), and the
-- button stays where it is. A plain drop still puts the item there, as always.
-- By the time this runs the game has put the item in the slot and our macro on
-- the cursor, so the macro goes back and the item back to the bag.
function DroppedOnButton(slot)
    if InCombatLockdown() or not IsShiftKeyDown() then return end
    local kind, id = GetActionInfo(slot)
    if not (Readable(kind) and Readable(id)) or kind ~= "item" then return end
    local ckind, idx = GetCursorInfo()
    if ckind ~= "macro" or not idx then return end
    local name = GetMacroInfo(idx)
    if not Readable(name) or not name then return end
    local m
    for i, mm in pairs(macroAt) do
        if GetMacroInfo(i) == name then m = mm end
    end
    if not m then return end
    PlaceAction(slot)   -- (our macro back in the slot, the item on the cursor)
    ClearCursor()
    id = tonumber(id)
    if m.custom then
        UI.CustomAdd(m.key, "items", id)
        Print(ItemRef(id) .. " added to " .. m.title)
    elseif m.set then
        AssignItem(id, m)
        Print(ItemRef(id) .. " now goes on " .. m.title .. " (/amac unassign " .. id .. " takes it off)")
    else
        Print(m.title .. " doesn't take items")
    end
end

if hooksecurefunc and PlaceAction then
    pcall(hooksecurefunc, "PlaceAction", function(slot) pcall(DroppedOnButton, slot) end)
end
