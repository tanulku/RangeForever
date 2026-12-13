-- RangeForever - World (World tab): a golden beam on a useful object near you (a herb, an ore vein, an
-- object for an unfinished quest objective, a chest), over a pool of light in its colour. Faint from
-- up to 15 yd away; it flashes and breathes once you're close enough to use it. Soft red to orange for
-- a herb or ore your skill is too low for.
-- The object is the one the game picks for your Interact key ("softinteract"); the glow hangs on its
-- nameplate. Only events wake this up (an object picked or dropped, its nameplate, the quest log),
-- plus a light range check while an object is lit. Animations are the game's own (no per-frame Lua).

local ADDON, ns = ...

local W = {}
ns.World = W

local UNIT = "softinteract"
local issecret = issecretvalue or function() return false end

-- What the game needs to pick objects all around you up to 15 yd, before you're in reach, and give
-- them a nameplate. With the Interact key always on, the game would also mark the NPC it picks with
-- its interact icon: that icon is turned off. Your own values are saved, and put back on logout or when
-- this is turned off.
local WANT = {
  SoftTargetInteract = "3",
  SoftTargetInteractArc = "2",
  SoftTargetInteractRange = "15",
  SoftTargetInteractOnlyInRange = "0",
  SoftTargetIconGameObject = "1",
  SoftTargetIconInteract = "0",
}
local COLORS = {
  quest = { 1.00, 0.84, 0.15 },   -- gold
  herb = { 0.40, 1.00, 0.42 },    -- green
  ore = { 1.00, 0.60, 0.18 },     -- orange
  chest = { 0.45, 0.78, 1.00 },   -- blue
}
-- Chests have no cursor of their own: known by a word in their name.
local CHEST_WORDS = { "chest", "box", "crate", "strongbox", "coffer", "footlocker", "cache", "trunk", "lockbox" }
local GOLD = { 1.00, 0.80, 0.28 }       -- the beam
local CORE = { 1.00, 0.95, 0.75 }       -- its bright middle
-- An object you can't use yet (your skill is too low): soft red at the foot, orange at the top.
local LOW_RED = { 0.95, 0.36, 0.30 }
local LOW_ORANGE = { 1.00, 0.62, 0.26 }
local LOW_CORE = { 1.00, 0.78, 0.55 }
local GLOW = "Interface\\AddOns\\RangeForever\\Media\\glow"
local STAR = "Interface\\Cooldown\\star4"
local SIZE = 110
local BEAM_H = 230        -- px; how tall the beam rises
local SPARKS = 3
local DROP = -45          -- px; from the nameplate down onto the object
local CHECK_EVERY = 0.15  -- s; the range check while an object is lit
local PING = 3175         -- the map ping, where the game's own name for it is missing
-- The same object pings again only after ns.db.worldPingAgain seconds (World tab); never sooner than
-- this, which guards against a double ping when the game re-picks the same object.
local PING_MIN = 2

---------------------------------------------------------------------------
-- Game settings
---------------------------------------------------------------------------
local pending = false

local function Saved()
  RangeForeverDB.worldSaved = RangeForeverDB.worldSaved or {}
  return RangeForeverDB.worldSaved
end

-- true once the game holds the value (a change can be refused, for example in combat).
local function SetTo(name, value)
  pcall(SetCVar, name, value)
  return tonumber(GetCVar(name)) == tonumber(value)
end

function W:Restore()
  local saved = Saved()
  for name, value in pairs(saved) do
    if SetTo(name, value) then saved[name] = nil end
  end
end

function W:Apply()
  if not ns.db then return end
  if InCombatLockdown() then
    pending = true
    return
  end
  pending = false
  if not ns.db.world then
    self:Restore()
    if W.HideHover then W.HideHover() end
  else
    local saved = Saved()
    for name, value in pairs(WANT) do
      local current = GetCVar(name)
      if current ~= nil and tonumber(current) ~= tonumber(value) then
        if saved[name] == nil then saved[name] = current end
        SetTo(name, value)
      end
    end
  end
  self:Evaluate()
end

