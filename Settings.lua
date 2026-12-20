local addonName, ns = ...

-- Our page in the game's Options window (Esc > Options > AddOns): what shows
-- on the minimap and what's logged automatically. What shows on the world map
-- is chosen only in the map button's menu.

local TITLE = "Forever Map Notes"   -- Options > AddOns list and page header
local LEFT = 16     -- page margin
local INDENT = 24   -- per-type checkboxes under a switch
local ROW = 26      -- checkbox row height
local SECTION_GAP = 14

local panel
local checks = {}   -- every checkbox, for refreshing

-- Section and row builders ----------------------------------------------------------

local y -- next row's offset from the panel's top

local function AddHeader(text)
    y = y - SECTION_GAP
    local header = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    header:SetPoint("TOPLEFT", LEFT, y)
    header:SetText(text)
    y = y - 22
end

local function Refresh()
    for _, check in ipairs(checks) do
        check:SetChecked(check.get() and true or false)
        local enabled = not check.enabledIf or check.enabledIf()
        check:SetEnabled(enabled)
        local shade = enabled and 1 or 0.5
        check.label:SetTextColor(shade, shade, shade)
    end
end

-- get() returns the setting, set(checked) stores it; enabledIf() greys the
-- row out while its switch is off.
local function AddCheck(text, x, get, set, enabledIf)
    local check = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
    check:SetSize(26, 26)
    check:SetPoint("TOPLEFT", LEFT + x, y)
    local label = check.Text or check.text
    if not label then
        label = check:CreateFontString(nil, "ARTWORK")
        label:SetPoint("LEFT", check, "RIGHT", 2, 1)
    end
    label:SetFontObject("GameFontHighlight")
    label:SetText(text)
    check.label = label
    check.get, check.enabledIf = get, enabledIf
    check:SetScript("OnClick", function(self)
        set(self:GetChecked() and true or false)
        Refresh()
    end)
    checks[#checks + 1] = check
    y = y - ROW
    return check
end

local function IsMinimapOn() return ns.charDB.minimap end
local function IsAutoLogOn() return ns.charDB.autoLog end

-- Page -----------------------------------------------------------------------------

local function BuildPanel()
    panel = CreateFrame("Frame")
    panel.name = TITLE

    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", LEFT, -16)
    title:SetText(TITLE)
    local intro = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    intro:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
    intro:SetText("Minimap notes and automatic logging. The world map's filter is in the map button's menu.")
    y = -56

    AddHeader("Minimap")
    AddCheck("Show notes on the minimap", 0, IsMinimapOn, function(on)
        ns.charDB.minimap = on
        ns:RefreshMinimap()
    end)
    for _, category in ipairs(ns.CATEGORIES) do
        local key = category.key
        AddCheck(category.label, INDENT,
            function() return not ns.charDB.minimapHidden[key] end,
            function(on) ns:SetMinimapCategoryShown(key, on) end,
            IsMinimapOn)
    end

    AddHeader("Auto-log")
    AddCheck("Log gathering and recipe vendors automatically", 0, IsAutoLogOn, function(on)
        ns.charDB.autoLog = on
    end)
    for _, category in ipairs(ns.CATEGORIES) do
        local key = category.key
        if key ~= "note" then -- plain notes are only ever added by hand
            AddCheck(category.label, INDENT,
                function() return not ns.charDB.autoLogOff[key] end,
                function(on) ns:SetCategoryAutoLogged(key, on) end,
                IsAutoLogOn)
        end
    end

    -- The map button's menu and slash commands change these too.
    -- The Options window calls OnRefresh each time it shows the page. OnShow
    -- alone can be missed: a frame made without a parent counts as shown, so
    -- moving it onto a canvas that is already visible fires no OnShow.
    panel.OnRefresh = Refresh
    panel:SetScript("OnShow", Refresh)
    panel:Hide()
end

-- Registration ---------------------------------------------------------------------

function ns:SetupSettings()
    if panel then return end
    BuildPanel()
    if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
        local category = Settings.RegisterCanvasLayoutCategory(panel, TITLE)
        Settings.RegisterAddOnCategory(category)
        ns.settingsCategory = category
    elseif InterfaceOptions_AddCategory then
        InterfaceOptions_AddCategory(panel)
    end
end

function ns:OpenSettings()
    local category = ns.settingsCategory
    if category and Settings and Settings.OpenToCategory then
        Settings.OpenToCategory(category.GetID and category:GetID() or category.ID)
    elseif panel and InterfaceOptionsFrame_OpenToCategory then
        InterfaceOptionsFrame_OpenToCategory(panel)
    end
end
