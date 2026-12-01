local addonName, ns = ...

local PIN_TEMPLATE = "ForgedForeverMapNotesPinTemplate"
local MAX_TOOLTIP_ITEMS = 20
local ICON_MASK = "Interface\\AddOns\\" .. addonName .. "\\Textures\\PinMask"

-- Pin ------------------------------------------------------------------------

ForgedForeverMapNotesPinMixin = CreateFromMixins(MapCanvasPinMixin)

-- Our icon covers this share of the quest disc's width, leaving the disc's
-- dark edge inside the gold ring visible like on the quest pins.
local ICON_SHARE = 0.45

function ForgedForeverMapNotesPinMixin:OnLoad()
    self:UseFrameLevelType("PIN_FRAME_LEVEL_AREA_POI")
    -- Same scaling as the map's quest pins.
    if self.SetDefaultMapPinScale then
        self:SetDefaultMapPinScale()
    else
        self:SetScalingLimits(1, 1.0, 1.2)
    end
    local info = C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo("UI-QuestPoi-QuestNumber")
    if info and info.width and info.width > 0 then
        local size = math.floor(info.width * ICON_SHARE + 0.5)
        self.Icon:SetSize(size, size)
    end
    -- Crop the icon's baked-in border and clip it to a circle.
    self.Icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    if self.CreateMaskTexture then
        local mask = self:CreateMaskTexture()
        mask:SetTexture(ICON_MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        mask:SetAllPoints(self.Icon)
        self.Icon:AddMaskTexture(mask)
    end
end

function ForgedForeverMapNotesPinMixin:OnAcquired(mapID, noteID, note)
    self.mapID, self.noteID, self.note = mapID, noteID, note
    self.Icon:SetTexture(ns:GetNoteIcon(note))
    self:SetPosition(note.x, note.y)
end

-- Shared by the world map and minimap pins. compact leaves out the
-- coordinates and the edit hint (used on the minimap).
function ns:ShowNoteTooltip(owner, note, compact)
    local category = ns.CATEGORY_BY_KEY[note.category] or ns.CATEGORY_BY_KEY.note
    local tooltip
    if compact then
        tooltip = ns:GetTooltip(owner, "ANCHOR_RIGHT")
    else
        -- Follows the pointer while the pin is hovered, like quest pins.
        tooltip = ns:GetTooltip(owner, "ANCHOR_CURSOR_RIGHT", 5, 2)
    end
    tooltip:SetText(note.title ~= "" and note.title or category.label, 1, 1, 1)
    tooltip:AddLine(category.label, 0.6, 0.8, 1)
    if note.items then
        for i, name in ipairs(note.items) do
            if i > MAX_TOOLTIP_ITEMS then
                tooltip:AddLine(("+%d more"):format(#note.items - MAX_TOOLTIP_ITEMS), 0.7, 0.7, 0.7)
                break
            end
            tooltip:AddLine(name, 1, 0.82, 0)
        end
    end
    if not compact then
        tooltip:AddLine(("%.1f, %.1f"):format(note.x * 100, note.y * 100), 0.8, 0.8, 0.8)
        tooltip:AddLine("Right-click to edit", 0.5, 0.5, 0.5)
    end
    ns:ShowTooltip()
end

-- Hover, like a quest pin: the inner glow plus the link glow around it.
function ForgedForeverMapNotesPinMixin:SetHighlighted(on)
    self.HighlightTexture:SetShown(on)
    self.LinkGlow:SetShown(on)
end

-- Pressed, like a quest pin: the pressed disc, and the icon 1 px down-right.
function ForgedForeverMapNotesPinMixin:SetPushed(on)
    self.NormalTexture:SetShown(not on)
    self.PushedTexture:SetShown(on)
    self.Icon:SetPoint("CENTER", on and 1 or 0, on and -1 or 0)
end

function ForgedForeverMapNotesPinMixin:OnMouseDown()
    self:SetPushed(true)
end

function ForgedForeverMapNotesPinMixin:OnMouseEnter()
    self:SetHighlighted(true)
    ns:ShowNoteTooltip(self, self.note)
    ns.hoveredPin = self
end

function ForgedForeverMapNotesPinMixin:OnMouseLeave()
    self:SetHighlighted(false)
    ns:HideTooltip()
    if ns.hoveredPin == self then
        ns.hoveredPin = nil
    end
end

function ForgedForeverMapNotesPinMixin:OnReleased()
    self:SetHighlighted(false)
    self:SetPushed(false)
    if ns.hoveredPin == self then
        ns.hoveredPin = nil
        ns:HideTooltip()
    end
end

function ForgedForeverMapNotesPinMixin:OnMouseUp(button)
    self:SetPushed(false)
    if button == "RightButton" then
        ns:ShowEditDialog(self.mapID, self.noteID)
    end
end

-- Data provider ----------------------------------------------------------------

local provider = CreateFromMixins(MapCanvasDataProviderMixin)

function provider:RemoveAllData()
    self:GetMap():RemoveAllPinsByTemplate(PIN_TEMPLATE)
end

function provider:RefreshAllData(fromOnShow)
    self:RemoveAllData()
    local map = self:GetMap()
    local mapID = map:GetMapID()
    local notes = ns:GetNotes(mapID)
    if not notes then return end
    for noteID, note in pairs(notes) do
        if ns:IsCategoryShown(note.category) then
            map:AcquirePin(PIN_TEMPLATE, mapID, noteID, note)
        end
    end
end

-- The map makes pins pass right-clicks through to the canvas (where they zoom
-- out), so a right-click on one of our pins arrives here: open its editor.
-- Ctrl+Right-click elsewhere on the canvas opens the "new note" dialog.
-- Returning true stops the default right-click (zoom out).
local function OnCanvasClick(canvas, button, cursorX, cursorY)
    if button ~= "RightButton" then
        return false
    end
    local pin = ns.hoveredPin
    if pin and pin:IsShown() and pin:IsMouseOver() then
        ns:ShowEditDialog(pin.mapID, pin.noteID)
        return true
    end
    if not IsControlKeyDown() then
        return false
    end
    if not (cursorX and cursorY) then
        cursorX, cursorY = canvas:GetNormalizedCursorPosition()
    end
    ns:ShowAddDialog(canvas:GetMapID(), cursorX, cursorY)
    return true
end

function ns:SetupMap()
    if ns.mapReady or not WorldMapFrame then return end
    WorldMapFrame:AddDataProvider(provider)
    WorldMapFrame:AddCanvasClickHandler(OnCanvasClick, 100)
    ns.mapReady = true
    ns:SetupFilterButton()
end

function ns:RefreshPins()
    if ns.mapReady and WorldMapFrame:IsShown() then
        provider:RefreshAllData()
    end
    if ns.RefreshMinimap then
        ns:RefreshMinimap()
    end
end
