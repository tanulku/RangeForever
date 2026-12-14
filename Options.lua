-- RangeForever - Settings window (/rf, minimap right-click, Options > AddOns > Range Forever)
-- Built like Nemesis Forever's: the game's metal window frame over a dark stone body, a dark
-- header band with the logo, and an aged-parchment page holding the options. Every change is
-- saved and applied at once.

local ADDON, ns = ...

local O = {}
ns.Options = O

local SERIF = "Fonts\\MORPHEUS.TTF"
local SANS = "Fonts\\FRIZQT__.TTF"
local WHITE = "Interface\\Buttons\\WHITE8x8"

local C = {
  INK = { 0.14, 0.09, 0.04 },
  INK_MUTED = { 0.36, 0.27, 0.19 },
  PARCHMENT = { 0.90, 0.81, 0.61 },
  PARCHMENT_EDGE = { 0.35, 0.23, 0.09 },
  SECTION = { 0.13, 0.05, 0.05 },      -- dark band, blood-tinted like the logo
  RULE = { 0.75, 0.16, 0.13 },         -- red rule lines
  LIGHT_TITLE = { 0.91, 0.83, 0.63 },
  LIGHT_TEXT = { 0.85, 0.78, 0.63 },
}

-- Native layouts for the metal frame, tried in order; a dark dialog border otherwise.
local CHROME_LAYOUTS = { "ButtonFrameTemplateNoPortrait", "PortraitFrameTemplateMinimizable" }
local PARCHMENT_ATLASES = { "QuestBG-Parchment", "QuestDetailsBackgrounds", "Professions-Recipe-Background" }

local frame

---------------------------------------------------------------------------
-- Small widget helpers
---------------------------------------------------------------------------
local function Text(parent, size, color, serif, justify)
  local fs = parent:CreateFontString(nil, "OVERLAY")
  fs:SetFont(serif and SERIF or SANS, size, "")
  fs:SetTextColor(color[1], color[2], color[3])
  fs:SetShadowOffset(0, 0)
  fs:SetJustifyH(justify or "LEFT")
  return fs
end

local function Rule(parent, color, alpha)
  local t = parent:CreateTexture(nil, "ARTWORK")
  t:SetColorTexture(color[1], color[2], color[3], alpha or 0.6)
  t:SetHeight(1)
  return t
end

local function Window(f)
  local bg = f:CreateTexture(nil, "BACKGROUND", nil, -8)
  bg:SetPoint("TOPLEFT", 3, -3)
  bg:SetPoint("BOTTOMRIGHT", -3, 3)
  bg:SetColorTexture(0.07, 0.06, 0.06, 0.97)
  local rock = f:CreateTexture(nil, "BACKGROUND", nil, -7)
  rock:SetAllPoints(bg)
  rock:SetTexture("Interface\\FrameGeneral\\UI-Background-Rock", "REPEAT", "REPEAT")
  rock:SetHorizTile(true)
  rock:SetVertTile(true)
  rock:SetVertexColor(0.42, 0.38, 0.38, 0.6)

  local applied = false
  if NineSliceUtil and NineSliceUtil.ApplyLayoutByName then
    local ok, border = pcall(CreateFrame, "Frame", nil, f, "NineSlicePanelTemplate")
    if ok and border then
      border:SetAllPoints()
      border:SetFrameLevel(f:GetFrameLevel() + 20)
      for _, layout in ipairs(CHROME_LAYOUTS) do
        if pcall(NineSliceUtil.ApplyLayoutByName, border, layout) then
          applied = true
          break
        end
      end
      if not applied then border:Hide() end
    end
  end
  if not applied then
    f:SetBackdrop({ edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border", edgeSize = 24,
      insets = { left = 6, right = 6, top = 6, bottom = 6 } })
    f:SetBackdropBorderColor(0.6, 0.58, 0.55, 1)
  end
  f.inset = applied and { top = 26, side = 8, bottom = 8 } or { top = 26, side = 10, bottom = 10 }

  local titleLayer = CreateFrame("Frame", nil, f)
  titleLayer:SetAllPoints()
  titleLayer:SetFrameLevel(f:GetFrameLevel() + 25)
  local title = Text(titleLayer, 12, C.LIGHT_TITLE, false, "CENTER")
  title:SetPoint("TOP", 0, applied and -5 or -9)
  title:SetText("Range Forever")

  local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
  close:SetFrameLevel(f:GetFrameLevel() + 30)
  close:SetPoint("TOPRIGHT", applied and 1 or -4, applied and 0 or -4)
  close:SetScript("OnClick", function() f:Hide() end)
end

