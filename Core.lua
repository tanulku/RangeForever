-- RangeForever - Core: startup, events, the movable indicator anchor, settings page and /rf

local ADDON, ns = ...
_G.RangeForever = ns

local function Print(...)
  print("|cffe7c45bRange Forever|r:", ...)
end
ns.Print = Print

---------------------------------------------------------------------------
-- Indicator anchor: the counter hangs from it (the cast bar has its own spot, CastBar.lua).
-- Default: just above your character (the camera keeps it at the centre of the screen).
---------------------------------------------------------------------------
local DEFAULT_Y = 60
-- A dragged counter or cast bar dropped this close (UIParent units) to the middle of the screen
-- snaps to it.
local SNAP = 20

function ns.SnapX(x)
  local mid = UIParent:GetWidth() / 2
  if math.abs(x - mid) <= SNAP then return mid end
  return x
end

ns.DEFAULTS = {
  scale = 1.0,          -- size of the counter, icon and cast bar
  attach = "character", -- where the counter sits: above you, above the target's nameplate, or both (Display.PLACES)
  plateY = 0,           -- px; moves the counter above the target's nameplate up or down
  colors = true,        -- colour bands; off = white number
  glow = true,          -- soft coloured glow behind the number
  showYd = true,        -- "yd" after the number
  castbar = true,       -- cast bar under the counter
  minimapButton = true, -- the button on the minimap
  icon = "longest",     -- "longest" (your longest shot) or "off"
  friendly = true,      -- show on friendly targets
  combatOnly = false,   -- only show the counter in combat
  killAlert = false,      -- banner and sound when you land a killing blow on an enemy player
  killSound = true,       -- Northshire Abbey bell with the killing blow alert
}

local OBSOLETE_DB_KEYS = { "fastLoot", "mountSwap", "mountSwapTarget", "itemLock", "world", "worldSound", "worldPingAgain" }
local OBSOLETE_CHAR_KEYS = { "mountTrinkets", "mountSaved", "lockedItems" }

local function CleanupRemovedFeatures()
  if type(RangeForeverDB) == "table" then
    if not ns.arsenalActive and not (InCombatLockdown and InCombatLockdown()) and type(RangeForeverDB.worldSaved) == "table" then
      for cvar, value in pairs(RangeForeverDB.worldSaved) do
        if value ~= nil and GetCVar and GetCVar(cvar) ~= nil then
          pcall(SetCVar, cvar, value)
        end
      end
      RangeForeverDB.worldSaved = nil
    end
    for _, k in ipairs(OBSOLETE_DB_KEYS) do
      RangeForeverDB[k] = nil
    end
  end
  if type(RangeForeverCharDB) == "table" then
    for _, k in ipairs(OBSOLETE_CHAR_KEYS) do
      RangeForeverCharDB[k] = nil
    end
  end
end

local function IsArsenalLoaded()
  if _G.ArsenalForever ~= nil then return true end
  local loaded = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
  if loaded then
    local ok, yes = pcall(loaded, "ArsenalForever")
    if ok and yes then return true end
  end
  return false
end

-- Removed name features (Hide friendly player names, Show my guild members' names, the guild
-- markers and Hide friendly names): once, put back the game settings they had changed (saved by
-- character, or account-wide) and drop their saved settings.
local OLD_NAME_KEYS = { "hideNames", "namesGuild", "namesFriends", "namesParty", "namesRaid", "namesSaved",
  "keepGuildNames", "friendlyPlatesSaved", "guildMarker", "guildMarkerStyle", "markerPlatesSaved",
  "hideFriendlyNames", "friendlyNamesSaved" }
local function RestoreNameSettings()
  local function set(cvar, value)
    if value ~= nil and GetCVar(cvar) ~= nil then pcall(SetCVar, cvar, value) end
  end
  for _, db in ipairs({ RangeForeverDB, RangeForeverCharDB }) do
    local s = type(db) == "table" and db.namesSaved
    if type(s) == "table" then
      set("UnitNameFriendlyPlayerName", s.name)
      set("nameplateShowFriends", s.plate)
      if type(s.plates) == "table" then
        for cvar, value in pairs(s.plates) do set(cvar, value) end
      end
    end
    for _, key in ipairs({ "friendlyPlatesSaved", "markerPlatesSaved", "friendlyNamesSaved" }) do
      local plates = type(db) == "table" and db[key]
      if type(plates) == "table" then
        for cvar, value in pairs(plates) do set(cvar, value) end
      end
    end
    if type(db) == "table" then
      for _, k in ipairs(OLD_NAME_KEYS) do db[k] = nil end
    end
  end
end

local anchor = CreateFrame("Frame", "RangeForeverAnchor", UIParent, "BackdropTemplate")
anchor:SetSize(160, 28)
anchor:SetPoint("CENTER", UIParent, "CENTER", 0, DEFAULT_Y)
anchor:SetClampedToScreen(true)
anchor:SetMovable(true)
anchor:EnableMouse(false)
anchor:RegisterForDrag("LeftButton")
anchor:SetFrameStrata("HIGH")
anchor.label = anchor:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
anchor.label:SetPoint("BOTTOM", anchor, "TOP", 0, 2)
anchor.label:SetText("Range Forever: drag me, then lock")
anchor.label:Hide()
ns.anchor = anchor