---------------------------------------------------------------------------
-- What the object is
---------------------------------------------------------------------------
-- The kind of object (nil when it's nothing useful to you), and whether you can't use it yet.
-- cursor: the name of its interact cursor ("Crosshair_GatherHerbs_64"; "Unable..." when your skill is
-- too low). objective: the unfinished quest objective naming it.
function W.Kind(name, cursor, objective)
  cursor = type(cursor) == "string" and cursor:lower() or ""
  local blocked = cursor:find("unable", 1, true) ~= nil
  if objective then return "quest", blocked end
  if cursor:find("gatherherbs", 1, true) then return "herb", blocked end
  if cursor:find("mine", 1, true) then return "ore", blocked end
  local lower = type(name) == "string" and name:lower() or ""
  for _, word in ipairs(CHEST_WORDS) do
    if lower:find("%f[%a]" .. word .. "%f[%A]") then return "chest", blocked end
  end
  return nil
end

local probe
local function CursorName()
  probe = probe or UIParent:CreateTexture()
  probe:Hide()
  if not (SetUnitCursorTexture and pcall(SetUnitCursorTexture, probe, UNIT)) then return nil end
  local t = probe:GetTexture()
  if issecret(t) then return nil end
  return t
end

-- The texts of your unfinished quest objectives, read again only after the quest log changed
-- (the game hands back new tables for every quest, so not on every look).
local objectiveTexts, objectivesDirty = {}, true

local function ReadObjectives()
  objectivesDirty = false
  wipe(objectiveTexts)
  local QL = C_QuestLog
  local count = QL and QL.GetNumQuestLogEntries and QL.GetNumQuestLogEntries()
    or GetNumQuestLogEntries and GetNumQuestLogEntries() or 0
  for i = 1, count do
    local questID
    if QL and QL.GetQuestIDForLogIndex then
      questID = QL.GetQuestIDForLogIndex(i)
    elseif GetQuestLogTitle then
      questID = select(8, GetQuestLogTitle(i))
    end
    local objectives = type(questID) == "number" and questID > 0 and QL and QL.GetQuestObjectives
      and QL.GetQuestObjectives(questID)
    if objectives then
      for _, o in ipairs(objectives) do
        if type(o.text) == "string" and not o.finished then objectiveTexts[#objectiveTexts + 1] = o.text end
      end
    end
  end
end

-- The unfinished quest objective that names this object ("5/6 Scarlet Dart Tuber"), or nil.
local function QuestObjective(name)
  if objectivesDirty then ReadObjectives() end
  for _, text in ipairs(objectiveTexts) do
    if text:find(name, 1, true) then return text end
  end
end

---------------------------------------------------------------------------
-- The glow
---------------------------------------------------------------------------
local glow, driver
local plate, kind, blocked, inRange, seen
local waitingPlate = false
local since = 0
-- /rf worlddebug also turns on a trace in chat of what the glow does, as it happens.
local trace = false
local polls, lastRaw = 0, nil   -- range checks run, and the game's last answer (for /rf worlddebug)
local pinged = {}               -- object GUID -> when it last pinged
local function Trace(fmt, ...)
  if trace then ns.Print(string.format("|cff999999[world %s]|r ", date("%H:%M:%S")) .. string.format(fmt, ...)) end
end

local function Layer(parent, file, layer, sub, w, h)
  local t = parent:CreateTexture(nil, layer, nil, sub)
  t:SetTexture(file)
  t:SetBlendMode("ADD")
  t:SetSize(w, h)
  return t
end

local function Build()
  glow = CreateFrame("Frame", "RangeForeverWorldGlow", UIParent)
  glow:SetSize(SIZE, SIZE)
  if glow.SetIgnoreParentAlpha then glow:SetIgnoreParentAlpha(true) end
  -- A line of light rising from the object: a soft shaft in its colour, a bright golden core, and sparks
  -- drifting up.
  glow.beam = CreateFrame("Frame", nil, glow)
  glow.beam:SetSize(40, BEAM_H)
  glow.beam:SetPoint("BOTTOM", glow, "CENTER", 0, -8)
  glow.shaft = Layer(glow.beam, GLOW, "ARTWORK", 1, 40, BEAM_H)
  glow.shaft:SetPoint("BOTTOM")
  glow.core = Layer(glow.beam, GLOW, "ARTWORK", 2, 13, BEAM_H * 0.92)
  glow.core:SetPoint("BOTTOM", 0, 4)
  glow.sparks = {}
  for i = 1, SPARKS do
    local spark = Layer(glow.beam, STAR, "OVERLAY", 0, 14, 14)
    spark:SetPoint("BOTTOM", (i - 2) * 6, 10)
    spark:SetAlpha(0)
    local delay = (i - 1) * 0.8
    local rise = spark:CreateAnimationGroup()
    rise:SetLooping("REPEAT")
    local up = rise:CreateAnimation("Translation")
    up:SetOffset((2 - i) * 5, BEAM_H * 0.75)
    up:SetDuration(2.4)
    up:SetStartDelay(delay)
    local show = rise:CreateAnimation("Alpha")
    show:SetFromAlpha(0)
    show:SetToAlpha(1)
    show:SetDuration(0.4)
    show:SetStartDelay(delay)
    local hide = rise:CreateAnimation("Alpha")
    hide:SetFromAlpha(1)
    hide:SetToAlpha(0)
    hide:SetDuration(1.2)
    hide:SetStartDelay(delay + 1.2)
    spark.rise = rise
    glow.sparks[i] = spark
  end

  -- In reach: the beam breathes.
  glow.breath = glow.beam:CreateAnimationGroup()
  glow.breath:SetLooping("BOUNCE")
  local fade = glow.breath:CreateAnimation("Alpha")
  fade:SetFromAlpha(1)
  fade:SetToAlpha(0.6)
  fade:SetDuration(0.8)
  fade:SetSmoothing("IN_OUT")

  glow:Hide()

  driver = CreateFrame("Frame", nil, UIParent)
  driver:Hide()
  driver:SetScript("OnUpdate", function(_, elapsed)
    since = since + elapsed
    if since >= CHECK_EVERY then
      since = 0
      W:CheckRange()
    end
  end)
end

local function Sparks(on)
  for _, spark in ipairs(glow.sparks) do
    if on then
      if not spark.rise:IsPlaying() then spark.rise:Play() end
    else
      spark.rise:Stop()
    end
  end
end

local function Release()
  if plate then Trace("light off") end
  plate, kind, blocked, inRange, seen = nil, nil, nil, nil, nil
  if glow then
    glow.breath:Stop()
    Sparks(false)
    glow:Hide()
    glow:ClearAllPoints()
    glow:SetParent(UIParent)
    driver:Hide()
  end
end

local function Tint(t, c, a)
  t:SetVertexColor(c[1], c[2], c[3], a or 1)
end

-- The shaft's colour from its foot to its top (a gradient, so it can run from red to orange).
local function Shade(t, lo, hi, a)
  if CreateColor and t.SetGradient then
    t:SetVertexColor(1, 1, 1, 1)
    t:SetGradient("VERTICAL", CreateColor(lo[1], lo[2], lo[3], a), CreateColor(hi[1], hi[2], hi[3], a))
  else
    Tint(t, hi, a)
  end
end

-- Colours: the soft shaft in the object's colour around a golden core. While you can't use it, soft
-- red to orange.
local function Paint()
  if blocked then
    Shade(glow.shaft, LOW_RED, LOW_ORANGE, 0.85)
  else
    local own = COLORS[kind]
    Shade(glow.shaft, own, own, 0.85)
  end
  Tint(glow.core, blocked and LOW_CORE or CORE)
  for _, spark in ipairs(glow.sparks) do Tint(spark, GOLD) end
end

-- The map ping: by the game's name for it, its number, or its file.
function W:Ping()
  local id = SOUNDKIT and SOUNDKIT.MAP_PING or PING
  local ok, played = pcall(PlaySound, id, "Master")
  if ok and played then return end
  if PlaySoundFile then pcall(PlaySoundFile, "Sound\\Interface\\MapPing.ogg", "Master") end
end

-- Far: a faint line. In reach: bright and breathing; the size never changes. One you can't use yet
-- stays soft red to orange, and still.
local function Look(near)
  local lit = near and not blocked
  Trace("%s%s", near and "in reach" or "out of reach", blocked and ", can't use it yet" or "")
  glow.beam:SetAlpha(lit and 1 or 0.35)
  Sparks(not blocked)
  if lit then
    glow.breath:Play()
  else
    glow.breath:Stop()
  end
end

-- A change shows once two checks in a row agree, so standing on the edge of reach doesn't flicker.
function W:CheckRange()
  local now = UnitIsInInteractRange and UnitIsInInteractRange(UNIT) == true
  polls = polls + 1
  if now ~= lastRaw then
    lastRaw = now
    Trace("game says: %s", now and "in reach" or "not in reach")
  end
  if now == inRange then
    seen = nil
    return
  end
  if seen ~= now then
    seen = now
    return
  end
  seen = nil
  inRange = now
  -- In reach the cursor tells whether you can use it; out of reach it can't tell.
  local cursor = now and CursorName()
  local nowBlocked = type(cursor) == "string" and cursor:lower():find("unable", 1, true) ~= nil
  if nowBlocked ~= blocked then
    blocked = nowBlocked
    Paint()
  end
  Look(now)
end

local function Attach(newPlate, newKind, newBlocked)
  if not glow then Build() end
  -- Already lit just like this (another event, same object): nothing changes.
  if newPlate == plate and newKind == kind and newBlocked == blocked and inRange ~= nil then return end
  if newPlate ~= plate then
    glow:SetParent(newPlate)
    glow:SetFrameLevel(math.max(newPlate:GetFrameLevel() - 1, 0))
    glow:ClearAllPoints()
    glow:SetPoint("CENTER", newPlate, "CENTER", 0, DROP)
    plate, inRange, seen = newPlate, nil, nil
  end
  local changed = newKind ~= kind or newBlocked ~= blocked
  if changed or inRange == nil then
    -- The light lands on an object: it pings, unless that object pinged less than worldPingAgain s ago.
    local ping = ns.db.worldSound
    local who = UnitGUID(UNIT)
    if issecret(who) then who = nil end
    local now = GetTime()
    local again = math.max(PING_MIN, ns.db.worldPingAgain or PING_MIN)
    for guid, at in pairs(pinged) do
      if now - at >= again then pinged[guid] = nil end
    end
    if ping and who then
      if pinged[who] then ping = false else pinged[who] = now end
    end
    Trace("light on %s (%s%s)%s", tostring(UnitName(UNIT)), newKind, newBlocked and ", skill too low" or "",
      ping and ": sound" or ns.db.worldSound and ": (pinged a moment ago)" or ": (sound is off)")
    if ping then W:Ping() end
  end
  kind, blocked = newKind, newBlocked
  if changed or not glow:IsShown() then Paint() end
  glow:Show()
  if inRange == nil or changed then
    -- First look: straight to its state.
    inRange = UnitIsInInteractRange and UnitIsInInteractRange(UNIT) == true
    Look(inRange)
  end
  if not driver:IsShown() then
    since = 0
    driver:Show()
  end
end

-- The object the game picked for your Interact key changed (or its nameplate, the quest log, combat).
function W:Evaluate()
  waitingPlate = false
  if not (ns.db and ns.db.world) or InCombatLockdown() then return Release() end
  if not (UnitIsGameObject and UnitIsGameObject(UNIT) == true) then return Release() end
  local name = UnitName(UNIT)
  if type(name) ~= "string" or issecret(name) then return Release() end
  local newKind, newBlocked = W.Kind(name, CursorName(), QuestObjective(name))
  -- The cursor says "unable" for an object that is only too far away as well: it means you can't
  -- use it (skill too low) only once you're in reach.
  newBlocked = newBlocked and UnitIsInInteractRange and UnitIsInInteractRange(UNIT) == true or false
  local newPlate = newKind and C_NamePlate and C_NamePlate.GetNamePlateForUnit(UNIT)
  -- A useful object without its nameplate yet: NAME_PLATE_UNIT_ADDED comes back here when it arrives.
  waitingPlate = newKind ~= nil and not newPlate
  if not newPlate or (newPlate.IsForbidden and newPlate:IsForbidden()) then return Release() end
  Attach(newPlate, newKind, newBlocked)
end

---------------------------------------------------------------------------
-- Mouseover: a useful object under your mouse, however far, gets a mark at the cursor: a soft ring
-- in its colour with a slowly turning star. The game tells what the mouse is over through the world
-- cursor tooltip (WORLD_CURSOR_TOOLTIP_UPDATE); a herb or ore vein shows "Herbalism" / "Mining" there,
-- in red when your skill is too low.
---------------------------------------------------------------------------
local hover
local hoverName
local hoverCheck = 0

-- The kind of object a world cursor tooltip shows, whether you can't use it yet, and its name.
function W.HoverKind(lines)
  local name = lines and lines[1] and lines[1].leftText
  if type(name) ~= "string" or issecret(name) then return nil end
  if QuestObjective(name) then return "quest", false, name end
  for i = 2, #lines do
    local text = lines[i].leftText
    if type(text) == "string" and not issecret(text) then
      local lower = text:lower()
      local k = lower:find("herbalism", 1, true) and "herb" or lower:find("mining", 1, true) and "ore"
      if k then
        local c = lines[i].leftColor
        local red = c and type(c.r) == "number" and c.r > 0.9 and c.g < 0.35 and c.b < 0.35
        return k, red and true or false, name
      end
    end
  end
  local kind = W.Kind(name)
  return kind, false, name
end

local function WorldCursorLines()
  if not (C_TooltipInfo and C_TooltipInfo.GetWorldCursor) then return nil end
  local ok, data = pcall(C_TooltipInfo.GetWorldCursor)
  if not ok or type(data) ~= "table" or type(data.lines) ~= "table" or not data.lines[1] then return nil end
  if Enum and Enum.TooltipDataType and data.type == Enum.TooltipDataType.Unit then return nil end
  return data.lines
end

-- Is the mouse over the object the beam is on? Several objects can share a name (every Scarlet Dart
-- Tuber), so the name alone can't tell: the cursor must also be on the beam's spot on screen.
local OVER_LIT = 80   -- px (UI scale); how close to the lit object the cursor counts as on it
local HOVER_ALPHA = 0.5   -- the mouseover mark stays see-through
local function OverLit(name)
  if not (glow and glow:IsShown() and name and UnitName(UNIT) == name) then return false end
  local ok, x, y = pcall(glow.GetCenter, glow)
  if not ok or issecret(x) or issecret(y) or not x or not y then return false end
  local ui = UIParent:GetEffectiveScale()
  local r = glow:GetEffectiveScale() / ui
  local cx, cy = GetCursorPosition()
  local dx, dy = cx / ui - x * r, cy / ui - y * r
  return dx * dx + dy * dy <= OVER_LIT * OVER_LIT
end

local function HideHover()
  hoverName = nil
  if hover then
    hover.spin:Stop()
    hover:Hide()
  end
end

local function BuildHover()
  hover = CreateFrame("Frame", "RangeForeverWorldHover", UIParent)
  hover:SetSize(64, 64)
  hover:SetFrameStrata("HIGH")
  hover:SetAlpha(HOVER_ALPHA)
  hover.ring = Layer(hover, GLOW, "ARTWORK", 0, 64, 64)
  hover.ring:SetPoint("CENTER")
  hover.star = Layer(hover, STAR, "OVERLAY", 0, 46, 46)
  hover.star:SetPoint("CENTER")
  hover.spin = hover.star:CreateAnimationGroup()
  hover.spin:SetLooping("REPEAT")
  local turn = hover.spin:CreateAnimation("Rotation")
  turn:SetDegrees(-360)
  turn:SetDuration(4)
  hover:Hide()
  -- Follows the cursor; every quarter second makes sure the mouse is still on that object.
  local lastX, lastY
  hover:SetScript("OnUpdate", function(self, elapsed)
    local x, y = GetCursorPosition()
    if x ~= lastX or y ~= lastY then
      lastX, lastY = x, y
      local s = UIParent:GetEffectiveScale()
      self:ClearAllPoints()
      self:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x / s, y / s)
    end
    hoverCheck = hoverCheck + elapsed
    if hoverCheck >= 0.25 then
      hoverCheck = 0
      local lines = WorldCursorLines()
      if not lines or lines[1].leftText ~= hoverName or OverLit(hoverName) then HideHover() end
    end
  end)
end

W.HideHover = HideHover

function W:Hover()
  if not (ns.db and ns.db.world) or InCombatLockdown() then return HideHover() end
  local lines = WorldCursorLines()
  if lines and hoverName and lines[1].leftText == hoverName and hover:IsShown() then return end
  local hoverKind, hoverBlocked, name = W.HoverKind(lines)
  -- Nothing useful, or the mouse is on the object the beam is already on.
  if not hoverKind or OverLit(name) then return HideHover() end
  if not hover then BuildHover() end
  local c = hoverBlocked and LOW_RED or COLORS[hoverKind]
  Tint(hover.ring, c, 0.9)
  Tint(hover.star, hoverBlocked and LOW_ORANGE or c)
  hoverName, hoverCheck = name, 0
  hover:Show()
  if not hover.spin:IsPlaying() then hover.spin:Play() end
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------
local events = CreateFrame("Frame")
for _, ev in ipairs({ "PLAYER_SOFT_INTERACT_CHANGED", "NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED",
  "QUEST_LOG_UPDATE", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_LOGOUT",
  "WORLD_CURSOR_TOOLTIP_UPDATE" }) do
  pcall(events.RegisterEvent, events, ev)
end
-- The quest log changes in bursts (looting, every objective tick): one look after the burst.
local questLookSoon = false
local function QuestLook()
  questLookSoon = false
  if plate or (UnitIsGameObject and UnitIsGameObject(UNIT) == true) then W:Evaluate() end
end

events:SetScript("OnEvent", function(_, event, unit)
  if event == "PLAYER_LOGOUT" then
    if ns.db then W:Restore() end
  elseif event == "WORLD_CURSOR_TOOLTIP_UPDATE" then
    W:Hover()
  elseif event == "QUEST_LOG_UPDATE" then
    objectivesDirty = true
    if not questLookSoon then
      questLookSoon = true
      C_Timer.After(0.5, QuestLook)
    end
  elseif event == "NAME_PLATE_UNIT_ADDED" then
    -- Every unit's nameplate comes here: only the one the glow waits for matters.
    if waitingPlate then W:Evaluate() end
  elseif event == "NAME_PLATE_UNIT_REMOVED" then
    if plate and C_NamePlate.GetNamePlateForUnit(unit) == plate then Release() end
  elseif event == "PLAYER_REGEN_ENABLED" and pending then
    W:Apply()
  else
    if event == "PLAYER_REGEN_DISABLED" then HideHover() end
    W:Evaluate()
  end
end)

---------------------------------------------------------------------------
-- /rf worlddebug
---------------------------------------------------------------------------
local function Show(v)
  if issecret(v) then return "secret" end
  return tostring(v)
end

function W:Debug()
  trace = not trace
  ns.Print("world: " .. (ns.db.world and "on" or "off") .. (pending and " (waiting for combat to end)" or "")
    .. "; sound " .. (ns.db.worldSound and "on" or "off") .. "; live trace " .. (trace and "on (type /rf worlddebug again to stop)" or "off"))
  local values = {}
  for name in pairs(WANT) do values[#values + 1] = name .. "=" .. Show(GetCVar(name)) end
  table.sort(values)
  print("  " .. table.concat(values, ", "))
  local lines = WorldCursorLines()
  if lines then
    local hk, hb, hn = W.HoverKind(lines)
    print("  mouse over: " .. Show(hn) .. ", kind: " .. Show(hk) .. (hb and " (can't use yet)" or "")
      .. ", marked: " .. Show(hover and hover:IsShown()))
  end
  local isObject = UnitIsGameObject and UnitIsGameObject(UNIT)
  if isObject ~= true then
    print("  no object picked right now.")
    return
  end
  local name = UnitName(UNIT)
  local cursor = CursorName()
  local objective = type(name) == "string" and not issecret(name) and QuestObjective(name) or nil
  print("  object: " .. Show(name) .. ", cursor: " .. Show(cursor) .. ", objective: " .. Show(objective))
  local k, b = W.Kind(name, cursor, objective)
  print("  kind: " .. Show(k) .. (b and " (can't use yet)" or "") .. ", nameplate: "
    .. Show(C_NamePlate and C_NamePlate.GetNamePlateForUnit(UNIT) ~= nil)
    .. ", in reach: " .. Show(UnitIsInInteractRange and UnitIsInInteractRange(UNIT))
    .. ", lit: " .. Show(glow and glow:IsShown()))
  print("  range checks run: " .. polls .. ", checking now: " .. Show(driver and driver:IsVisible())
    .. ", shown as: " .. (inRange == nil and "-" or inRange and "in reach" or "out of reach"))
end
