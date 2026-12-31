-- Combat values shared by prototype definitions, script effects and tooltips.
-- Prism branches advance independently. Each array starts with the base
-- turret and then gives the values after the two levels of that branch.
local M = {
  prism = {
    radius = {2, 3, 4},              -- tiles
    duration = {18, 30, 36},         -- ticks of blindness
    cooldown = {180, 120, 90},       -- ticks between shots
    range = 36, damage = 60,
    energy_mj = 3, buffer_mj = 3.1, input_mw = 2.4, drain_kw = 50
  },
  shotgun = {range = 12, cooldown = 90, pellets = 18, spread = 2.5},
  damage = {
    ["vitrea-round-sabot"] = {10, 5},
    ["vitrea-round-lance"] = {14, 8, 4, 2},
    ["vitrea-pellet-sabot"] = {12, 6, pellet = true},
    ["vitrea-pellet-lance"] = {14, 8, 4, 2, pellet = true}
  },
  laser_saving = .25,              -- asymptotic fraction of the native shot cost
  fade_tiles = 2
}

local prism, shotgun = M.prism, M.shotgun
local function positive(n) return type(n) == "number" and n > 0 and n < math.huge end
local function ticks(n) return positive(n) and n % 1 == 0 end
for _, series in ipairs{prism.radius, prism.duration, prism.cooldown} do
  assert(#series == 3, "Prism turret needs base stats and two upgrade levels")
end
for i = 1, 3 do
  assert(positive(prism.radius[i]) and ticks(prism.duration[i]) and ticks(prism.cooldown[i]),
    "Invalid prism turret radius or timing")
  if i > 1 then
    assert(prism.radius[i] > prism.radius[i-1] and prism.duration[i] > prism.duration[i-1]
      and prism.cooldown[i] < prism.cooldown[i-1], "Prism upgrades must improve their stat")
  end
end
assert(prism.duration[3] < prism.cooldown[3], "A prism flash must end before the next shot")
assert(positive(prism.range) and positive(prism.damage) and positive(prism.energy_mj)
  and prism.buffer_mj >= prism.energy_mj and prism.drain_kw >= 0
  and prism.input_mw > prism.drain_kw / 1000, "Invalid prism turret damage, range or energy")
assert(positive(shotgun.range) and ticks(shotgun.cooldown) and ticks(shotgun.pellets)
  and positive(shotgun.spread), "Invalid shotgun turret or shell settings")
assert(positive(M.fade_tiles) and positive(M.laser_saving) and M.laser_saving < 1,
  "Invalid tracer length or laser energy saving")
for name, hits in pairs(M.damage) do
  local count = name:find("sabot") and 2 or 4
  assert(#hits == count, "Invalid piercing hit count for "..name)
  for i = 1, count do assert(positive(hits[i]), "Invalid hit damage for "..name) end
end

-- Factorio adds gun-speed bonuses, so each upgrade grants only the change
-- in the rate relative to the original turret.
function M.speed_bonus(level)
  local interval = prism.cooldown
  return interval[1] / interval[level+1] - interval[1] / interval[level]
end

function M.seconds(ticks)
  local whole, digits = string.format("%.3f", ticks / 60):match("^(%d+)%.(%d+)$")
  digits = digits:gsub("0+$", "")
  if digits == "" then return whole end
  return {"vitrea-prism.decimal", whole, digits}
end

-- Base laser costs come from the final prototype, including other mods.
function M.laser_cost(base, level)
  return base * (1 - M.laser_saving) + base / (level + 1 / M.laser_saving)
end
return M