local function EdgeShade(parent, point, size, vertical, flip, alpha)
  local c = C.PARCHMENT_EDGE
  local t = parent:CreateTexture(nil, "BACKGROUND", nil, 2)
  t:SetTexture(WHITE)
  if vertical then
    t:SetPoint(point .. "LEFT")
    t:SetPoint(point .. "RIGHT")
    t:SetHeight(size)
  else
    t:SetPoint("TOP" .. point)
    t:SetPoint("BOTTOM" .. point)
    t:SetWidth(size)
  end
  local dark, clear = CreateColor(c[1], c[2], c[3], alpha), CreateColor(c[1], c[2], c[3], 0)
  local ok = pcall(t.SetGradient, t, vertical and "VERTICAL" or "HORIZONTAL",
    flip and dark or clear, flip and clear or dark)
  if not ok then t:SetColorTexture(c[1], c[2], c[3], alpha * 0.4) end
end

-- Aged parchment: the quest log's own art when the client has it, a drawn page otherwise.
local function Page(parent)
  local f = CreateFrame("Frame", nil, parent, "BackdropTemplate")
  f:SetBackdrop({ edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 12,
    insets = { left = 3, right = 3, top = 3, bottom = 3 } })
  f:SetBackdropBorderColor(0.12, 0.09, 0.06, 1)
  local page = CreateFrame("Frame", nil, f)
  page:SetPoint("TOPLEFT", 3, -3)
  page:SetPoint("BOTTOMRIGHT", -3, 3)
  page:SetFrameLevel(math.max(0, f:GetFrameLevel()))
  local base = page:CreateTexture(nil, "BACKGROUND", nil, 0)
  base:SetAllPoints()
  base:SetColorTexture(C.PARCHMENT[1], C.PARCHMENT[2], C.PARCHMENT[3], 1)
  if C_Texture and C_Texture.GetAtlasInfo then
    for _, name in ipairs(PARCHMENT_ATLASES) do
      local ok, info = pcall(C_Texture.GetAtlasInfo, name)
      if ok and info then
        local art = page:CreateTexture(nil, "BACKGROUND", nil, 1)
        art:SetAllPoints()
        pcall(art.SetAtlas, art, name)
        break
      end
    end
  end
  EdgeShade(page, "TOP", 30, true, false, 0.55)
  EdgeShade(page, "BOTTOM", 30, true, true, 0.55)
  EdgeShade(page, "LEFT", 34, false, true, 0.6)
  EdgeShade(page, "RIGHT", 34, false, false, 0.6)
  return f
end

-- A dark band like the quest log's "Rewards" section.
local function Section(parent)
  local f = CreateFrame("Frame", nil, parent)
  local bg = f:CreateTexture(nil, "BACKGROUND", nil, 1)
  bg:SetAllPoints()
  bg:SetColorTexture(C.SECTION[1], C.SECTION[2], C.SECTION[3], 0.94)
  local top = Rule(f, C.RULE, 0.7)
  top:SetPoint("TOPLEFT")
  top:SetPoint("TOPRIGHT")
  local bottom = f:CreateTexture(nil, "ARTWORK")
  bottom:SetColorTexture(0, 0, 0, 0.8)
  bottom:SetPoint("BOTTOMLEFT")
  bottom:SetPoint("BOTTOMRIGHT")
  bottom:SetHeight(1)
  return f
end

local function Heading(parent, text, x, y, width)
  local h = Text(parent, 15, C.INK, true)
  h:SetPoint("TOPLEFT", x, y)
  h:SetText(text)
  local r = Rule(parent, C.RULE, 0.55)
  r:SetPoint("TOPLEFT", h, "BOTTOMLEFT", 0, -3)
  r:SetWidth(width)
  return h
end

local function Button(parent, text, w, onClick)
  local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
  b:SetSize(w, 22)
  b:SetText(text)
  b:SetScript("OnClick", onClick)
  return b
end

local function Set(key, value)
  ns.db[key] = value
  ns:ApplySettings()
end

local function Check(parent, label, key, tip)
  local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
  cb:SetSize(24, 24)
  cb.label = Text(cb, 12, C.INK)
  cb.label:SetPoint("LEFT", cb, "RIGHT", 2, 0)
  cb.label:SetText(label)
  cb:SetScript("OnClick", function(self) Set(key, self:GetChecked() and true or false) end)
  if tip then
    cb:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:SetText(tip, 1, 1, 1, 1, true)
      GameTooltip:Show()
    end)
    cb:SetScript("OnLeave", function() GameTooltip:Hide() end)
  end
  function cb:Refresh() self:SetChecked(ns.db[key] and true or false) end
  return cb
end

-- The steppers below share one width, so their buttons line up.
local STEPPER_W, STEPPER_VALUE_W = 290, 90
-- Width of a stepper's [-] value [+] part, from its first button to its last.
local STEPPER_CTRL_W = 24 + 6 + STEPPER_VALUE_W + 6 + 24

