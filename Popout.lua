-- AutoMacros: The popout: its items, opening it over a button, its indicator,
-- hidden macro names.

local ADDON, ns = ...
-- every file shares the addon's own table: names set here are seen by the
-- other files, anything else (the game's API) comes from _G
if not getmetatable(ns) then setmetatable(ns, { __index = _G }) end
setfenv(1, ns)

-- ---------------------------------------------------------------------------
-- Flyout: hover a button whose category has two or more usable items in your
-- bags and a popup of those items appears beside it, each with the game's own
-- item tooltip. Clicking an item uses it and/or makes it the macro's default
-- (its On-Click Action; picking the best item goes back to
-- automatic). A small tab on the button shows that a popup is available.
-- Choosing rewrites the macro, so in combat the change is applied when combat
-- ends.
--
-- The items are secure buttons, so a click can use an item or cast a spell.
-- The game lets no addon code show, move or size a secure frame in combat, so
-- the popout is opened by a snippet the game runs itself (wrapped round each
-- action button's OnEnter, see WrapButton): everything it needs (which items,
-- where they go, the popout's size and place) is handed to it beforehand, out
-- of combat (PrepareSecure). Our own code only draws on it: icons, counts,
-- the chosen border (OpenFlyout). In combat it shows what it held when combat
-- began; it closes by itself when the mouse leaves (RegisterAutoHide).
-- ---------------------------------------------------------------------------
MAX_ENTRIES = 14   -- (Raid Marker: 8 icons, 4 pings, Clear)
-- Popouts that can be open at once: a hover takes the first one not pinned, so
-- pinned ones stay where they are while other buttons open theirs (POPOUT_SLOTS - 1
-- pinned at most). Each has its own items (f.entries) and pin button (f.pin).
POPOUT_SLOTS = 6
FLYOUTS = {}     -- slot number -> popout frame
arrows = {}      -- action button -> tab
entries = {}     -- the first popout's item buttons (sizes, counts; every popout has its own)
hooked = {}      -- action buttons we have hooked OnEnter on
wrapped = {}     -- action button -> its number in the secure data (WrapButton)
wrappedList = {} -- that number -> action button
prepared = {}    -- that number -> what its popout holds: { m, list, n, dir, plan }
cleared = {}     -- that number -> true once told it has no popout
lookStale, lookStamp = true, nil   -- (the items need dressing: PrepareSecure)
-- (flyout: the first popout; secureHeader: the secure frame the snippets keep
-- their data on, as attributes; secureStale: data to hand over after combat)

-- What clicking an item in the popout does: "useset" use it and make it the
-- button's item, "set" only make it the button's item, "use" only use it.
POPOUT_CLICKS = { { key = "useset", label = "Use and set" }, { key = "set", label = "Set only" },
    { key = "use", label = "Use only" } }
-- The On-Click Action: what clicking an item in a popout does. Button m's own
-- choice (db.popClick[key], on the Buttons page), else the Popout page's
-- (db.popoutClick). Gear swaps, Raid Marker and Hearth/Teleport always act on the click.
FIXED_CLICK = { trinket = true, weapons = true, mainhand = true, icons = true, travel = true }
function FixedClick(m)
    return m ~= nil and FIXED_CLICK[m.kind] == true
end

function PopoutClick(m)
    if FixedClick(m) then return "use" end
    local own = m and type(DB().popClick) == "table" and DB().popClick[m.key]
    if own == "useset" or own == "set" or own == "use" then return own end
    local v = DB().popoutClick
    if v == "set" or v == "use" then return v end
    return "useset"
end

-- button e's own choice (nil: it follows the Popout page)
function OwnPopoutClick(e)
    local t = DB().popClick
    return type(t) == "table" and t[e.key] or nil
end

-- saves it for e (nil, or the same as the Popout page's: it follows that again)
function SetPopoutClick(e, v)
    if FixedClick(e) then return end
    local db = DB()
    if type(db.popClick) ~= "table" then db.popClick = {} end
    db.popClick[e.key] = (v ~= PopoutClick()) and v or nil
    pcall(PrepareSecure)
end

-- the next one (Use and set, Set only, Use only)
function NextPopoutClick(e)
    local cur = PopoutClick(e)
    for i, c in ipairs(POPOUT_CLICKS) do
        if c.key == cur then return SetPopoutClick(e, POPOUT_CLICKS[i % #POPOUT_CLICKS + 1].key) end
    end
end

function CountOf(id)
    local fn = (C_Item and C_Item.GetItemCount) or GetItemCount
    if not fn then return nil end
    local ok, n = pcall(fn, id)
    return ok and tonumber(n) or nil
end

function ChooseItem(m, id)
    Picks()[m.name] = id          -- nil goes back to automatic
    if InCombatLockdown() then
        Note(m.title .. ": will change when combat ends")
    end
    perfWhy = "popout pick"
    Update()                      -- in combat this only queues the macro rewrite
end

-- The game's own tooltip for an entry in the popup. A spell: by its ID, then
-- its link. An item, tried in order: its real bag slot (exactly what the bag
-- shows), then by item ID, then by link.
function ShowEntryTooltip(owner, id, loc, isSpell)
    if id == nil then return end   -- (an item not drawn yet: nothing to show)
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    local function filled()
        return GameTooltip.NumLines and GameTooltip:NumLines() > 0
    end
    if isSpell then
        if GameTooltip.SetSpellByID then pcall(GameTooltip.SetSpellByID, GameTooltip, id) end
        if not filled() then pcall(GameTooltip.SetHyperlink, GameTooltip, "spell:" .. id) end
        if not filled() then GameTooltip:AddLine(SpellName(id) or ("spell " .. id)) end
        GameTooltip:Show()
        return
    end
    if loc and GameTooltip.SetBagItem then
        local getID = (C_Container and C_Container.GetContainerItemID) or GetContainerItemID
        local ok, here = pcall(getID, loc[1], loc[2])
        if ok and here == id then
            pcall(GameTooltip.SetBagItem, GameTooltip, loc[1], loc[2])
            if filled() then GameTooltip:Show() return end
        end
    end
    if GameTooltip.SetItemByID then
        pcall(GameTooltip.SetItemByID, GameTooltip, id)
        if filled() then GameTooltip:Show() return end
    end
    local _, _, link = ItemInfo(id)
    if type(link) == "string" then pcall(GameTooltip.SetHyperlink, GameTooltip, link) end
    if not filled() then pcall(GameTooltip.SetHyperlink, GameTooltip, "item:" .. id) end
    if not filled() then GameTooltip:AddLine(ItemRef(id)) end
    GameTooltip:Show()
end

-- The popout, its secure header and its item buttons, made once (out of
-- combat: secure frames cannot be made in it). The popout is a secure frame
-- too, so the snippets may show and place it; it closes when the mouse leaves
-- (the snippet's RegisterAutoHide), or out of combat on a click elsewhere.
-- (Not in UISpecialFrames: Escape hiding a secure frame in combat is blocked.)
-- (`flyout` = the first popout: sizes and the settings use it; FLYOUTS has them all)
function BuildFlyout()
    if flyout then return flyout end
    local okH, h = pcall(CreateFrame, "Frame", "AutoMacrosSecure", UIParent, "SecureHandlerBaseTemplate")
    secureHeader = (okH and h and h.SetFrameRef) and h or nil
    for k = 1, (secureHeader and POPOUT_SLOTS or 1) do NewFlyout(k) end
    flyout = FLYOUTS[1]
    entries = flyout.entries
    if secureHeader then secureHeader:SetAttribute("count", #FLYOUTS) end
    BuildMover()
    BuildPingPlacer()
    return flyout
end

-- Popout number k: the frame, its items and its pin button.
function NewFlyout(k)
    local name = (k == 1) and "AutoMacrosFlyout" or ("AutoMacrosFlyout" .. k)
    local ok, f = pcall(CreateFrame, "Frame", name, UIParent, "SecureHandlerBaseTemplate")
    if not ok or not f then f = CreateFrame("Frame", name, UIParent) end
    f.slot, f.entries = k, {}
    FLYOUTS[k] = f
    f:SetFrameStrata("DIALOG")
    f:SetClampedToScreen(true)
    if f.EnableMouse then f:EnableMouse(true) end
    f:SetSize(1, 1)
    StyleFlyout(f)
    f:SetScript("OnEvent", function(self)
        if self.amPinned then return end   -- (pinned: stays open)
        if self:IsShown() and not InCombatLockdown() and not self:IsMouseOver()
            and not (self.button and self.button:IsMouseOver())
            and not (self.pin and self.pin:IsMouseOver()) then
            self:Hide()
        end
    end)
    pcall(f.RegisterEvent, f, "GLOBAL_MOUSE_DOWN")
    f:HookScript("OnHide", function(self) PinChanged(self, false) end)
    f:Hide()
    if secureHeader then secureHeader:SetFrameRef("flyout" .. k, f) end
    for i = 1, MAX_ENTRIES do Entry(f, i) end
    BuildPinButton(f)
    return f
end

-- Is popout f pinned? (the pin button's secure attribute: right in combat too)
function IsPinned(f)
    return f and f.pin and f.pin:GetAttribute("pinned") and true or false
end

-- The popout showing button number id's items, if one is open.
function FlyoutFor(id)
    for _, f in ipairs(FLYOUTS) do
        if f:IsShown() and f:GetAttribute("open") == id then return f end
    end
    return nil
end

-- An item button for a popup (the real one, or the settings demo): icon, the
-- action button art and a stack count. StyleEntry dresses it.
-- Made from Blizzard's own ActionButtonTemplate where the client has it, so it
-- is the game's action button (see BLIZZ_ART.Size); a plain button otherwise.
-- secure: also a SecureActionButton, so clicking it can use an item or cast
-- (the real popout's items).
function ItemButton(parent, secure)
    local tpl = secure and "ActionButtonTemplate, SecureActionButtonTemplate" or "ActionButtonTemplate"
    local ok, e = pcall(CreateFrame, "CheckButton", nil, parent, tpl)
    if ok and e and (e.icon or e.Icon) then
        e.icon = e.icon or e.Icon
        local w = e:GetWidth()
        e.native = (type(w) == "number" and w > 0) and w or 36
        BLIZZ_ART.native = BLIZZ_ART.native or e.native   -- a stock button's size (Item size 100%)
        e.masked = e.IconMask and true or nil   -- the template masks its icon itself
        e.count = e.Count
        -- clicking a checkbutton flips its checked look; only "selected" sets it
        e:SetScript("PostClick", function(self) pcall(self.SetChecked, self, self.amChecked or false) end)
    else
        local okB, b = pcall(CreateFrame, "Button", nil, parent, secure and "SecureActionButtonTemplate" or nil)
        e = (okB and b) or CreateFrame("Button", nil, parent)
        e.icon = e:CreateTexture(nil, "ARTWORK")
        e.icon:SetAllPoints()
    end
    ButtonArt(e)
    if not e.count then
        local okFs, fs = pcall(e.CreateFontString, e, nil, "OVERLAY", "NumberFontNormal")
        if not okFs or not fs then fs = e:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall") end
        fs:SetPoint("BOTTOMRIGHT", -3, 3)
        e.count = fs
    end
    return e
end

-- What a click on each kind of item says in its tooltip
POPOUT_CLICK_TIPS = {
    useset = "Click to use it and make it this button's item",
    set = "Click to make it this button's item",
    use = "Click to use it",
}

-- Main Hand / Ranged Weapon: weapon `new` goes in slot g. In every open popout that
-- has it, the weapon held until now comes first (nearest the button) and those
-- before the new one move up a place. On the header: held<g> the weapon held,
-- last<g> the one before it (PrepareSecure out of combat, then these clicks).
SWAP_SNIPPET = [[
    local old = owner:GetAttribute("held" .. g)
    owner:SetAttribute("held" .. g, new)
    if old and old ~= new then
        owner:SetAttribute("last" .. g, old)
        for k = 1, owner:GetAttribute("count") or 1 do
            local ff = owner:GetFrameRef("flyout" .. k)
            if ff and ff:IsShown() then
                local at
                for i = 1, owner:GetAttribute("max") or 0 do
                    local e = owner:GetFrameRef("e" .. k .. "_" .. i)
                    if e and e:IsShown() and e:GetAttribute("weapon") == new and e:GetAttribute("gear") == g then
                        at = i
                    end
                end
                local put = old
                -- (best<g>: best first, so it only takes the new one's place)
                for i = (at and owner:GetAttribute("best" .. g)) and at or 1, at or 0 do
                    local e = owner:GetFrameRef("e" .. k .. "_" .. i)
                    local was = e:GetAttribute("weapon")
                    e:SetAttribute("weapon", put)
                    e:SetAttribute("macrotext", "/equipslot " .. g .. " item:" .. put)
                    put = was
                end
            end
        end
    end
]]

-- Item i of the popout: a secure button. Its type / item / spell attributes are
-- set by the opening snippet (so in "Set only" a click uses nothing); the game
-- uses it on the click, then the wrapped OnClick's post snippet closes the
-- popout and PostClick (our code) makes it the button's item when asked to.
-- Clicks act on release (useOnKeyDown false), whatever ActionButtonUseKeyDown says.
function Entry(f, i)
    local e = f.entries[i]
    if e then return e end
    e = ItemButton(f, true)
    e.flyout = f
    e:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    pcall(e.SetAttribute, e, "useOnKeyDown", false)
    e:SetScript("PostClick", function(self)
        pcall(self.SetChecked, self, self.amChecked or false)
        local fl = self.flyout
        local m = fl.macro
        -- (Ctrl+click: pinned, so a click elsewhere doesn't close it either; see NewFlyout)
        if IsControlKeyDown() then PinChanged(fl, true) end
        local pinned = IsPinned(fl)
        if not m then return end
        if m.kind == "mainhand" then RedrawSwaps() return end
        -- gear that is not worn yet is put on (not used), so the button can show its cooldown
        if m.kind == "trinket" and not self.worn and InCombatLockdown() and SwapAfterCombat(m) then
            QueueSwap(m.slot, self.itemID)
        end
        if self.noPick then return end   -- (a lure or fishing item: used, the button keeps its pole)
        if self.unequipped and self.macroText then
            -- (a fishing pole: its macro put it on; made the button's pole below)
        elseif self.unequipped then
            if InCombatLockdown() then
                Print(ItemRef(self.itemID) .. ": cannot be equipped in combat")
            elseif not EquipByID(self.itemID) then
                Print(ItemRef(self.itemID) .. ": could not be equipped")
            end
        elseif PopoutClick(m) == "use" then
            return
        end
        -- (Raid Marker: nothing is picked, the bar button stays the skull)
        if m.kind == "icons" then return end
        -- the best item is what "automatic" already uses, so picking it clears the choice
        local automatic = bestPick[m.name] ~= nil and bestPick[m.name] == self.pick
        ChooseItem(m, (not automatic) and self.pick or nil)
        if pinned then
            -- kept open: redraw it, so the border moves to the new pick
            if fl:IsShown() and fl.button and C_Timer and C_Timer.After then
                local b = fl.button
                C_Timer.After(0, function()
                    if not fl:IsShown() then return end
                    SafeOpen(b, true, fl)
                end)
            end
        elseif not secureHeader and not InCombatLockdown() then
            fl:Hide()
        end
    end)
    e:SetScript("OnEnter", function(self)
        if self.label then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(self.label)
        else
            ShowEntryTooltip(self, self.itemID, self.loc, self.kind == "spell")
        end
        if self.tip then   -- (trinkets, Weapon Swap: what a click does)
            GameTooltip:AddLine(self.tip, 1, 0.82, 0)
        elseif self.lure then
            GameTooltip:AddLine("Click to put it on your fishing pole", 1, 0.82, 0)
        elseif self.noPick then
            GameTooltip:AddLine("Click to use it", 0.7, 0.7, 0.7)
        elseif self.unequipped then
            GameTooltip:AddLine("Not equipped - click to put it on", 1, 0.82, 0)
        elseif self.unlock and PopoutClick(self.flyout.macro) ~= "set" then
            GameTooltip:AddLine("Click to unlock it", 1, 0.82, 0)
        else
            GameTooltip:AddLine(POPOUT_CLICK_TIPS[PopoutClick(self.flyout.macro)], 0.7, 0.7, 0.7)
        end
        if self.greater then
            GameTooltip:AddLine(RightLine(self.greater, UsesReagents(self.flyout.macro)))
        end
        GameTooltip:AddLine("Ctrl+click keeps the popout open (or the pin at its end)", 0.5, 0.5, 0.5, true)
        GameTooltip:Show()
    end)
    e:SetScript("OnLeave", function() GameTooltip:Hide() end)
    if secureHeader then
        secureHeader:SetFrameRef("e" .. f.slot .. "_" .. i, e)
        -- (the pre snippet passes a message, so the post snippet runs: it closes the popout)
        pcall(SecureHandlerWrapScript, e, "OnClick", secureHeader, [[return nil, true]],
            -- (Ctrl+click pins it open: the hover timer that closes it once the mouse
            -- leaves is switched off, until the button is hovered again)
            -- (a pinned popout stays open on every click: the pin button unpins it)
            "local slot = " .. f.slot .. "\n" .. [[local f = owner:GetFrameRef("flyout" .. slot)
            local pb = owner:GetFrameRef("pin" .. slot)
            local new, g = self:GetAttribute("weapon"), self:GetAttribute("gear")
            if new then
                ]] .. SWAP_SNIPPET .. [[
            end
            -- a swap button: what was used before this click comes first from now on
            local cat = owner:GetAttribute("cat" .. (f:GetAttribute("open") or 0))
            local at = self:GetAttribute("index")
            if cat and at and owner:GetAttribute("cur" .. cat) ~= at then
                owner:SetAttribute("first" .. cat, owner:GetAttribute("cur" .. cat))
                owner:SetAttribute("cur" .. cat, at)
            end
            if IsControlKeyDown() then
                f:UnregisterAutoHide()
                if pb then pb:SetAttribute("pinned", true) end
            elseif not (pb and pb:GetAttribute("pinned")) then
                f:Hide()
            end]])
    end
    StyleEntry(e)
    e:Hide()
    f.entries[i] = e
    return e
end

-- Sizes and places the item buttons in popout f (default: the real one) from
-- the saved style, all on whole screen pixels so spacing and borders come out
-- even: item spacing and the popout border are pixels, the first (best) item is
-- nearest the button. dir (up, down, left, right; default the real popout's
-- f.dir, else up) is the way it opens: a column for up and down, a row for
-- left and right. With button, the popout is also put centred on that side of
-- it, just past its indicator (arrow).
-- FlyoutPlan works it out: plan.pos[i] = { x, y } of item i (BOTTOMLEFT, in f's
-- units), plan.w / plan.h the popout's size, plan.pt / rpt / x / y its place
-- against the button (none without one), and the numbers BLIZZ_ART.Dividers
-- needs. LayoutFlyout applies it (the settings demo); the real popout hands it
-- to the secure code (PrepareSecure).
function FlyoutPlan(f, n, button, arrow, dir)
    dir = dir or "up"
    local across = dir == "left" or dir == "right"
    local reverse = dir == "down" or dir == "left"   -- counted from the far end, so item 1 is nearest
    local px = PixelSize(f)
    local size = BLIZZ_ART.ItemSize(f)
    -- With the background on, the items sit as on the main bar: its gap between
    -- buttons, touching the popout's edge with the art reaching out past them
    -- (StyleFlyout). Without, Item spacing between and around them.
    local art = BLIZZ_ART.PopupArt()
    local gap = art and Snap(f, BLIZZ_ART.BarGap(f) * BLIZZ_ART.ArtScale(f))
        or (BLIZZ_ART.gapFor or Style("entrySpacing")) * px
    local pad = art and 0 or gap
    local plan = { pos = {}, size = size, gap = gap, pad = pad, art = art, across = across }
    for i = 1, n do
        local at = pad + (reverse and (n - i) or (i - 1)) * (size + gap)
        plan.pos[i] = across and { at, pad } or { pad, at }
    end
    local long, short = 2 * pad + n * (size + gap) - gap, size + 2 * pad
    if across then plan.w, plan.h = long, short else plan.w, plan.h = short, long end
    if not button then return plan end
    local ratio = button:GetEffectiveScale() / f:GetEffectiveScale()
    local away = 0   -- how far from the button
    if arrow and arrow:IsShown() then   -- the indicator overlaps the button by 3px (StyleArrow)
        away = math.max(0, BLIZZ_ART.TabHeight() - 3) * px
    end
    if art then   -- clear of the art on the side facing the button too
        local l, t, r, b = BLIZZ_ART.BarInsets(f)
        local facing = ({ up = b, down = t, right = l, left = r })[dir]
        away = away + Snap(f, facing * BLIZZ_ART.ArtScale(f))
    end
    if across then
        local y = Snap(f, (button:GetHeight() * ratio - plan.h) / 2)
        if dir == "right" then
            plan.pt, plan.rpt, plan.x, plan.y = "BOTTOMLEFT", "BOTTOMRIGHT", away, y
        else
            plan.pt, plan.rpt, plan.x, plan.y = "BOTTOMRIGHT", "BOTTOMLEFT", -away, y
        end
    else
        local x = Snap(f, (button:GetWidth() * ratio - plan.w) / 2)
        if dir == "down" then
            plan.pt, plan.rpt, plan.x, plan.y = "TOPLEFT", "BOTTOMLEFT", x, -away
        else
            plan.pt, plan.rpt, plan.x, plan.y = "BOTTOMLEFT", "TOPLEFT", x, away
        end
    end
    return plan
end

-- Lays out a popout that is not secure (the settings demo) from its plan.
function LayoutFlyout(f, list, n, button, arrow, dir)
    if not f then return end
    local plan = FlyoutPlan(f, n, button, arrow, dir or f.dir or "up")
    for i = 1, n do   -- (StyleEntry has sized them)
        local e = list[i]
        if e then BLIZZ_ART.Point(e, "BOTTOMLEFT", f, "BOTTOMLEFT", plan.pos[i][1], plan.pos[i][2]) end
    end
    f:SetSize(plan.w, plan.h)
    BLIZZ_ART.Dividers(f, plan.art, n, plan.size, plan.gap, plan.pad, plan.across)
    if plan.pt then
        f:ClearAllPoints()
        f:SetPoint(plan.pt, button, plan.rpt, plan.x, plan.y)
    end
end

-- Puts button number id's items into popout f (number slot): part of OPEN_SNIPPET,
-- and of what refills an open one (FillOpen).
FILL_SNIPPET = [[
    local n = owner:GetAttribute("n" .. id) or 0
    f:SetWidth(owner:GetAttribute("w" .. id))
    f:SetHeight(owner:GetAttribute("h" .. id))
    local setOnly = owner:GetAttribute("mode" .. id) == "set"
    local k, bw = owner:GetAttribute("k" .. id) or 1, owner:GetAttribute("bw" .. id)
    local weapons, g = owner:GetAttribute("weapons" .. id) or 0, owner:GetAttribute("gear" .. id)
    local skip
    if weapons > 0 then
        local shows
        local action = owner:GetAttribute("action" .. id)
        if action and not owner:GetAttribute("filling") then
            local _, what = GetActionInfo(action)
            shows = what
        end
        local held = owner:GetAttribute("held" .. g)
        for i = 1, weapons do
            local w = owner:GetAttribute("wp" .. id .. "_" .. i)
            if w == shows then
                skip = i
                if held and held ~= w then owner:SetAttribute("last" .. g, held) end
                owner:SetAttribute("held" .. g, w)
                break
            elseif w == held then
                skip = i
            end
        end
        skip = skip or weapons
    end
    -- the weapon held before this one comes first, then the others in their order
    local first
    for i = 1, weapons do
        if i ~= skip and not owner:GetAttribute("best" .. g)
            and owner:GetAttribute("wp" .. id .. "_" .. i) == owner:GetAttribute("last" .. g) then first = i end
    end
    local from = 0
    -- a swap button: the one used before the last click (in combat) comes first
    local cat = owner:GetAttribute("cat" .. id)
    local lead = cat and owner:GetAttribute("first" .. cat)
    if lead and lead > n then lead = nil end
    for i = 1, owner:GetAttribute("max") do
        local e = owner:GetFrameRef("e" .. slot .. "_" .. i)
        if i <= n then
            local key = id .. "_" .. i
            e:SetScale(k)   -- (this button's own item size)
            if bw then
                e:SetWidth(bw)
                e:SetHeight(bw)
            end
            e:ClearAllPoints()
            e:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", owner:GetAttribute("ex" .. key), owner:GetAttribute("ey" .. key))
            local at = i   -- (its place in the list)
            if lead and i == 1 then at = lead elseif lead and i <= lead then at = i - 1 end
            e:SetAttribute("index", at)
            key = id .. "_" .. at
            local t = owner:GetAttribute("t" .. key)
            -- (u: always used, also on Set only: a lure, which is never the button's item)
            if (setOnly and not owner:GetAttribute("u" .. key)) or t == "" then t = nil end
            e:SetAttribute("type", t)
            e:SetAttribute("item", t == "item" and owner:GetAttribute("v" .. key) or nil)
            e:SetAttribute("spell", t == "spell" and owner:GetAttribute("v" .. key) or nil)
            -- (Blessings: right-click casts the Greater one; Seals: Judgement)
            e:SetAttribute("spell2", t == "spell" and owner:GetAttribute("g" .. key) or nil)
            e:SetAttribute("macrotext", t == "macro" and owner:GetAttribute("v" .. key) or nil)
            local w
            if first and i == 1 then
                w = owner:GetAttribute("wp" .. id .. "_" .. first)
            elseif skip then
                from = from + 1
                if from == skip or from == first then from = from + 1 end
                if from == skip or from == first then from = from + 1 end
                w = owner:GetAttribute("wp" .. id .. "_" .. from)
            end
            e:SetAttribute("weapon", w)
            e:SetAttribute("gear", w and g or nil)
            if w then
                e:SetAttribute("type", "macro")
                e:SetAttribute("macrotext", "/equipslot " .. g .. " item:" .. w)
            end
            e:Show()
        else
            e:Hide()
        end
    end
]]

-- The snippet wrapped round an action button's OnEnter (the game runs it, in
-- combat too; "id" is set in front of it, see WrapButton). Reads what
-- PrepareSecure left on the header: n<id> items, the popout's size w/h and
-- place pt/rpt/x/y, mode<id> (what a click does, per button), k<id> / bw<id> (the
-- items' scale and width: the button's own Item size), per item ex/ey
-- (its place) and t/v (item, spell or macro text to run; "" for none, e.g. gear to put on).
-- "Set only" leaves the items without a type, so a click uses nothing.
-- Main Hand / Ranged Weapon (gear<id> = the slot): weapons<id> of them in
-- wp<id>_<i>, the held one too; that one is skipped as it opens, so the popout is
-- right after a swap in combat. Held: what the bar button (action<id>) shows, else
-- held<slot> (SWAP_SNIPPET), else the last one.
OPEN_SNIPPET = [[
    if owner:GetAttribute("off") then return end
    -- "Show with": only while that modifier key is held (none = always)
    local mod = owner:GetAttribute("hovermod")
    if (mod == "shift" and not IsShiftKeyDown()) or (mod == "control" and not IsControlKeyDown())
        or (mod == "alt" and not IsAltKeyDown()) then return end
    local n = owner:GetAttribute("n" .. id) or 0
    if n < 1 then return end
    -- a pinned popout stays exactly as it is until its pin button unpins it: no
    -- hover moves or unpins it. This button's own is pinned open: nothing to do.
    -- Otherwise the first popout not pinned is this button's (none free: none opens).
    local f, pb, slot
    for k = 1, owner:GetAttribute("count") or 1 do
        local ff, pp = owner:GetFrameRef("flyout" .. k), owner:GetFrameRef("pin" .. k)
        if ff then
            if pp and pp:GetAttribute("pinned") and ff:IsShown() then
                if ff:GetAttribute("open") == id then return end
            elseif not f then
                f, pb, slot = ff, pp, k
            end
        end
    end
    if not f then return end
    if not (f:IsShown() and f:GetAttribute("open") == id) then
        f:SetAttribute("open", id)
        f:ClearAllPoints()
        f:SetPoint(owner:GetAttribute("pt" .. id), self, owner:GetAttribute("rpt" .. id),
            owner:GetAttribute("x" .. id), owner:GetAttribute("y" .. id))
        ]] .. FILL_SNIPPET .. [[
        f:Show()
    end
    -- the pin button at the popout's far end (its own rect counts as "over" too)
    if pb then
        pb:ClearAllPoints()
        pb:SetWidth(owner:GetAttribute("ps" .. id) or 16)
        pb:SetHeight(owner:GetAttribute("ps" .. id) or 16)
        pb:SetPoint(owner:GetAttribute("pa" .. id) or "BOTTOM", f, owner:GetAttribute("pe" .. id) or "TOP",
            owner:GetAttribute("pox" .. id) or 0, owner:GetAttribute("poy" .. id) or 2)
        pb:SetAttribute("pinned", nil)
        pb:Show()
    end
    f:RegisterAutoHide(owner:GetAttribute("delay") or 0.5)
    f:AddToAutoHide(self)
    if pb then f:AddToAutoHide(pb) end
]]

-- The modifier key a popout needs held to open on hover ("Show with", as
-- EllesmereUI's own modifier dropdowns: none / shift / control / alt).
POPOUT_MODIFIERS = {
    { key = "none", label = "None" }, { key = "shift", label = "Shift" },
    { key = "control", label = "Control" }, { key = "alt", label = "Alt" },
}
function PopoutModifier()
    local v = DB().popMod
    return (v == "shift" or v == "control" or v == "alt") and v or "none"
end

-- A button's own Item size (percent) and Item spacing (pixels) on the Popout
-- page's Per-Button Overrides, account-wide like its direction; nil = the global one.
function PopoutSize(m)
    local t = DB().popSize
    return m and type(t) == "table" and tonumber(t[m.key]) or nil
end

function PopoutGap(m)
    local t = DB().popGap
    return m and type(t) == "table" and tonumber(t[m.key]) or nil
end

-- Runs fn(...) with macro m's popout size and spacing in place of the global ones
-- (BLIZZ_ART.ItemSize and FlyoutPlan read them), and returns what it returns.
function PopoutLook(m, fn, ...)
    BLIZZ_ART.scaleFor, BLIZZ_ART.gapFor = PopoutSize(m), PopoutGap(m)
    local ok, a = pcall(fn, ...)
    BLIZZ_ART.scaleFor, BLIZZ_ART.gapFor = nil, nil
    if not ok then error(a, 0) end
    return a
end

-- Gives action button b its number and wraps the snippet round its OnEnter
-- (once, out of combat). nil when it cannot be: no secure header, or b is not
-- a secure button (every bar addon's action buttons are).
function WrapButton(b)
    if wrapped[b] then return wrapped[b] end
    if not (secureHeader and SecureHandlerWrapScript and b.IsProtected and b:IsProtected()) then return nil end
    local id = #wrappedList + 1
    local ok = pcall(SecureHandlerWrapScript, b, "OnEnter", secureHeader, "local id = " .. id .. "\n" .. OPEN_SNIPPET)
    if not ok then return nil end
    wrapped[b], wrappedList[id] = id, b
    -- (hooked after the wrap, so it runs after the snippet; a client may drop hooks put on before it)
    pcall(b.HookScript, b, "OnEnter", OnButtonEnter)
    return id
end

-- Hands the secure code everything for every action button holding one of our
-- macros: which items its popout shows, and where (see OPEN_SNIPPET). Only out
-- of combat (attributes cannot change in it): after combat it runs again
-- (secureStale). Also sizes the items (StyleEntry), which combat forbids too.
function PrepareSecure()
    if InCombatLockdown() then secureStale = true return end
    secureStale = nil
    BuildFlyout()
    -- the items' look only when it can have changed (a setting: ApplyStyle sets
    -- lookStale; the bar buttons' size, the UI scale); opening one dresses it anyway
    local nEntries = 0
    for _, f in ipairs(FLYOUTS) do nEntries = nEntries + #f.entries end
    local stamp = table.concat({ BLIZZ_ART.BarButtonSize() }, "x") .. "|" .. UIParent:GetEffectiveScale() .. "|" .. nEntries
    if lookStale or stamp ~= lookStamp then
        lookStale, lookStamp = nil, stamp
        for _, f in ipairs(FLYOUTS) do
            StyleFlyout(f)
            for _, e in ipairs(f.entries) do StyleEntry(e) end
            if f.pin then f.pin:SetAttribute("delay", Style("closeDelay")) end
        end
    end
    PerfStep("popout look")
    local hd = secureHeader
    if not hd then return end
    hd:SetAttribute("delay", Style("closeDelay"))
    hd:SetAttribute("hovermod", PopoutModifier())
    hd:SetAttribute("off", DB().noFlyout == true)
    hd:SetAttribute("max", #entries)
    for slot in pairs(MAIN_HAND_BUTTON) do
        hd:SetAttribute("held" .. slot, WornIn(slot))
        hd:SetAttribute("last" .. slot, nil)   -- (the list has it first: MainHandList)
        hd:SetAttribute("best" .. slot, (not HandLastFirst(slot)) or nil)
    end
    local enabled = DB().noFlyout ~= true
    for _, b in ipairs(buttons) do
        local id = WrapButton(b)
        if id then
            local m = enabled and ourButtons[b] or nil   -- (RefreshArrows just found them)
            local list = m and flyoutItems[m.name]
            local n = list and math.min(#list, #entries) or 0
            if n >= 1 then
                local dir = POPOUT.Direction(b, m)
                -- its own size and spacing: the items are scaled by k (Blizzard's
                -- button) or sized bw (EllesmereUI's look) as it opens (OPEN_SNIPPET)
                BLIZZ_ART.barFor = b   -- (its items as big as this bar's buttons at 100%)
                local plan = PopoutLook(m, FlyoutPlan, flyout, n, b, arrows[b], dir)
                local size = PopoutLook(m, BLIZZ_ART.ItemSize, flyout)
                BLIZZ_ART.barFor = nil
                local e1 = entries[1]
                local k, bw = 1, size
                if e1.native and not e1.euiLook then k, bw = size / e1.native, e1.native end
                local copy = {}
                for i = 1, n do copy[i] = list[i] end
                prepared[id], cleared[id] = { m = m, list = copy, n = n, dir = dir, plan = plan }, nil
                hd:SetAttribute("n" .. id, n)
                local held = m.kind == "mainhand" and n < #entries and buttonEntry[m.name]
                hd:SetAttribute("weapons" .. id, held and n + 1 or 0)
                if held then
                    hd:SetAttribute("gear" .. id, m.slot)
                    hd:SetAttribute("action" .. id, ButtonSlot(b))
                    for i = 1, n do hd:SetAttribute("wp" .. id .. "_" .. i, list[i].id) end
                    hd:SetAttribute("wp" .. id .. "_" .. (n + 1), held.id)
                end
                hd:SetAttribute("mode" .. id, PopoutClick(m))   -- (per button)
                -- (cur / first: what was clicked last and before that, in combat; out of
                -- it the list is in that order already, see PutLastFirst)
                local last = m.kind ~= "mainhand" and HasOrder(m) and LastFirst(m)
                hd:SetAttribute("cat" .. id, last and m.key or nil)
                if last then
                    hd:SetAttribute("cur" .. m.key, nil)
                    hd:SetAttribute("first" .. m.key, nil)
                end
                hd:SetAttribute("w" .. id, plan.w)
                hd:SetAttribute("h" .. id, plan.h)
                hd:SetAttribute("pt" .. id, plan.pt)
                hd:SetAttribute("rpt" .. id, plan.rpt)
                hd:SetAttribute("x" .. id, plan.x)
                hd:SetAttribute("y" .. id, plan.y)
                hd:SetAttribute("k" .. id, k)
                hd:SetAttribute("bw" .. id, bw)
                -- the pin button: past the last item, half an item big
                local far = PIN_ENDS[dir] or PIN_ENDS.up
                local ps = Snap(flyout, size * 0.5)
                local gap = Snap(flyout, 2)
                hd:SetAttribute("pe" .. id, far[1])
                hd:SetAttribute("pa" .. id, far[2])
                hd:SetAttribute("pox" .. id, far[3] * gap)
                hd:SetAttribute("poy" .. id, far[4] * gap)
                hd:SetAttribute("ps" .. id, ps)
                for i = 1, n do
                    local key = id .. "_" .. i
                    -- (the items are scaled: offsets in their own units)
                    hd:SetAttribute("ex" .. key, plan.pos[i][1] / k)
                    hd:SetAttribute("ey" .. key, plan.pos[i][2] / k)
                    local it = list[i]
                    local t, v = "", nil
                    if it.unlock then   -- a locked box: Pick Lock or a key on it (OpenableList)
                        t, v = "macro", it.unlock
                    elseif it.macro then   -- Fishing: put a pole on, or a lure on the pole (FishingList)
                        t, v = "macro", it.macro
                    elseif m.kind == "spells" or it.spell then
                        local name = SpellName(it.id)
                        if name then t, v = "spell", name end
                    elseif not NeedsEquip(it.id) then   -- (gear to put on first: PostClick equips it)
                        t, v = "item", "item:" .. it.id
                    end
                    hd:SetAttribute("t" .. key, t)
                    hd:SetAttribute("v" .. key, v)
                    hd:SetAttribute("g" .. key, t == "spell" and RightFor(m, it, v) or nil)
                    -- (used even on "Set only": lures, Clear; and every Raid Marker
                    -- entry, so picking a marker always puts it on at once)
                    hd:SetAttribute("u" .. key, (it.noPick or m.kind == "icons") and true or nil)
                end
            elseif prepared[id] or not cleared[id] then   -- (once, not on every update)
                prepared[id], cleared[id] = nil, true
                hd:SetAttribute("n" .. id, 0)
            end
        end
    end
    FillOpen()
    PerfStep("popout data")
end

-- Popouts that are open get the new items too (a pinned one after a pick), so
-- what an icon shows is what a click on it uses.
FILL_OPEN = [[
    local owner = self
    local id, slot = self:GetAttribute("filling"), self:GetAttribute("fillslot")
    local f = self:GetFrameRef("flyout" .. slot)
]] .. FILL_SNIPPET

function FillOpen()
    if not SecureHandlerExecute then return end
    for _, f in ipairs(FLYOUTS) do
        local id = f:IsShown() and f:GetAttribute("open")
        if id and prepared[id] then
            secureHeader:SetAttribute("filling", id)
            secureHeader:SetAttribute("fillslot", f.slot)
            pcall(SecureHandlerExecute, secureHeader, FILL_OPEN)
            secureHeader:SetAttribute("filling", nil)
            SafeOpen(wrappedList[id], true, f)
        end
    end
end

-- Draws the popout the snippet has just opened over button (our code may do
-- that in combat: icons, counts, the chosen border, the dividers). What it
-- shows is the prepared list, so it matches what the items will use.
-- f: the popout to draw (default: the one the snippet opened for button).
function OpenFlyout(button, redraw, f)
    local id = wrapped[button]
    local p = id and prepared[id]
    if not p then return end
    f = f or FlyoutFor(id)
    if not f then return end
    -- (pinned: a hover leaves it alone, as the snippet does; redraw = our own
    -- redraw of the pinned popout after a click on one of its items)
    if IsPinned(f) and not redraw then return end
    f.macro, f.button, f.dir = p.m, button, p.dir
    if not redraw then PinChanged(f, false) end   -- (opened afresh by a hover: the hover timer is back on)
    local list, m = p.list, p.m
    local chosen = nil   -- (the one in use is on the button, not in the list)
    -- this button's own size and spacing while the items are dressed (StyleEntry
    -- sizes them out of combat only; the snippet already did, in combat too)
    BLIZZ_ART.scaleFor, BLIZZ_ART.gapFor = PopoutSize(m), PopoutGap(m)
    BLIZZ_ART.hoverFor = m and ("entryHover_" .. m.key)
    BLIZZ_ART.barFor = button
    local ok, err = pcall(OpenFlyoutItems, f, p, list, m, chosen)
    BLIZZ_ART.scaleFor, BLIZZ_ART.gapFor, BLIZZ_ART.hoverFor, BLIZZ_ART.barFor = nil, nil, nil, nil
    if not ok then error(err, 0) end
end

-- The school a wand shoots, in its color across the top of its icon (Ranged
-- Weapon's popout); id nil: none.
function ShowSchool(e, id)
    local school, name
    if id then school, name = WandSchool(id) end
    if not school then
        if e.school then e.school:Hide() end
        return
    end
    if not e.school then
        local ok, fs = pcall(e.CreateFontString, e, nil, "OVERLAY", "NumberFontNormalSmall")
        if not ok or not fs then fs = e:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall") end
        fs:SetPoint("TOP", e, "TOP", 0, -3)
        e.school = fs
    end
    e.school:SetText(name)
    e.school:SetTextColor(school.color[1], school.color[2], school.color[3])
    e.school:Show()
end

-- What a right-click on item e casts (a teleport's portal, a Greater Blessing,
-- a group buff), as a small icon in its bottom-right quarter, with how many
-- casts your reagents allow (Rune of Portals, Arcane Powder ...); gray with a
-- red glow when out of them (OutOfReagents); name nil: none.
function ShowRightIcon(e, name, reagents)
    if not name then
        if e.rightIcon then e.rightIcon:Hide() e.rightBack:Hide() e.rightCount:Hide() e.rightGlow:Hide() end
        return
    end
    if not e.rightIcon then
        local back = e:CreateTexture(nil, "OVERLAY", nil, 6)
        back:SetColorTexture(0, 0, 0, 1)
        back:SetPoint("TOPLEFT", e, "CENTER", 0, 0)
        back:SetPoint("BOTTOMRIGHT", e, "BOTTOMRIGHT", -1, 1)
        local tex = e:CreateTexture(nil, "OVERLAY", nil, 7)
        tex:SetPoint("TOPLEFT", back, "TOPLEFT", 1, -1)
        tex:SetPoint("BOTTOMRIGHT", back, "BOTTOMRIGHT", -1, 1)
        tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        local ok, fs = pcall(e.CreateFontString, e, nil, "OVERLAY", "NumberFontNormalSmall")
        if not ok or not fs then fs = e:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall") end
        fs:SetPoint("BOTTOMRIGHT", back, "BOTTOMRIGHT", 0, 1)
        local glow = e:CreateTexture(nil, "OVERLAY", nil, 5)
        glow:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
        glow:SetBlendMode("ADD")
        glow:SetVertexColor(1, 0.1, 0.1)
        glow:SetPoint("TOPLEFT", back, "TOPLEFT", -6, 6)
        glow:SetPoint("BOTTOMRIGHT", back, "BOTTOMRIGHT", 6, -6)
        e.rightIcon, e.rightBack, e.rightCount, e.rightGlow = tex, back, fs, glow
    end
    local casts = reagents and SpellCasts(name)
    e.rightCount:SetText(casts and casts > 0 and tostring(casts) or "")
    e.rightCount:Show()
    local _, id = KnowsSpellName(name)
    e.rightIcon:SetTexture(id and SpellIcon(id) or SpellIcon(name))
    local usable = SpellUsable(name)
    local out = reagents and not usable and (casts or 0) == 0   -- (OutOfReagents, without asking twice)
    pcall(e.rightIcon.SetDesaturated, e.rightIcon, out or not usable)
    e.rightGlow:SetShown(out)
    e.rightIcon:Show()
    e.rightBack:Show()
end

NO_USE_ICON = "Interface\\RaidFrame\\ReadyCheck-NotReady"
NO_USE_SIZE = 0.7   -- of the icon's width
noUseMarks = {}     -- bar button -> its mark frame

-- The red X over a popout item that can't be used on your target.
function ShowNoUse(e, on)
    if not on then
        if e.noUse then e.noUse:Hide() end
        return
    end
    if not e.noUse then
        e.noUse = e:CreateTexture(nil, "OVERLAY", nil, 7)
        e.noUse:SetTexture(NO_USE_ICON)
        e.noUse:SetPoint("CENTER", e, "CENTER", 0, 0)
    end
    local w = (e:GetWidth() or 36) * NO_USE_SIZE
    e.noUse:SetSize(w, w)
    e.noUse:Show()
end

-- The same over a bar button whose item is one of those, and over open popouts.
function RefreshNoUseMarks()
    HideStale(noUseMarks)
    for _, b in ipairs(ourButtons) do
        local m = ourButtons[b]
        local entry = m and m.key == "explosives" and buttonEntry[m.name]
        local show = entry and not entry.spell and NoUseHere(entry.id) and b:IsVisible()
        local o = noUseMarks[b]
        if show then
            if not o then
                o = CreateFrame("Frame", nil, UIParent)
                o.tex = o:CreateTexture(nil, "OVERLAY")
                o.tex:SetTexture(NO_USE_ICON)
                o.tex:SetPoint("CENTER")
                noUseMarks[b] = o
            end
            o:SetFrameStrata(b:GetFrameStrata())
            o:SetFrameLevel(b:GetFrameLevel() + 4)
            o:SetScale(b:GetEffectiveScale() / UIParent:GetEffectiveScale())
            o:ClearAllPoints()
            o:SetAllPoints(b)
            local w = (b:GetWidth() or 36) * NO_USE_SIZE
            o.tex:SetSize(w, w)
        end
        if o then o:SetShown(show and true or false) end
    end
    for _, f in ipairs(FLYOUTS) do
        if f:IsShown() then
            for _, e in ipairs(f.entries) do
                if e:IsShown() then ShowNoUse(e, e.kind == "item" and NoUseHere(e.itemID)) end
            end
        end
    end
end

-- Whether button m's right-click spells take reagents (portals, Greater
-- Blessings, group buffs; not Judgement, Conjure Water).
function UsesReagents(m)
    return m ~= nil and (m.kind == "travel" or m.greater ~= nil)
end

-- Spell name can't be cast and your reagents allow no casts.
function OutOfReagents(name)
    return not SpellUsable(name) and (SpellCasts(name) or 0) == 0
end

-- The tooltip line for a right-click that casts spell name, with its reagent
-- count when it takes reagents; red when out of them. Returns text, r, g, b.
function RightLine(name, reagents)
    local line = Loc("Right-click: ") .. name
    if not reagents then return line, 0.25, 1, 0.25 end
    local casts = SpellCasts(name)
    if casts and casts > 0 then return line .. " (" .. casts .. " " .. Loc("reagents") .. ")", 0.25, 1, 0.25 end
    if OutOfReagents(name) then return line .. " (" .. Loc("out of reagents") .. ")", 1, 0.25, 0.25 end
    return line, 0.25, 1, 0.25
end

-- How many casts of spell name your reagents allow (as an action button shows);
-- nil when the client can't tell. 0 also for spells without reagents.
function SpellCasts(name)
    local get = (C_Spell and C_Spell.GetSpellCastCount) or GetSpellCount
    if not get then return nil end
    local ok, n = pcall(get, name)
    if not ok or not Readable(n) then return nil end
    return tonumber(n)
end

-- Whether spell name can be cast now as far as the game says (reagents, mana);
-- true when the client can't tell.
function SpellUsable(name)
    local check = (C_Spell and C_Spell.IsSpellUsable) or IsUsableSpell
    if not check then return true end
    local ok, usable = pcall(check, name)
    if not ok or not Readable(usable) then return true end
    return usable and true or false
end

-- Draws item e as weapon id (Main Hand / Ranged Weapon), one not held.
function DrawWeapon(e, m, id)
    e.itemID, e.pick, e.loc = id, id, lastLocs[id]
    e.tip = "Click to wield it"
    e.icon:SetTexture(IconFor({ item = id }))
    e.unequipped = true
    pcall(e.icon.SetDesaturated, e.icon, true)
    ShowSchool(e, m.slot == 18 and id or nil)
end

-- Open Main Hand / Ranged Weapon popouts after a swap: SWAP_SNIPPET has put the
-- weapon held before first.
function RedrawSwaps()
    for _, f in ipairs(FLYOUTS) do
        local m = f:IsShown() and f.macro
        if m and m.kind == "mainhand" then
            for _, e in ipairs(f.entries) do
                local id = e:IsShown() and e:GetAttribute("weapon")
                if id and id ~= e.itemID then
                    DrawWeapon(e, m, id)
                    if GameTooltip:IsOwned(e) then e:GetScript("OnEnter")(e) end
                end
            end
        end
    end
end

function OpenFlyoutItems(f, p, list, m, chosen)
    -- the bar art behind the items scales with them (only out of combat: it is
    -- anchored to the secure popout; in combat it keeps the size it last had)
    if not InCombatLockdown() then StyleFlyout(f) end
    for i = 1, p.n do
        local e = f.entries[i]
        local it = list[e:GetAttribute("index") or i] or list[i]
        local isSpell = m.kind == "spells" or it.spell == true   -- the Hearth/Teleport button has both
        e.kind = isSpell and "spell" or "item"
        e.itemID = it.id
        e.pick = it.pick or it.id
        e.loc = (not isSpell) and lastLocs[it.id] or nil
        e.unlock = it.unlock
        e.macroText = it.macro   -- (Fishing: the macro puts the pole on, PostClick doesn't)
        e.noPick = it.noPick     -- (a lure: used, never the button's item)
        e.lure = it.noPick and it.macro ~= nil
        e.tip = it.tip
        e.worn = it.worn == true
        e.greater = isSpell and RightFor(m, it, SpellName(it.id)) or nil
        e.label = it.name   -- (icons buttons: no item or spell behind it)
        if it.texture or it.atlas then
            local okAtlas = it.atlas and pcall(e.icon.SetAtlas, e.icon, it.atlas)
            if not okAtlas then e.icon:SetTexture(it.texture) end
            e.unequipped = false
            pcall(e.icon.SetDesaturated, e.icon, false)
            e.count:SetText("")
            ShowEntryCooldown(e)
        else
            e.icon:SetTexture(isSpell and (it.icon or SpellIcon(it.id)) or IconFor({ item = it.id }))
            e.unequipped = (not isSpell) and not it.starts and NeedsEquip(it.id)   -- grey until worn
            -- gray: gear to put on first, or cooling down; never on the trinket
            -- buttons (every one listed there is one you don't wear)
            local gray = m.kind ~= "trinket" and (it.cooling or e.unequipped)
            pcall(e.icon.SetDesaturated, e.icon, gray and true or false)
            local count = (not isSpell) and CountOf(it.id) or nil
            e.count:SetText((count and count > 1) and tostring(count) or "")
            ShowEntryCooldown(e, isSpell, it.id)
        end
        ShowSchool(e, m.kind == "mainhand" and m.slot == 18 and it.id or nil)
        ShowRightIcon(e, e.greater, UsesReagents(m))
        ShowNoUse(e, not isSpell and NoUseHere(it.id))
        -- highlighted border: the one in use (trinkets, Weapon Swap: the one worn)
        -- (none on Raid Marker: its popout is a palette, not a choice of item)
        e.selected = (((e.pick == chosen) and not e.noPick) or it.worn == true) and m.kind ~= "icons"
        -- (the snippet may have put another weapon here than the list has)
        local weapon = m.kind == "mainhand" and e:GetAttribute("weapon")
        if weapon and weapon ~= e.itemID then DrawWeapon(e, m, weapon) end
        StyleEntry(e)   -- (its size stays as it is in combat: see BLIZZ_ART.Size)
    end
    local pl = p.plan
    BLIZZ_ART.Dividers(f, pl.art, p.n, pl.size, pl.gap, pl.pad, pl.across)
end

PIN_TEXTURE = "Interface\\AddOns\\" .. ADDON .. "\\Media\\Pin"

-- Ground pings (Raid Marker's pings, right-click): "/click AutoMacrosPingArm<k>"
-- shows a see-through secure button over the whole screen whose next click runs
-- "/ping [@cursor] <ping>" there ([@cursor] takes the world under the mouse, not
-- the button) and hides it again; a right-click on it only cancels. All of it
-- secure, so it works in combat. (The idea is AbiMark's, VainWoW's Forever addon.)
PING_ARM = "AutoMacrosPingArm"
function BuildPingPlacer()
    if pingPlacer or not C_Ping or not secureHeader then return end
    local ok, o = pcall(CreateFrame, "Button", "AutoMacrosPingPlace", UIParent, "SecureActionButtonTemplate")
    if not ok or not o then return end
    pingPlacer = o
    o:SetAllPoints(UIParent)
    o:SetFrameStrata("FULLSCREEN_DIALOG")
    o:EnableMouse(true)
    o:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    pcall(o.SetAttribute, o, "useOnKeyDown", false)
    o:SetAttribute("type", "macro")
    -- what to do, at the top of the screen (plain text, no art: the world stays visible)
    o.hint = o:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    o.hint:SetPoint("TOP", o, "TOP", 0, -120)
    o.hint:SetText(Loc("Click the ground to ping it - right-click to cancel"))
    o:Hide()
    -- after any click: hidden again (a right-click's macro does nothing: [nobtn:2])
    pcall(SecureHandlerWrapScript, o, "OnClick", secureHeader, [[return nil, true]], [[self:Hide()]])
    for k, p in ipairs(PING_TYPES) do
        local okA, a = pcall(CreateFrame, "Button", PING_ARM .. k, UIParent, "SecureHandlerClickTemplate")
        if okA and a then
            a:Hide()
            a:SetFrameRef("place", o)
            a:SetAttribute("ping", "/ping [nobtn:2,@cursor] " .. PingToken(p))
            a:SetAttribute("_onclick", [[
                local o = self:GetFrameRef("place")
                o:SetAttribute("macrotext", self:GetAttribute("ping"))
                o:Show()
            ]])
        end
    end
end
-- where the pin button sits per popout direction: the popout's far edge, the pin
-- button's own point on it, and which way the small gap goes (x, y)
PIN_ENDS = {
    up = { "TOP", "BOTTOM", 0, 1 }, down = { "BOTTOM", "TOP", 0, -1 },
    left = { "LEFT", "RIGHT", -1, 0 }, right = { "RIGHT", "LEFT", 1, 0 },
}

-- A small button at the far end of every popout that pins it open (the hover
-- timer that closes it once the mouse leaves is switched off) and unpins it.
-- Secure (SecureHandlerClickTemplate), so it works in combat too; Ctrl+click on
-- an item does the same. Each popout has its own (f.pin).
function BuildPinButton(f)
    if f.pin or not secureHeader then return end
    local name = (f.slot == 1) and "AutoMacrosPinButton" or ("AutoMacrosPinButton" .. f.slot)
    local ok, pb = pcall(CreateFrame, "Button", name, f, "SecureHandlerClickTemplate")
    if not ok or not pb then return end
    f.pin, pb.flyout = pb, f
    if f.slot == 1 then pinButton = pb end
    pb:SetSize(16, 16)
    pb:SetFrameLevel(f:GetFrameLevel() + 20)
    pb:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    pb.tex = pb:CreateTexture(nil, "ARTWORK")
    pb.tex:SetAllPoints()
    pb.tex:SetTexture(PIN_TEXTURE)
    pb:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    pb:SetFrameRef("flyout", f)
    pb:SetAttribute("slot", f.slot)
    pb:SetAttribute("_onclick", [[
        -- (the release that ends a drag of the pin is no click: MovableBy)
        if self:GetAttribute("dragged") then
            self:SetAttribute("dragged", nil)
            return
        end
        local f = self:GetFrameRef("flyout")
        if self:GetAttribute("pinned") then
            self:SetAttribute("pinned", nil)
            f:RegisterAutoHide(self:GetAttribute("delay") or 0.5)
            f:AddToAutoHide(self)
        else
            self:SetAttribute("pinned", true)
            f:UnregisterAutoHide()
        end
    ]])
    MovableBy(pb)   -- (before the OnDragStart wrap below: SetScript would replace it)
    -- (in combat: a drag start pins it and shows the mover, see BuildMover)
    pcall(SecureHandlerWrapScript, pb, "OnDragStart", secureHeader, [[
        if PlayerInCombat() then
            self:SetAttribute("dragged", nil)   -- (no click follows a drag)
            if not self:GetAttribute("pinned") then
                self:SetAttribute("pinned", true)
                self:GetFrameRef("flyout"):UnregisterAutoHide()
            end
            local mv = self:GetFrameRef("mover")
            if mv then
                mv:SetAttribute("slot", self:GetAttribute("slot"))
                mv:Show()
            end
        end
    ]])
    pb:HookScript("OnClick", function(self)
        PinChanged(self.flyout, self:GetAttribute("pinned") and true or false)
        if GameTooltip:IsOwned(self) then self:GetScript("OnEnter")(self) end
    end)
    pb:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if IsPinned(self.flyout) then
            GameTooltip:SetText("Unpin the popout")
            GameTooltip:AddLine("It stays open until you unpin it here; then it closes when the mouse leaves it or you click an item.", 0.7, 0.7, 0.7, true)
            GameTooltip:AddLine("Drag the pin to move the popout (in combat: drag it, then click where it should go).", 0.7, 0.7, 0.7, true)
        else
            GameTooltip:SetText("Pin the popout open")
            GameTooltip:AddLine("It stays open while you click its items, move the mouse away or click in the world. Ctrl+click on an item pins it too. Other buttons' popouts still open, so several can be pinned at once.", 0.7, 0.7, 0.7, true)
            GameTooltip:AddLine("Drag the pin to move the popout and pin it there (in combat: drag it, then click where it should go).", 0.7, 0.7, 0.7, true)
        end
        GameTooltip:Show()
    end)
    pb:SetScript("OnLeave", function() GameTooltip:Hide() end)
    secureHeader:SetFrameRef("pin" .. f.slot, pb)
    PinChanged(f, false)
end

-- In combat a drag can't follow the mouse (moving a secure popout is our code's
-- to do out of combat only), and the release that ends a drag never reaches
-- secure code here (tried: SecureHandlerMouseUpDownTemplate). So a drag start in
-- combat (the pin's OnDragStart wrap) pins it and shows `mover`, a see-through
-- secure button over the whole screen, with the dragged popout's number as its
-- "slot": the next click there puts that popout's pin at the mouse (a right-click
-- only cancels). As the ground pings (BuildPingPlacer). One for every popout.
function BuildMover()
    if mover or not secureHeader then return end
    local okM, mv = pcall(CreateFrame, "Button", "AutoMacrosMovePlace", UIParent, "SecureHandlerClickTemplate")
    if not okM or not mv then return end
    mover = mv
    mv:SetAllPoints(UIParent)
    mv:SetFrameStrata("FULLSCREEN_DIALOG")
    mv:EnableMouse(true)
    mv:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    mv.hint = mv:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    mv.hint:SetPoint("TOP", mv, "TOP", 0, -120)
    mv.hint:SetText(Loc("Click where the popout should go - right-click to cancel"))
    for _, f in ipairs(FLYOUTS) do
        mv:SetFrameRef("flyout" .. f.slot, f)
        if f.pin then f.pin:SetFrameRef("mover", mv) end
    end
    mv:SetFrameRef("header", secureHeader)
    mv:SetAttribute("_onclick", [[
        self:Hide()
        if button ~= "LeftButton" then return end
        local x, y = self:GetMousePosition()
        if not x then return end
        -- the pin lands on the spot (not the popout's centre): the popout's far
        -- edge goes there less the pin's own offset and half its size
        local f = self:GetFrameRef("flyout" .. (self:GetAttribute("slot") or 1))
        if not f then return end
        local hd = self:GetFrameRef("header")
        local id = f:GetAttribute("open")
        local pe = (hd and id and hd:GetAttribute("pe" .. id)) or "TOP"
        local ps = (hd and id and hd:GetAttribute("ps" .. id)) or 16
        local dx = (hd and id and hd:GetAttribute("pox" .. id)) or 0
        local dy = (hd and id and hd:GetAttribute("poy" .. id)) or 2
        if pe == "TOP" then dy = dy + ps / 2 elseif pe == "BOTTOM" then dy = dy - ps / 2
        elseif pe == "RIGHT" then dx = dx + ps / 2 elseif pe == "LEFT" then dx = dx - ps / 2 end
        f:ClearAllPoints()
        f:SetPoint(pe, self, "BOTTOMLEFT", x * self:GetWidth() - dx, y * self:GetHeight() - dy)
    ]])
    mv:Hide()
end

-- A popout can be dragged anywhere by its pin button (not the items, so a drag
-- is never taken for a click), pinned or not, and is pinned where it is let go.
-- Out of combat only: the popout is a secure frame, which the game lets addons
-- move only then. Its next opening (once unpinned) puts it back by its bar
-- button (OPEN_SNIPPET anchors it afresh).
function MovableBy(frame)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", function(self)
        local f = self.flyout
        if not (f and f:IsShown()) then return end
        if InCombatLockdown() then
            -- (the secure wrap pinned it; the next click on the screen moves it)
            PinChanged(f, true)
            return
        end
        -- (the release ending the drag may also count as a click on the pin: its
        -- _onclick skips that one; cleared below if no click comes)
        self:SetAttribute("dragged", true)
        -- pinned from the start: the hover timer would hide it mid-drag, the mouse
        -- being outside the area it measured (UnregisterAutoHide works from our
        -- code out of combat: Blizzard's SecureHoverDriver.lua)
        if not self:GetAttribute("pinned") then
            self:SetAttribute("pinned", true)
            if UnregisterAutoHide then pcall(UnregisterAutoHide, f) end
        end
        PinChanged(f, true)
        f:SetMovable(true)
        f:StartMoving()
        f.amMoving = true
    end)
    frame:SetScript("OnDragStop", function(self)
        local f = self.flyout
        if not (f and f.amMoving) then return end
        f.amMoving = nil
        f:StopMovingOrSizing()
        -- (not saved in the game's layout cache: it opens by its button next time)
        pcall(f.SetUserPlaced, f, false)
        if C_Timer and C_Timer.After then
            C_Timer.After(0.2, function()
                if not InCombatLockdown() then pcall(self.SetAttribute, self, "dragged", nil) end
            end)
        end
    end)
end

-- Pinned or not: popout f's own flag (the click-elsewhere closer skips a
-- pinned one) and its pin button's look.
function PinChanged(f, on)
    if not f then return end
    f.amPinned = on or nil
    local pb = f.pin
    if pb then
        pb.tex:SetAlpha(on and 1 or 0.45)
        -- (while pinned: the Selected border color, white otherwise)
        local c = on and StyleColor("selectedColor") or { 1, 1, 1 }
        pb.tex:SetVertexColor(c[1] or 1, c[2] or 1, c[3] or 1)
    end
end

function SafeOpen(...)
    local ok, err = pcall(OpenFlyout, ...)
    if not ok then Print("popout error: " .. tostring(err)) end
end

-- The macro on an action button, if it is one of ours: found by the macro's
-- name, checked against the macros we keep. The number GetActionInfo gives for
-- a macro is not always its place in the macro list (retail gives another
-- number, an item's when #showtooltip shows one), so that is only used when the
-- client gives no name.
MacroOnButton = function(b)
    local ok, slot = pcall(ButtonSlot, b)
    if not (ok and slot) then return nil end
    local kind, id = GetActionInfo(slot)
    -- (retail's secret values can't be compared: such a button isn't ours to find)
    if not (Readable(kind) and Readable(id)) or kind ~= "macro" then return nil end
    local text = GetActionText and GetActionText(slot)
    if not Readable(text) then return nil end
    if type(text) == "string" and text ~= "" then
        return macroByName[text]   -- (SetEmpty: our macros by their names now)
    end
    return macroAt[id]
end

-- (runs after the button's wrapped OnEnter, so the snippet has opened it)
function OnButtonEnter(b)
    if DB().noFlyout or not flyout then return end
    SafeOpen(b)   -- (draws the popout the snippet opened for b, if it opened one)
end

function HookButton(b)
    if hooked[b] then return end
    hooked[b] = true
    -- (wrapped buttons get their own hook, put on after the wrap: WrapButton)
    pcall(b.HookScript, b, "OnEnter", function(self) if not wrapped[self] then OnButtonEnter(self) end end)
end

function ArrowFor(button)
    local a = arrows[button]
    if a then return a end
    local ok, frame = pcall(CreateFrame, "Button", nil, button)
    if not ok or not frame then return nil end
    a = frame
    a.button = button
    a:SetFrameLevel((button:GetFrameLevel() or 1) + 12)
    a.tex = a:CreateTexture(nil, "OVERLAY")
    a.tex:SetAllPoints()
    StyleArrow(a)
    -- only a sign: the mouse goes through it to the button (whose hover opens
    -- the popout; an addon's own frame could not open a secure popout in combat)
    a:EnableMouse(false)
    a:Hide()
    arrows[button] = a
    return a
end

-- The macro name drawn on a button is a text on the button, so it can be hidden
-- there without touching the macro. Only buttons holding one of our macros are
-- touched, and their label is restored if the macro is moved off them.
hiddenLabel = {}   -- action button -> its label, while we are hiding it

function LabelOf(b)
    local candidates = { b.Name }
    local bn = b.GetName and b:GetName()
    if bn then candidates[#candidates + 1] = _G[bn .. "Name"] end
    candidates[#candidates + 1] = b.macro
    candidates[#candidates + 1] = b.MacroName
    for _, fs in pairs(candidates) do
        if type(fs) == "table" and fs.SetAlpha and fs.GetObjectType and fs:GetObjectType() == "FontString" then
            return fs
        end
    end
    return nil
end

function ApplyLabel(b, mine)
    if mine and not DB().showNames then
        local fs = hiddenLabel[b] or LabelOf(b)
        if fs then
            fs:SetAlpha(0)
            hiddenLabel[b] = fs
        end
    elseif hiddenLabel[b] then
        hiddenLabel[b]:SetAlpha(1)
        hiddenLabel[b] = nil
    end
end

-- Aspects: while an aspect is on, the game shows the bar button with its own
-- "active" icon, so you can't tell which aspect it is. On our Aspects button the
-- aspect's own icon is then drawn over it, with the game's active icon on top at
-- 50% (Lewis). Only pictures on our own frame, anchored to the button: works in
-- combat too. Refreshed on aura, form and bar changes (ActiveIconFrame).
ACTIVE_OVERLAY_ALPHA = 0.5
activeOverlays = {}

function ButtonIconTexture(b)
    local t = b.icon or b.Icon or (b.GetName and b:GetName() and _G[b:GetName() .. "Icon"])
    return t and t.GetTexture and t or nil
end

-- The bar buttons holding one of our macros (RefreshArrows, which looks at
-- every button whenever the bars or macros change): list, and button -> macro.
-- The marks below run on busy events (auras, cooldowns), so they look only at these.
ourButtons = {}

-- A mark on a button no longer holding ours: hidden.
function HideStale(store)
    for b, f in pairs(store) do
        if not ourButtons[b] and f.Hide then f:Hide() end
    end
end

function RefreshActiveOverlays()
    HideStale(activeOverlays)
    for _, b in ipairs(ourButtons) do
        local o = activeOverlays[b]
        local show = false
        local m = ourButtons[b]
        if m and m.key == "aspects" and b:IsVisible() then
            local entry = buttonEntry[m.name]
            local own = entry and (entry.icon or SpellIcon(entry.id))
            local iconTex = ButtonIconTexture(b)
            local shown = iconTex and iconTex:GetTexture()
            -- (the game shows something else than the aspect: its active icon)
            if own and shown and Readable(shown) and shown ~= own and SpellIcon(entry.id) ~= shown then
                if not o then
                    o = CreateFrame("Frame", nil, UIParent)
                    o.base = o:CreateTexture(nil, "ARTWORK", nil, 1)
                    o.base:SetAllPoints()
                    o.top = o:CreateTexture(nil, "ARTWORK", nil, 2)
                    o.top:SetAllPoints()
                    activeOverlays[b] = o
                end
                o:SetFrameStrata(b:GetFrameStrata())
                o:SetFrameLevel(b:GetFrameLevel() + 3)
                o:ClearAllPoints()
                o:SetAllPoints(iconTex)
                o.base:SetTexture(own)
                o.base:SetTexCoord(iconTex:GetTexCoord())
                o.top:SetTexture(shown)
                o.top:SetTexCoord(iconTex:GetTexCoord())
                o.top:SetAlpha(ACTIVE_OVERLAY_ALPHA)
                show = true
            end
        end
        if o then o:SetShown(show) end
    end
    pcall(RefreshBandageMarks)
    pcall(RefreshNoUseMarks)
end

-- Bandage: while you have Recently Bandaged, a small icon of it in the bar
-- button's top-left corner (half above it) with the seconds on it, and while its spell
-- (Cannibalize, Rapid Regeneration) cools down, that one top right (Lewis). Our own
-- frame over the button, so it works in combat too.
RECENTLY_BANDAGED = 11196        -- the debuff's spell ID (vanilla)
BANDAGE_MARK_SIZE = 0.48         -- of the button's width
bandageMarks = {}
spellCooldownMarks = {}   -- the Bandage button's spell cooldown, top right

-- The debuff on you: icon, expiration time (GetTime() based), or nil.
function RecentlyBandaged()
    if C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID then
        local ok, a = pcall(C_UnitAuras.GetPlayerAuraBySpellID, RECENTLY_BANDAGED)
        if ok and type(a) == "table" then
            local icon, expires = a.icon, a.expirationTime
            if Readable(icon) and Readable(expires) then return icon, expires end
        end
    end
    -- (else by name too: the debuff's ID may differ on Forever)
    if not UnitDebuff then return nil end
    local want = SpellName(RECENTLY_BANDAGED) or "Recently Bandaged"
    for i = 1, 40 do
        local ok, name, icon, _, _, _, expires, _, _, _, spellId = pcall(UnitDebuff, "player", i)
        if not ok or not name then break end
        if Readable(name) and Readable(spellId) and (spellId == RECENTLY_BANDAGED or name == want) then
            return icon, Readable(expires) and expires or nil
        end
    end
    return nil
end

function BandageMarkTick(f)
    local left = f.expires and (f.expires - GetTime()) or 0
    if f.expires and left <= 0 then
        f:Hide()
        return
    end
    f.time:SetText(f.expires and CountdownText(left) or "")
end

-- Seconds left as the bar buttons show them (1.5.1): plain seconds from 99
-- down, "1:45" above that.
function CountdownText(left)
    local s = math.ceil(left)
    if s <= SHORT_COUNTDOWN then return tostring(s) end
    return string.format("%d:%02d", math.floor(s / 60), s % 60)
end

-- The frame strata one step above each.
STRATA_ABOVE = { BACKGROUND = "LOW", LOW = "MEDIUM", MEDIUM = "HIGH", HIGH = "DIALOG", DIALOG = "FULLSCREEN",
    FULLSCREEN = "FULLSCREEN_DIALOG", FULLSCREEN_DIALOG = "FULLSCREEN_DIALOG" }

-- The marks' numbers: DaylightUI's cooldown number look when it is there (its
-- color, font, outline), else white in the game's small number font.
markTextLook = nil   -- (false: none; nil: look again)
function StyleMarkText(fs)
    if markTextLook == nil then markTextLook = (DUIMarkText and DUIMarkText()) or false end
    local t = markTextLook
    if fs.styledFor == t then return end
    fs.styledFor = t
    local o = fs.origFont
    if t and t.font then
        pcall(fs.SetFont, fs, t.font, t.size, t.outline)
    elseif o and o[1] then
        pcall(fs.SetFont, fs, o[1], o[2], o[3])
    end
    local c = t and t.color or { 1, 1, 1 }
    fs:SetTextColor(c[1] or 1, c[2] or 1, c[3] or 1)
end

-- One small mark (icon + seconds left under it) per bar button and corner.
function BandageMark(store, b, corner, icon, expires, along)
    local f = store[b]
    if not f then
        f = CreateFrame("Frame", nil, UIParent)
        f.icon = f:CreateTexture(nil, "OVERLAY")
        f.icon:SetAllPoints()
        f.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        f.time = f:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
        -- the seconds, centered on the icon
        f.time:SetPoint("TOPLEFT", f, "TOPLEFT", -4, 0)
        f.time:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 4, 0)
        f.time:SetJustifyH("CENTER")
        f.time:SetJustifyV("MIDDLE")
        f.time.origFont = { f.time:GetFont() }
        local acc = 0
        f:SetScript("OnUpdate", function(self, elapsed)
            acc = acc + elapsed
            if acc < 0.2 then return end
            acc = 0
            BandageMarkTick(self)
        end)
        store[b] = f
    end
    local size = b:GetWidth() * BANDAGE_MARK_SIZE
    -- (a strata above the bar's, so neighbouring buttons and their text never cover it)
    f:SetFrameStrata(STRATA_ABOVE[b:GetFrameStrata()] or "HIGH")
    f:SetFrameLevel(b:GetFrameLevel() + 6)
    f:SetScale(b:GetEffectiveScale() / UIParent:GetEffectiveScale())
    f:SetSize(size, size)
    f:ClearAllPoints()
    -- half above the button's top edge, so it covers only half as much
    -- (along: the how-manyth in a row going right from the corner, one screen pixel apart)
    local gap = (along and along > 0) and PixelSize(f) or 0
    f:SetPoint(corner, b, corner, (corner == "TOPLEFT" and 1 or -2) + (along or 0) * (size + gap), size / 2)
    StyleMarkText(f.time)
    f.icon:SetTexture(icon)
    f.expires = expires
    BandageMarkTick(f)
    if f.expires == nil or f.expires > GetTime() then f:Show() end
end

-- The first of the Bandage button's spells (Cannibalize, Rapid Regeneration)
-- that is cooling down: icon, time it is ready again, or nil.
function BandageSpellCooling(m)
    local own = buttonEntry[m.name]
    for i = 0, #(flyoutItems[m.name] or {}) do
        local e = (i == 0) and own or flyoutItems[m.name][i]
        if e and e.spell then
            local left = SpellCooldownLeft(e.id)
            if left > 0 then return e.icon or SpellIcon(e.id), GetTime() + left end
        end
    end
    return nil
end

-- The buttons with mini cooldowns, and whether button m shows them: its own
-- choice (Per-Button Overrides) else the global one (Popout page, on by default).
MINI_BUTTONS = { bandage = true, healthpot = true, manapot = true, ragepot = true, trinket1 = true, trinket2 = true }

function MiniCooldownsOn(m)
    local t, own = DB().popMini, nil
    if type(t) == "table" then own = t[m.key] end   -- (nil, not false, without one)
    if own ~= nil then return own == true end
    return not DB().noMiniCooldowns
end

function RefreshBandageMarks()
    local icon, expires, looked   -- (Recently Bandaged: only asked with a Bandage button on your bars)
    HideStale(bandageMarks)
    HideStale(spellCooldownMarks)
    HideStale(trinketMarks)
    HideStale(swapMarks)
    for i = 1, TRINKET_ROW_MAX do HideStale(trinketRowMarks[i]) end
    -- the trinket cooldown row goes on one trinket button: Trinket 1 if it is on
    -- your bars (with mini cooldowns), else Trinket 2
    local rowKey
    for _, b in ipairs(ourButtons) do
        local m = ourButtons[b]
        if m and m.kind == "trinket" and b:IsVisible() and MiniCooldownsOn(m) and rowKey ~= "trinket1" then rowKey = m.key end
    end
    HideStale(makeFlashes)
    for _, b in ipairs(ourButtons) do
        local m = ourButtons[b]
        local minis = m ~= nil and MiniCooldownsOn(m)
        local mine = minis and m.key == "bandage" and b:IsVisible()
        if mine and not looked then
            looked = true
            icon, expires = RecentlyBandaged()
        end
        -- top left: Recently Bandaged
        if mine and icon then
            BandageMark(bandageMarks, b, "TOPLEFT", icon, expires)
        elseif bandageMarks[b] then
            bandageMarks[b]:Hide()
        end
        -- top right: the spell's cooldown (Lewis)
        local sIcon, sReady
        if mine then sIcon, sReady = BandageSpellCooling(m) end
        -- Restore Health: the healthstone's cooldown while the button does
        -- something else (makes one, or a potion); on the healthstone the
        -- button shows its own cooldown (Lewis)
        local health = m ~= nil and m.key == "healthpot" and b:IsVisible()
        if health and minis then sIcon, sReady = HealthstoneCooling(m) end
        if sIcon then
            BandageMark(spellCooldownMarks, b, "TOPRIGHT", sIcon, sReady)
        elseif spellCooldownMarks[b] then
            spellCooldownMarks[b]:Hide()
        end
        -- top left on Restore Health / Mana / Power: a worn trinket's cooldown,
        -- unless the button is that trinket (it shows its own)
        local tIcon, tReady
        if minis and RESTORE_SETS[m.set] and b:IsVisible() then tIcon, tReady = TrinketCooling(m) end
        if tIcon then
            BandageMark(trinketMarks, b, "TOPLEFT", tIcon, tReady)
        elseif trinketMarks[b] then
            trinketMarks[b]:Hide()
        end
        -- the trinket buttons: every trinket in the popout that is cooling down,
        -- in a row from the top left, soonest ready first
        local cooling = minis and m.key == rowKey and b:IsVisible() and UnwornCooling(m) or nil
        for i = 1, TRINKET_ROW_MAX do
            local c = cooling and cooling[i]
            if c then
                BandageMark(trinketRowMarks[i], b, "TOPLEFT", c.icon, c.ready, i - 1)
            elseif trinketRowMarks[i][b] then
                trinketRowMarks[i][b]:Hide()
            end
        end
        -- top right on a trinket button: the trinket that goes on when combat ends
        local queued = m ~= nil and m.kind == "trinket" and b:IsVisible() and pendingSwaps[m.slot]
        if queued then
            BandageMark(swapMarks, b, "TOPRIGHT", IconFor({ item = queued }), nil)
            ShowSwapArrow(swapMarks[b])
        elseif swapMarks[b] then
            swapMarks[b]:Hide()
        end
        -- and it flashes while it would make a healthstone (none carried)
        local r = health and report[m.name]
        MakeFlash(b, r and r.making == true)
    end
end

-- A popout entry's cooldown swipe, set when the popout opens (the frame then
-- runs by itself); none for the global cooldown or an entry without an item / spell.
function ShowEntryCooldown(e, isSpell, id)
    local s, d
    if id then
        if isSpell then
            if C_Spell and C_Spell.GetSpellCooldown then
                local ok, info = pcall(C_Spell.GetSpellCooldown, id)
                if ok and type(info) == "table" then s, d = info.startTime, info.duration end
            elseif GetSpellCooldown then
                local ok, a, b = pcall(GetSpellCooldown, id)
                if ok then s, d = a, b end
            end
        else
            local get = (C_Container and C_Container.GetItemCooldown) or GetItemCooldown
            if get then
                local ok, a, b = pcall(get, id)
                if ok then s, d = a, b end
            end
        end
        if not (Readable(s) and Readable(d)) or type(s) ~= "number" or type(d) ~= "number"
            or s <= 0 or d <= 1.5 then
            s = nil
        end
    end
    local cd = e.cooldown or e.Cooldown
    if not cd then
        if not s then return end
        local ok, c = pcall(CreateFrame, "Cooldown", nil, e, "CooldownFrameTemplate")
        if not ok or not c then return end
        e.cooldown, cd = c, c
    end
    -- over the icon as it is drawn now (the template's sits at its own size)
    cd:ClearAllPoints()
    cd:SetAllPoints(e.icon)
    if s then
        pcall(cd.SetCooldown, cd, s, d)
        cd:Show()
    else
        pcall(cd.Clear or cd.Hide, cd)
    end
end

-- Seconds until item id can be used again (not the global cooldown), 0 = ready.
function ItemCooldownLeft(id)
    local get = (C_Container and C_Container.GetItemCooldown) or GetItemCooldown
    if not get then return 0 end
    local ok, start, duration = pcall(get, id)
    if not ok or not (Readable(start) and Readable(duration)) then return 0 end
    if type(start) ~= "number" or type(duration) ~= "number" then return 0 end
    if start <= 0 or duration <= 1.5 then return 0 end
    return math.max(0, start + duration - GetTime())
end

-- The healthstone cooldown for the Restore Health button: icon, ready time,
-- or nil (none cooling, or the button uses a healthstone itself).
trinketMarks = {}   -- Restore Health: a healing trinket's cooldown, top left
swapMarks = {}      -- trinket buttons: the trinket queued for the end of combat, top right

-- A small swap arrow over a pending-swap mark, so it reads as "goes on next".
SWAP_ARROW = "Interface\\Buttons\\UI-RefreshButton"
function ShowSwapArrow(f)
    if not f then return end
    if not f.arrow then
        f.arrow = f:CreateTexture(nil, "OVERLAY", nil, 7)
        f.arrow:SetTexture(SWAP_ARROW)
        f.arrow:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 3, -3)
    end
    local w = f:GetWidth() * 0.6
    f.arrow:SetSize(w, w)
    f.arrow:Show()
end

function TrinketCooling(m)
    local r = report[m.name]
    for id in pairs(restoreTrinkets) do
        local sets = trinketRestores[id]
        if sets and sets[m.set] and not (r and r.id == id) then
            local left = ItemCooldownLeft(id)
            if left > 0 then return IconFor({ item = id }), GetTime() + left end
        end
    end
    return nil
end

TRINKET_ROW_MAX = 4
trinketRowMarks = {}
rowWake, rowWakeAt = 0, nil
for i = 1, TRINKET_ROW_MAX do trinketRowMarks[i] = {} end
function UnwornCooling(m)
    local out, seen, later = nil, {}, nil
    for _, e in ipairs(flyoutItems[m.name] or {}) do
        local id = e.id
        if id and not seen[id] and not e.spell and id ~= WornIn(13) and id ~= WornIn(14) then
            seen[id] = true
            local left = ItemCooldownLeft(id)
            -- only once it is almost ready (99 s or less); look again then
            if left > SHORT_COUNTDOWN then
                later = math.min(later or left, left)
            elseif left > 0 then
                out = out or {}
                out[#out + 1] = { icon = IconFor({ item = id }), ready = GetTime() + left }
            end
        end
    end
    if out then table.sort(out, function(x, y) return x.ready < y.ready end) end
    if later and C_Timer and C_Timer.After then
        local at = GetTime() + later - SHORT_COUNTDOWN
        if not (rowWakeAt and math.abs(rowWakeAt - at) < 0.5) then
            rowWakeAt = at
            rowWake = rowWake + 1
            local mine = rowWake
            C_Timer.After(later - SHORT_COUNTDOWN + 0.1, function()
                if mine ~= rowWake then return end
                rowWakeAt = nil
                pcall(RefreshBandageMarks)
            end)
        end
    end
    return out
end

function HealthstoneCooling(m)
    local rank = MADE and MADE.hpot and MADE.hpot.rank
    if type(rank) ~= "table" then return nil end
    local r = report[m.name]
    if r and r.id and not r.spell and not r.making and rank[r.id] then return nil end
    -- (every rank is only asked about after an item cooldown changed, or an
    -- update: this runs on every global cooldown)
    if healthstoneLook then
        healthstoneLook = false
        for id in pairs(rank) do
            local left = ItemCooldownLeft(id)
            if left > 0 then
                healthstoneReady = GetTime() + left
                healthstoneIcon = IconFor({ item = id })
                return healthstoneIcon, healthstoneReady
            end
        end
    end
    -- the game may not answer for a healthstone you no longer carry (the last
    -- one used): the time we noted when it was used (HealthstoneWatch)
    if healthstoneReady and healthstoneReady > GetTime() then
        return healthstoneIcon or IconFor({ item = next(rank) }), healthstoneReady
    end
    return nil
end

-- A healthstone used: always a 2 minute cooldown (Lewis). Noted from the cast
-- of the healthstone's own Use spell, so the small icon shows even after the
-- last one is gone. GetTime() goes on through /reload.
HEALTHSTONE_COOLDOWN = 120
healthstoneSpells = nil   -- Use spell ID -> healthstone item ID, built when first needed

function HealthstoneSpells()
    local rank = MADE and MADE.hpot and MADE.hpot.rank
    if type(rank) ~= "table" then return {} end
    local t, missing = {}, false
    local get = (C_Item and C_Item.GetItemSpell) or GetItemSpell
    for id in pairs(rank) do
        local ok, _, spellID = pcall(get, id)
        if ok and spellID then t[spellID] = id else missing = true end
    end
    if not missing then healthstoneSpells = t end   -- (else ask again: item data may come later)
    return t
end

HealthstoneWatch = CreateFrame("Frame")   -- (events: SyncEventFrames)
HealthstoneWatch:SetScript("OnEvent", function(_, _, unit, _, spellID)
    if unit ~= "player" or not Readable(spellID) then return end
    local item = (healthstoneSpells or HealthstoneSpells())[spellID]
    if not item then return end
    healthstoneReady = GetTime() + HEALTHSTONE_COOLDOWN
    healthstoneIcon = IconFor({ item = item })
    pcall(RefreshBandageMarks)
end)

-- The action button's own flash (like auto attack's): on for 0.4 s, off for
-- 0.4 s, on our own frame over the button, Blizzard's flash art copied from it.
FLASH_TIME = 0.4
makeFlashes = {}

function MakeFlash(b, on)
    local f = makeFlashes[b]
    if not on then
        if f then f:Hide() end
        return
    end
    if not f then
        f = CreateFrame("Frame", nil, UIParent)
        f.tex = f:CreateTexture(nil, "OVERLAY")
        f.tex:SetAllPoints()
        local src = b.Flash or (b.GetName and b:GetName() and _G[b:GetName() .. "Flash"])
        local atlas = src and src.GetAtlas and src:GetAtlas()
        local file = src and src.GetTexture and src:GetTexture()
        if atlas and Readable(atlas) and atlas ~= "" then
            f.tex:SetAtlas(atlas)
        elseif file and Readable(file) then
            f.tex:SetTexture(file)
        else
            f.tex:SetTexture("Interface\\Buttons\\UI-QuickslotRed")
        end
        f.tex:SetBlendMode("ADD")
        local acc, lit = 0, true
        f:SetScript("OnUpdate", function(self, elapsed)
            acc = acc + elapsed
            if acc < FLASH_TIME then return end
            acc = 0
            lit = not lit
            self.tex:SetShown(lit)
        end)
        makeFlashes[b] = f
    end
    f:SetFrameStrata(b:GetFrameStrata())
    f:SetFrameLevel(b:GetFrameLevel() + 4)
    f:SetScale(b:GetEffectiveScale() / UIParent:GetEffectiveScale())
    f:ClearAllPoints()
    f:SetAllPoints(b)
    f:Show()
end

-- The game's countdown on a bar button holding one of our macros shows plain
-- seconds from 99 down, not "1:29" (Lewis). The cooldown's abbreviation
-- threshold 0 = whole seconds (checked in game, DaylightUI bars); above 99 s
-- left it is put back as it was, and a timer flips it at 99.
SHORT_COUNTDOWN = 99
-- What a cooldown is put back to when the threshold it had can't be used: the
-- game may answer 0 while it uses its own default, and putting 0 back left
-- plain seconds from 129 s down (Lewis, 1.5.1). Below this "1:45", above "10m".
COUNTDOWN_LONG = 600
countdownOrig = {}   -- cooldown frame -> its own threshold before we changed it
countdownWake = 0

cooldownOf = {}   -- action button -> its cooldown frame, once found
function ButtonCooldownFrame(b)
    if cooldownOf[b] then return cooldownOf[b] end
    local cd = b.cooldown or b.Cooldown or (b.GetName and b:GetName() and _G[b:GetName() .. "Cooldown"])
    if type(cd) == "table" and cd.SetCountdownAbbrevThreshold then
        cooldownOf[b] = cd
        return cd
    end
    for _, c in ipairs({ b:GetChildren() }) do
        if c.GetObjectType and c:GetObjectType() == "Cooldown" and c.SetCountdownAbbrevThreshold then
            cooldownOf[b] = c
            return c
        end
    end
    return nil
end

function RefreshCountdowns()
    local soonest
    -- (a button that no longer holds ours: its countdown as the game had it)
    if next(countdownOrig) ~= nil then
        local mineCd = {}
        for _, b in ipairs(ourButtons) do
            local cd = ButtonCooldownFrame(b)
            if cd then mineCd[cd] = true end
        end
        for cd, v in pairs(countdownOrig) do
            if not mineCd[cd] then
                pcall(cd.SetCountdownAbbrevThreshold, cd, v)
                countdownOrig[cd] = nil
            end
        end
    end
    for _, b in ipairs(ourButtons) do
        local cd = ButtonCooldownFrame(b)
        local short = false
        if cd then
            local ok, slot = pcall(ButtonSlot, b)
            local start, duration
            if ok and slot and GetActionCooldown then
                local ok2, s, d = pcall(GetActionCooldown, slot)
                if ok2 then start, duration = s, d end
            end
            if Readable(start) and Readable(duration) and type(start) == "number" and type(duration) == "number"
                    and start > 0 and duration > 1.5 then
                local left = start + duration - GetTime()
                if left > 0 and left <= SHORT_COUNTDOWN + 0.5 then
                    short = true
                elseif left > SHORT_COUNTDOWN then
                    local at = left - SHORT_COUNTDOWN
                    if not soonest or at < soonest then soonest = at end
                end
            end
        end
        if short then
            if countdownOrig[cd] == nil then
                local okG, v = pcall(cd.GetCountdownAbbrevThreshold, cd)
                -- only a threshold above 99 s gives "1:29" again; anything
                -- else (0, nothing) is put back as COUNTDOWN_LONG
                local keep = okG and Readable(v) and type(v) == "number" and v > SHORT_COUNTDOWN
                countdownOrig[cd] = keep and v or COUNTDOWN_LONG
                pcall(cd.SetCountdownAbbrevThreshold, cd, 0)
            end
        elseif cd and countdownOrig[cd] ~= nil then
            pcall(cd.SetCountdownAbbrevThreshold, cd, countdownOrig[cd])
            countdownOrig[cd] = nil
        end
    end
    -- a long cooldown reaching 99 s left: look again then (one timer for it, not
    -- a new one for every cooldown event until then)
    if soonest and C_Timer and C_Timer.After then
        local at = GetTime() + soonest + 0.1
        if countdownAt and math.abs(countdownAt - at) < 0.5 then return end
        countdownAt = at
        countdownWake = countdownWake + 1
        local mine = countdownWake
        C_Timer.After(soonest + 0.1, function()
            if mine ~= countdownWake then return end
            countdownAt = nil
            pcall(RefreshCountdowns)
        end)
    end
end

CountdownFrame = CreateFrame("Frame")   -- (events: SyncEventFrames)
COUNTDOWN_EVENTS = { "ACTIONBAR_UPDATE_COOLDOWN", "SPELL_UPDATE_COOLDOWN", "BAG_UPDATE_COOLDOWN",
    "ACTIONBAR_SLOT_CHANGED", "PLAYER_ENTERING_WORLD" }
-- (cooldown events come many times a second in combat: one look a frame later
-- for all of them, and none while no bar button holds ours)
countdownQueued = false
function RunCountdowns()
    countdownQueued = false
    pcall(RefreshCountdowns)
end
CountdownFrame:SetScript("OnEvent", function()
    if countdownQueued or (#ourButtons == 0 and not next(countdownOrig)) then return end
    if C_Timer and C_Timer.After then
        countdownQueued = true
        C_Timer.After(0, RunCountdowns)
    else
        RunCountdowns()
    end
end)

ActiveIconFrame = CreateFrame("Frame")   -- (events: SyncEventFrames)
OVERLAY_EVENTS = { "UPDATE_SHAPESHIFT_FORM", "UPDATE_SHAPESHIFT_FORMS",
    "ACTIONBAR_UPDATE_STATE", "ACTIONBAR_SLOT_CHANGED", "PLAYER_ENTERING_WORLD" }
overlayQueued = false
function RunOverlays()
    overlayQueued = false
    pcall(RefreshActiveOverlays)
end
AuraFrame = CreateFrame("Frame")         -- (the Bandage button without Aspects: your auras only)
local function onOverlayEvent(_, ev, unit)
    if ev == "UNIT_AURA" and unit ~= "player" then return end
    if overlayQueued then return end
    -- (a frame later: the bar has redrawn its icon by then; one for many events)
    if C_Timer and C_Timer.After then
        overlayQueued = true
        C_Timer.After(0, RunOverlays)
    else
        RunOverlays()
    end
end
ActiveIconFrame:SetScript("OnEvent", onOverlayEvent)
AuraFrame:SetScript("OnEvent", onOverlayEvent)

-- Event frames listen only while a button on your bars needs them: nothing on
-- your bars that uses them = no events at all. Unit events for "player" only
-- (RegisterUnitEvent; everyone's, checked in the handler, where it is missing).
function SetEventsOn(f, on, events, unitEvents)
    on = on and true or false
    if not f or f.amOn == on then return end
    f.amOn = on
    for _, ev in ipairs(events or {}) do
        if on then pcall(f.RegisterEvent, f, ev) else pcall(f.UnregisterEvent, f, ev) end
    end
    for ev, unit in pairs(unitEvents or {}) do
        if not on then
            pcall(f.UnregisterEvent, f, ev)
        elseif not pcall(f.RegisterUnitEvent, f, ev, unit) then
            pcall(f.RegisterEvent, f, ev)
        end
    end
end

function SyncEventFrames()
    local aspects, marks, health, collection, bandage, bombs = false, false, false, false, false, false
    for _, b in ipairs(ourButtons) do
        local key = ourButtons[b].key
        if ourButtons[b].kind == "collection" then collection = true end
        if key == "aspects" then aspects = true end
        if MINI_BUTTONS[key] then marks = true end
        if key == "healthpot" then health = true end
        if key == "bandage" then bandage = true end
        if key == "explosives" then bombs = true end
    end
    SetEventsOn(CountdownFrame, #ourButtons > 0 or next(countdownOrig) ~= nil, COUNTDOWN_EVENTS)
    -- (aspect overlays; Recently Bandaged only needs your auras)
    SetEventsOn(ActiveIconFrame, aspects, OVERLAY_EVENTS, { UNIT_AURA = "player" })
    SetEventsOn(AuraFrame, bandage and not aspects, nil, { UNIT_AURA = "player" })
    SetEventsOn(CooldownFrame, marks or next(cooldownSpell) ~= nil or next(restoreTrinkets) ~= nil, { "SPELL_UPDATE_COOLDOWN", "BAG_UPDATE_COOLDOWN" })
    SetEventsOn(HealthstoneWatch, health, nil, { UNIT_SPELLCAST_SUCCEEDED = "player" })
    SetEventsOn(CollectionFrame, collection, COLLECTION_EVENTS)
    local watch = bombs and UndeadItemCarried()
    if watch and not TargetWatch.amOn then targetUndeadSeen = TargetUndead() end
    SetEventsOn(TargetWatch, watch, { "PLAYER_TARGET_CHANGED" })
end

RefreshArrows = function()
    local enabled = DB().noFlyout ~= true
    local tabs = 0
    report.onBar = {}
    report.barLayout = {}   -- vertical / horizontal bar per button (POPOUT.CheckLayout; /amac debug)
    report.barDir = {}   -- which way Automatic opens each button's popout on your bars (the Buttons page shows it)
    local ours = {}
    for _, b in ipairs(buttons) do
        HookButton(b)
        local mine = macroOn[b]   -- (RefreshGlow has just looked)
        if mine then ours[#ours + 1] = b; ours[b] = mine end
        ApplyLabel(b, mine)
        local m = enabled and mine or nil
        -- on a bar you can see (popouts on or off): the settings mark buttons that are on none
        if mine and b:IsVisible() then
            report.onBar[mine.name] = (report.onBar[mine.name] or 0) + 1
            if not report.barDir[mine.name] then
                POPOUT.CheckLayout(b, mine)   -- (moved between a vertical and a horizontal bar: Automatic again)
                local okDir, auto = pcall(POPOUT.Auto, b, POPOUT.Count(mine))
                report.barDir[mine.name] = okDir and auto or "up"
            end
        end
        local list = m and flyoutItems[m.name]
        if list and #list >= 1 then
            local a = ArrowFor(b)
            if a then
                a.macro = m
                local dir = POPOUT.Direction(b, m)
                if dir ~= a.dir then
                    a.dir = dir
                    StyleArrow(a)   -- onto the side it opens from
                end
                a:Show()
                tabs = tabs + 1
            end
        else
            local a = arrows[b]
            if a then
                a.macro = nil
                a:Hide()
            end
        end
    end
    ourButtons = ours   -- (the cooldown, aspect and bandage marks only look at these)
    report.tabs = tabs
    for _, f in ipairs(FLYOUTS) do
        if f:IsShown() and f.button and not InCombatLockdown() then
            local list = f.macro and flyoutItems[f.macro.name]
            -- (a pinned one stays until it is unpinned)
            if (not list or #list < 1 or not enabled) and not IsPinned(f) then f:Hide() end
        end
    end
    PerfStep("popout tabs")
    pcall(SyncEventFrames)
    pcall(RefreshActiveOverlays)
    PerfStep("overlays")
    local ok, err = pcall(PrepareSecure)   -- (the popouts open from what this hands over)
    if not ok then Fail("popout", err) end
end

-- ---------------------------------------------------------------------------
-- Look and feel, and the options window. ApplyStyle redraws everything that
-- has been built (highlights, tabs, popup) after a setting changes.
-- ---------------------------------------------------------------------------
-- (StyleOptions: defined below)

ApplyStyle = function()
    for button, g in pairs(glows) do StyleGlow(g, button) end
    for _, a in pairs(arrows) do StyleArrow(a) end
    lookStale = true
    if flyout then pcall(PrepareSecure) end   -- (restyles and re-lays out the popout, out of combat)
    if StyleOptions then StyleOptions() end
end

function Refresh()
    pcall(SafeCollect)
    Update()
end
