local addonName, ns = ...

local menu -- the open filter menu, if any

local function IsMenuOpen()
    return menu ~= nil and menu:IsShown()
end

local function ShowFilterMenu(owner)
    if not (MenuUtil and MenuUtil.CreateContextMenu) then
        ns:Print("Filter menu unavailable. Use /fmn show|hide <category>.")
        return
    end
    ns:HideTooltip()
    menu = MenuUtil.CreateContextMenu(owner, function(_, root)
        root:CreateTitle("Forever Map Notes")
        for _, category in ipairs(ns.CATEGORIES) do
            root:CreateCheckbox(category.label,
                function() return ns:IsCategoryShown(category.key) end,
                function() ns:SetCategoryShown(category.key, not ns:IsCategoryShown(category.key)) end)
        end
        root:CreateDivider()
        root:CreateCheckbox("Show on minimap",
            function() return ns.db.minimap end,
            function()
                ns.db.minimap = not ns.db.minimap
                ns:RefreshMinimap()
            end)
        root:CreateCheckbox("Auto-log gathering and vendors",
            function() return ns.db.autoLog end,
            function() ns.db.autoLog = not ns.db.autoLog end)
    end)
end

local ICON_MASK = "Interface\\AddOns\\" .. addonName .. "\\Textures\\PinMask"
local HOVER_TEXTURE = "Interface\\AddOns\\" .. addonName .. "\\Textures\\ButtonHover"

-- Round button in the bottom-left corner of the world map, built from the
-- same textures as the map's own tracking options button (top-left).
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
    background:SetPoint("TOPLEFT", 3, -3) -- centred in the border's ring

    -- The icon fills the round background; the blue hover ring is drawn
    -- over its edge.
    local icon = button:CreateTexture(nil, "BORDER")
    icon:SetTexture("Interface\\Icons\\INV_Misc_Note_01")
    icon:SetAllPoints(background)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    if button.CreateMaskTexture then
        local mask = button:CreateMaskTexture()
        mask:SetTexture(ICON_MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        mask:SetAllPoints(icon)
        icon:AddMaskTexture(mask)
    end

    local hover = button:CreateTexture(nil, "ARTWORK")
    hover:SetTexture(HOVER_TEXTURE)
    hover:SetAllPoints(background)
    hover:Hide()

    local border = button:CreateTexture(nil, "OVERLAY")
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    border:SetSize(54, 54)
    border:SetPoint("TOPLEFT")

    -- Nudge the icon while pressed, like the game's button.
    button:SetScript("OnMouseDown", function()
        icon:ClearAllPoints()
        icon:SetPoint("TOPLEFT", background, "TOPLEFT", 1, -1)
        icon:SetPoint("BOTTOMRIGHT", background, "BOTTOMRIGHT", 1, -1)
    end)
    button:SetScript("OnMouseUp", function()
        icon:ClearAllPoints()
        icon:SetAllPoints(background)
    end)
    button:SetScript("OnClick", ShowFilterMenu)
    button:SetScript("OnEnter", function(self)
        hover:Show()
        if IsMenuOpen() then return end -- the menu already says what it does
        local tooltip = ns:GetTooltip(self, "ANCHOR_RIGHT")
        tooltip:SetText("Forever Map Notes", 1, 1, 1)
        tooltip:AddLine("Click to filter notes.", 0.8, 0.8, 0.8)
        tooltip:AddLine("Ctrl+Right-click the map to add a note.", 0.8, 0.8, 0.8)
        tooltip:Show()
    end)
    button:SetScript("OnLeave", function()
        hover:Hide()
        ns:HideTooltip()
    end)
    ns.filterButton = button
end
