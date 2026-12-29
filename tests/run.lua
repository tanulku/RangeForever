-- Range Forever tests for the parts that run outside the game. From the RangeForever root: lua tests/run.lua

local function Load(file, ns)
  return assert(loadfile(file))("RangeForever", ns)
end

local failed = 0
local function Test(name, fn)
  local ok, err = pcall(fn)
  print((ok and "ok   " or "FAIL ") .. name .. (ok and "" or ("\n     " .. tostring(err))))
  if not ok then failed = failed + 1 end
end

local function Eq(got, want, what)
  if got ~= want then error(string.format("%s: got %s, want %s", what, tostring(got), tostring(want)), 2) end
end

---------------------------------------------------------------------------
-- Estimator
---------------------------------------------------------------------------
local Estimator = Load("Estimator.lua", {})

Test("crossings recorded before a target point is placed are dropped when the target moves", function()
  local e = Estimator.new()
  e:update(0.0, 0.1, 0, 10, 0, 0, 0, true, 0)
  e:update(0.1, 0.1, 10, 15, 0, 0, 0, true, 0)
  Eq(e.tx, nil, "target point")
  Eq(e.fixes and #e.fixes, 1, "fixes while standing")
  e:update(0.2, 0.1, 10, 15, 3, 0, 0, false, 0)
  Eq(e.fixes, nil, "fixes after the target moved")
end)

---------------------------------------------------------------------------
-- Range:Measure, with the game API stubbed
---------------------------------------------------------------------------
local SPELLS = {
  [1] = { name = "Short Shot", minRange = 5, maxRange = 30 },
  [2] = { name = "Long Shot", minRange = 8, maxRange = 35 },
  [3] = { name = "Bolt", minRange = 0, maxRange = 20 },
}
local inRange = {}

wipe = function(t) for k in pairs(t) do t[k] = nil end return t end
GetTime = function() return 0 end
UnitRace = function() return "Human", "Human" end
UnitCanAttack = function() return true end
InCombatLockdown = function() return false end
CheckInteractDistance = function() return nil end
Enum = { SpellBookSpellBank = { Player = 0 }, SpellBookItemType = { Spell = 1 } }
C_SpellBook = {
  GetNumSpellBookSkillLines = function() return 1 end,
  GetSpellBookSkillLineInfo = function() return { itemIndexOffset = 0, numSpellBookItems = #SPELLS } end,
  GetSpellBookItemInfo = function(i) return { itemType = 1, spellID = i } end,
}
C_Spell = {
  GetSpellInfo = function(id) return SPELLS[id] end,
  IsSpellHarmful = function() return true end,
  IsSpellHelpful = function() return false end,
  IsAutoRepeatSpell = function() return false end,
  IsSpellInRange = function(id) return inRange[id] end,
}

local ns = { HARM_ITEMS = {}, FRIEND_ITEMS = {} }
Load("Range.lua", ns)
ns.Range:Build()

Test("the dead zone is bounded by the smallest minimum range among the shots that say out", function()
  inRange = { [1] = false, [2] = false, [3] = true }
  local lo, hi, state = ns.Range:Measure("target")
  Eq(lo, 0, "lo")
  Eq(hi, 20, "hi")
  Eq(state, "dead", "state")
  Eq(ns.Range.deadMin, 5, "deadMin")
end)

Test("no dead zone clears deadMin", function()
  inRange = { [1] = true, [2] = true, [3] = true }
  local _, _, state = ns.Range:Measure("target")
  Eq(state, "use", "state")
  Eq(ns.Range.deadMin, nil, "deadMin")
end)

Test("friendly targets ignore inapplicable items returning nil and fall back to working items or interact", function()
  local itemAnswers = {}
  local itemCalls = 0
  local interactAnswers = {}
  C_Item = {
    IsItemDataCachedByID = function() return true end,
    RequestLoadItemDataByID = function() end,
    IsItemInRange = function(id)
      itemCalls = itemCalls + 1
      return itemAnswers[id]
    end,
  }
  CheckInteractDistance = function(_, index) return interactAnswers[index] end
  UnitCanAttack = function() return false end

  local fns = {
    HARM_ITEMS = {},
    FRIEND_ITEMS = {
      { 5, 1970, 8149 },
      { 15, 1251, 2581 },
      { 25, 13289 },
      { 100, 5418 },
    },
  }
  Load("Range.lua", fns)
  fns.Range:Build()

  itemAnswers = { [1970] = nil, [8149] = nil, [1251] = nil, [2581] = true, [13289] = nil, [5418] = nil }
  interactAnswers = { [3] = false, [4] = true }
  local lo, hi = fns.Range:Measure("target")
  Eq(lo, 8, "lo from interact 3, not poisoned by nil items")
  Eq(hi, 15, "hi from fallback working item 2581")

  itemCalls = 0
  itemAnswers[8149] = false
  lo, hi = fns.Range:Measure("target")
  Eq(lo, 8, "lo still 8")
  Eq(hi, 15, "hi still 15")
  local callsAfterPromote = itemCalls
  itemCalls = 0
  fns.Range:Measure("target")
  Eq(itemCalls < callsAfterPromote, true, "working items promoted to front")

  itemAnswers = {}
  interactAnswers = { [3] = false, [4] = false }
  lo, hi = fns.Range:Measure("target")
  Eq(lo, 28, "lo from interact 4 only")
  Eq(hi, nil, "hi nil beyond 28 yd")

  UnitCanAttack = function() return true end
  CheckInteractDistance = function() return nil end
end)

Test("pet spells do not clamp friendly non-pet targets, but still measure your own pet", function()
  local petSpells = {
    [2641] = { name = "Dismiss Pet", minRange = 0, maxRange = 10 },
    [136] = { name = "Mend Pet", minRange = 0, maxRange = 20 },
  }
  local petList = { 2641, 136 }
  local origSB, origSpell, origAttack, origInteract = C_SpellBook, C_Spell, UnitCanAttack, CheckInteractDistance
  C_SpellBook = {
    GetNumSpellBookSkillLines = function() return 1 end,
    GetSpellBookSkillLineInfo = function() return { itemIndexOffset = 0, numSpellBookItems = #petList } end,
    GetSpellBookItemInfo = function(i) return { itemType = 1, spellID = petList[i] } end,
  }
  C_Spell = {
    GetSpellInfo = function(id) return petSpells[id] end,
    IsSpellHarmful = function() return false end,
    IsSpellHelpful = function() return true end,
    IsAutoRepeatSpell = function() return false end,
    IsSpellInRange = function() return true end,
  }
  UnitCanAttack = function() return false end
  CheckInteractDistance = function(_, idx) return idx == 4 end
  local targetIsPet = false
  UnitIsUnit = function(_, other) return other == "pet" and targetIsPet end
  UnitInRange = function() return true, true end

  local pns = { HARM_ITEMS = {}, FRIEND_ITEMS = {} }
  Load("Range.lua", pns)
  pns.Range:Build()

  local lo, hi, state = pns.Range:Measure("target")
  Eq(lo, 8, "friendly non-pet lo")
  Eq(hi, 28, "friendly non-pet hi not clamped by Dismiss Pet")
  Eq(state, "none", "pet spells don't colour non-pet friendly target green")

  targetIsPet = true
  lo, hi, state = pns.Range:Measure("target")
  Eq(lo, 8, "pet lo")
  Eq(hi, 10, "pet hi from Dismiss Pet")
  Eq(state, "use", "pet state")

  targetIsPet = false
  InCombatLockdown = function() return true end
  lo, hi = pns.Range:Measure("target")
  Eq(lo, 0, "combat friendly lo")
  Eq(hi, 40, "combat friendly hi from UnitInRange")
  InCombatLockdown = function() return false end

  C_SpellBook, C_Spell, UnitCanAttack, CheckInteractDistance = origSB, origSpell, origAttack, origInteract
  UnitIsUnit, UnitInRange = nil, nil
end)

if failed > 0 then
  print(failed .. " failed")
  os.exit(1)
end
print("all passed")
