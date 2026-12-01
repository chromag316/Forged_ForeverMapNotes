local addonName, ns = ...

local function ShowFilterMenu(owner)
    if not (MenuUtil and MenuUtil.CreateContextMenu) then
        ns:Print("Filter menu unavailable. Use /fmn show|hide <category>.")
        return
    end
    MenuUtil.CreateContextMenu(owner, function(_, root)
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
local ICON_POINT = 6 -- icon offset from the top-left; 1 px further while pressed

-- Round button in the bottom-left corner of the world map, built from the
-- same textures as the map's own tracking options button (top-left).
function ns:SetupFilterButton()
    if ns.filterButton then return end
    local parent = WorldMapFrame.ScrollContainer or WorldMapFrame
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(32, 32)
    button:SetPoint("BOTTOMLEFT", parent, "BOTTOMLEFT", 4, 4)
    button:SetFrameLevel(parent:GetFrameLevel() + 20)

    local background = button:CreateTexture(nil, "BACKGROUND")
    background:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    background:SetSize(25, 25)
    background:SetPoint("TOPLEFT", 2, -4)

    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetTexture("Interface\\Icons\\INV_Misc_Note_01")
    icon:SetSize(20, 20)
    icon:SetPoint("TOPLEFT", ICON_POINT, -ICON_POINT)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    if button.CreateMaskTexture then
        local mask = button:CreateMaskTexture()
        mask:SetTexture(ICON_MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        mask:SetAllPoints(icon)
        icon:AddMaskTexture(mask)
    end

    local border = button:CreateTexture(nil, "OVERLAY")
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    border:SetSize(54, 54)
    border:SetPoint("TOPLEFT")

    button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight", "ADD")

    -- Nudge the icon while pressed, like the game's button.
    button:SetScript("OnMouseDown", function()
        icon:SetPoint("TOPLEFT", ICON_POINT + 1, -ICON_POINT - 1)
    end)
    button:SetScript("OnMouseUp", function()
        icon:SetPoint("TOPLEFT", ICON_POINT, -ICON_POINT)
    end)
    button:SetScript("OnClick", ShowFilterMenu)
    button:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("Forever Map Notes", 1, 1, 1)
        GameTooltip:AddLine("Click to filter notes.", 0.8, 0.8, 0.8)
        GameTooltip:AddLine("Ctrl+Right-click the map to add a note.", 0.8, 0.8, 0.8)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", GameTooltip_Hide)
    ns.filterButton = button
end
