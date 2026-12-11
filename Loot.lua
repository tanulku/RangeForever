-- RangeForever - Fast loot (Extra tab): takes everything from a corpse the moment it opens.
-- Hold the auto loot key (Shift by default) to see the loot window instead.

local ADDON, ns = ...

local last = 0

local f = CreateFrame("Frame")
f:RegisterEvent("LOOT_READY")
f:SetScript("OnEvent", function()
  if not (ns.db and ns.db.fastLoot) or IsModifiedClick("AUTOLOOTTOGGLE") then return end
  -- LOOT_READY can fire twice for one corpse.
  local now = GetTime()
  if now - last < 0.3 then return end
  last = now
  for i = GetNumLootItems(), 1, -1 do LootSlot(i) end
end)