-- Saved by its centre, so a size change keeps it where you put it.
local function SavePosition()
  local x, y = anchor:GetCenter()
  local s = anchor:GetEffectiveScale() / UIParent:GetEffectiveScale()
  x, y = ns.SnapX(x * s), y * s
  ns.db.pos = { "CENTER", "BOTTOMLEFT", x, y }
  anchor:ClearAllPoints()
  anchor:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x, y)
end

local function ApplyPosition()
  anchor:ClearAllPoints()
  local p = ns.db and ns.db.pos
  if p then
    anchor:SetPoint(p[1], UIParent, p[2], p[3], p[4])
  else
    anchor:SetPoint("CENTER", UIParent, "CENTER", 0, DEFAULT_Y)
  end
end

anchor:SetScript("OnDragStart", anchor.StartMoving)
anchor:SetScript("OnDragStop", function(self)
  self:StopMovingOrSizing()
  SavePosition()
end)

function ns:IsUnlocked()
  return anchor:IsMouseEnabled()
end

-- Unlocked: a visible box you can drag; locked: invisible and click-through.
function ns:SetUnlocked(on)
  if ns.arsenalActive and on then
    Print("Arsenal Forever is active and handles the range HUD — use /af unlock or disable one of the two addons.")
    return
  end
  anchor:EnableMouse(on)
  anchor.label:SetShown(on)
  if on then
    anchor:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
    anchor:SetBackdropColor(0.1, 0.4, 0.8, 0.35)
    anchor:SetBackdropBorderColor(0.4, 0.7, 1, 0.9)
  else
    anchor:SetBackdrop(nil)
  end
  ns.CastBar:SetUnlocked(on)
  Print(on and "indicator unlocked: drag it, then /rf lock (or left-click the minimap button)."
    or "indicator locked.")
end

function ns:ToggleUnlocked()
  self:SetUnlocked(not self:IsUnlocked())
end

function ns:ResetPosition()
  ns.db.pos = nil
  ApplyPosition()
  ns.CastBar:ResetPosition()
  Print("indicator back above your character, cast bar under it.")
end

-- Applies every setting (called on login and whenever an option changes).
function ns:ApplySettings()
  local s = ns.db.scale
  anchor:SetSize(160 * s, 28 * s)
  ns.Display:ApplySettings()
  ns.CastBar:ApplySettings()
  ns.KillingBlow:ApplySettings()
  ns.Minimap:Init()
end

---------------------------------------------------------------------------
-- Options > AddOns > Range Forever: opens the settings window (Options.lua).
---------------------------------------------------------------------------
local function RegisterSettings()
  if not (Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory) then return end
  local canvas = CreateFrame("Frame")
  local title = canvas:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  title:SetPoint("TOPLEFT", 16, -16)
  title:SetText("Range Forever")
  local desc = canvas:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  desc:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
  desc:SetText("Distance to your target above your character.")
  local open = CreateFrame("Button", nil, canvas, "UIPanelButtonTemplate")
  open:SetSize(220, 24)
  open:SetPoint("TOPLEFT", desc, "BOTTOMLEFT", 0, -16)
  open:SetText("Open Range Forever settings")
  open:SetScript("OnClick", function()
    if SettingsPanel and SettingsPanel:IsShown() then HideUIPanel(SettingsPanel) end
    ns.Options:Show()
  end)
  local kill = CreateFrame("CheckButton", nil, canvas, "UICheckButtonTemplate")
  kill:SetSize(26, 26)
  kill:SetPoint("TOPLEFT", open, "BOTTOMLEFT", -2, -16)
  local killLabel = kill:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  killLabel:SetPoint("LEFT", kill, "RIGHT", 2, 0)
  killLabel:SetText("Killing blow alert (banner when you kill an enemy player)")
  kill:SetScript("OnClick", function(self)
    ns.db.killAlert = self:GetChecked() and true or false
    ns:ApplySettings()
  end)
  local test = CreateFrame("Button", nil, canvas, "UIPanelButtonTemplate")
  test:SetSize(80, 22)
  test:SetText("Test")
  test:SetScript("OnClick", function() ns.KillingBlow:Show(UnitName("player")) end)
  local sound = CreateFrame("CheckButton", nil, canvas, "UICheckButtonTemplate")
  sound:SetSize(26, 26)
  sound:SetPoint("TOPLEFT", kill, "BOTTOMLEFT", 0, -2)
  local soundLabel = sound:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  soundLabel:SetPoint("LEFT", sound, "RIGHT", 2, 0)
  soundLabel:SetText("Play a bell with the alert")
  sound:SetScript("OnClick", function(self)
    ns.db.killSound = self:GetChecked() and true or false
  end)
  test:SetPoint("TOPLEFT", sound, "BOTTOMLEFT", 2, -6)
  canvas:SetScript("OnShow", function()
    kill:SetChecked(ns.db.killAlert and true or false)
    sound:SetChecked(ns.db.killSound and true or false)
  end)
  local ok, cat = pcall(Settings.RegisterCanvasLayoutCategory, canvas, "Range Forever")
  if ok and cat then pcall(Settings.RegisterAddOnCategory, cat) end
