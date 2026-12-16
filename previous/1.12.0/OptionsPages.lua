-- AutoMacros: Settings, part 2: the pages (PAGES), the page builder, Blizzard's
-- AddOns panel.

local ADDON, ns = ...
-- every file shares the addon's own table: names set here are seen by the
-- other files, anything else (the game's API) comes from _G
if not getmetatable(ns) then setmetatable(ns, { __index = _G }) end
setfenv(1, ns)

-- ---- the settings ----
UI.CHAT_CHOICES = {
    { key = "all", label = "All" },
    { key = "info", label = "Only info messages" },
    { key = "empty", label = "Only empty-button messages" },
    { key = "none", label = "None" },
}
UI.FALLBACK_CHOICES = {
    { key = "combo", label = "Use Food & Drink" },
    { key = "empty", label = "Leave the button empty" },
}

-- the Highlight page's switches (its other settings show only while they apply)
function UI.GlowOn() return DB().glow ~= false end
function UI.GlowPulses() return Style("glowPulse") and true or false end

-- a setting that shows or hides others changed: the open page is built again
function UI.LayoutChanged()
    if UI.RefreshPanels then pcall(UI.RefreshPanels) end
    if RefreshEUIPage then pcall(RefreshEUIPage, true) end
end

function UI.SToggle(label, key)
    return { type = "toggle", label = label,
        get = function() return Style(key) and true or false end,
        set = function(v) SetStyle(key, v) end }
end

-- What item learning knows: a heading ("Learned items: 44 (44 automatic, 0 by
-- hand).") and every learned item on its own line, "Name - Button, Button",
-- A-Z by name (for the copyable list on the General page).
function UI.LearnedText()
    local learned = DB().learned
    local n, auto, rows = 0, 0, {}
    if type(learned) == "table" then
        for id, rec in pairs(learned) do
            n = n + 1
            local byHand = type(rec) == "table" and rec.how == "manual"
            if not byHand then auto = auto + 1 end
            local t = {}
            for _, s in ipairs(type(rec) == "table" and rec.sets or {}) do t[#t + 1] = SetTitle(s) or s end
            rows[#rows + 1] = ItemRef(id) .. " - " .. (#t > 0 and table.concat(t, ", ") or "no button")
                .. (byHand and " (by hand, item " .. id .. ")" or "")
        end
    end
    table.sort(rows, function(a, b) return a:lower() < b:lower() end)
    local head = string.format("Learned items: %d (%d automatic, %d by hand).", n, auto, n - auto)
    return head, table.concat(rows, "\n")
end

-- The learned items as a scrolling list you can copy from: click it to select
-- everything, then Ctrl+C (an edit box, but typing in it changes nothing).
-- At x, y on parent, w wide; returns its height. (Blizzard's page; EllesmereUI's
-- shows UI.BuildLearnedNotes instead.)
function UI.BuildLearnedList(parent, x, y, w, refreshers)
    local head = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    head:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y - 4)
    head:SetJustifyH("LEFT")
    local listH = 120
    local ok, sf = pcall(CreateFrame, "ScrollFrame", nil, parent, "UIPanelScrollFrameTemplate")
    local templated = ok and sf
    if not templated then sf = CreateFrame("ScrollFrame", nil, parent) end
    sf:SetPoint("TOPLEFT", parent, "TOPLEFT", x + 4, y - 26)
    sf:SetSize(w - 34, listH)   -- (room for the scroll bar on its right)
    local bg = sf:CreateTexture(nil, "BACKGROUND")
    bg:SetPoint("TOPLEFT", sf, "TOPLEFT", -4, 4)
    bg:SetPoint("BOTTOMRIGHT", sf, "BOTTOMRIGHT", 4, -4)
    bg:SetColorTexture(0, 0, 0, 0.35)
    local eb = CreateFrame("EditBox", nil, sf)
    eb:SetMultiLine(true)
    eb:SetAutoFocus(false)
    eb:SetFontObject("GameFontHighlightSmall")
    -- (room around the text, so the top line isn't cut by the box's edge)
    eb:SetTextInsets(6, 6, 4, 4)
    if eb.SetSpacing then eb:SetSpacing(2) end
    eb:SetWidth(w - 46)
    eb:SetHeight(listH)
    sf:SetScrollChild(eb)
    if not templated then
        sf:EnableMouseWheel(true)
        sf:SetScript("OnMouseWheel", function(self, delta)
            local v = self:GetVerticalScroll() - delta * 20
            self:SetVerticalScroll(math.max(0, math.min(v, self:GetVerticalScrollRange())))
        end)
    end
    local text = ""
    -- read-only: anything typed is put back; clicking selects it all for copying
    eb:SetScript("OnTextChanged", function(self, byUser)
        if byUser then self:SetText(text); self:HighlightText() end
    end)
    eb:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
    eb:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    local hint = parent:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    hint:SetPoint("TOPLEFT", sf, "BOTTOMLEFT", -4, -8)
    hint:SetText(Loc("Click the list to select it all, then press Ctrl+C to copy it."))
    local function refresh()
        local h, body = UI.LearnedText()
        head:SetText(Loc(h))
        if body == "" then body = Loc("Nothing learned yet: carry some consumables.") end
        if body ~= text then
            text = body
            eb:SetText(body)
        end
    end
    refresh()
    refreshers[#refreshers + 1] = refresh
    return 26 + listH + 30
end

-- The learned items by button, for EllesmereUI's page: { { title = "Water",
-- names = { "Ice Cold Milk", ... } }, ... }, buttons A-Z, their items A-Z
-- ("(by hand)" marked); items that fit no button last, under "No button".
function UI.LearnedGroups()
    local learned, by, none = DB().learned, {}, nil
    if type(learned) == "table" then
        for id, rec in pairs(learned) do
            local byHand = type(rec) == "table" and rec.how == "manual"
            local name = ItemRef(id) .. (byHand and " (by hand)" or "")
            local sets = type(rec) == "table" and rec.sets or {}
            if #sets == 0 then
                none = none or { title = "No button", names = {} }
                none.names[#none.names + 1] = name
            end
            for _, s in ipairs(sets) do
                local t = SetTitle(s) or s
                by[t] = by[t] or { title = t, names = {} }
                by[t].names[#by[t].names + 1] = name
            end
        end
    end
    local groups = {}
    for _, g in pairs(by) do groups[#groups + 1] = g end
    table.sort(groups, function(a, b) return a.title:lower() < b.title:lower() end)
    if none then groups[#groups + 1] = none end
    for _, g in ipairs(groups) do
        table.sort(g.names, function(a, b) return a:lower() < b:lower() end)
    end
    return groups
end

-- The learned items on EllesmereUI's page, laid out like its Patch Notes: per
-- button its name in white and its items in gray below, on the page itself (its
-- own scroll bar scrolls them). The heading has a Copy list button (UI.ShowCopy).
-- Built once; when what was learned changes, the page is built again.
function UI.BuildLearnedNotes(parent, x, y, w, refreshers)
    local head = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    head:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y - 6)
    head:SetJustifyH("LEFT")
    UI.Skin("Font", head)
    local copy = MakeButton(parent, x + w - 110, y, 110, "Copy list", function()
        local h, body = UI.LearnedText()
        UI.ShowCopy(h, body ~= "" and body or Loc("Nothing learned yet."))
    end)
    UI.Skin("Button", copy)
    UI.Skin("WhiteButtonLabel", copy)
    local top = y - 36
    local function line(template, text, r, g, b)
        local fs = parent:CreateFontString(nil, "OVERLAY", template)
        fs:SetPoint("TOPLEFT", parent, "TOPLEFT", x, top)
        fs:SetWidth(w)
        fs:SetJustifyH("LEFT")
        UI.Skin("Font", fs)
        fs:SetTextColor(r, g, b)
        fs:SetText(text)
        top = top - math.ceil(fs:GetStringHeight() or 12)
        return fs
    end
    local groups = UI.LearnedGroups()
    if #groups == 0 then
        line("GameFontHighlightSmall", Loc("Nothing learned yet: carry some consumables."), 0.6, 0.6, 0.6)
    end
    for _, g in ipairs(groups) do
        line("GameFontHighlight", Loc(g.title) .. "  |cff808080(" .. #g.names .. ")|r", 1, 1, 1)
        top = top - 4
        line("GameFontHighlightSmall", table.concat(g.names, ", "), 0.6, 0.6, 0.6)
        top = top - 14
    end
    local _, built = UI.LearnedText()
    local function refresh()
        local h, body = UI.LearnedText()
        head:SetText(Loc(h))
        -- something new learned (or a name come in): lay it out again
        if body ~= built and parent:IsVisible() then
            built = body
            RefreshEUIPage(true)
        end
    end
    refresh()
    refreshers[#refreshers + 1] = refresh
    return y - top
end

-- A window holding text to copy out of the game (Ctrl+C), e.g. the learned list.
function UI.ShowCopy(title, text)
    local f = UI.copyFrame
    if not f then
        local W, H = 420, 320
        -- (named, so Escape can close it: UISpecialFrames holds names)
        local ok
        ok, f = pcall(CreateFrame, "Frame", "AutoMacrosCopy", UIParent, "BasicFrameTemplateWithInset")
        if not ok or not f then
            f = CreateFrame("Frame", "AutoMacrosCopy", UIParent)
            local bg = f:CreateTexture(nil, "BACKGROUND")
            bg:SetAllPoints()
            bg:SetColorTexture(0.05, 0.05, 0.05, 0.92)
            local close = Template("Button", f, "UIPanelCloseButton")
            if close then close:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0) end
        end
        f:SetSize(W, H)
        f:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
        f:SetFrameStrata("FULLSCREEN_DIALOG")   -- (above the settings windows)
        f:SetToplevel(true)
        f:SetMovable(true)
        f:SetClampedToScreen(true)
        f:EnableMouse(true)
        f:RegisterForDrag("LeftButton")
        f:SetScript("OnDragStart", f.StartMoving)
        f:SetScript("OnDragStop", f.StopMovingOrSizing)
        if type(UISpecialFrames) == "table" then table.insert(UISpecialFrames, "AutoMacrosCopy") end
        f.title = f.TitleText or (f.TitleContainer and f.TitleContainer.TitleText)
        if not f.title then
            f.title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
            f.title:SetPoint("TOP", f, "TOP", 0, -8)
        end
        local okS, sf = pcall(CreateFrame, "ScrollFrame", nil, f, "UIPanelScrollFrameTemplate")
        if not (okS and sf) then
            sf = CreateFrame("ScrollFrame", nil, f)
            sf:EnableMouseWheel(true)
            sf:SetScript("OnMouseWheel", function(self, delta)
                local v = self:GetVerticalScroll() - delta * 20
                self:SetVerticalScroll(math.max(0, math.min(v, self:GetVerticalScrollRange())))
            end)
        end
        sf:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -34)
        sf:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -34, 44)
        local eb = CreateFrame("EditBox", nil, sf)
        eb:SetMultiLine(true)
        eb:SetAutoFocus(false)
        eb:SetFontObject("GameFontHighlightSmall")
        eb:SetTextInsets(4, 4, 4, 4)
        if eb.SetSpacing then eb:SetSpacing(2) end
        eb:SetWidth(W - 48 - 12)
        eb:SetHeight(H - 78)
        sf:SetScrollChild(eb)
        -- read-only: anything typed is put back
        eb:SetScript("OnTextChanged", function(self, byUser)
            if byUser then self:SetText(f.text or ""); self:HighlightText() end
        end)
        eb:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
        eb:SetScript("OnEscapePressed", function() f:Hide() end)
        f.eb = eb
        f.hint = UI.SmallText(f, "Press Ctrl+C to copy it.")
        f.hint:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 16, 20)
        f.close = MakeButton(f, W - 16 - 90, -(H - 14 - 22), 90, "Close", function() f:Hide() end)
        -- with EllesmereUI's styling on: its window, button and scroll bar
        if SkinActive() then
            UI.Skin("Shell", f)
            UI.Skin("Inset", f.Inset)
            UI.Skin("CloseButton", f.CloseButton)
            UI.Skin("ScrollBar", sf.ScrollBar)
            UI.Skin("Button", f.close)
            UI.Skin("WhiteButtonLabel", f.close)
            UI.Skin("Font", f.title)
            UI.Skin("Font", f.hint)
        end
        UI.copyFrame = f
    end
    f.text = text
    f.title:SetText(Loc(title or ""))
    f.eb:SetText(text)
    f:Show()
    f:Raise()
    f.eb:SetFocus()
    f.eb:HighlightText()
end

-- true while buttons use Blizzard's art (no EllesmereUI look): for settings
-- that only apply then (an item's "when")
function UI.BlizzLook() return ButtonLook() == nil end

UI.ButtonSize = BLIZZ_ART.BarButtonSize   -- (the demo button's size)

-- the widest the flyout indicator goes: your buttons' width, or on Blizzard's
-- rounded buttons the straight part of their top edge
function UI.TabMaxWidth()
    local w = UI.ButtonSize()
    if BLIZZ_ART.Rounded() then w = math.floor(w * (1 - 2 * BLIZZ_ART.CORNER)) end
    return w
end

-- a setting's number, or what its function returns (a slider's max, say)
function UI.Num(v)
    if type(v) == "function" then return v() end
    return v
end

-- Items listed in pairs where they can share a row: on the EllesmereUI page
-- two toggles, sliders or dropdowns next to each other go side by side.
-- An item with when = function shows only while it returns true.
PAGES = {
    -- the first page is the one AutoMacros opens on (named AutoMacros in the
    -- options tree, the others under it)
    -- (stamp: built again when the companion setting is switched, see its items' when)
    { name = "General", stamp = function() return tostring(CompanionOn()) end, sections = {
        { name = "Tooltips and labels", items = {
            { type = "toggle", label = "Clean \"No X in inventory\" tooltip",
                get = function() return not DB().stockTooltip end, set = function(v) DB().stockTooltip = not v end },
            { type = "toggle", label = "Hide macro names on buttons",
                get = function() return not DB().showNames end,
                set = function(v) DB().showNames = not v; Refresh() end },
            { type = "color", label = "Tooltip text color", key = "tooltipColor" },
        } },
        { name = "Chat", items = {
            -- which of its own messages the addon prints: info (items learned, buttons
            -- turned on, macros removed; db.quiet hides them) and the "No water in
            -- inventory." line when you click an empty button (db.noEmptyMsg)
            { type = "choice", label = "Chat messages", list = function() return UI.CHAT_CHOICES end,
                get = function()
                    local info, empty = not DB().quiet, not DB().noEmptyMsg
                    if info and empty then return "all" end
                    if info then return "info" end
                    return empty and "empty" or "none"
                end,
                set = function(v)
                    DB().quiet = (v == "empty" or v == "none") or nil
                    DB().noEmptyMsg = (v == "info" or v == "none") or nil
                end },
        } },
        { name = "Food and water", items = {
            -- out of food (water): the Food / Water button uses a Food & Drink item
            { type = "choice", label = "Out of food or water", list = function() return UI.FALLBACK_CHOICES end,
                get = function() return DB().noComboFallback and "empty" or "combo" end,
                set = function(v) DB().noComboFallback = (v == "empty") or nil; Refresh() end },
        } },
        -- (only where there is a pet journal: Companion.lua)
        { name = "Companion", when = CompanionsHere, items = {
            { type = "toggle", label = "Keep a companion out (this character)",
                get = function() return CompanionOn() end,
                set = function(v) SetCompanion("on", v or nil); UI.LayoutChanged() end },
            { type = "choice", label = "Which one", when = CompanionOn,
                list = function() return COMPANION_MODES end,
                get = function() return CompanionSettings().mode or "favorite" end,
                set = function(v) SetCompanion("mode", v) end },
            { type = "toggle", label = "Also in dungeons and raids", when = CompanionOn,
                get = function() return CompanionSettings().instances == true end,
                set = function(v) SetCompanion("instances", v or nil) end },
        } },
        { name = "Item learning", items = {
            { type = "learned" },
        } },
        { name = "Appearance", items = {
            { type = "eui", items = {
                { type = "toggle", label = "Use EllesmereUI styling",
                    get = function() return Style("euiSkin") and true or false end,
                    set = function(v)
                        SetStyle("euiSkin", v)
                        -- the Flyout tab shows different item options for each look
                        if EllesmereUI and EllesmereUI.RefreshPage then pcall(EllesmereUI.RefreshPage, EllesmereUI, true) end
                        RefreshOptions()
                    end },
            } },
            -- DaylightUI (its Action Bars module): popout items in its button look
            { type = "toggle", label = "Use DaylightUI styling", when = function() return DaylightAPI() ~= nil end,
                get = function() return Style("duiSkin") ~= false end,
                set = function(v)
                    SetStyle("duiSkin", v)
                    RefreshOptions()
                end },
            { type = "button", label = "Reset appearance", action = function() ResetStyle() end, refreshAll = true },
        } },
        -- which version is running (from the .toc)
        { name = "About", items = {
            { type = "text", height = 24,
              text = function() return "AutoMacros " .. (AddonVersion() or "(version unknown)") end },
        } },
    } },
    -- previewH: the preview strip's fixed height on Blizzard's pages (see UI.FitHeader);
    -- previewSide = "right": the preview in a column right of the settings instead
    -- (stamp: built again when the buttons change, e.g. a new one of your own,
    -- or what one of yours holds)
    -- (a page may also have build = fn(parent, width) -> y: one that lays itself out)
    { name = "Buttons", header = "buttons", previewH = 160, sections = UI.ButtonSections,
        stamp = function() return UI.ButtonsStamp() .. "|" .. UI.CustomStamp() end },
    -- Only what applies is shown (Lewis): with the highlight off nothing else, and
    -- Pulse time only while it pulses. stamp: built again when either changes.
    { name = "Highlight", header = "glow", previewH = 120,
      stamp = function() return tostring(UI.GlowOn()) .. tostring(UI.GlowPulses()) end,
      sections = {
        { name = "Highlight", items = {
            { type = "toggle", label = "Highlight empty buttons",
                get = function() return UI.GlowOn() end,
                set = function(v) DB().glow = v; RefreshGlow(); UI.LayoutChanged() end },
            -- the look: texture and color, then how thick
            { type = "choice", label = "Texture", key = "glowTexture", when = UI.GlowOn,
                list = function() return TextureChoices(true) end },
            { type = "color", label = "Color", key = "glowColor", alpha = true, when = UI.GlowOn },
            -- solid: the border's width, inside the button; soft glow: how far it reaches in
            { type = "range", label = "Thickness", key = "glowThickness", min = 1, max = 5, step = 1, when = UI.GlowOn },
            -- then the pulse, and how long one takes
            { type = "toggle", label = "Pulse", when = UI.GlowOn,
                get = function() return UI.GlowPulses() end,
                set = function(v) SetStyle("glowPulse", v); UI.LayoutChanged() end },
            { type = "range", label = "Pulse time", key = "glowSpeed", min = 0.2, max = 2, step = 0.1,
                when = function() return UI.GlowOn() and UI.GlowPulses() end },
        } },
    } },
    -- (which way each popout opens: right-click its icon on the Buttons page)
    -- (stamp: built again when the buttons that are on change, for "Per-Button Overrides")
    { name = "Popout", header = "flyout", previewSide = "right", stamp = function() return UI.EnabledStamp() end,
      sections = {
        -- what every popout does; a button can set its own at the bottom
        { name = "Global Behavior", items = {
            -- one row: "Popout on hover [x]   Close delay <slider>"
            { type = "row", items = {
                { type = "toggle", label = "Popout on hover",
                    get = function() return not DB().noFlyout end,
                    set = function(v) DB().noFlyout = not v; Refresh() end },
                { type = "range", label = "Close delay", key = "closeDelay", min = 0.1, max = 1.5, step = 0.1 },
            } },
            -- what a click on an item does: use it and/or make it the button's item
            -- (a change in combat reaches the popout when combat ends)
            { type = "choice", label = "Clicking an item", list = function() return POPOUT_CLICKS end,
                get = function() return PopoutClick() end,
                set = function(v)
                    DB().popoutClick = (v ~= "useset") and v or nil
                    pcall(PrepareSecure)
                end },
            -- a key to hold for a popout to open on hover (none = always)
            { type = "choice", label = "Show with", list = function() return POPOUT_MODIFIERS end,
                get = function() return PopoutModifier() end,
                set = function(v)
                    DB().popMod = (v ~= "none") and v or nil
                    pcall(PrepareSecure)
                end },
            -- the hover on everything drawn like an action button (items, previews);
            -- Default is your action bars' own hover; its opacity applies to every mode.
            -- A button can have its own (Per-Button Overrides).
            { type = "color", label = "Hover", key = "entryHover", alpha = true },
            -- the small icons over a button (Recently Bandaged, Cannibalize's and
            -- the healthstone's cooldown); on unless switched off
            { type = "toggle", label = "Mini cooldowns",
                get = function() return not DB().noMiniCooldowns end,
                set = function(v) DB().noMiniCooldowns = (not v) or nil; pcall(RefreshBandageMarks) end },
        } },
        { name = "Popout indicator", items = {
            { type = "color", label = "Color", key = "tabColor", alpha = true },
            { type = "range", label = "Width", key = "tabWidth", min = 0, max = UI.TabMaxWidth, step = 1 },
            { type = "range", label = "Height", key = "tabHeight", min = 1, max = 5, step = 1 },
            { type = "choice", label = "Texture", key = "tabTexture", list = function() return TextureChoices(false) end },
        } },
        { name = "Items", items = {
            -- with EllesmereUI's or DaylightUI's look the items copy its Action Bars settings
            { type = "text", height = 34, when = function() return EUIButtonLook() ~= nil end,
                text = function() return "Items look like your EllesmereUI action bars: border, icon zoom, and the hover"
                    .. " and pushed effects from its Bar Animations page." end },
            { type = "text", height = 34, when = function() return EUIButtonLook() == nil and DaylightLook() ~= nil end,
                text = function() return "Items look like your DaylightUI action bars: border style, color, corners,"
                    .. " shadow, icon zoom, and the hover and pressed shades." end },
            -- 0..200 so 100 (your action bar buttons' size) sits in the middle, half
            -- size to the left, double to the right; it stops at 50 (floor)
            { type = "range", label = "Item size", key = "itemScale", min = 0, max = 200, step = 10, fmt = "%d%%",
                floor = 50 },
            -- the popup's background: Blizzard's action bar art, on or off as the
            -- bar art can be in Edit Mode (EllesmereUI's look has none)
            { type = "toggle", label = "Show background", when = UI.BlizzLook,
                get = function() return Style("flyoutArt") ~= false end,
                set = function(v) SetStyle("flyoutArt", v) end },
            -- greyed out with the bar background on: the items then use the main bar's spacing
            { type = "range", label = "Item spacing", key = "entrySpacing", min = 0, max = 10, step = 1,
                disabled = function() return BLIZZ_ART.PopupArt() end },
        } },
        -- one button at a time: its direction and its own "Clicking an item"
        -- (the items are made when the page is built: the buttons that are on)
        { name = "Per-Button Overrides", items = function() return UI.EachButtonItems() end },
    } },
}

-- a tab's sections; one with when = function shows only while it returns true
function UI.PageSections(page)
    local all = page.sections
    if type(all) == "function" then all = all() end
    local list = {}
    for _, section in ipairs(all) do
        if not section.when or section.when() then list[#list + 1] = section end
    end
    return list
end

-- the settings' labels in the reader's spelling (see Loc), done once
function UI.LocItems(items)
    for _, item in ipairs(items) do
        item.label = Loc(item.label)
        if item.items then UI.LocItems(item.items) end
    end
end
for _, page in ipairs(PAGES) do
    if type(page.sections) == "table" then
        for _, section in ipairs(page.sections) do
            if type(section.items) == "table" then UI.LocItems(section.items) end
        end
    end
end

UI.PAIRABLE = { toggle = true, range = true, choice = true }

-- Colours share a row too when EllesmereUI can put a swatch next to a dropdown,
-- as its Action Bars page does: mode dropdown with the colour swatch beside it.
function UI.Pairable(item)
    if UI.PAIRABLE[item.type] then return true end
    -- several ticked at once: EllesmereUI's checkbox dropdown (as its "EUI Buttons")
    if item.type == "multi" then return EllesmereUI and EllesmereUI.BuildVisOptsCBDropdown ~= nil end
    return item.type == "color" and EllesmereUI and EllesmereUI.BuildColorSwatch ~= nil
end

-- The colour swatch inside one half of a DualRow, left of its dropdown. It
-- shows the colour drawn now; picking one switches the mode to Custom.
function UI.InlineSwatch(region, item)
    if item.type ~= "color" or type(region) ~= "table" or not region._control then return end
    local key = item.key
    local ok, sw, refresh = pcall(EllesmereUI.BuildColorSwatch, region, region:GetFrameLevel() + 5,
        function() local c = StyleColor(key); return c[1], c[2], c[3], c[4] or 1 end,
        function(r, g, b, a)
            SetColor(key, r, g, b, item.alpha and a or nil)
            RefreshEUIPage()
        end, item.alpha and true or false, 20)
    if not ok or type(sw) ~= "table" then return end
    pcall(function()
        sw:ClearAllPoints()
        sw:SetPoint("RIGHT", region._control, "LEFT", -12, 0)
        region._lastInline = sw
    end)
    if type(refresh) == "function" and EllesmereUI.RegisterWidgetRefresh then
        pcall(EllesmereUI.RegisterWidgetRefresh, function() pcall(refresh) end)
    end
end

-- A "multi" item in one half of a DualRow on EllesmereUI's page: its checkbox
-- dropdown (EllesmereUI.BuildVisOptsCBDropdown, which stays open while you tick
-- and names what is ticked) in place of the placeholder dropdown from UI.NativeCfg.
function UI.MultiDropdown(region, item)
    if item.type ~= "multi" or type(region) ~= "table" or EllesmereUI._prebuilding then return end
    local items = {}
    for _, t in ipairs(item.list()) do items[#items + 1] = { key = t.key, label = Loc(t.label) } end
    local ok, dd, refresh = pcall(EllesmereUI.BuildVisOptsCBDropdown, region, 210, region:GetFrameLevel() + 2,
        items, function(k) return item.isOn(k) end, function(k, v) item.set(k, v) end)
    if not ok or type(dd) ~= "table" then return end
    pcall(function()
        if region._control then region._control:Hide() end
        local PP = EllesmereUI.PP or EllesmereUI.PanelPP
        if PP and PP.Point then PP.Point(dd, "RIGHT", region, "RIGHT", -20, 0)
        else dd:SetPoint("RIGHT", region, "RIGHT", -20, 0) end
        region._control = dd
        region._lastInline = nil
    end)
    if type(refresh) == "function" and EllesmereUI.RegisterWidgetRefresh then
        pcall(EllesmereUI.RegisterWidgetRefresh, refresh)
    end
end

-- Greys out (or brings back) a setting on our pages, as Blizzard's do for
-- options that do not apply: its label grey, its control faded and not usable.
function UI.SetWidgetEnabled(w, label, on)
    if w.SetEnabled then
        pcall(w.SetEnabled, w, on)
    elseif w.Enable and w.Disable then
        if on then w:Enable() else w:Disable() end
    end
    if w.EnableMouse then pcall(w.EnableMouse, w, on) end   -- (home-made slider)
    w:SetAlpha(on and 1 or 0.5)
    if label then label:SetFontObject(on and "GameFontNormal" or "GameFontDisable") end
end

-- a dropdown's values (key -> label) and their order, from a { key, label } list
function UI.Choices(list)
    local values, order = {}, {}
    for _, t in ipairs(list) do
        values[t.key] = t.label
        order[#order + 1] = t.key
    end
    return values, order
end

-- The EllesmereUI widget config for a toggle, slider, dropdown or colour mode
-- (a DualRow half); the widgets on Blizzard's options page use its get/set too.
function UI.NativeCfg(item)
    if item.type == "color" then
        local key = item.key
        local values, order = UI.Choices(ColorModeChoices(key))
        return { type = "dropdown", text = item.label, values = values, order = order,
            getValue = function() return ColorMode(key) end,
            setValue = function(v) SetColorMode(key, v); RefreshEUIPage() end }
    end
    if item.type == "toggle" then
        return { type = "toggle", text = item.label, getValue = item.get, setValue = item.set }
    end
    if item.type == "multi" then   -- (a stand-in: UI.MultiDropdown puts the real one in its place)
        return { type = "dropdown", text = item.label, values = { _placeholder = "..." },
            order = { "_placeholder" }, getValue = function() return "_placeholder" end, setValue = function() end }
    end
    -- a style value, unless the item brings its own get / set
    local get = item.get or function() return Style(item.key) end
    local set = item.set or function(v) SetStyle(item.key, v) end
    if item.type == "range" then
        -- floor: the track starts lower (to centre a value) but stops there
        local floor = item.floor
        local setter = floor and function(v) set(math.max(floor, tonumber(v) or floor)) end or set
        return { type = "slider", text = item.label, min = item.min, max = UI.Num(item.max), step = item.step,
            getValue = get, setValue = setter,
            valueSnap = floor and function(v) return math.max(floor, v) end or nil }
    end
    local values, order = UI.Choices(item.list())
    return { type = "dropdown", text = item.label, values = values, order = order, getValue = get, setValue = set }
end

-- Builds one section into parent, starting at y0 (negative = down), and returns
-- the y below its last row. native: parent is an EllesmereUI page, so its own
-- widgets are used (any that fail fall back to ours).
function BuildPage(parent, group, x0, y0, native)
    local y = y0
    parent.amRefreshers = parent.amRefreshers or {}
    local refreshers = parent.amRefreshers
    local W = native and EllesmereUI and EllesmereUI.Widgets or nil
    -- one EllesmereUI widget: returns its height and frame, or nil when it could not be made
    local function Native(name, ...)
        if not (W and W[name]) then return nil end
        local ok, f, h = pcall(W[name], W, parent, ...)
        if ok and f then return (type(h) == "number") and h or 50, f end
        return nil
    end
    local headerH = Native("SectionHeader", group.name:upper(), y)
    if headerH then
        y = y - headerH
    else
        -- as a subsection heading on Blizzard's options pages: large white text
        local title = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
        title:SetPoint("TOPLEFT", parent, "TOPLEFT", x0, y - 10)
        title:SetText(Loc(group.name))
        y = y - 40
    end
    local items = {}
    -- (items may be a function: a list made when the page is built)
    local groupItems = type(group.items) == "function" and group.items() or group.items
    for _, item in ipairs(groupItems) do
        if item.when and not item.when() then
            -- not shown with the current look
        elseif item.type == "eui" or (item.type == "row" and W) then
            -- (EllesmereUI's page pairs a row's items by itself)
            if item.type == "row" or EllesmereUI then
                for _, sub in ipairs(item.items) do items[#items + 1] = sub end
            end
        else
            items[#items + 1] = item
        end
    end
    -- as on Blizzard's options pages: gold labels indented under the heading,
    -- every control in one column further right
    -- (a narrow page, beside a preview column, sets parent.amNarrow: controls
    -- start sooner and the wide rows are more compact)
    local lx = native and x0 or x0 + 30
    local ctlX = native and x0 + 190 or x0 + (parent.amNarrow and 170 or 240)
    -- notes and lists line up with the labels: on EllesmereUI's page its rows
    -- sit CONTENT_PAD (45) in and their labels 20 further
    local pw = (parent:GetWidth() or 0) > 0 and parent:GetWidth() or UI.CONTENT_W
    local tx = native and (tonumber(EllesmereUI and EllesmereUI.CONTENT_PAD) or 45) + 20 or lx
    local tw = pw - tx - (native and tx or 20)

    -- one item on a row of its own; returns the row's height
    local function BuildItem(item)
        local rowH
        if item.type == "toggle" then
            rowH = Native("Toggle", item.label, y, item.get, item.set)
            if not rowH then
                MakeLabel(parent, item.label, lx, y - 2)
                refreshers[#refreshers + 1] = MakeToggle(parent, ctlX, y, item.get, item.set).refresh
            end
        elseif item.type == "color" then
            local key = item.key
            -- mode on the left, the custom colour on the right; picking a
            -- colour there switches the mode to Custom
            rowH = Native("DualRow", y, UI.NativeCfg(item),
                { type = "colorpicker", text = Loc("Custom color"), hasAlpha = item.alpha,
                  getValue = function() local c = Style(key); return c[1], c[2], c[3], c[4] or 1 end,
                  setValue = function(r, g, b, a)
                      SetColor(key, r, g, b, item.alpha and a or nil)
                      RefreshEUIPage()
                  end })
            if not rowH then
                MakeLabel(parent, item.label, lx, y - 2)
                refreshers[#refreshers + 1] = MakeColor(parent, ctlX, y, key, item.alpha).refresh
            end
        elseif item.type == "range" then
            local c = UI.NativeCfg(item)
            rowH = Native("Slider", item.label, y, c.min, c.max, c.step, c.getValue, c.setValue)
            if not rowH then
                local fs = MakeLabel(parent, item.label, lx, y - 2)
                -- as wide as a color row, so its value lines up with the opacity values
                local s = MakeSlider(parent, ctlX, y, RowLayout(parent).fullW, c.min, c.max, c.step,
                    c.getValue, c.setValue, item.fmt)
                refreshers[#refreshers + 1] = s.refresh
                if item.disabled then   -- greyed out while it does not apply
                    local function update() UI.SetWidgetEnabled(s, fs, not item.disabled()) end
                    update()
                    refreshers[#refreshers + 1] = update
                end
            end
        elseif item.type == "choice" then
            local c = UI.NativeCfg(item)
            rowH = Native("Dropdown", item.label, y, c.values, c.getValue, c.setValue, c.order)
            if not rowH then
                MakeLabel(parent, item.label, lx, y - 2)
                refreshers[#refreshers + 1] = MakeChoice(parent, ctlX, y, 150, item.list, c.getValue, c.setValue).refresh
            end
        elseif item.type == "multi" then
            -- several ticked at once (list, isOn, set, summary): a dropdown of
            -- checkboxes on Blizzard's page; on EllesmereUI's its own switches in a
            -- grid (its dropdowns take one choice and keep their list as built)
            local toggles = {}
            for _, t in ipairs(item.list()) do
                toggles[#toggles + 1] = { label = t.label,
                    get = function() return item.isOn(t.key) end, set = function(v) item.set(t.key, v) end }
            end
            if W then
                rowH = BuildItem({ type = "togglegrid", toggles = toggles })
            else
                MakeLabel(parent, item.label, lx, y - 2)
                local dd = MakeMulti(parent, ctlX, y, 170, item.list, item.isOn,
                    function(k) item.set(k, not item.isOn(k)) end, item.summary)
                if dd then
                    refreshers[#refreshers + 1] = dd.refresh
                else
                    -- (no dropdown on this client: the same as checkboxes, on the rows below)
                    local top = y
                    y = y - ROW   -- (under the label)
                    rowH = ROW + BuildItem({ type = "togglegrid", toggles = toggles })
                    y = top
                end
            end
        elseif item.type == "button" then
            local function after()
                if item.refreshAll then RefreshOptions() end
            end
            rowH = Native("Button", item.label, y, function() item.action(nil); after() end)
            if not rowH then
                local b
                b = MakeButton(parent, lx, y, 170, item.label, function() item.action(b); after() end)
                rowH = 30
            end
        elseif item.type == "row" then
            -- a checkbox and a slider side by side: "Label [x]   Label <slider>"
            local a, s = item.items[1], item.items[2]
            MakeLabel(parent, a.label, lx, y - 2)
            refreshers[#refreshers + 1] = MakeToggle(parent, ctlX, y, a.get, a.set).refresh
            -- its slider where a color row's opacity slider is, the same width
            local L = RowLayout(parent)
            MakeLabel(parent, s.label, ctlX + 40, y - 2, L.shortX - 40)
            local c = UI.NativeCfg(s)
            refreshers[#refreshers + 1] = MakeSlider(parent, ctlX + L.shortX, y, L.shortW,
                c.min, c.max, c.step, c.getValue, c.setValue).refresh
        elseif item.type == "text" then
            local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            fs:SetPoint("TOPLEFT", parent, "TOPLEFT", tx, y - 4)
            fs:SetWidth(tw)
            fs:SetJustifyH("LEFT")
            refreshers[#refreshers + 1] = function() fs:SetText(Loc(item.text())) end
            fs:SetText(Loc(item.text()))
            rowH = item.height or 70
        elseif item.type == "learned" then
            -- every learned item, in a list you can scroll and copy from
            if W then   -- (EllesmereUI's page: laid out like its Patch Notes)
                rowH = UI.BuildLearnedNotes(parent, tx, y, tw, refreshers)
            else
                rowH = UI.BuildLearnedList(parent, tx, y, tw, refreshers)
            end
        elseif item.type == "customrows" then
            -- your own buttons, one row each (Custom.lua)
            local w = (parent:GetWidth() or 0) > 0 and parent:GetWidth() or UI.CONTENT_W
            if W then
                -- on EllesmereUI's page: from where its labels start to where its
                -- rows end (Delete's right edge is at w - 10)
                rowH = y - UI.BuildCustomRows(parent, w - tx + 10, tx, y, refreshers, true)
            else
                rowH = y - UI.BuildCustomRows(parent, w, lx, y, refreshers)
            end
        elseif item.type == "buttongrid" then
            -- checkboxes in a grid: UI.GRID_COLS to a row on Blizzard's page,
            -- three on EllesmereUI's (its TripleRow)
            local cols = W and 3 or UI.GRID_COLS
            local pw = (parent:GetWidth() or 0) > 0 and parent:GetWidth() or UI.CONTENT_W
            local colW = math.floor((pw - lx - 10) / cols)
            local h = 0
            for i = 1, #item.entries, cols do
                local th
                if W then
                    local cfgs = {}
                    for j = 0, 2 do
                        local e = item.entries[i + j]
                        if e then
                            cfgs[j + 1] = { type = "toggle", text = UI.Name(e) .. (e.custom and " (custom)" or ""),
                                getValue = function() return Enabled(e) end,
                                setValue = function(v) UI.SetEnabled(e, v) end }
                        end
                    end
                    th = Native("TripleRow", y - h, cfgs[1], cfgs[2], cfgs[3], { 0.34, 0.33 })
                end
                if not th then
                    for j = 0, cols - 1 do
                        local e = item.entries[i + j]
                        if e then
                            local x = lx + j * colW
                            refreshers[#refreshers + 1] = MakeToggle(parent, x, y - h,
                                function() return Enabled(e) end, function(v) UI.SetEnabled(e, v) end).refresh
                            local fs = MakeLabel(parent, "", x + 26, y - h - 2, colW - 30)
                            -- "(3)" while it is off and you carry or can make some (as the green number on its icon)
                            local function label()
                                local n = UI.CouldUse(e)
                                fs:SetText(Loc(UI.Name(e) .. (e.custom and " (custom)" or ""))
                                    .. (n > 0 and (" " .. UI.HAVE_COLOR .. "(" .. n .. ")|r") or ""))
                            end
                            label()
                            refreshers[#refreshers + 1] = label
                        end
                    end
                    th = ROW
                end
                h = h + th
            end
            rowH = h
        elseif item.type == "togglegrid" then
            -- plain on/off settings in the same grid (item.toggles: { label, get, set })
            local cols = W and 3 or UI.GRID_COLS
            local pw = (parent:GetWidth() or 0) > 0 and parent:GetWidth() or UI.CONTENT_W
            local colW = math.floor((pw - lx - 10) / cols)
            local h = 0
            for i = 1, #item.toggles, cols do
                local th
                if W then
                    local cfgs = {}
                    for j = 0, 2 do
                        local t = item.toggles[i + j]
                        if t then
                            cfgs[j + 1] = { type = "toggle", text = Loc(t.label), getValue = t.get, setValue = t.set }
                        else
                            cfgs[j + 1] = { type = "spacer" }   -- (keeps the row's columns in line)
                        end
                    end
                    th = Native("TripleRow", y - h, cfgs[1], cfgs[2], cfgs[3], { 0.34, 0.33 })
                end
                if not th then
                    for j = 0, cols - 1 do
                        local t = item.toggles[i + j]
                        if t then
                            local x = lx + j * colW
                            refreshers[#refreshers + 1] = MakeToggle(parent, x, y - h, t.get, t.set).refresh
                            MakeLabel(parent, t.label, x + 26, y - h - 2, colW - 30)
                        end
                    end
                    th = ROW
                end
                h = h + th
            end
            rowH = h
        end
        return rowH or ROW
    end

    local i = 1
    while i <= #items do
        local item, nxt = items[i], items[i + 1]
        local rowH
        if W and UI.Pairable(item) and nxt and UI.Pairable(nxt) and not item.half then
            local row
            rowH, row = Native("DualRow", y, UI.NativeCfg(item), UI.NativeCfg(nxt))
            if rowH then
                UI.InlineSwatch(row and row._leftRegion, item)
                UI.InlineSwatch(row and row._rightRegion, nxt)
                UI.MultiDropdown(row and row._leftRegion, item)
                UI.MultiDropdown(row and row._rightRegion, nxt)
                i = i + 1
            end
        elseif W and UI.Pairable(item) then
            -- alone: on a half-width row of its own (EllesmereUI's "spacer" fills the
            -- other half), so every control has the same width, as on its own pages
            local row
            rowH, row = Native("DualRow", y, UI.NativeCfg(item), { type = "spacer" })
            if rowH then
                UI.InlineSwatch(row and row._leftRegion, item)
                UI.MultiDropdown(row and row._leftRegion, item)
            end
        end
        rowH = rowH or BuildItem(item)
        y = y - rowH
        i = i + 1
    end
    parent.amRefresh = function()
        for _, f in ipairs(refreshers) do f() end
    end
    return y
end

-- ---- Blizzard's settings: Esc > Options > AddOns > AutoMacros ----
-- One canvas page per tab in the game's own options window, nested in its tree
-- under AutoMacros (which opens the first tab): a fixed-height preview strip,
-- then the settings, built from Blizzard's widgets. /amac options opens it (or
-- EllesmereUI's page while that is installed).
UI.CONTENT_W = 560
UI.GRID_COLS = 4   -- checkboxes to a row on the Buttons page
UI.SIDE_W, UI.LEFT_W = 120, 480   -- a page with its preview in a right-hand column
UI.panels = {}   -- per tab: { frame, host (preview strip), scroll, content, built }

function UI.ShowPanel(i)
    local pn, page = UI.panels[i], PAGES[i]
    if pn.content.amNarrow then   -- a side column: as tall as the page
        pn.host.fixedH = math.max(100, pn.host:GetHeight() or 0)
    end
    if page.header then UI.ShowHeader(page.header, pn.host, pn.host:GetWidth()) end
    local stamp = page.stamp and page.stamp() or nil
    if pn.built and stamp ~= pn.stamp then
        -- what the page lists has changed: build it again on a fresh sheet
        pn.content:Hide()
        local content = CreateFrame("Frame", nil, pn.scroll)
        content:SetSize(pn.width, 10)
        content.amNarrow = pn.content.amNarrow
        pn.scroll:SetScrollChild(content)
        pn.content, pn.built = content, false
    end
    if not pn.built then
        pn.built, pn.stamp = true, stamp
        local y = 0
        if page.build then
            local ok, h = pcall(page.build, pn.content, pn.width)
            if ok then y = h else Fail(page.name .. " page", h) end
        end
        for _, section in ipairs(UI.PageSections(page)) do
            y = BuildPage(pn.content, section, 0, y, false) - 10
        end
        pn.content:SetHeight(math.max(1, -y))
    end
    pn.scroll:SetVerticalScroll(0)
    if pn.content.amRefresh then pn.content.amRefresh() end
    -- the scroll bar only if needed, once the page has its size
    UI.FitScroll(pn)
    if C_Timer and C_Timer.After then C_Timer.After(0, function() UI.FitScroll(pn) end) end
end

-- a scrolling area under host, or left of it with side: Blizzard's scroll
-- frame with its scroll bar, content width wide
function UI.MakeScroll(p, host, side, width)
    local scroll = Template("ScrollFrame", p, "ScrollFrameTemplate")
        or Template("ScrollFrame", p, "UIPanelScrollFrameTemplate", true)
    if not scroll then
        scroll = CreateFrame("ScrollFrame", nil, p)
        scroll:EnableMouseWheel(true)
        scroll:SetScript("OnMouseWheel", function(self, delta)
            local range = self:GetVerticalScrollRange() or 0
            local v = math.max(0, math.min(range, (self:GetVerticalScroll() or 0) - delta * 40))
            self:SetVerticalScroll(v)
        end)
    end
    if side then
        scroll:SetPoint("TOPLEFT", p, "TOPLEFT", 14, -50)
        scroll:SetPoint("BOTTOMRIGHT", host, "BOTTOMLEFT", -30, 0)
    else
        scroll:SetPoint("TOPLEFT", host, "BOTTOMLEFT", 0, -8)
        scroll:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", -30, 10)
    end
    -- no scroll bar while everything fits (Blizzard's scroll frames read these
    -- whenever the scroll range changes; retail's and the older one's names)
    scroll.scrollBarHideIfUnscrollable, scroll.scrollBarHideable = true, true
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(width, 10)
    content.amNarrow = side or nil   -- (BuildPage lays a narrow page out more compactly)
    scroll:SetScrollChild(content)
    return scroll, content
end

-- Shows the page's scroll bar only when its settings do not fit (also done
-- here, in case a client ignores the flags above).
function UI.FitScroll(pn)
    local bar = pn.scroll.ScrollBar or (pn.scroll:GetName() and _G[pn.scroll:GetName() .. "ScrollBar"])
    if not bar then return end
    local fits = (pn.content:GetHeight() or 0) <= (pn.scroll:GetHeight() or 0) + 1
    bar:SetShown(not fits)
end

-- the canvas page for tab i (the first is AutoMacros itself)
function UI.MakePanel(i)
    local page = PAGES[i]
    local p = CreateFrame("Frame", "AutoMacrosOptions" .. i)   -- the options window sizes and shows it
    p.name = (i == 1) and "AutoMacros" or Loc(page.name)        -- (the older options window reads
    if i > 1 then p.parent = "AutoMacros" end                   -- name and parent)
    local ok, title = pcall(p.CreateFontString, p, nil, "ARTWORK", "GameFontHighlightHuge")
    if not ok or not title then title = p:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge") end
    title:SetPoint("TOPLEFT", p, "TOPLEFT", 10, -15)
    title:SetText(p.name)
    -- The preview keeps its size whatever the settings do (see UI.FitHeader):
    -- a strip on top, or with previewSide a column on the right, settings left.
    local side = page.header and page.previewSide == "right"
    local host = CreateFrame("Frame", nil, p)
    if side then
        -- the preview's note across the bottom of the page, under both columns
        local note = p:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
        note:SetPoint("BOTTOMLEFT", p, "BOTTOMLEFT", 14, 12)
        note:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", -14, 12)
        note:SetJustifyH("CENTER")
        note:SetText(Loc(UI.FLYOUT_NOTE))
        host.noteBelow = true
        host:SetPoint("TOPRIGHT", p, "TOPRIGHT", -14, -50)
        host:SetPoint("BOTTOMRIGHT", note, "TOPRIGHT", 0, 10)
        host:SetWidth(UI.SIDE_W)
    else
        host:SetPoint("TOPLEFT", p, "TOPLEFT", 14, -50)
        host:SetSize(UI.CONTENT_W, page.header and page.previewH or 1)
    end
    host.fixedH = page.header and page.previewH or nil
    local width = side and UI.LEFT_W or UI.CONTENT_W
    local scroll, content = UI.MakeScroll(p, host, side, width)
    UI.panels[i] = { frame = p, host = host, scroll = scroll, content = content, width = width }
    p:SetScript("OnShow", function() UI.ShowPanel(i) end)
    p:Hide()
    return p
end

-- Adds the pages to the game's options window, once.
function UI.RegisterBlizzPanel()
    if UI.blizzRegistered then return end
    UI.blizzRegistered = true
    for i in ipairs(PAGES) do UI.MakePanel(i) end
    local main = UI.panels[1].frame
    if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
        local ok, cat = pcall(Settings.RegisterCanvasLayoutCategory, main, "AutoMacros")
        if ok and cat then
            UI.panels[1].category = cat
            for i = 2, #PAGES do
                local okSub, sub = pcall(Settings.RegisterCanvasLayoutSubcategory, cat, UI.panels[i].frame, UI.panels[i].frame.name)
                if okSub then UI.panels[i].category = sub end
            end
            pcall(Settings.RegisterAddOnCategory, cat)
            UI.blizzCategory = cat
            return
        end
    end
    if InterfaceOptions_AddCategory then
        for _, pn in ipairs(UI.panels) do pcall(InterfaceOptions_AddCategory, pn.frame) end
    end
end

-- the settings on whichever of our pages is on screen
-- (one whose list has changed, see a page's stamp, is built again)
function UI.RefreshPanels()
    for i, pn in ipairs(UI.panels) do
        if pn.frame:IsVisible() then
            local page = PAGES[i]
            if pn.built and page and page.stamp and page.stamp() ~= pn.stamp then
                UI.ShowPanel(i)
            elseif pn.content.amRefresh then
                pn.content.amRefresh()
            end
        end
    end
end

-- Brings everything on screen up to date after a change made elsewhere.
RefreshOptions = function()
    UI.RefreshPanels()
    RefreshHeaders()
    RefreshEUIPage()
end

-- after a style change: our pages and the previews (EllesmereUI refreshes its own)
StyleOptions = function()
    RefreshHeaders()
    UI.RefreshPanels()
end

-- after every update (bags changed, items sorted): the "in bags" counts on
-- whichever of our pages is open (both only touch what is on screen)
report.afterUpdate = function()
    UI.RefreshPanels()
    RefreshHeaders()
    if UI.RefreshWelcome then pcall(UI.RefreshWelcome) end   -- (the welcome window, if open)
end

-- ---- EllesmereUI: a page in its settings, and its look for the popup ----
-- Only the published EllesmereUI interfaces are used (RegisterSkin and
-- RegisterPlugin); everything is wrapped so a change on their side cannot
-- break this addon.
UI.skinRegistered, UI.pluginRegistered = false, false
