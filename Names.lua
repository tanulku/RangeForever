-- RangeForever - Names (Extra tab): hides the names over friendly players' heads, and can
-- keep them for friends, guild, party or raid members.
-- The game draws those names itself and only knows "all or none" (UnitNameFriendlyPlayerName).
-- To keep some, its names go off, friendly nameplates come on with their bars faded out, and a
-- plain name is drawn on the plates of the players you picked. The game's previous settings are
-- saved and put back when the option is turned off.

local ADDON, ns = ...

local N = {}
ns.Names = N

local NAME_CVAR, PLATE_CVAR = "UnitNameFriendlyPlayerName", "nameplateShowFriends"

local labels = {} -- plate -> name label
local faded = {}  -- plate -> true while its bar is faded out by us
local pending     -- settings change waiting for combat to end

local function Mode()
  local db = ns.db
  if not db.hideNames then return "off" end
  if db.namesFriends or db.namesGuild or db.namesParty or db.namesRaid then return "filter" end
  return "hide"
end

-- Dungeons and raids: the game doesn't let addons change friendly nameplates there.
local function Restricted()
  local inside, kind = IsInInstance()
  return inside and (kind == "party" or kind == "raid")
end

local function Filtering()
  return Mode() == "filter" and not Restricted()
end

local function SetCV(name, value)
  if value ~= nil and GetCVar(name) ~= nil then pcall(SetCVar, name, value) end
end

local function ApplyCVars()
  if InCombatLockdown() then
    pending = true
    return
  end
  pending = false
  local db = ns.db
  local mode = Mode()
  if mode == "off" then
    if db.namesSaved then
      SetCV(NAME_CVAR, db.namesSaved.name)
      SetCV(PLATE_CVAR, db.namesSaved.plate)
      db.namesSaved = nil
    end
    return
  end
  if not db.namesSaved then
    db.namesSaved = { name = GetCVar(NAME_CVAR), plate = GetCVar(PLATE_CVAR) }
  end
  -- In dungeons and raids, everyone's name shows when party or raid members should keep theirs.
  local all = mode == "filter" and Restricted() and (db.namesParty or db.namesRaid)
  SetCV(NAME_CVAR, all and "1" or "0")
  SetCV(PLATE_CVAR, Filtering() and "1" or db.namesSaved.plate)
end

local function InMyGuild(unit)
  if not IsInGuild() then return false end
  if UnitIsInMyGuild then return UnitIsInMyGuild(unit) and true or false end
  local mine = GetGuildInfo("player")
  return mine ~= nil and GetGuildInfo(unit) == mine
end

-- Party members are your own group, also inside a raid.
local function InMyParty(unit)
  for i = 1, 4 do
    if UnitIsUnit(unit, "party" .. i) then return true end
  end
  return false
end

local function IsFriend(unit)
  local guid = UnitGUID(unit)
  if not guid then return false end
  if C_FriendList and C_FriendList.IsFriend then return C_FriendList.IsFriend(guid) and true or false end
  return false
end

local function Wanted(unit)
  local db = ns.db
  return (db.namesRaid and IsInRaid() and UnitInRaid(unit) ~= nil)
    or (db.namesParty and InMyParty(unit))
    or (db.namesGuild and InMyGuild(unit))
    or (db.namesFriends and IsFriend(unit))
    or false
end

local function Label(plate)
  local l = labels[plate]
  if l then return l end
  l = CreateFrame("Frame", nil, plate)
  l:SetAllPoints()
  l:SetFrameLevel(plate:GetFrameLevel() + 10)
  l.text = l:CreateFontString(nil, "OVERLAY")
  l.text:SetFont("Fonts\\FRIZQT__.TTF", 12, "OUTLINE")
  l.text:SetPoint("CENTER")
  labels[plate] = l
  return l
end

local function Plate(unit)
  local get = C_NamePlate and C_NamePlate.GetNamePlateForUnit
  local plate = get and get(unit)
  if not plate or (plate.IsForbidden and plate:IsForbidden()) then return nil end
  return plate
end

local function Update(unit, plate)
  plate = plate or Plate(unit)
  if not plate then return end
  local friend = UnitIsFriend("player", unit) and not UnitCanAttack("player", unit)
  local player = UnitIsPlayer(unit) and not UnitIsUnit(unit, "player")
  -- Friendly players' plates are ours; other friendly plates too, if they were off before.
  local take = Filtering() and friend
    and (player or (ns.db.namesSaved and ns.db.namesSaved.plate == "0"))
  local bar = plate.UnitFrame
  if take and bar then
    bar:SetAlpha(0)
    faded[plate] = true
  elseif faded[plate] then
    if bar then bar:SetAlpha(1) end
    faded[plate] = nil
  end
  if take and player and Wanted(unit) then
    local l = Label(plate)
    l.text:SetText(UnitName(unit))
    local _, class = UnitClass(unit)
    local c = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    if c then l.text:SetTextColor(c.r, c.g, c.b) else l.text:SetTextColor(1, 1, 1) end
    l:Show()
  elseif labels[plate] then
    labels[plate]:Hide()
  end
end

local function Release(unit)
  local plate = Plate(unit)
  if not plate then return end
  if faded[plate] then
    if plate.UnitFrame then plate.UnitFrame:SetAlpha(1) end
    faded[plate] = nil
  end
  if labels[plate] then labels[plate]:Hide() end
end

function N:Refresh()
  if not (ns.db and C_NamePlate and C_NamePlate.GetNamePlates) then return end
  for _, plate in ipairs(C_NamePlate.GetNamePlates() or {}) do
    local unit = plate.namePlateUnitToken or (plate.UnitFrame and plate.UnitFrame.unit)
    if unit then Update(unit, plate) end
  end
end

function N:ApplySettings()
  ApplyCVars()
  self:Refresh()
end

local events = CreateFrame("Frame")
for _, ev in ipairs({ "NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED", "GROUP_ROSTER_UPDATE",
  "PLAYER_GUILD_UPDATE", "FRIENDLIST_UPDATE", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED", "UNIT_FACTION" }) do
  pcall(events.RegisterEvent, events, ev)
end
events:SetScript("OnEvent", function(_, event, unit)
  if not ns.db then return end
  if event == "NAME_PLATE_UNIT_ADDED" then
    Update(unit)
  elseif event == "NAME_PLATE_UNIT_REMOVED" then
    Release(unit)
  elseif event == "UNIT_FACTION" then
    if unit and unit:find("^nameplate") then Update(unit) end
  elseif event == "PLAYER_ENTERING_WORLD" or (event == "PLAYER_REGEN_ENABLED" and pending) then
    N:ApplySettings()
  elseif event ~= "PLAYER_REGEN_ENABLED" then
    N:Refresh()
  end
end)
