-- RangeForever - Target distance display
-- A whole-yard number above your character that counts up and down as the distance changes.
-- Ten times a second the range checks give a bracket [lo, hi]; the estimator (Estimator.lua)
-- turns the stream of brackets, your speed, the target's speed and your position into a distance,
-- and the number glides to it every frame. Coloured from the game's own range answers: blue in
-- melee range, red in your shots' dead zone, green where your normal shots reach, gold where
-- only your longest shot (Sniper Shot) reaches, grey beyond, white when the game hides spell
-- ranges. The ready icon on its left is the first of your 6 slots (Priority.lua) whose spell
-- you can use on the target right now. Size, colours, glow, "yd", the icon and when it
-- shows follow the settings (Options.lua).

local _, ns = ...

local D = {}
ns.Display = D

local TICK = 0.1
local GLIDE = 14   -- 1/s; how fast the shown number catches up with the estimate
local GLOW_ALPHA = 0.2    -- strength of the coloured glow behind the number
local SIZE, LONG_SIZE = 24, 30   -- number size; bigger in gold so the longest-shot band pops
local LONG_GLOW, HALO_GLOW = 0.9, 0.45   -- gold only: strength of the glow and the wide outer halo
local GUESS_WIDTH = 10   -- yd; before the first crossing, a bracket this narrow shows its middle
local MEMORY_TTL = 60    -- s; how long the estimate of a target you switched away from is kept
local TRUST = 1          -- yd; how far a remembered estimate may sit outside the live bracket
local COLORS = {
  melee = { 0.30, 0.60, 1.00 },   -- blue: a melee attack reaches
  dead = { 1.00, 0.27, 0.20 },    -- red: inside your shots' minimum range
  use = { 0.30, 1.00, 0.35 },     -- green: your normal shots reach
  long = { 1.00, 0.70, 0.00 },    -- gold: only your longest shot (Sniper Shot) reaches
  far = { 0.60, 0.60, 0.60 },     -- grey: nothing reaches
  none = { 1.00, 1.00, 1.00 },    -- white: the game hides spell ranges
}

local DEFAULT_FONT = "Fonts\\FRIZQT__.TTF"

local issecret = issecretvalue or function() return false end
local est = ns.Estimator.new()
local frame

local FONT = "Interface\\AddOns\\RangeForever\\Media\\fonts\\ExpresswayFree.ttf"
local function Font()
  return FONT
end

local function SetFace(fs, size, flags)
  fs:SetFont(Font(), size, flags)
  if not fs:GetFont() then fs:SetFont(DEFAULT_FONT, size, flags) end
end

local function ApplyFonts()
  if not frame then return end
  SetFace(frame.text, frame.long and LONG_SIZE or SIZE, frame.long and "THICKOUTLINE" or "OUTLINE")
  SetFace(frame.unit, 14, "OUTLINE")
end
local clock, acc = 0, 0
local goal, shown, plus, noData = nil, nil, false, true
local shownColor, shownGlow

-- Recent targets' estimates by GUID, so switching back resumes the count (see Recall).
local memory = {}
local currentGUID, validating

local function TargetGUID()
  local g = UnitGUID("target")
  if g == nil or issecret(g) then return nil end
  return g
end

local function Remember()
  if currentGUID and est.b then memory[currentGUID] = { est = est, at = clock } end
end

-- The remembered estimator for a target, made safe to resume: the target may have stopped,
-- turned or moved while you looked elsewhere, so its motion and old bracket are dropped and the
-- distance is checked against the live bracket on the next tick (validating).
local function Recall(guid)
  local now = GetTime()
  for g, m in pairs(memory) do
    if now - m.at > MEMORY_TTL then memory[g] = nil end
  end
  local m = guid and memory[guid]
  if not m then return ns.Estimator.new(), false end
  memory[guid] = nil
  local e = m.est
  e.bRate, e.aRate, e.moving, e.guessed = 0, 0, nil, nil
  e.px, e.vx, e.vy = nil, nil, nil
  e.lo, e.hi = nil, nil
  return e, true
end

-- Cooldowns. The game can hide them from addons in combat; then the addon's own record is used:
-- when you last cast the spell (castAt) and how long its cooldown was when it could be read
-- (cdLen), or the spell's base cooldown.
local castAt, cdLen = {}, {}

-- Spell names by ID (they never change), so the cooldown check doesn't look them up every tick.
local names = {}
local function SpellName(id)
  local name = names[id]
  if name then return name end
  name = C_Spell.GetSpellName and C_Spell.GetSpellName(id)
  if name == nil or issecret(name) then
    local info = C_Spell.GetSpellInfo(id)
    name = info and info.name
  end
  if name == nil or issecret(name) then return nil end
  names[id] = name
  return name
end

