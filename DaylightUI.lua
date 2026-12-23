-- AutoMacros: DaylightUI: our settings as a plugin section in DaylightUI's options
-- window (only while DaylightUI is installed), like the page in EllesmereUI's.
-- Through DaylightUI's public API: RegisterPlugin + RegisterModule with option
-- pages of plain rows (toggle, slider, dropdown, color, button, text) that read
-- and write our own settings by get / set, and "custom" rows we draw ourselves
-- (the preview strips, the learned list, your own buttons). DaylightUI builds a
-- page once and keeps it, so every row that can come and go is there from the
-- start and hidden while it doesn't apply (our "when" -> its "hidden").

local ADDON, ns = ...
-- every file shares the addon's own table: names set here are seen by the
-- other files, anything else (the game's API) comes from _G
if not getmetatable(ns) then setmetatable(ns, { __index = _G }) end
setfenv(1, ns)

UI.DUI_MODULE = "AutoMacros"   -- its module's name: page ids are "AutoMacros.<id>"

-- DaylightUI's options window, while it is on screen: shows the values again
-- (and our custom rows rebuild what changed). Not in DaylightUI's promised API,
-- so pcall'd: a later version without it only means a page that catches up when
-- next opened.
function RefreshDUIPage()
    local P = DaylightUI and DaylightUI.OptionsPanel
    if type(P) ~= "table" or not (P.IsShown and P.Refresh) then return end
    pcall(function()
        if not P.IsShown() then return end
        -- DaylightUI leaves a card in its column while the page is open. Cards placed
        -- while drawers were open end up lopsided once those close, so with none
        -- open they are placed as if the page had just been opened.
        if UI.duiButtonsPage and next(UI.openKeys) == nil then UI.duiButtonsPage.laidFor = nil end
        P.Refresh()
    end)
end

-- the page id for one of our PAGES names
function UI.DUIPageId(name)
    return UI.DUI_MODULE .. "." .. string.lower(name or "general")
end

-- one of the buttons as it is now (ALL, without the stat buttons while one
-- Buffs button is used), or nil; class buttons only on that class
local function LiveButton(key)
    local _, class = UnitClass("player")
    for _, e in ipairs(ALL) do
        if e.key == key and (not e.class or e.class == class) then return e end
    end
end

-- an item's when (shown while it returns true) as DaylightUI's hidden
local function Hidden(when, extra)
    if not when and not extra then return nil end
    return function()
        if extra and extra() then return true end
        if when and not when() then return true end
        return false
    end
end

-- a set function as DaylightUI wants it: only an explicit false means refused
local function Setter(fn)
    return function(v) fn(v); return true end
end

-- A row's width. It spans its card, whose width is set outright; the row's own
-- comes from anchors and can still read 0 when the page is first laid out.
local function RowWidth(row)
    local card = row:GetParent()
    local w = card and card:GetWidth() or 0
    if w <= 0 then w = row:GetWidth() or 0 end
    return math.floor(w)
end

-- A custom row holding something we draw ourselves: make(holder, width) fills
-- a fresh holder and returns its height; it is made again when stamp() (if
-- given) changes or the row's width does. refresh(holder) runs on every
-- refresh of the page.
local function CustomRow(make, stamp, refresh, hidden)
    local item = { type = "custom", label = "", noSearch = true, hidden = hidden }
    local function fill(row)
        local w = RowWidth(row)
        if w <= 0 then return row.amH or 1 end
        local s = stamp and stamp() or ""
        if row.amHolder and row.amW == w and row.amStamp == s then return row.amH end
        if row.amHolder then row.amHolder:Hide() end
        local holder = CreateFrame("Frame", nil, row)
        holder:SetPoint("TOPLEFT", row, "TOPLEFT", 0, 0)
        holder:SetSize(w, 10)
        holder.amRefreshers = {}
        local ok, h = pcall(make, holder, w)
        if not ok then
            Fail("DaylightUI page", h)
            h = 1
        end
        h = math.max(1, tonumber(h) or 1)
        holder:SetHeight(h)
        row.amHolder, row.amW, row.amStamp, row.amH = holder, w, s, h
        return h
    end
    item.build = function(row) row.amH = 1 end
    item.height = fill
    item.update = function(row)
        -- (a changed stamp: the next layout measures it again and rebuilds it)
        if stamp and row.amHolder and row.amStamp ~= stamp() then row.amW = nil end
        local holder = row.amHolder
        if holder then
            for _, r in ipairs(holder.amRefreshers or {}) do pcall(r) end
            if refresh then pcall(refresh, holder) end
        end
    end
    return item
end

-- set, followed by a refresh of the page when state() has changed: DaylightUI
-- only looks at a row's reset arrow then. (Not on every step of a slider.)
local pageQueued = false
local function Watched(state, set)
    return function(v)
        local before = state()
        local ok = set(v)
        if state() ~= before and not pageQueued then
            pageQueued = true
            local function run()
                pageQueued = false
                RefreshDUIPage()
            end
            if C_Timer and C_Timer.After then C_Timer.After(0, run) else run() end
        end
        return ok
    end
end

-- a color setting's state for Watched: its mode, and whether it is changed
local function ColorState(key)
    return ColorMode(key) .. "|" .. tostring(UI.ColorChanged(key))
end

-- DaylightUI's reset arrow on a row: an item with isSet / reset of its own shows
-- it while that says so; one with a default (or a style setting) while it
-- differs from that. (DaylightUI resets the first kind by setting nil.)
-- scale: the row shows our number times this.
local function Resettable(row, item, scale)
    if item.isSet and item.reset then
        local set = row.set
        row.reset, row.isSet = true, item.isSet
        row.set = Watched(item.isSet, function(v)
            if v ~= nil then return set(v) end
            item.reset()
            RefreshHeaders()
            return true
        end)
    elseif item.default ~= nil then
        row.default = function() return item.default end
    elseif item.key and not item.get then
        row.default = function()
            local v = StyleDefault(item.key)
            return scale and v * scale or v
        end
    end
    if row.default then
        row.set = Watched(function()
            local v, d = row.get(), row.default()
            if type(v) == "number" and type(d) == "number" then return math.abs(v - d) < 1e-6 end
            return v == d
        end, row.set)
    end
    return row
end

-- A color setting (our mode + color + opacity) as two rows: the mode
-- dropdown, and DaylightUI's swatch showing the color drawn now. Picking a new
-- color makes it Custom; changing only the opacity keeps the mode.
-- keyOf: the style key (a function for the Per-Button Overrides' hover).
local function ColorRows(out, label, keyOf, alpha, hidden)
    out[#out + 1] = { type = "dropdown", label = label, hidden = hidden,
        choices = function() return UI.Choices(ColorModeChoices(keyOf())) end,
        get = function() return ColorMode(keyOf()) end,
        reset = true, isSet = function() return UI.ColorChanged(keyOf()) end,
        set = Watched(function() return ColorState(keyOf()) end, Setter(function(v)
            if v == nil then UI.ColorReset(keyOf()) else SetColorMode(keyOf(), v) end
            RefreshHeaders()
        end)) }
    out[#out + 1] = { type = "color", label = alpha and "Color and opacity" or "Color", alpha = alpha and true or nil,
        hidden = hidden,
        get = function()
            local key = keyOf()
            local c = StyleColor(key)
            local s = Style(key)
            local a = type(s) == "table" and s[4] or c[4] or 1
            return { c[1], c[2], c[3], a }
        end,
        -- (its arrow puts the mode back too: a picked color is the Custom mode)
        reset = true, isSet = function()
            local key = keyOf()
            return ColorMode(key) == "custom" or (alpha and UI.AlphaChanged(key)) or false
        end,
        set = Watched(function() return ColorState(keyOf()) end, Setter(function(v)
            if v == nil then
                UI.ColorReset(keyOf())
                RefreshHeaders()
                return
            end
            if type(v) ~= "table" then return end
            -- (SetColor: a new color becomes Custom, the opacity alone keeps the mode)
            SetColor(keyOf(), v[1], v[2], v[3], alpha and tonumber(v[4]) or nil)
            RefreshHeaders()
        end)) }
end

-- Our settings items as DaylightUI rows, appended to out. hide: an extra
-- "hidden" for all of them (Per-Button Overrides while no button is picked).
local function Rows(items, out, hide)
    for _, item in ipairs(items) do
        local hidden = Hidden(item.when, hide)
        local t = item.type
        if t == "made" then   -- (a DaylightUI row already)
            out[#out + 1] = item.row
        elseif t == "row" then
            Rows(item.items, out, hidden)
        elseif t == "eui" then
            if EllesmereUI then Rows(item.items, out, hidden) end
        elseif t == "toggle" then
            out[#out + 1] = Resettable({ type = "toggle", label = item.label, hidden = hidden,
                get = function() return item.get() and true or false end, set = Setter(item.set) }, item)
        elseif t == "range" then
            local get = item.get or function() return tonumber(Style(item.key)) end
            local set = item.set or function(v) SetStyle(item.key, v) end
            local floor = item.floor
            local unit = item.fmt and item.fmt:find("%%%%") and "%" or nil
            local k = unit and 0.01 or 1   -- (its percent sliders count 1 as 100%)
            out[#out + 1] = Resettable({ type = "slider", label = item.label, hidden = hidden,
                min = item.min * k, max = UI.Num(item.max) * k, step = item.step * k, unit = unit,
                disabled = item.disabled and function() return item.disabled() end or nil,
                get = function() return (tonumber(get()) or item.min) * k end,
                set = Setter(function(v)
                    v = (tonumber(v) or item.min * k) / k
                    if unit then v = math.floor(v + 0.5) end
                    if floor then v = math.max(floor, v) end
                    set(v)
                    RefreshHeaders(UI.popoutKey)   -- (a button's own: just its preview)
                end) }, item, unit and k or nil)
        elseif t == "choice" then
            local get = item.get or function() return Style(item.key) end
            local set = item.set or function(v) SetStyle(item.key, v) end
            out[#out + 1] = Resettable({ type = "dropdown", label = item.label, hidden = hidden,
                choices = function() return UI.Choices(item.list()) end,
                get = get, set = Setter(function(v) set(v); RefreshHeaders() end) }, item)
        elseif t == "color" then
            local key = item.key
            ColorRows(out, item.label, function() return key end, item.alpha, hidden)
        elseif t == "text" then
            out[#out + 1] = { type = "text", hidden = hidden,
                label = function() return Loc(type(item.text) == "function" and item.text() or tostring(item.text or "")) end }
        elseif t == "button" then
            out[#out + 1] = { type = "button", label = item.label, hidden = hidden,
                func = function()
                    pcall(item.action)
                    RefreshOptions()
                end }
        elseif t == "multi" then
            -- each choice its own switch
            for _, c in ipairs(item.list()) do
                local key = c.key
                out[#out + 1] = { type = "toggle", label = c.label, hidden = hidden,
                    get = function() return item.isOn(key) and true or false end,
                    set = Setter(function(v) item.set(key, v) end) }
            end
        elseif t == "togglegrid" then
            for _, tg in ipairs(item.toggles or {}) do
                out[#out + 1] = { type = "toggle", label = tg.label, hidden = hidden,
                    get = function() return tg.get() and true or false end, set = Setter(tg.set) }
            end
        elseif t == "learned" then
            out[#out + 1] = CustomRow(function(holder, w)
                return UI.BuildLearnedList(holder, 16, 0, w - 32, holder.amRefreshers) + 8
            end, nil, nil, hidden)
        elseif t == "customrows" then
            out[#out + 1] = CustomRow(function(holder, w)
                return -UI.BuildCustomRows(holder, w, 16, 0, holder.amRefreshers) + 8
            end, UI.CustomStamp, nil, hidden)
        end
        -- (spacer and anything else: nothing)
    end
    return out
end

-- a page's preview strip (UI.HEADERS) as a row of its own at the top
local function PreviewGroup(key)
    return { label = "Preview", items = {
        CustomRow(function(holder, w)
            return UI.ShowHeader(key, holder, w, function()
                holder:GetParent().amW = nil   -- (measured again)
                RefreshDUIPage()
            end) + 6
        end, nil, function() RefreshHeaders() end),
    } }
end

-- Per-Button Overrides of the button UI.popoutKey names, as rows.
local function OwnRows(out)
    -- (UI.OwnPopoutItems reads the picked button each time; only its Hover
    -- color's key is fixed when made, so that one is worked out here each time)
    local real = UI.PopoutEntry
    UI.PopoutEntry = function() return { key = "_" } end
    local ok, own = pcall(UI.OwnPopoutItems)
    UI.PopoutEntry = real
    if not ok then
        Fail("DaylightUI page", own)
        return out
    end
    local unpicked = function() return UI.PopoutEntry() == nil end
    for _, item in ipairs(own) do
        if item.type == "color" then
            ColorRows(out, item.label, function()
                local e = UI.PopoutEntry()
                return e and ("entryHover_" .. e.key) or "entryHover"
            end, item.alpha, Hidden(item.when, unpicked))
        elseif not item.euiOnly then
            Rows({ item }, out, unpicked)
        end
    end
    return out
end

-- Each button's overrides open under its own row. That uses DaylightUI's row
-- builder, which is not in its promised API: without it they are a card of
-- their own with a button to pick (OverrideItems).
local function HasDrawers()
    local W = DaylightUI.Widgets
    return type(W) == "table" and type(W.Row) == "function"
end

local function OverrideItems()
    local pick = UI.PickItem()
    local out = OwnRows(Rows({
        pick,
        { type = "text", when = function() return UI.PopoutEntry() == nil end,
            text = function() return UI.PICK_NOTE end },
    }, {}))
    local preview = CustomRow(function(holder, w)
        return UI.PreviewBox(holder, "override", w) + 10
    end, function() return tostring(UI.popoutKey) end, nil, function() return UI.PopoutEntry() == nil end)
    preview.fits = true   -- (reads fine in a column, so its card stays one wide)
    out[#out + 1] = preview
    return out
end

-- The drawers: a row holding one button's overrides, shown while keyOf() names a
-- button. Any number can be open; each open one has a box with its own rows, made
-- when needed and used again by other drawers once its own is closed.
-- The button's popout hangs from its icon, left of the rows.
local ICON_X = 16   -- where the icon sits in the button's row
local DRAWER_SIDE = 68   -- the popout's width (a column can be as narrow as 380)
local boxes = {}

-- fn, run with the box's button as the picked one (what the rows read and save)
local function For(box, fn)
    return UI.With(function() return box.key end, fn)
end

local function MakeBox(row, key)
    local box = CreateFrame("Frame", nil, row)
    box.key, box.rows = key, {}
    boxes[#boxes + 1] = box
    box.preview = CreateFrame("Frame", nil, box)
    box.preview.slot = #boxes   -- (a preview of its own, UI.ShowHeader)
    box.hang = CreateFrame("Frame", nil, box)
    -- (text rows wrap to their parent's width, so the rows get their own)
    box.list = CreateFrame("Frame", nil, box)
    box.list:SetPoint("TOPLEFT", box, "TOPLEFT", DRAWER_SIDE, 0)
    for _, item in ipairs(OwnRows({})) do
        for field, v in pairs(item) do
            if type(v) == "function" then item[field] = For(box, v) end
        end
        box.rows[#box.rows + 1] = DaylightUI.Widgets.Row(box.list, row.page, row.group, item)
    end
    return box
end

-- the drawer's own box, else one whose drawer is closed, else a new one
local function BoxFor(row, key)
    local free
    for _, box in ipairs(boxes) do
        if box.row == row then return box end
        if not free and not (box.keyOf and box.keyOf()) then free = box end
    end
    return free or MakeBox(row, key)
end

-- own: the button's icon isn't right above it, so it shows a preview of its own
local function Drawer(keyOf, own)
    local function fill(row)
        local key = keyOf()
        local w = RowWidth(row)
        if w <= 0 or not key then return row.amH or 1 end
        local box = BoxFor(row, key)
        local moved = box.key ~= key or box.row ~= row
        box.key, box.row, box.keyOf = key, row, keyOf
        box:SetParent(row)
        box:ClearAllPoints()
        box:SetPoint("TOPLEFT", row, "TOPLEFT", 0, 0)
        box:SetWidth(w)
        box.list:SetSize(w - DRAWER_SIDE, 1)
        box:Show()
        local y = 0
        for _, r in ipairs(box.rows) do
            local hidden = r.item.hidden and r.item.hidden()
            r:SetShown(not hidden)
            if not hidden then
                r:ClearAllPoints()
                r:SetPoint("TOPLEFT", box.list, "TOPLEFT", 0, -y)
                r:SetWidth(w - DRAWER_SIDE)
                if moved then r.filled = nil end   -- (another button's values: shown at once)
                r.Refresh()
                r.Measure()
                y = y + r:GetHeight()
            end
        end
        local p = own and box.preview or box.hang
        box.preview:SetShown(p == box.preview)
        box.hang:SetShown(p == box.hang)
        y = math.max(y, 160)
        p:ClearAllPoints()
        p:SetPoint("TOPLEFT", box, "TOPLEFT", 0, 0)
        p:SetSize(DRAWER_SIDE, y)
        if own then
            p.previewKey = key
            UI.PreviewBox(p, "override", DRAWER_SIDE, y)
        else
            local icon = UI.RowIcon("d", key)
            if icon then
                UI.Hang(icon, p, y, function()
                    local r, s = p:GetRight(), p:GetEffectiveScale()
                    if r then return r * s, DRAWER_SIDE * s end
                end)
            end
        end
        box:SetHeight(y)
        row.amH = y + 6
        return row.amH
    end
    return { type = "custom", label = "", noSearch = true, fits = true,
        hidden = function() return not keyOf() end,
        build = function(row) row.amH = 1 end,
        height = function(row)
            local ok, h = pcall(fill, row)
            if ok then return h end
            Fail("DaylightUI page", h)
            return 1
        end,
        update = function(row)
            local key = keyOf()
            if not key then return end
            for _, box in ipairs(boxes) do
                if box.row == row and box.key == key then
                    for _, r in ipairs(box.rows) do
                        if r:IsShown() then r.Refresh() end
                    end
                end
            end
        end }
end

-- key, while that button's drawer is open
local function OpenKey(key)
    return UI.openKeys[key] and LiveButton(key) ~= nil and key or nil
end

-- On a category's title line: an arrow that opens all its drawers, or closes
-- them once all are open. Returns its refresh.
local function AllButton(card, keys)
    local API = DaylightUI.API
    UI.duiButtonsPage = card:GetParent()   -- (for RefreshDUIPage)
    local b = API.Button(card, API.Icon and "" or "v", 22)
    b:SetWidth(26)
    if card.title then
        b:SetPoint("RIGHT", card.title, "RIGHT", 0, 0)
    else
        b:SetPoint("TOPRIGHT", card, "TOPRIGHT", -14, -8)
    end
    local arrow
    if API.Icon then
        arrow = API.Icon(b, "ui-chevron.png", 10)
        arrow:SetPoint("CENTER", b, "CENTER", 0, 0)
    end
    local function tip()
        local n, open = UI.CountOpen(keys)
        GameTooltip:SetOwner(b, "ANCHOR_RIGHT")
        GameTooltip:AddLine(open == n and "Collapse all" or "Expand all")
        GameTooltip:AddLine("The overrides of every button in this category", 1, 1, 1)
        GameTooltip:Show()
    end
    b:HookScript("OnEnter", tip)
    b:HookScript("OnLeave", function() GameTooltip:Hide() end)
    b:SetScript("OnClick", function()
        UI.ToggleDrawers(keys)
        tip()
    end)
    return function()
        local n, open = UI.CountOpen(keys)
        b:SetShown(n > 0)
        if arrow then arrow:SetRotation((n > 0 and open == n) and math.pi or 0) end
    end
end

-- A row with its button's icon (key) and its switch before the name, and, for a button (key), an arrow at the
-- right end, which opens its drawer (Overrides). A custom row made of DaylightUI's public
-- pieces, as its own rows have their switch on the right.
local OVER_W = 26
-- isSet, reset: DaylightUI's reset arrow, shown while isSet() is true.
local function SwitchRow(label, key, hidden, get, set, isSet, reset)
    local item = { type = "custom", label = label, search = label, fits = true, hidden = hidden }
    item.build = function(row)
        local API = DaylightUI.API
        if row.line then row.line:SetAlpha(1) end   -- (custom rows hide the line above them)
        local sw = API.Switch(row)
        sw:SetPoint("LEFT", row, "LEFT", ICON_X + UI.ROW_ICON + 10, 0)
        local icon = key and UI.RowIcon("d", key, row)
        if icon then
            icon.at = { "LEFT", row, "LEFT", ICON_X, 0 }
        end
        local function flip()
            set(not get())
            RefreshDUIPage()
        end
        sw:SetScript("OnClick", flip)
        row:SetScript("OnMouseUp", function(_, button)   -- (anywhere on the row, as on DaylightUI's)
            if button == "LeftButton" then sw:Click() end
        end)
        local function leave() if row.Leave then row.Leave() end end
        row:HookScript("OnEnter", function() if row.hl then row.hl:Show() end end)
        sw:HookScript("OnLeave", leave)
        if icon then icon:HookScript("OnLeave", leave) end
        local name = API.Text(row, "body", "LEFT")
        name:SetPoint("LEFT", sw, "RIGHT", 10, 0)
        name:SetPoint("RIGHT", row, "RIGHT", -((key and OVER_W + 22 or 14) + (isSet and 24 or 0)), 0)
        name:SetText(Loc(label))
        local over, arrow
        if key and HasDrawers() then
            over = API.Button(row, API.Icon and "" or "v", 22)
            over:SetWidth(OVER_W)
            over:SetPoint("RIGHT", row, "RIGHT", -14, 0)
            if API.Icon then
                arrow = API.Icon(over, "ui-chevron.png", 10)
                arrow:SetPoint("CENTER", over, "CENTER", 0, 0)
            end
            over:HookScript("OnEnter", function(self)
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:AddLine("Overrides")
                GameTooltip:AddLine("This button's own popout settings", 1, 1, 1)
                GameTooltip:Show()
            end)
            over:HookScript("OnLeave", function() GameTooltip:Hide() end)
            over:SetScript("OnClick", function() UI.ToggleDrawers({ key }) end)
            over:HookScript("OnLeave", leave)
        end
        local back
        if isSet then
            back = CreateFrame("Button", nil, row)
            back:SetSize(16, 16)
            back:SetPoint("RIGHT", row, "RIGHT", -(over and OVER_W + 24 or 14), 0)
            local okIcon, icn = pcall(API.Icon, back, "ui-reset.png", 14)
            if okIcon and icn then
                icn:SetPoint("CENTER", back, "CENTER", 0, 0)
            else
                back:SetNormalTexture("Interface\\Buttons\\UI-RefreshButton")
            end
            back:SetScript("OnEnter", function(self)
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:AddLine(Loc("Reset"))
                GameTooltip:AddLine(Loc("Put this back to its default."), 1, 1, 1)
                GameTooltip:Show()
            end)
            back:SetScript("OnLeave", function() GameTooltip:Hide(); leave() end)
            back:SetScript("OnClick", function()
                GameTooltip:Hide()
                reset()
                RefreshDUIPage()
            end)
        end
        -- (a category's first row also puts the arrow for all on its title line)
        local all = item.amKeys and HasDrawers() and AllButton(row:GetParent(), item.amKeys)
        row.amRefresh = function()
            if all then all() end
            sw.SetOn(get() and true or false)
            if back then back:SetShown(isSet() and true or false) end
            if icon then icon.Refresh() end
            if over then over:SetShown(LiveButton(key) ~= nil) end
            if arrow then arrow:SetRotation(OpenKey(key) and math.pi or 0) end
        end
    end
    item.update = function(row) if row.amRefresh then row.amRefresh() end end
    return item
end

-- The Buttons page: a switch for every button this character could have, in
-- the Buttons page's groups (A-Z), each hidden while that button isn't there
-- (the stat buttons while one Buffs button is used, say).
local function ButtonGroups()
    local _, class = UnitClass("player")
    local all = {}
    for _, e in ipairs(CATALOG) do
        if not e.class or e.class == class then all[#all + 1] = e end
    end
    local byKey, placed = {}, {}
    for _, e in ipairs(all) do byKey[e.key] = e end
    local groups = { { label = "Your buttons", wide = true,
        items = { { type = "text", label = function() return Loc(UI.ROWS_NOTE) end } } } }
    local drawers = HasDrawers()
    -- (before.order: the buttons in that order, not A-Z; before.lead: how many
    -- of them come ahead of before's rows)
    local function add(name, list, before, after)
        local order = before and before.order
        if order then
            local rank = {}
            for i, key in ipairs(order) do rank[key] = i end
            table.sort(list, function(a, b) return (rank[a.key] or 99) < (rank[b.key] or 99) end)
        else
            table.sort(list, function(a, b)
                return tostring(Loc(UI.Name(a))):lower() < tostring(Loc(UI.Name(b))):lower()
            end)
        end
        local items = {}
        local keys = { before and (before.key or "buffs") or nil }
        local lead = before and before.lead or 0
        if before and lead == 0 then Rows(before, items) end
        for i, e in ipairs(list) do
            if before and lead > 0 and i == lead + 1 then Rows(before, items) end
            local key = e.key
            keys[#keys + 1] = key
            items[#items + 1] = SwitchRow(UI.Name(e), key,
                function()
                    local live = LiveButton(key)
                    return live == nil or live.oneBuff == true
                end,
                function() local live = LiveButton(key); return live ~= nil and Enabled(live) end,
                function(v)
                    local live = LiveButton(key)
                    if live then UI.SetEnabled(live, v) end
                end)
            if drawers then items[#items + 1] = Drawer(function() return OpenKey(key) end) end
        end
        if before and lead > 0 and #list <= lead then Rows(before, items) end
        if after then Rows(after, items) end
        if items[1] then items[1].amKeys = keys end
        if #items > 0 then groups[#groups + 1] = { label = name, items = items } end
    end
    for _, g in ipairs(UI.BUTTON_GROUPS) do
        local list = {}
        for _, key in ipairs(g.keys) do
            local e = byKey[key]
            if e then
                if not e.oneBuff then list[#list + 1] = e end
                placed[key] = true
            end
        end
        if g.buffs then
            -- combining, then (while combined) a switch per buff type, then the note on Other
            local before = {
                { type = "made", row = SwitchRow("Combine class-related buffs into one button", "buffs", nil,
                    function() return OneBuff() end, function(v) UI.SetOneBuff(v) end,
                    function() return OneBuff() end, function() UI.SetOneBuff(false) end) },
            }
            if drawers then
                before[#before + 1] = { type = "made", row = Drawer(function() return OpenKey("buffs") end) }
            end
            for _, part in ipairs(BUFF_PARTS) do
                before[#before + 1] = { type = "made", row = SwitchRow("Buffs: " .. (UI.PART_NAMES[part] or part), nil,
                    function() return not OneBuff() end,
                    function() return BuffParts()[part] == true end,
                    function(v) UI.SetBuffPart(part, v) end,
                    function() return UI.BuffPartChanged(part) end, function() UI.SetBuffPart(part, nil) end) }
            end
            local after = { { type = "text", text = function()
                return "Other: buffs that fit none of the above, such as attack power, regeneration or crit." end } }
            add(g.name, list, before, after)
        elseif g.food then
            -- Buff Food, the switch, then Food, Water and Food & Drink, and a note
            local before = { key = "combo", order = { "bufffood", "food", "water", "combo" },
                lead = byKey.bufffood and 1 or 0,
                { type = "made", row = SwitchRow("Combine food and water into one button", "combo", nil,
                    function() return ComboFood() end, function(v) UI.SetComboFood(v) end,
                    function() return ComboFood() end, function() UI.SetComboFood(false) end) },
            }
            -- (its own row: the link shows the item's tooltip on hover, UI.SetNote)
            local after = { { type = "made", row = CustomRow(function(holder, w)
                local fs = holder:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
                fs:SetPoint("TOPLEFT", holder, "TOPLEFT", 16, -4)
                fs:SetWidth(w - 32)
                fs:SetJustifyH("LEFT")
                UI.SetNote(fs, { noteItem = 13724,
                    note = "Food & Drink: items that restore health and mana at once, such as %s." })
                return (fs:GetStringHeight() or 14) + 10
            end) } }
            after[1].row.fits = true   -- (reads fine in a column, so its card stays one wide)
            add(g.name, list, before, after)
        else
            add(g.name, list)
        end
    end
    local other = {}
    for _, e in ipairs(all) do
        if not placed[e.key] then other[#other + 1] = e end
    end
    add("Other", other)
    if not drawers then groups[#groups + 1] = { label = "Per-Button Overrides", items = OverrideItems() } end
    -- your own buttons, one editable row each (Custom.lua); they come and go, so
    -- they share one drawer, with the button picked above it
    local function ownPicked()
        local e = UI.PopoutEntry()
        return e and e.custom and e or nil
    end
    local custom = { label = "Custom", items = {
        CustomRow(function(holder, w)
            return -UI.BuildCustomRows(holder, w, 16, 0, holder.amRefreshers, nil, "d") + 8
        end, UI.CustomStamp),
    } }
    if drawers then
        Rows({ { type = "choice", label = "Popout settings for",
            when = function() return next(UI.CustomTable()) ~= nil end,
            list = function()
                local list = { { key = "_none", label = "Pick a button" } }
                for _, e in ipairs(ALL) do
                    if e.custom then list[#list + 1] = { key = e.key, label = e.title } end
                end
                return list
            end,
            get = function() local e = ownPicked(); return e and e.key or "_none" end,
            set = function(v)
                UI.popoutKey = (v ~= "_none") and v or nil
                RefreshDUIPage()
            end } }, custom.items)
        custom.items[#custom.items + 1] = Drawer(function() local e = ownPicked(); return e and e.key end, true)
    end
    groups[#groups + 1] = custom
    return groups
end

-- our PAGES as DaylightUI pages: { id, label, desc, groups }
local function Pages()
    local pages = {}
    for _, page in ipairs(PAGES) do
        local groups
        if page.name == "Buttons" then
            groups = ButtonGroups()
        else
            groups = {}
            if page.header then groups[1] = PreviewGroup(page.header) end
            local sections = type(page.sections) == "function" and page.sections() or page.sections
            for _, section in ipairs(sections) do
                local items
                if type(section.items) == "table" then
                    items = Rows(section.items, {})
                end
                if items and #items > 0 then groups[#groups + 1] = { label = section.name, items = items } end
            end
        end
        pages[#pages + 1] = { id = string.lower(page.name), label = page.name, groups = groups }
    end
    return pages
end

-- Our section in DaylightUI's options window (once; from Init, after login,
-- so the class and the saved settings are known).
function RegisterDUI()
    if UI.duiRegistered then return end
    local API = DaylightUI and DaylightUI.API
    if type(API) ~= "table" or API.major ~= 1 then return end
    if not (DaylightUI.RegisterPlugin and DaylightUI.RegisterModule) then return end
    UI.duiRegistered = true
    local ok, err = pcall(function()
        DaylightUI:RegisterPlugin("AutoMacros", {
            needs = { 1, 3 },
            color = { 0.4, 0.8, 1 },
            short = "AutoMacros",
            blurb = "Consumable and teleport macros: buttons, highlight, popout and item learning.",
        })
        DaylightUI:RegisterModule(UI.DUI_MODULE, {
            plugin = "AutoMacros", label = "AutoMacros", defaults = {},
            options = { pages = Pages() },
        })
        -- the mini cooldowns follow its cooldown number look when it changes
        markTextLook = nil
        if API.On then
            API.On("SettingChanged", function(scope, path)
                if (scope == "ActionBars" and type(path) == "string" and path:find("^look%.cooldown"))
                    or (scope == "general" and (path == "font" or path == "textOutline")) then
                    markTextLook = nil
                    pcall(RefreshBandageMarks)
                end
            end)
        end
    end)
    if not ok then Fail("DaylightUI page", err) end
end

-- The mini cooldowns' numbers as DaylightUI's action bars draw their cooldown
-- numbers: font, outline, color (Action Bars: Cooldown number color), and its
-- size scaled to the mark (the setting is for a whole button). nil without
-- DaylightUI's action bars.
DUI_MARK_SCALE = 0.7
function DUIMarkText()
    local API = DaylightUI and DaylightUI.API
    if type(API) ~= "table" or not API.GetSetting then return nil end
    local ok, color = pcall(API.GetSetting, "ActionBars", "look.cooldownTextColor")
    if not ok or type(color) ~= "table" then return nil end
    local _, size = pcall(API.GetSetting, "ActionBars", "look.cooldownSize")
    local _, outline = pcall(API.GetSetting, "general", "textOutline")
    local okF, font = pcall(API.Font)
    return {
        font = okF and type(font) == "string" and font or nil,
        size = math.max(8, math.floor((type(size) == "number" and size or 14) * DUI_MARK_SCALE + 0.5)),
        outline = type(outline) == "string" and outline or "OUTLINE",
        color = color,
    }
end

-- Opens our section in DaylightUI's window at page (a PAGES name); false when
-- it can't.
function OpenDUIPage(page)
    if not UI.duiRegistered then return false end
    local P = DaylightUI and DaylightUI.OptionsPanel
    if type(P) ~= "table" or not P.Show then return false end
    local ok = pcall(P.Show, UI.DUIPageId(page or PAGES[1].name))
    return ok and P.IsShown and P.IsShown() or false
end
