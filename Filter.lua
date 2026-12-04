local addonName, ns = ...

local TEXTURES = "Interface\\AddOns\\" .. addonName .. "\\Textures\\"

-- Filter menu ------------------------------------------------------------------

-- Our own small menu instead of the game's dropdown, so it can use the
-- map tooltips' border and background. The game's dropdown frames are
-- shared with every other menu, so they can't be restyled safely.

local PADDING = 10   -- inside the border
local ROW_HEIGHT = 20
local CHECK_SIZE = 20
local LABEL_X = 24   -- label offset from the row's left edge

local menu

-- { label, get, set } rows; "divider" draws a line.
local function GetMenuEntries()
    local entries = {}
    for _, category in ipairs(ns.CATEGORIES) do
        entries[#entries + 1] = {
            category.label,
            function() return ns:IsCategoryShown(category.key) end,
            function() ns:SetCategoryShown(category.key, not ns:IsCategoryShown(category.key)) end,
        }
    end
    entries[#entries + 1] = "divider"
    entries[#entries + 1] = {
        "Show on minimap",
        function() return ns.db.minimap end,
        function()
            ns.db.minimap = not ns.db.minimap
            ns:RefreshMinimap()
        end,
    }
    entries[#entries + 1] = {
        "Auto-log gathering and vendors",
        function() return ns.db.autoLog end,
        function() ns.db.autoLog = not ns.db.autoLog end,
    }
    return entries
end

local function RefreshChecks()
    for _, row in ipairs(menu.rows) do
        row.Check:SetShown(row.get() and true or false)
    end
end

local function OnRowClick(row)
    row.set()
    RefreshChecks()
end

local function CreateRow(entry)
    local row = CreateFrame("Button", nil, menu)
    row:SetHeight(ROW_HEIGHT)
    row.get, row.set = entry[2], entry[3]

    local box = row:CreateTexture(nil, "ARTWORK")
    box:SetTexture("Interface\\Buttons\\UI-CheckBox-Up")
    box:SetSize(CHECK_SIZE, CHECK_SIZE)
    box:SetPoint("LEFT")

    row.Check = row:CreateTexture(nil, "OVERLAY")
    row.Check:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
    row.Check:SetAllPoints(box)

    row.Label = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    row.Label:SetPoint("LEFT", LABEL_X, 0)
    row.Label:SetText(entry[1])

    local highlight = row:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetColorTexture(1, 1, 1, 0.08)
    highlight:SetAllPoints()

    row:SetScript("OnClick", OnRowClick)
    return row
end

local function CreateMenu()
    menu = ns:CreateTooltipStyleFrame("ForgedForeverMapNotesFilterMenu", UIParent)
    menu:SetFrameStrata("FULLSCREEN_DIALOG")
    menu:SetClampedToScreen(true)
    menu:EnableMouse(true) -- clicks on the menu don't reach the map
    menu:Hide()
    tinsert(UISpecialFrames, menu:GetName()) -- Escape closes it

    local title = menu:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    title:SetPoint("TOPLEFT", PADDING, -PADDING)
    title:SetText("Forever Map Notes")

    menu.rows = {}
    local y = -PADDING - title:GetStringHeight() - 4
    local width = title:GetStringWidth()
    for _, entry in ipairs(GetMenuEntries()) do
        if entry == "divider" then
            local line = menu:CreateTexture(nil, "ARTWORK")
            line:SetColorTexture(1, 1, 1, 0.15)
            line:SetHeight(1)
            line:SetPoint("TOPLEFT", PADDING, y - 5)
            line:SetPoint("TOPRIGHT", -PADDING, y - 5)
            y = y - 11
        else
            local row = CreateRow(entry)
            row:SetPoint("TOPLEFT", PADDING, y)
            row:SetPoint("TOPRIGHT", -PADDING, y)
            menu.rows[#menu.rows + 1] = row
            width = math.max(width, LABEL_X + row.Label:GetStringWidth())
            y = y - ROW_HEIGHT
        end
    end
    menu:SetSize(width + 2 * PADDING + 8, -y + PADDING)

    -- Close when clicking anywhere else, or when the map closes.
    menu:SetScript("OnEvent", function(self)
        if not (self:IsMouseOver() or (ns.filterButton and ns.filterButton:IsMouseOver())) then
            self:Hide()
        end
    end)
    -- HookScript keeps the template's handlers (and our background hook).
    menu:HookScript("OnShow", function(self)
        pcall(self.RegisterEvent, self, "GLOBAL_MOUSE_DOWN")
    end)
    menu:HookScript("OnHide", function(self)
        self:UnregisterAllEvents()
    end)
    WorldMapFrame:HookScript("OnHide", function() menu:Hide() end)
end

local function IsMenuOpen()
    return menu ~= nil and menu:IsShown()
end

local function ToggleFilterMenu(button)
    if IsMenuOpen() then
        menu:Hide()
        return
    end
    if not menu then CreateMenu() end
    ns:HideTooltip()
    RefreshChecks()
    menu:ClearAllPoints()
    menu:SetPoint("TOPLEFT", button, "CENTER", 9, -18)
    menu:Show()
end

-- Coordinates ----------------------------------------------------------------------

-- Left edge of the map's Cursor/Player coordinates, from the button's left
-- edge.
local COORDS_X = 40
-- Bottom of the coordinates panel, from the button's bottom. The panel is a
-- vertical layout (two 15 px rows above 3 px of padding) that shrinks when
-- the Cursor row hides, so it's anchored at the bottom: two rows are centred
-- on the button, and the Player row stays put when the Cursor row comes and
-- goes.
local COORDS_Y = -2

-- The map's coordinates panel (WorldMapCoordsPanelTemplate in Blizzard_WorldMap)
-- sits in the bottom-left corner, and its PostRefresh anchors it again on every
-- map refresh. Unless it's next to one of the map's own bottom-left frames,
-- move it beside our button instead.
local function AlignCoordsPanel(button)
    local panel
    for _, frame in ipairs(WorldMapFrame.overlayFrames or {}) do
        if frame.CursorCoords and frame.PlayerCoords and frame.PostRefresh then
            panel = frame
            break
        end
    end
    if not panel then return end
    local function align()
        local _, relativeTo = panel:GetPoint(1)
        if relativeTo and relativeTo ~= button and relativeTo ~= panel:GetParent()
                and relativeTo ~= button:GetParent() then
            return -- attached to one of the map's own frames
        end
        panel:ClearAllPoints()
        panel:SetPoint("BOTTOMLEFT", button, "BOTTOMLEFT", COORDS_X, COORDS_Y)
    end
    hooksecurefunc(panel, "PostRefresh", align)
    align()
end

-- Button -------------------------------------------------------------------------

-- Round button in the bottom-left corner of the world map, laid out exactly
-- like the map's own tracking options button (WorldMapTrackingOptions-
-- ButtonTemplate in Blizzard_WorldMap/Mainline/Blizzard_WorldMapTemplates.xml).
function ns:SetupFilterButton()
    if ns.filterButton then return end
    local parent = WorldMapFrame.ScrollContainer or WorldMapFrame
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(32, 32)
    button:SetPoint("BOTTOMLEFT", parent, "BOTTOMLEFT", 4, 6)
    button:SetFrameLevel(parent:GetFrameLevel() + 20)

    local background = button:CreateTexture(nil, "BACKGROUND")
    background:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    background:SetSize(25, 25)
    background:SetPoint("TOPLEFT", 2, -4)

    -- Our note icon, clipped round, in the game icon's spot and size.
    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetTexture("Interface\\Icons\\INV_Misc_Note_01")
    icon:SetSize(20, 20)
    icon:SetPoint("TOPLEFT", 7, -6)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    if button.CreateMaskTexture then
        local mask = button:CreateMaskTexture()
        mask:SetTexture(TEXTURES .. "PinMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        mask:SetAllPoints(icon)
        icon:AddMaskTexture(mask)
    end

    local border = button:CreateTexture(nil, "OVERLAY", nil, 1)
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    border:SetSize(54, 54)
    border:SetPoint("TOPLEFT")

    -- The game's hover: its highlight added over the whole button.
    button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight", "ADD")

    -- While pressed the icon moves 1 px down-right and darkens a little.
    button:SetScript("OnMouseDown", function()
        icon:SetPoint("TOPLEFT", 8, -7)
        icon:SetVertexColor(0.65, 0.65, 0.65)
    end)
    button:SetScript("OnMouseUp", function()
        icon:SetPoint("TOPLEFT", 7, -6)
        icon:SetVertexColor(1, 1, 1)
    end)
    button:SetScript("OnClick", ToggleFilterMenu)
    button:SetScript("OnEnter", function(self)
        if IsMenuOpen() then return end -- the menu already says what it does
        local tooltip = ns:GetTooltip(self, "ANCHOR_RIGHT")
        tooltip:SetText("Forever Map Notes", 1, 1, 1)
        tooltip:AddLine("Click to filter notes.", 0.8, 0.8, 0.8)
        tooltip:AddLine("Ctrl+Right-click the map to add a note.", 0.8, 0.8, 0.8)
        ns:ShowTooltip()
    end)
    button:SetScript("OnLeave", function()
        ns:HideTooltip()
    end)
    ns.filterButton = button
    AlignCoordsPanel(button)
end