-- "Size   [-]  100%  [+]"
local function SizeStepper(parent)
  local f = CreateFrame("Frame", nil, parent)
  f:SetSize(STEPPER_W, 24)
  local label = Text(f, 12, C.INK)
  label:SetPoint("LEFT")
  label:SetText("Size")
  local plus = Button(f, "+", 24)
  plus:SetPoint("RIGHT")
  local value = Text(f, 12, C.INK, false, "CENTER")
  value:SetWidth(STEPPER_VALUE_W)
  value:SetPoint("RIGHT", plus, "LEFT", -6, 0)
  local minus = Button(f, "-", 24)
  minus:SetPoint("RIGHT", value, "LEFT", -6, 0)
  function f:Refresh() value:SetText(string.format("%d%%", math.floor(ns.db.scale * 100 + 0.5))) end
  local function Bump(d)
    local v = math.floor((ns.db.scale + d) * 10 + 0.5) / 10
    Set("scale", math.max(0.6, math.min(2.0, v)))
    f:Refresh()
  end
  minus:SetScript("OnClick", function() Bump(-0.1) end)
  plus:SetScript("OnClick", function() Bump(0.1) end)
  return f
end

-- "Place   [<]  Above you  [>]"
local function PlaceStepper(parent)
  local places = ns.Display.PLACES
  local f = CreateFrame("Frame", nil, parent)
  f:SetSize(STEPPER_W, 24)
  f:EnableMouse(true)
  local label = Text(f, 12, C.INK)
  label:SetPoint("LEFT")
  label:SetText("Place")
  local nextB = Button(f, ">", 24)
  nextB:SetPoint("RIGHT")
  local value = Text(f, 12, C.INK, false, "CENTER")
  value:SetWidth(STEPPER_VALUE_W)
  value:SetPoint("RIGHT", nextB, "LEFT", -6, 0)
  local prevB = Button(f, "<", 24)
  prevB:SetPoint("RIGHT", value, "LEFT", -6, 0)
  local function Index()
    for i, p in ipairs(places) do
      if p.key == ns.db.attach then return i end
    end
    return 1
  end
  function f:Refresh() value:SetText(places[Index()].label) end
  local function Step(d)
    Set("attach", places[(Index() - 1 + d) % #places + 1].key)
    f:Refresh()
    if f.onChange then f.onChange() end
  end
  prevB:SetScript("OnClick", function() Step(-1) end)
  nextB:SetScript("OnClick", function() Step(1) end)
  f:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText("Where the counter shows: above you, above your target's nameplate, or both. The nameplate counter needs enemy nameplates on. While your target has no nameplate, for example beyond nameplate range, the counter shows above you.", 1, 1, 1, 1, true)
    GameTooltip:Show()
  end)
  f:SetScript("OnLeave", function() GameTooltip:Hide() end)
  return f
end

-- "Height   [-]  +0  [+]": moves the counter above your target's nameplate up or down.
-- "Same object pings again after   [-]  2 s  [+]"
local PING_AGAIN = { 2, 5, 10, 15, 30, 60, 120, 300 }
local function PingStepper(parent)
  local f = CreateFrame("Frame", nil, parent)
  f:SetSize(STEPPER_W + 70, 24)
  f:EnableMouse(true)
  local label = Text(f, 12, C.INK)
  label:SetPoint("LEFT")
  label:SetText("Same object pings again after")
  local plus = Button(f, "+", 24)
  plus:SetPoint("RIGHT")
  local value = Text(f, 12, C.INK, false, "CENTER")
  value:SetWidth(STEPPER_VALUE_W)
  value:SetPoint("RIGHT", plus, "LEFT", -6, 0)
  local minus = Button(f, "-", 24)
  minus:SetPoint("RIGHT", value, "LEFT", -6, 0)
  local function Index()
    local v = ns.db.worldPingAgain or PING_AGAIN[1]
    for i, s in ipairs(PING_AGAIN) do
      if s >= v then return i end
    end
    return #PING_AGAIN
  end
  function f:Refresh()
    local s = PING_AGAIN[Index()]
    value:SetText(s < 60 and (s .. " s") or ((s / 60) .. " min"))
    local on = ns.db.worldSound
    minus:SetEnabled(on)
    plus:SetEnabled(on)
    f:SetAlpha(on and 1 or 0.45)
  end
  local function Step(d)
    local i = math.max(1, math.min(#PING_AGAIN, Index() + d))
    Set("worldPingAgain", PING_AGAIN[i])
    f:Refresh()
  end
  minus:SetScript("OnClick", function() Step(-1) end)
  plus:SetScript("OnClick", function() Step(1) end)
  f:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText("How long before the same object can ping again. Walking away and back sooner stays quiet; other objects still ping.", 1, 1, 1, 1, true)
    GameTooltip:Show()
  end)
  f:SetScript("OnLeave", function() GameTooltip:Hide() end)
  return f
end

local function HeightStepper(parent)
  local f = CreateFrame("Frame", nil, parent)
  f:SetSize(STEPPER_W, 24)
  f:EnableMouse(true)
  local label = Text(f, 12, C.INK)
  label:SetPoint("LEFT")
  label:SetText("Height above enemy")
  local plus = Button(f, "+", 24)
  plus:SetPoint("RIGHT")
  local value = Text(f, 12, C.INK, false, "CENTER")
  value:SetWidth(STEPPER_VALUE_W)
  value:SetPoint("RIGHT", plus, "LEFT", -6, 0)
  local minus = Button(f, "-", 24)
  minus:SetPoint("RIGHT", value, "LEFT", -6, 0)
  function f:Refresh()
    local on = ns.db.attach ~= "character"
    value:SetText(string.format("%+d", ns.db.plateY))
    minus:SetEnabled(on)
    plus:SetEnabled(on)
    f:SetAlpha(on and 1 or 0.45)
  end
  local function Bump(d)
    Set("plateY", math.max(-60, math.min(100, ns.db.plateY + d)))
    f:Refresh()
  end
  minus:SetScript("OnClick", function() Bump(-5) end)
  plus:SetScript("OnClick", function() Bump(5) end)
  f:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText("Moves the counter above your target's nameplate up (+) or down (-). Used by the Above enemy and Both places.", 1, 1, 1, 1, true)
    GameTooltip:Show()
  end)
  f:SetScript("OnLeave", function() GameTooltip:Hide() end)
  return f
end

-- Two rows of 5, spread evenly across the right column.
local SLOT, SLOT_COLS, SLOT_BAR_W = 40, 5, 306
local SLOT_GAP = (SLOT_BAR_W - SLOT_COLS * SLOT) / (SLOT_COLS - 1)
local SLOT_ROW = SLOT + 32

-- The spell on the cursor (dragged from the spellbook or an action bar), or nil.
local function CursorSpell()
  local kind, a, b, c = GetCursorInfo()
  if kind ~= "spell" then return nil end
  if type(c) == "number" then return c end
  if type(a) == "number" and C_SpellBook and C_SpellBook.GetSpellBookItemInfo then
    local item = C_SpellBook.GetSpellBookItemInfo(a, Enum.SpellBookSpellBank.Player)
    if item and item.spellID then return item.spellID end
  end
  if type(b) == "number" then return b end
end

local function Pickup(id)
  if C_Spell.PickupSpell then C_Spell.PickupSpell(id) elseif PickupSpell then PickupSpell(id) end
end

-- Ten action-bar-style slots in two rows. Drop a spell on a slot to put it there, drag a slot onto another
-- to swap them, right-click to clear.
local function SlotBar(parent)
  local f = CreateFrame("Frame", nil, parent)
  f:SetSize(SLOT_BAR_W, math.ceil(ns.Priority.MAX / SLOT_COLS) * SLOT_ROW - 4)
  f.slots = {}
  local dragFrom

  local function Drop(i)
    local id = CursorSpell()
    if not id then return end
    if dragFrom and dragFrom ~= i then
      ns.Priority:Swap(dragFrom, i)
    elseif not dragFrom then
      ns.Priority:Set(i, id)
    end
    dragFrom = nil
    ns.Priority:Touched()
    ClearCursor()
    f:Refresh()
  end

  for i = 1, ns.Priority.MAX do
    local b = CreateFrame("Button", nil, f)
    b:SetSize(SLOT, SLOT)
    b:SetPoint("TOPLEFT", (i - 1) % SLOT_COLS * (SLOT + SLOT_GAP), -math.floor((i - 1) / SLOT_COLS) * SLOT_ROW)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:RegisterForDrag("LeftButton")
    local bg = b:CreateTexture(nil, "OVERLAY")
    bg:SetTexture("Interface\\Buttons\\UI-Quickslot2")
    local pad = math.floor(SLOT * 11 / 40 + 0.5)
    bg:SetPoint("TOPLEFT", -pad, pad)
    bg:SetPoint("BOTTOMRIGHT", pad, -pad)
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetPoint("TOPLEFT", 3, -3)
    b.icon:SetPoint("BOTTOMRIGHT", -3, 3)
    b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    b.num = Text(b, 12, C.INK, false, "CENTER")
    b.num:SetPoint("TOP", b, "BOTTOM", 0, -2)
    b.num:SetText(i)

    b:SetScript("OnReceiveDrag", function() Drop(i) end)
    b:SetScript("OnClick", function(_, btn)
      if btn == "RightButton" then
        ns.Priority:Clear(i)
        ns.Priority:Touched()
        f:Refresh()
      elseif GetCursorInfo() then
        Drop(i)
      end
    end)
    b:SetScript("OnDragStart", function()
      local id = ns.Priority:SpellID(ns.Priority:Get(i))
      if not id then return end
      Pickup(id)
      if GetCursorInfo() then dragFrom = i end
    end)
    b:SetScript("OnEnter", function(self)
      local id = ns.Priority:SpellID(ns.Priority:Get(i))
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      if id then
        GameTooltip:SetSpellByID(id)
        GameTooltip:AddLine("Right-click to clear. Drag onto another slot to swap.", 0.6, 0.6, 0.6, true)
      else
        GameTooltip:SetText("Empty slot " .. i, 1, 1, 1)
        GameTooltip:AddLine("Drag a spell here from your spellbook or action bars.", 0.8, 0.8, 0.8, true)
      end
      GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    f.slots[i] = b
  end

  -- A drag that ends anywhere but a slot is dropped: the slot keeps its spell.
  f:RegisterEvent("CURSOR_CHANGED")
  f:SetScript("OnEvent", function()
    if dragFrom and not GetCursorInfo() then dragFrom = nil end
  end)

  function f:Refresh()
    for i, b in ipairs(self.slots) do
      local id = ns.Priority:SpellID(ns.Priority:Get(i))
      b.icon:SetTexture(id and C_Spell.GetSpellTexture(id) or nil)
      b.icon:SetShown(id ~= nil)
    end
  end
  return f
end

-- A trinket slot for the mount swap: drop a trinket from your bags or character window on it,
-- right-click to clear.
local function TrinketSlot(parent, slot, label)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(SLOT, SLOT)
  b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  local bg = b:CreateTexture(nil, "OVERLAY")
  bg:SetTexture("Interface\\Buttons\\UI-Quickslot2")
  local pad = math.floor(SLOT * 11 / 40 + 0.5)
  bg:SetPoint("TOPLEFT", -pad, pad)
  bg:SetPoint("BOTTOMRIGHT", pad, -pad)
  b.icon = b:CreateTexture(nil, "ARTWORK")
  b.icon:SetPoint("TOPLEFT", 3, -3)
  b.icon:SetPoint("BOTTOMRIGHT", -3, 3)
  b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
  b.label = Text(b, 12, C.INK)
  b.label:SetPoint("LEFT", b, "RIGHT", 10, 0)
  b.label:SetText(label)

  local function Drop()
    local kind, id = GetCursorInfo()
    if kind ~= "item" then return end
    if not ns.MountSwap.IsTrinket(id) then
      ns.Print("only trinkets go in the mount slots.")
      return
    end
    ClearCursor()
    ns.MountSwap:Set(slot, id)
    b:Refresh()
  end
  b:SetScript("OnReceiveDrag", Drop)
  b:SetScript("OnClick", function(_, btn)
    if btn == "RightButton" then
      ns.MountSwap:Set(slot, nil)
      b:Refresh()
    elseif GetCursorInfo() then
      Drop()
    end
  end)
  b:SetScript("OnEnter", function(self)
    local id = ns.MountSwap:Get(slot)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    if id then
      GameTooltip:SetItemByID(id)
      GameTooltip:AddLine("Right-click to clear.", 0.6, 0.6, 0.6, true)
    else
      GameTooltip:SetText(label, 1, 1, 1)
      GameTooltip:AddLine("Drag a trinket here from your bags or character window. Empty: this slot is left alone.", 0.8, 0.8, 0.8, true)
    end
    GameTooltip:Show()
  end)
  b:SetScript("OnLeave", function() GameTooltip:Hide() end)
  function b:Refresh()
    local icon = ns.MountSwap.Icon(ns.MountSwap:Get(slot))
    self.icon:SetTexture(icon)
    self.icon:SetShown(icon ~= nil)
  end
  return b
end

---------------------------------------------------------------------------
-- The window
---------------------------------------------------------------------------
local function Build()
  frame = CreateFrame("Frame", "RangeForeverOptions", UIParent, "BackdropTemplate")
  frame:SetSize(720, 540)
  frame:SetPoint("CENTER", 0, 40)
  frame:SetFrameStrata("DIALOG")
  frame:SetToplevel(true)
  frame:SetClampedToScreen(true)
  frame:SetMovable(true)
  frame:EnableMouse(true)
  frame:RegisterForDrag("LeftButton")
  frame:SetScript("OnDragStart", frame.StartMoving)
  frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
  tinsert(UISpecialFrames, "RangeForeverOptions")
  Window(frame)
  local inset = frame.inset

  -- Header band with the logo
  local header = Section(frame)
  header:SetPoint("TOPLEFT", inset.side, -inset.top)
  header:SetPoint("TOPRIGHT", -inset.side, -inset.top)
  header:SetHeight(58)
  local logo = header:CreateTexture(nil, "ARTWORK")
  logo:SetTexture("Interface\\AddOns\\RangeForever\\Media\\minimap")
  logo:SetSize(44, 44)
  logo:SetPoint("LEFT", 10, 0)
  local title = Text(header, 22, C.LIGHT_TITLE, true)
  title:SetPoint("TOPLEFT", logo, "TOPRIGHT", 10, -4)
  title:SetText("RANGE FOREVER")
  local sub = Text(header, 11, C.LIGHT_TEXT)
  sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -2)
  sub:SetText("Distance to your target, always in sight.")

  -- Parchment page with the options
  local page = Page(frame)
  page:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, -6)
  page:SetPoint("BOTTOMRIGHT", -inset.side, inset.bottom)

  frame.controls = {}
  local function Track(c) frame.controls[#frame.controls + 1] = c; return c end

  local h = Heading(page, "When", 18, -14, 310)
  local friendly = Track(Check(page, "Show on friendly targets", "friendly"))
  friendly:SetPoint("TOPLEFT", h, "BOTTOMLEFT", 0, -10)
  local combat = Track(Check(page, "Only in combat", "combatOnly",
    "Show the counter only while you are in combat. The cast bar still shows."))
  combat:SetPoint("TOPLEFT", friendly, "BOTTOMLEFT", 0, -8)

  h = Heading(page, "Display", 18, -122, 310)
  local colors = Track(Check(page, "Colours", "colors",
    "Blue in melee range, red in the dead zone, green for your shots, gold for your longest shot only, grey beyond. Off: a white number."))
  colors:SetPoint("TOPLEFT", h, "BOTTOMLEFT", 0, -10)
  local glow = Track(Check(page, "Glow", "glow", "A soft glow behind the number, in its colour."))
  glow:SetPoint("LEFT", colors, "LEFT", 160, 0)
  local yd = Track(Check(page, "Show \"yd\"", "showYd"))
  yd:SetPoint("TOPLEFT", colors, "BOTTOMLEFT", 0, -8)
  local cast = Track(Check(page, "Cast bar", "castbar", "A small bar under your character while you cast or channel."))
  cast:SetPoint("LEFT", yd, "LEFT", 160, 0)
  local mini = Track(Check(page, "Minimap button", "minimapButton",
    "The Range Forever button on the minimap. Hidden, open the settings with /rf."))
  mini:SetPoint("TOPLEFT", yd, "BOTTOMLEFT", 0, -8)
  local size = Track(SizeStepper(page))
  size:SetPoint("TOPLEFT", mini, "BOTTOMLEFT", 4, -10)

  h = Heading(page, "Position", 18, -296, 310)
  local place = Track(PlaceStepper(page))
  place:SetPoint("TOPLEFT", h, "BOTTOMLEFT", 4, -14)
  local height = Track(HeightStepper(page))
  height:SetPoint("TOPLEFT", place, "BOTTOMLEFT", 0, -8)
  place.onChange = function() height:Refresh() end
  local unlock = Button(page, "", STEPPER_W - STEPPER_CTRL_W - 8, function(self)
    ns:ToggleUnlocked()
    self:SetText(ns:IsUnlocked() and "Lock indicator" or "Unlock to move")
  end)
  unlock:SetPoint("TOPLEFT", height, "BOTTOMLEFT", 0, -12)
  local reset = Button(page, "Reset position", STEPPER_CTRL_W, function() ns:ResetPosition() end)
  reset:SetPoint("TOPRIGHT", height, "BOTTOMRIGHT", 0, -12)

  -- Right column: the ready icon and its 10 slots
  h = Heading(page, "Ready icon", 362, -14, 318)
  local showIcon = CreateFrame("CheckButton", nil, page, "UICheckButtonTemplate")
  showIcon:SetSize(24, 24)
  showIcon:SetPoint("TOPLEFT", h, "BOTTOMLEFT", 0, -10)
  showIcon.label = Text(showIcon, 12, C.INK)
  showIcon.label:SetPoint("LEFT", showIcon, "RIGHT", 2, 0)
  showIcon.label:SetText("Show the ready icon")
  showIcon:SetScript("OnClick", function(self) Set("icon", self:GetChecked() and "longest" or "off") end)
  function showIcon:Refresh() self:SetChecked(ns.db.icon ~= "off") end
  Track(showIcon)
  local note = Text(page, 11, C.INK_MUTED)
  note:SetPoint("TOPLEFT", showIcon, "BOTTOMLEFT", 2, -6)
  note:SetWidth(310)
  note:SetSpacing(2)
  note:SetText("Drag up to 10 spells here from your spellbook or action bars. The icon shows the first one you can use on your target right now: in range, off cooldown and usable. Slot 1 comes first.\n\nDrag a slot onto another to swap them. Right-click a slot to clear it.")
  local bar = Track(SlotBar(page))
  bar:SetPoint("TOPLEFT", note, "BOTTOMLEFT", 2, -44)
  local slotBtnW = (SLOT_BAR_W - 8) / 2
  local resetSlots = Button(page, "Reset slots", slotBtnW, function()
    ns.Priority:Reset()
    RangeForeverCharDB.slotsTouched = nil
    bar:Refresh()
  end)
  -- Level with Unlock to move, so both columns end on the same line (bar sits 344 px to its right).
  resetSlots:SetPoint("TOPLEFT", unlock, "TOPLEFT", 344, 0)
  local clearSlots = Button(page, "Clear all", slotBtnW, function()
    for i = 1, ns.Priority.MAX do ns.Priority:Clear(i) end
    ns.Priority:Touched()
    bar:Refresh()
  end)
  clearSlots:SetPoint("LEFT", resetSlots, "RIGHT", 8, 0)

  -- Extra tab
  local exp = Page(frame)
  exp:SetAllPoints(page)
  exp:Hide()

  h = Heading(exp, "Looting", 18, -14, 310)
  local fastLoot = Track(Check(exp, "Fast loot", "fastLoot",
    "Takes everything from a corpse the moment you open it, without waiting for the loot window. Hold Shift (your auto loot key) to see the loot window instead. Addons can't open several corpses at once: you still open each one."))
  fastLoot:SetPoint("TOPLEFT", h, "BOTTOMLEFT", 0, -8)
  local lootNote = Text(exp, 11, C.INK_MUTED)
  lootNote:SetPoint("TOPLEFT", fastLoot, "BOTTOMLEFT", 2, -4)
  lootNote:SetWidth(300)
  lootNote:SetSpacing(2)
  lootNote:SetText("Takes everything from a corpse the moment you open it. Hold Shift to see the loot window instead.")

  h = Heading(exp, "PvP", 362, -14, 318)
  local kill = Track(Check(exp, "Killing blow alert", "killAlert",
    "A banner under your character when you land the killing blow on an enemy player."))
  kill:SetPoint("TOPLEFT", h, "BOTTOMLEFT", 0, -8)
  local killSound = Track(Check(exp, "Play a sound", "killSound",
    "Ring the Northshire Abbey bell with the alert."))
  killSound:SetPoint("LEFT", kill, "LEFT", 150, 0)
  local testKill = Button(exp, "Test", 60, function() ns.KillingBlow:Show(UnitName("player")) end)
  testKill:SetPoint("TOPLEFT", kill, "BOTTOMLEFT", 4, -6)

  h = Heading(exp, "Mount", 18, 0, 662)
  h:ClearAllPoints()
  h:SetPoint("TOPLEFT", lootNote, "BOTTOMLEFT", -2, -22)
  local mountSwap = Track(Check(exp, "Swap trinkets when mounted", "mountSwap",
    "Puts on the trinkets below when you mount, and the trinkets you wore back on when you dismount."))
  mountSwap:SetPoint("TOPLEFT", h, "BOTTOMLEFT", 0, -8)
  local mountTarget = Track(Check(exp, "Swap back when I target an enemy", "mountSwapTarget",
    "While mounted, targeting an enemy puts your own trinkets back on before the fight. The game doesn't allow trinket swaps in combat."))
  mountTarget:SetPoint("LEFT", mountSwap, "LEFT", 330, 0)
  local mountNote = Text(exp, 11, C.INK_MUTED)
  mountNote:SetPoint("TOPLEFT", mountSwap, "BOTTOMLEFT", 2, -4)
  mountNote:SetWidth(650)
  mountNote:SetSpacing(2)
  mountNote:SetText("Drag a trinket, such as Carrot on a Stick, onto a slot below. It goes on when you mount, and your own trinket goes back on when you dismount. A swap that has to wait for the end of combat happens the moment it ends. Equipping an on-use trinket starts a 30 second cooldown on it. Right-click a slot to clear it.")
  local upper = Track(TrinketSlot(exp, 13, "Upper trinket slot"))
  upper:SetPoint("TOPLEFT", mountNote, "BOTTOMLEFT", 6, -16)
  local lower = Track(TrinketSlot(exp, 14, "Lower trinket slot"))
  lower:SetPoint("LEFT", upper, "LEFT", 330, 0)

  h = Heading(exp, "Item lock", 18, 0, 662)
  h:ClearAllPoints()
  h:SetPoint("TOPLEFT", upper, "BOTTOMLEFT", -8, -22)
  local itemLock = Track(Check(exp, "Lock items with Alt+Right-click", "itemLock",
    "Alt+Right-click an item in your bags to lock or unlock it. A locked item can't be sold to a vendor or destroyed."))
  itemLock:SetPoint("TOPLEFT", h, "BOTTOMLEFT", 0, -8)
  local lockNote = Text(exp, 11, C.INK_MUTED)
  lockNote:SetPoint("TOPLEFT", itemLock, "BOTTOMLEFT", 2, -4)
  lockNote:SetWidth(650)
  lockNote:SetSpacing(2)
  lockNote:SetText("A padlock marks locked items in your bags. One sold anyway, for example by a junk seller addon, is bought back at once. Locks are saved per character and cover every copy of the item.")
  local unlockAll = Button(exp, "Unlock all", 120, function()
    ns.ItemLock:UnlockAll()
    O.lockCount:Refresh()
  end)
  unlockAll:SetPoint("TOPLEFT", lockNote, "BOTTOMLEFT", 0, -10)
  local lockCount = Text(exp, 12, C.INK)
  lockCount:SetPoint("LEFT", unlockAll, "RIGHT", 10, 0)
  function lockCount:Refresh()
    local n = ns.ItemLock:Count()
    self:SetText(n == 1 and "1 item locked" or (n .. " items locked"))
  end
  O.lockCount = Track(lockCount)

  -- World tab
  local world = Page(frame)
  world:SetAllPoints(page)
  world:Hide()

  h = Heading(world, "Objects near you", 18, -14, 662)
  local worldOn = Track(Check(world, "Crystal on herbs, ore, chests and quest objects near me", "world",
    "A floating crystal over the object: faint from a distance, bright once you're close enough to use it."))
  worldOn:SetPoint("TOPLEFT", h, "BOTTOMLEFT", 0, -10)
  local worldSound = Track(Check(world, "Play a sound when an object lights up", "worldSound", "A short ping each time the crystal lands on an object near you."))
  worldSound:SetPoint("TOPLEFT", worldOn, "BOTTOMLEFT", 0, -8)
  local pingAgain = Track(PingStepper(world))
  pingAgain:SetPoint("TOPLEFT", worldSound, "BOTTOMLEFT", 4, -8)
  worldSound:HookScript("OnClick", function(self)
    if self:GetChecked() then ns.World:Ping() end
    pingAgain:Refresh()
  end)
  local worldNote = Text(world, 11, C.INK_MUTED)
  worldNote:SetPoint("TOPLEFT", pingAgain, "BOTTOMLEFT", -2, -10)
  worldNote:SetWidth(650)
  worldNote:SetSpacing(3)
  worldNote:SetText("A floating crystal hangs over a herb, an ore vein, a chest or an object for an unfinished quest objective. Blue: you can use it. Red: your skill is too low (shown once you're in reach). Black: a herb or ore vein whose profession you haven't learned. Turn away and it stays where it was for 2 seconds while you stand still; moving ends it. Mailboxes and other objects get none. Hidden in combat.\n\nIt marks the object your Interact key would use, in front of you as far as the game allows (about 15 yards). While this is on, the game gives that object a nameplate; your own settings are put back when you turn this off or log out.")

  local tabs = {}
  local function Select(which)
    page:SetShown(which == 1)
    exp:SetShown(which == 2)
    world:SetShown(which == 3)
    for i, b in ipairs(tabs) do
      if i == which then b:LockHighlight() else b:UnlockHighlight() end
    end
  end
  tabs[3] = Button(header, "World", 90, function() Select(3) end)
  tabs[3]:SetPoint("RIGHT", -12, 0)
  tabs[2] = Button(header, "Extra", 90, function() Select(2) end)
  tabs[2]:SetPoint("RIGHT", tabs[3], "LEFT", -6, 0)
  tabs[1] = Button(header, "General", 90, function() Select(1) end)
  tabs[1]:SetPoint("RIGHT", tabs[2], "LEFT", -6, 0)
  Select(1)

  frame:SetScript("OnShow", function()
    unlock:SetText(ns:IsUnlocked() and "Lock indicator" or "Unlock to move")
    for _, c in ipairs(frame.controls) do c:Refresh() end
  end)
  frame:Hide()
end

function O:Show()
  if not ns.db then return end
  if not frame then Build() end
  frame:Show()
end

function O:Toggle()
  if frame and frame:IsShown() then frame:Hide() else self:Show() end
end