-- Off cooldown? The global cooldown (1.5 s or less) doesn't count.
local function Ready(id)
  local name = SpellName(id)
  local c = C_Spell.GetSpellCooldown and C_Spell.GetSpellCooldown(id)
  local start, duration = c and c.startTime, c and c.duration
  if start ~= nil and duration ~= nil and not issecret(start) and not issecret(duration) then
    if start == 0 or duration <= 1.5 then return true end
    if name then cdLen[name] = duration end
    return start + duration - GetTime() <= 0
  end
  -- Hidden: work it out from your last cast of the spell.
  local t = name and castAt[name]
  if not t then return true end
  local len = cdLen[name]
  if not len and GetSpellBaseCooldown then
    local ms = GetSpellBaseCooldown(id)
    if ms and not issecret(ms) then len = ms / 1000 end
  end
  if not len or len <= 1.5 then return true end
  return GetTime() - t >= len
end

local casts = CreateFrame("Frame")
pcall(casts.RegisterUnitEvent, casts, "UNIT_SPELLCAST_SUCCEEDED", "player")
casts:SetScript("OnEvent", function(_, _, _, _, spellID)
  if spellID == nil or issecret(spellID) then return end
  local name = SpellName(spellID)
  if name then castAt[name] = GetTime() end
end)

local function Speed(unit)
  local v = GetUnitSpeed(unit)
  if v == nil or issecret(v) then return nil end
  return v
end

-- Your position where the game gives it (open world); nil in instances.
local function Position()
  local y, x = UnitPosition("player")
  if not y or issecret(y) or issecret(x) then return nil end
  return x, y
end

local function Tick(dt)
  -- Real time, so a remembered or paused estimate ages while the counter is hidden.
  clock = GetTime()
  local lo, hi, state = ns.Range:Measure("target")
  local pickId = ns.db.icon ~= "off" and ns.Priority:Pick(Ready, state, UnitCanAttack("player", "target"))
  if not pickId then
    frame.icon:Hide()
  else
    if pickId ~= frame.icon.spellId then
      frame.icon.spellId = pickId
      frame.icon:SetTexture(C_Spell.GetSpellTexture(pickId))
    end
    frame.icon:Show()
  end
  local ps = Speed("player")
  if ps == nil and IsPlayerMoving then
    -- Speeds are hidden in instances: moving or not is enough to start and stop the estimate.
    local m = IsPlayerMoving()
    if not issecret(m) then ps = m and ns.Estimator.RUN or 0 end
  end
  local ts = Speed("target")
  -- Combined speed; unknown unless both are known or only you move.
  local sp = ps and ts and ps + ts or ps and ps > 0.05 and ps or nil
  local px, py = Position()
  if validating and (hi or lo > 0) then
    validating = false
    -- A standing target placed by position: its distance from where you are now.
    local b = est.b
    if est.tx and px then
      b = math.max(0, math.sqrt((px - est.tx) ^ 2 + (py - est.ty) ^ 2) - ns.Estimator.REACH)
    end
    if not b or b < lo - TRUST or (hi and b > hi + TRUST) then
      est = ns.Estimator.new()
    else
      est.b = b
    end
  end
  est:update(clock, dt, lo, hi, sp, px, py, not ts or ts < 0.1, ps)

  noData = not hi and lo == 0
  if noData then
    goal, shown = nil, nil
  elseif est.b then
    goal, plus = est:valueB(lo, hi), false
  elseif hi and hi - lo <= GUESS_WIDTH then
    -- No crossing yet, but the bracket is narrow: its middle is close enough.
    goal, plus = (lo + hi) / 2, false
  else
    -- No crossing yet in a wide bracket (Forever has no checks between ~50 and 100 yd): the
    -- middle would be a made-up number, so show the lower bound until an edge is crossed.
    goal, plus = lo, true
  end
  -- In the dead zone the number stays under your shots' minimum range, so it never reads "8"
  -- in red while some checks already call it 8 yards.
  if state == "dead" and goal and ns.Range.deadMin and goal >= ns.Range.deadMin then
    goal = ns.Range.deadMin - 0.05
  end
  local c = ns.db.colors and COLORS[state] or COLORS.none
  if c ~= shownColor then
    shownColor = c
    frame.text:SetTextColor(c[1], c[2], c[3])
    frame.unit:SetTextColor(c[1], c[2], c[3])
    frame.glow:SetVertexColor(c[1], c[2], c[3])
  end
  local long = ns.db.colors and state == "long" and not noData
  -- No glow while the game hides ranges (white) or there is no reading; gold always glows.
  local glow = long or ns.db.glow and state ~= "none" and not noData
  if glow ~= shownGlow then
    shownGlow = glow
    frame.glow:SetShown(glow)
  end
  if long ~= frame.long then
    frame.long = long
    SetFace(frame.text, long and LONG_SIZE or SIZE, long and "THICKOUTLINE" or "OUTLINE")
    frame.glow:SetSize(long and 130 or 90, long and 70 or 50)
    frame.glow:SetAlpha(long and LONG_GLOW or GLOW_ALPHA)
    frame.halo:SetShown(long)
  end
end

local shownText, shownWhole, shownPlus

