-- Ordered science packs. Keep each technology's ingredient tables independent
-- so a change made by another mod cannot leak into a different research unit.
local M = {seconds = {fast = 30, medium = 45, standard = 60}}
local core = {"automation", "logistic", "chemical"}
local military = {"automation", "logistic", "military", "chemical"}
local function extend(base, ...)
  local packs = {table.unpack(base)}
  for _, name in ipairs({...}) do packs[#packs+1] = name end
  return packs
end
local industry = extend(core, "production", "utility", "space")
local optical = "vitrea-optical"
local vitrea = extend(core, "space", optical)
local sets = {
  starter = extend(core, "space"),
  military = extend(military, "space"),
  optical = vitrea,
  defence = extend(military, "space", optical),
  advanced = extend(industry, optical),
  advanced_defence = extend(military, "production", "utility", "space", optical),
  energy = extend(industry, optical, "metallurgic", "electromagnetic"),
  cryogenic = extend(industry, "metallurgic", "agricultural", "electromagnetic", "cryogenic", optical),
  precision_fibre = extend(vitrea, "production", "utility", "metallurgic"),
  pure_fibre = extend(vitrea, "production", "utility", "military", "metallurgic", "agricultural",
                      "electromagnetic", "cryogenic"),
  photovoltaics = extend(core, "utility", "space", optical),
  storage = extend(core, "production", "utility", "metallurgic", "electromagnetic", "space", optical),
  circuitry = extend(core, "production", "space", optical),
  reinforcement = extend(core, "military", "space", optical)
}

for key, list in pairs(sets) do
  local seen = {}
  for _, pack in ipairs(list) do
    assert(not seen[pack], "Duplicate science pack in "..key..": "..pack)
    seen[pack] = true
  end
end

function M.unit(cost, group, pace)
  local time = assert(M.seconds[pace or "standard"], "Unknown Vitrea research speed")
  assert(time > 0 and time % 1 == 0, "Invalid Vitrea research time")
  local unit = {ingredients = {}, time = time}
  if type(cost) == "number" then
    assert(cost > 0 and cost % 1 == 0, "Expected a positive science pack count")
    unit.count = cost
  else
    assert(type(cost) == "string" and cost ~= "", "Missing research cost formula")
    unit.count_formula = cost
  end
  local list = assert(sets[group], "Unknown science pack set: "..tostring(group))
  for i, pack in ipairs(list) do unit.ingredients[i] = {pack.."-science-pack", 1} end
  return unit
end
return M
