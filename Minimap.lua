-- RangeForever - Minimap button (same layout as Nemesis Forever's)
-- Left-click: unlock / lock the indicator to drag it. Right-click: settings. Drag: move the button.

local ADDON, ns = ...

local MM = {}
ns.Minimap = MM

local ICON = "Interface\\AddOns\\RangeForever\\Media\\minimap"
local BG_COLORS = { Alliance = { 0.09, 0.23, 0.41 }, Horde = { 0.48, 0.12, 0.12 } }

local button

local function UpdatePosition()
  local angle = math.rad(ns.db.minimapAngle or 225)
  local radius = (Minimap:GetWidth() / 2) + 6
  button:ClearAllPoints()
  button:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * radius, math.sin(angle) * radius)
end

local function ShowTooltip(owner)
  GameTooltip:SetOwner(owner, "ANCHOR_LEFT")
  GameTooltip:AddLine("Range Forever", 0.91, 0.77, 0.36)
  GameTooltip:AddLine(ns:IsUnlocked() and "Left-click: lock the indicator" or "Left-click: unlock the indicator to drag it",
    0.8, 0.8, 0.8)
  GameTooltip:AddLine("Right-click: settings", 0.8, 0.8, 0.8)
  GameTooltip:AddLine("Drag: move this button", 0.6, 0.6, 0.6)
  GameTooltip:Show()
end

local function Build()
  button = CreateFrame("Button", "RangeForeverMinimapButton", Minimap)
  button:SetSize(31, 31)
  button:SetFrameStrata("MEDIUM")
  button:SetFrameLevel(8)
  button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  button:RegisterForDrag("LeftButton")
  button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

  local bg = button:CreateTexture(nil, "BACKGROUND")
  bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
  bg:SetSize(24, 24)
  bg:SetPoint("CENTER", 0, 1)
  local c = BG_COLORS[UnitFactionGroup("player")] or BG_COLORS.Alliance
  bg:SetVertexColor(c[1], c[2], c[3], 1)

  local icon = button:CreateTexture(nil, "ARTWORK")
  icon:SetTexture(ICON)
  icon:SetSize(22, 22)
  icon:SetPoint("CENTER", 0, 1)

  -- At 50px the ring's centre lines up with the button's centre (LibDBIcon layout).
  local border = button:CreateTexture(nil, "OVERLAY")
  border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
  border:SetSize(50, 50)
  border:SetPoint("TOPLEFT")
  border:SetVertexColor(0.91, 0.77, 0.36, 1)

  button:SetScript("OnClick", function(self, btn)
    if btn == "RightButton" then
      ns:OpenSettings()
    else
      ns:ToggleUnlocked()
      ShowTooltip(self)
    end
  end)
  button:SetScript("OnDragStart", function(self)
    self:SetScript("OnUpdate", function()
      local mx, my = Minimap:GetCenter()
      local cx, cy = GetCursorPosition()
      local s = Minimap:GetEffectiveScale()
      ns.db.minimapAngle = math.deg(math.atan2(cy / s - my, cx / s - mx))
      UpdatePosition()
    end)
  end)
  button:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
  button:SetScript("OnEnter", ShowTooltip)
  button:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

function MM:Init()
  if not button then Build() end
  UpdatePosition()
  button:SetShown(ns.db.minimapButton)
end