local function Draw(elapsed)
  if noData or not goal then
    if shownText ~= "?" then
      shownText = "?"
      shownWhole = nil
      frame.text:SetText("?")
    end
    frame.unit:Hide()
    return
  end
  shown = shown and shown + (goal - shown) * math.min(1, elapsed * GLIDE) or goal
  if math.abs(goal - shown) < 0.01 then shown = goal end
  -- Two digits at most; "+" when only a lower bound is known.
  local whole = math.min(99, math.floor(shown))
  if whole ~= shownWhole or plus ~= shownPlus then
    shownWhole, shownPlus, shownText = whole, plus, nil
    frame.text:SetText(whole >= 99 and "99+" or whole .. (plus and "+" or ""))
    frame.unit:SetShown(ns.db.showYd)
  end
end

local function Build()
  frame = CreateFrame("Frame", "RangeForeverDisplay", UIParent)
  frame:SetSize(160, 28)
  frame:SetFrameStrata("MEDIUM")
  -- On the movable anchor (Core.lua): above your character unless you dragged it.
  frame:SetPoint("CENTER", ns.anchor, "CENTER")
  frame.text = frame:CreateFontString(nil, "OVERLAY")
  -- Expressway Free, with a thin outline and a soft drop shadow.
  frame.text:SetShadowColor(0, 0, 0, 0.9)
  frame.text:SetShadowOffset(1, -1)
  frame.text:SetPoint("CENTER")

  -- "yd" in a smaller size, on the number's baseline.
  frame.unit = frame:CreateFontString(nil, "OVERLAY")
  ApplyFonts()
  frame.unit:SetShadowColor(0, 0, 0, 0.9)
  frame.unit:SetShadowOffset(1, -1)
  frame.unit:SetPoint("BOTTOMLEFT", frame.text, "BOTTOMRIGHT", 3, 2)
  frame.unit:SetText("yd")
  frame.unit:Hide()

  -- Soft glow behind the number, tinted with its colour.
  frame.glow = frame:CreateTexture(nil, "BACKGROUND")
  frame.glow:SetTexture("Interface\\AddOns\\RangeForever\\Media\\glow")
  frame.glow:SetBlendMode("ADD")
  frame.glow:SetSize(90, 50)
  frame.glow:SetPoint("CENTER", frame.text, "CENTER")
  frame.glow:SetAlpha(GLOW_ALPHA)

  -- A wide gold halo around the glow, shown only in the longest-shot band.
  frame.halo = frame:CreateTexture(nil, "BACKGROUND", nil, -1)
  frame.halo:SetTexture("Interface\\AddOns\\RangeForever\\Media\\glow")
  frame.halo:SetBlendMode("ADD")
  frame.halo:SetSize(220, 110)
  frame.halo:SetPoint("CENTER", frame.text, "CENTER")
  frame.halo:SetVertexColor(COLORS.long[1], COLORS.long[2], COLORS.long[3])
  frame.halo:SetAlpha(HALO_GLOW)
  frame.halo:Hide()

  -- Your longest attack's icon (Sniper Shot), shown only while it reaches the target and is off
  -- cooldown: ready to fire.
  frame.icon = frame:CreateTexture(nil, "OVERLAY")
  frame.icon:SetSize(26, 26)
  frame.icon:SetPoint("RIGHT", frame.text, "LEFT", -8, 0)
  frame.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  frame.icon:Hide()

  frame:SetScript("OnUpdate", function(_, elapsed)
    acc = acc + elapsed
    if acc >= TICK then
      Tick(acc)
      acc = 0
    end
    Draw(elapsed)
  end)
  frame:Hide()
end

-- Shown for a target that isn't you, if the settings allow it (friendly targets, combat only).
local function Wanted()
  if not UnitExists("target") or UnitIsUnit("target", "player") then return false end
  if not ns.db.friendly and not UnitCanAttack("player", "target") then return false end
  if ns.db.combatOnly and not (InCombatLockdown() or UnitAffectingCombat("player")) then return false end
  return true
end

-- Shows or hides the counter (combat start / end, settings). Coming back, the estimate resumes
-- like a target you switch back to: its motion is dropped and it is checked against the live bracket.
function D:UpdateVisibility()
  if not frame then Build() end
  local show = Wanted()
  if show and not frame:IsShown() then
    self:Refresh()
  elseif not show then
    frame:Hide()
  end
end

-- Settings that change the look: size and the parts that are switched off.
function D:ApplySettings()
  if not frame then Build() end
  frame:SetScale(ns.db.scale)
  frame.unit:SetShown(ns.db.showYd and frame.text:GetText() ~= "?")
  self:UpdateVisibility()
end

function D:Refresh()
  if not frame then Build() end
  -- Keep the old target's estimate; resume the new one's if it was seen recently, otherwise
  -- start from nothing (no glide from the old target's distance).
  Remember()
  currentGUID = TargetGUID()
  est, validating = Recall(currentGUID)
  goal, shown, noData, acc = nil, nil, true, 0
  local show = Wanted()
  frame:SetShown(show)
  if show then
    Tick(0)
    Draw(1)
  end
end
