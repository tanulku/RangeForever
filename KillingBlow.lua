-- RangeForever - Killing blow alert: a banner under your character and a sound when you land the
-- killing blow on an enemy player (battlegrounds, arenas, world PvP).

local ADDON, ns = ...

local KB = {}
ns.KillingBlow = KB

local HOLD, FADE = 1.5, 1.0
local ABBEY_BELL = 7256
-- The look of DaylightUI's shells: a translucent dark gray gradient background, a dark border,
-- and a faint highlight along the top and bottom edges.
local FONT = "Interface\\AddOns\\RangeForever\\Media\\fonts\\ExpresswayFree.ttf"
local SHELL_BORDER = { 0.024, 0.024, 0.027, 1 }
local BG_GRAD = { lo = { 0.110, 0.110, 0.118, 0.85 }, hi = { 0.040, 0.040, 0.045, 0.85 } }

local banner = CreateFrame("Frame", "RangeForeverKillingBlow", UIParent, "BackdropTemplate")
banner:SetSize(300, 60)
banner:SetPoint("TOP", UIParent, "CENTER", 0, -160)
banner:SetFrameStrata("HIGH")
banner:SetBackdrop({ edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
banner:SetBackdropBorderColor(unpack(SHELL_BORDER))
banner:Hide()

local bg = banner:CreateTexture(nil, "BACKGROUND")
bg:SetPoint("TOPLEFT", 1, -1)
bg:SetPoint("BOTTOMRIGHT", -1, 1)
bg:SetColorTexture(1, 1, 1, 1)
bg:SetGradient("HORIZONTAL", CreateColor(unpack(BG_GRAD.lo)), CreateColor(unpack(BG_GRAD.hi)))

for _, side in ipairs({ "TOP", "BOTTOM" }) do
  local line = banner:CreateTexture(nil, "BORDER")
  line:SetColorTexture(1, 1, 1, 0.06)
  line:SetHeight(1)
  line:SetPoint(side .. "LEFT", 1, side == "TOP" and -1 or 1)
  line:SetPoint(side .. "RIGHT", -1, side == "TOP" and -1 or 1)
end

banner.title = banner:CreateFontString(nil, "OVERLAY")
banner.title:SetFont(FONT, 20, "OUTLINE")
banner.title:SetPoint("BOTTOM", banner, "CENTER", 0, -1)
banner.title:SetTextColor(1, 0.2, 0.15)
banner.title:SetText("Killing Blow!")

banner.victim = banner:CreateFontString(nil, "OVERLAY")
banner.victim:SetFont(FONT, 14, "OUTLINE")
banner.victim:SetPoint("TOP", banner, "CENTER", 0, -5)
banner.victim:SetTextColor(1, 0.85, 0.4)

local elapsed = 0
banner:SetScript("OnUpdate", function(self, dt)
  elapsed = elapsed + dt
  if elapsed >= HOLD + FADE then
    self:Hide()
  elseif elapsed > HOLD then
    self:SetAlpha(1 - (elapsed - HOLD) / FADE)
  end
end)

function KB:Show(victim)
  if victim and not (issecretvalue and issecretvalue(victim)) and Ambiguate then
    victim = Ambiguate(victim, "short")
  end
  if not pcall(banner.victim.SetText, banner.victim, victim or "") then banner.victim:SetText("") end
  elapsed = 0
  banner:SetAlpha(1)
  banner:Show()
  if ns.db.killSound then PlaySound(ABBEY_BELL, "Master") end
end

-- Forever keeps the combat log (and its "You killed X" lines) for the Blizzard UI, and PARTY_KILL
-- hides who killed whom in battlegrounds. Your lifetime "Total Killing Blows" statistic stays
-- readable, though, so after any kill event (PARTY_KILL, PLAYER_PVP_KILLS_CHANGED) the alert
-- fires only if that number went up (the method KillingBlow_Enhanced and HK Sounds use).
-- Pets count as killing blows but give no honourable kill, so the rise must be followed by an
-- honourable kill (PLAYER_PVP_KILLS_CHANGED for you) within PAIR seconds; one that came just
-- before belongs to someone else's kill. A readable victim GUID that isn't a player's also
-- rules the kill out (world PvP).
-- Where the statistic is missing, a hidden attacker whose unit token comes back nil in a
-- battleground counts as you (your kills read nil, teammates' secret).
-- /rf kbdebug prints what the game delivers, with times, to check against the combat log.
local TOTAL_KB_ACHIEVEMENT = 1487
local RECHECK = { 0, 0.5, 1.5 }   -- s; the statistic can update a moment after the event
local NAME_TTL = 3                -- s; how long a kill's victim name is kept for the alert
local DEDUPE = 2                  -- s; one kill alerts once
local PAIR = 2                    -- s; how long after a killing blow its honourable kill may come

local issecret = issecretvalue or function() return false end

local function Readable(v)
  return v ~= nil and not issecret(v)
end

local debug = false
local function Dbg(fmt, ...)
  if debug then ns.Print(string.format("|cff999999[kb %s]|r ", date("%H:%M:%S")) .. string.format(fmt, ...)) end
end
local function Str(v)
  if v == nil then return "nil" end
  if issecret(v) then return "<secret>" end
  return tostring(v)
end

local function InPvPInstance()
  local _, kind = IsInInstance()
  return kind == "pvp" or kind == "arena"
end

-- Your lifetime killing blows, or nil when this client doesn't track them.
local function TotalKB()
  if GetStatistic then
    local ok, v = pcall(GetStatistic, TOTAL_KB_ACHIEVEMENT)
    v = ok and Readable(v) and tonumber(v) or nil
    if v then return v end
  end
  return nil
end

local lastAlert = 0
local function Alert(name)
  local now = GetTime()
  if now - lastAlert < DEDUPE then return end
  lastAlert = now
  Dbg("ALERT killing blow")
  if ns.db.killAlert then KB:Show(name) end
end

-- Is the victim a player? true / false from a readable GUID, nil when it is secret.
local function VictimIsPlayer(guid)
  if Readable(guid) then return guid:find("^Player%-") ~= nil end
  if debug and GetPlayerInfoByGUID then
    local ok, class = pcall(GetPlayerInfoByGUID, guid)
    Dbg("  victim player info: %s", ok and Str(class) or "error")
  end
  return nil
end

-- The victim's name. A secret name can still be shown, just not read.
local function VictimName(guid)
  local fn = Readable(guid) and function(g) local _, _, _, _, _, n = GetPlayerInfoByGUID(g) return n end
    or UnitNameFromGUID
  if not fn then return nil end
  local ok, name = pcall(fn, guid)
  return ok and name or nil
end

local knownKB = nil
local lastKill          -- the latest PARTY_KILL: { at, isPlayer, name }
local pending           -- your killing blow waiting for its honourable kill: { at, name }

-- Notes a killing blow if your total went up since last time.
local function CheckTotal()
  local n = TotalKB()
  if not n then return end
  local rose = knownKB and n > knownKB
  if rose then Dbg("total killing blows %d -> %d", knownKB, n) end
  knownKB = n
  if not rose then return end
  local kill = lastKill and GetTime() - lastKill.at < NAME_TTL and lastKill or nil
  if kill and kill.isPlayer == false then
    Dbg("victim isn't a player (pet or NPC): no alert")
    return
  end
  local p = { at = GetTime(), name = kill and kill.name }
  pending = p
  C_Timer.After(PAIR, function()
    if pending == p then
      Dbg("no honourable kill followed (pet or NPC): no alert")
      pending = nil
    end
  end)
end

local function CheckSoon()
  for _, delay in ipairs(RECHECK) do
    if delay == 0 then CheckTotal() else C_Timer.After(delay, CheckTotal) end
  end
end

local function OnHonourableKill()
  Dbg("honourable kill, total=%s", Str(TotalKB()))
  CheckTotal()
  if pending then
    local name = pending.name
    pending = nil
    Alert(name)
  end
end

-- Fallback without the statistic: is this (possibly secret) attacker GUID you?
local function IsMe(guid)
  if Readable(guid) then return guid == UnitGUID("player") end
  local ok, token = pcall(UnitTokenFromGUID or error, guid)
  Dbg("  attacker token=%s", ok and Str(token) or "error")
  if ok and Readable(token) then
    local me = UnitIsUnit(token, "player")
    return Readable(me) and me or false
  end
  return ok and token == nil and InPvPInstance()
end

local function OnPartyKill(attackerGUID, targetGUID)
  if attackerGUID == nil or targetGUID == nil then return end
  local isPlayer = VictimIsPlayer(targetGUID)
  Dbg("PARTY_KILL attacker=%s target=%s player=%s total=%s", Str(attackerGUID), Str(targetGUID),
    Str(isPlayer), Str(TotalKB()))
  lastKill = { at = GetTime(), isPlayer = isPlayer, name = isPlayer ~= false and VictimName(targetGUID) or nil }
  if TotalKB() then
    CheckSoon()
  elseif isPlayer ~= false and (isPlayer or InPvPInstance()) and IsMe(attackerGUID) then
    Alert(lastKill.name)
  end
end

local events = CreateFrame("Frame")
events:SetScript("OnEvent", function(_, event, a, b)
  if event == "PARTY_KILL" then
    OnPartyKill(a, b)
  elseif event == "PLAYER_PVP_KILLS_CHANGED" then
    if a == "player" then OnHonourableKill() end
  else
    knownKB, lastKill, pending = TotalKB(), nil, nil
  end
end)

-- Only (un)registers when the alert is switched on or off, so changing another setting doesn't
-- re-read the total between a kill and its statistic update.
local active = false
local function Register(on)
  on = on and true or false
  if on == active then return end
  active = on
  events:UnregisterAllEvents()
  if not on then return end
  for _, ev in ipairs({ "PARTY_KILL", "PLAYER_PVP_KILLS_CHANGED", "PLAYER_ENTERING_WORLD" }) do
    pcall(events.RegisterEvent, events, ev)
  end
  knownKB = TotalKB()
end

function KB:ToggleDebug()
  debug = not debug
  ns.Print("killing blow debug " .. (debug and "on: details print here during kills." or "off."))
  Register(debug or ns.db.killAlert)
  Dbg("total killing blows statistic: %s", Str(TotalKB()))
end

function KB:ApplySettings()
  banner:SetScale(ns.db.scale)
  Register(ns.db.killAlert or debug)
  if not ns.db.killAlert then banner:Hide() end
end