end

function ns:OpenSettings()
  ns.Options:Toggle()
end

---------------------------------------------------------------------------
-- Startup and events
---------------------------------------------------------------------------
local rebuildPending
local function RebuildSoon()
  if rebuildPending then return end
  rebuildPending = true
  C_Timer.After(1, function()
    rebuildPending = false
    ns.Range:Build()
  end)
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", function(_, event, arg, arg2)
  if event == "ADDON_LOADED" then
    if arg == ADDON then
      RangeForeverDB = RangeForeverDB or {}
      ns.db = RangeForeverDB
      for k, v in pairs(ns.DEFAULTS) do
        if ns.db[k] == nil then ns.db[k] = v end
      end
      if ns.db.icon ~= "off" then ns.db.icon = "longest" end
      if type(ns.db.killSound) ~= "boolean" then ns.db.killSound = true end
      RangeForeverCharDB = RangeForeverCharDB or {}
      ApplyPosition()
    end
  elseif event == "PLAYER_LOGIN" then
    ns.arsenalActive = IsArsenalLoaded()
    RestoreNameSettings()
    CleanupRemovedFeatures()
    if ns.arsenalActive then
      Print("Arsenal Forever is already enabled and includes Range Forever. Pausing Range Forever's counter, cast bar, and alerts to avoid duplicates — you can safely disable standalone Range Forever.")
      if ns.Range and ns.Range.SetActive then ns.Range:SetActive(false) end
      pcall(RegisterSettings)
      ns:ApplySettings()
    else
      -- Register before Build so synchronous ITEM_DATA_LOAD_RESULT / GET_ITEM_INFO_RECEIVED events aren't missed.
      for _, ev in ipairs({ "SPELLS_CHANGED", "GET_ITEM_INFO_RECEIVED", "ITEM_DATA_LOAD_RESULT", "PLAYER_TALENT_UPDATE" }) do
        pcall(frame.RegisterEvent, frame, ev)
      end
      ns.Range:Build()
      frame:RegisterEvent("PLAYER_TARGET_CHANGED")
      frame:RegisterEvent("PLAYER_REGEN_DISABLED")
      frame:RegisterEvent("PLAYER_REGEN_ENABLED")
      pcall(RegisterSettings)
      ns.Display:Refresh()
      ns:ApplySettings()
    end
  elseif event == "PLAYER_TARGET_CHANGED" then
    ns.Display:Refresh()
  elseif event == "PLAYER_REGEN_DISABLED" or event == "PLAYER_REGEN_ENABLED" then
    ns.Display:UpdateVisibility()
  elseif event == "GET_ITEM_INFO_RECEIVED" or event == "ITEM_DATA_LOAD_RESULT" then
    if arg2 ~= false and ns.Range:IsRequestedItem(arg) then RebuildSoon() end
  else
    RebuildSoon()
  end
end)

---------------------------------------------------------------------------
-- /rf
---------------------------------------------------------------------------
-- /rf list: every check and its answer for your current target.
local function List()
  if ns.arsenalActive then
    Print("paused while Arsenal Forever is enabled — use /af list instead.")
    return
  end
  if not UnitExists("target") then
    Print("target something first.")
    return
  end
  local lo, hi, state, detail = ns.Range:Measure("target", true)
  Print(string.format("%s  (%s)", ns.Range.Text(lo, hi), state))
  for _, d in ipairs(detail) do
    local r = d[2] == true and "|cff4dff59in|r" or d[2] == false and "|cffff4433out|r" or "-"
    print(string.format("  %5g yd  %s  %s", d[1], r, d[3]))
  end
end

SLASH_RANGEFOREVER1 = "/rangeforever"
SLASH_RANGEFOREVER2 = "/rf"
SlashCmdList.RANGEFOREVER = function(msg)
  msg = strtrim(msg or ""):lower()
  if msg == "list" then
    List()
  elseif msg == "unlock" then
    ns:SetUnlocked(true)
  elseif msg == "lock" then
    ns:SetUnlocked(false)
  elseif msg == "reset" then
    ns:ResetPosition()
  elseif msg == "kbdebug" then
    ns.KillingBlow:ToggleDebug()
  elseif msg == "" or msg == "settings" or msg == "options" then
    ns.Options:Toggle()
  else
    Print("distance to your target above your character.")
    print("  /rf - settings   /rf unlock - drag the indicator   /rf lock - lock it   /rf reset - back to default")
    print("  /rf list - every range check for your target")
    print("  /rf kbdebug - print what the game reports around killing blows")
  end
end
