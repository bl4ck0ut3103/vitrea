-- Vitrea · production and research for Space Age 2.1
local sounds = require("__base__.prototypes.item_sounds")
local function icon(key) return "__vitrea__/icons/" .. key .. ".png" end
local badge = require("prototypes.recipe-icons")
local with_portrait = require("prototypes.technology-art")
local glassworking = "vitrea-glassworking"
local optical = "vitrea-optical-science-pack"
local processes = "vitrea-processes"
local devices = "vitrea-devices"
local home = {{property = "vitrea", min = 1, max = 1}}

data:extend({
  {type = "recipe-category", name = glassworking},
  {type = "item-subgroup", name = processes, group = "intermediate-products", order = "r[vitrea]"},
  {type = "item-subgroup", name = devices, group = "production", order = "p[vitrea]"}
})

local function item(key, subgroup, order, stack, weight, sound, placeable, imported)
  local name = "vitrea-" .. key
  data:extend({{
    type = "item", name = name, icon = icon(key), icon_size = 64,
    subgroup = subgroup, order = order, stack_size = stack, weight = weight * kg,
    inventory_move_sound = sounds[sound .. "_inventory_move"],
    pick_sound = sounds[sound .. "_inventory_pickup"],
    drop_sound = sounds[sound .. "_inventory_move"],
    place_result = placeable and name or nil,
    default_import_location = imported and "vitrea" or nil
  }})
end

item("prismatic-sand", processes, "a", 100, 2, "resource", false, true)
item("quartz-sand", processes, "b", 100, 1, "resource")
item("seed-crystal", processes, "c", 100, 2, "brick", false, true)
item("glass", processes, "d", 100, 2, "brick")
item("prism-core", processes, "e", 100, 4, "metal_small", false, true)
item("calibrated-vial", processes, "f", 200, 0.5, "science")
item("optical-science-pack", "science-pack", "k[vitrea]", 200, 1, "science", false, true)
data.raw.item[optical].color_hint = {text = "O"}
item("glassworks", devices, "a", 10, 200, "mechanical", true, true)
item("light-collector", devices, "b", 20, 50, "mechanical", true, true)
item("light-guide", devices, "b-a", 100, 2, "metal_small", true, true)
item("light-bridge", devices, "b-b", 50, 10, "metal_small", true, true)
item("mirror", processes, "c-mirror", 50, 10, "metal_small", false, true)
item("beam-splitter", devices, "d", 50, 10, "metal_small", true, true)
item("concentrator-solar-panel", "energy", "d[solar-panel]-b[vitrea]", 50, 40, "electric_large", true)
item("prism-turret", "turret", "b[turret]-ba[vitrea]", 10, 100, "turret", true)

for _, name in ipairs({"lab", "biolab"}) do
  table.insert(data.raw.lab[name].inputs, optical)
end

local function part(name, amount)
  return {type = "item", name = name, amount = amount}
end
local function v(key, count) return part("vitrea-" .. key, count) end

-- Only one of the two machine inserts is visible for a given recipe.
local show, hide = {r = 1, g = 1, b = 1, a = 1}, {r = 0, g = 0, b = 0, a = 0}
local furnace = {primary = show, secondary = hide}
local growth = {primary = hide, secondary = show}

local function recipe(key, seconds, ingredients, options)
  local r = options or {}
  r.name = "vitrea-" .. key
  r.type = "recipe"
  r.enabled = false
  r.energy_required = seconds
  r.ingredients = ingredients
  r.results = r.results or {part(r.name, 1)}
  r.localised_name = r.localised_name or {"recipe-name." .. r.name}
  data:extend({r})
end

-- A furnace infers the recipe from the charge. The Glassworks can select
-- either charge explicitly without gaining access to unrelated ore smelting.
-- Speed 3 and the built-in 50% bonus give each Glassworks 1.25 glass/s.
for _, sand in ipairs({"prismatic-sand", "quartz-sand"}) do
  recipe(sand == "prismatic-sand" and "glass" or "glass-from-quartz", 3.6,
    {v(sand, 2)}, {
      categories = {"smelting", glassworking}, results = {v("glass", 1)},
      icons = badge("vitrea-glass", "vitrea-" .. sand),
      subgroup = processes, order = "d[glass]-" .. sand,
      allow_productivity = true, auto_recycle = false, crafting_machine_tint = furnace
    })
end

recipe("sand-washing", 10, {v("prismatic-sand", 12), {type = "fluid", name = "water", amount = 20}}, {
  categories = {"chemistry"}, surface_conditions = home,
  results = {v("quartz-sand", 8), v("seed-crystal", 1)},
  allow_quality = false, allow_productivity = true, auto_recycle = false,
  subgroup = processes, order = "b[sand-washing]",
  icons = badge("vitrea-quartz-sand", "vitrea-prismatic-sand"),
  crafting_machine_tint = {
    primary = {r = 0.22, g = 0.94, b = 0.96}, secondary = {r = 0.63, g = 0.39, b = 0.92},
    tertiary = {r = 0.42, g = 0.72, b = 0.90}, quaternary = {r = 0.72, g = 0.59, b = 0.97}
  }
})
recipe("stone-crushing", 1, {part("stone", 1)}, {
  categories = {"advanced-crafting"}, results = {v("quartz-sand", 2)},
  icons = badge("vitrea-quartz-sand", "stone"),
  allow_quality = false, allow_productivity = true, auto_recycle = false
})
recipe("crystal-growth", 30, {v("quartz-sand", 8), v("seed-crystal", 1)}, {
  categories = {glassworking}, surface_conditions = home, results = {v("prism-core", 1)},
  allow_productivity = true, auto_recycle = false, crafting_machine_tint = growth
})
-- Twice the feed, 1.5 times the cycle time, triple the base yield.
-- Optics verifies that a live reef can supply the extra reference signal.
recipe("resonant-growth", 45, {v("quartz-sand", 16), v("seed-crystal", 2)}, {
  categories = {glassworking}, surface_conditions = home, results = {v("prism-core", 3)},
  allow_productivity = true, auto_recycle = false, crafting_machine_tint = growth,
  icons = badge("vitrea-prism-core", {icon=icon("brood-nest"),icon_size=64})
})
recipe("optical-science-pack", 30, {v("prism-core", 1), v("glass", 4), part("advanced-circuit", 2)}, {
  categories = {glassworking}, surface_conditions = home, results = {part(optical, 4)},
  allow_productivity = true, crafting_machine_tint = furnace
})
recipe("calibrated-vial", 12, {v("glass", 10), v("prism-core", 1)}, {
  categories = {glassworking}, results = {v("calibrated-vial", 40)},
  allow_productivity = true, crafting_machine_tint = furnace
})

recipe("glassworks", 10, {
  v("glass", 20), part("steel-plate", 20), part("advanced-circuit", 10),
  part("stone-brick", 20), part("electric-furnace", 2)
}, {categories = {"advanced-crafting"}, surface_conditions = home})
recipe("light-collector", 5, {v("glass", 10), part("steel-plate", 5), part("electronic-circuit", 5)})
-- Two assembling machines 3 use the 3.75 glass/s from three Glassworks.
recipe("mirror", 4, {v("glass", 6), part("iron-plate", 2)}, {allow_productivity = true})
recipe("light-guide", 1, {v("glass", 1), part("iron-plate", 2)},
  {results={v("light-guide",5)}})
recipe("light-bridge", 3, {v("light-guide", 2), v("mirror", 2), part("steel-plate", 2)},
  {results={v("light-bridge",2)}})
recipe("beam-splitter", 4, {v("mirror", 1), v("prism-core", 1), part("advanced-circuit", 2)})
recipe("concentrator-solar-panel", 10, {part("solar-panel", 2), v("glass", 10), v("prism-core", 2)})
recipe("prism-turret", 30, {
  part("laser-turret", 3), v("prism-core", 6), part("processing-unit", 10), part("steel-plate", 20)
})

-- Read the native pack batch size and ingredients. The recycler keeps using
-- the original pack recipe, so a player cannot obtain vials from regular packs.
local early = {"stone-crushing", "calibrated-vial"}
local late = {}
for index, color in ipairs({"automation", "logistic", "military", "chemical", "production", "utility"}) do
  local name = color .. "-science-pack"
  local native = data.raw.recipe[name]
  local batch = native.results[1].amount
  local inputs = table.deepcopy(native.ingredients)
  inputs[#inputs+1] = v("calibrated-vial", batch)
  local key = "dispense-" .. name
  recipe(key, native.energy_required, inputs, {
    categories = {glassworking}, results = {part(name, batch)}, subgroup = "science-pack",
    order = data.raw.item[name].order .. "-vitrea", crafting_machine_tint = furnace,
    allow_productivity = true, auto_recycle = false,
    localised_name = {"recipe-name.vitrea-dispense", {"item-name." .. name}},
    icons = badge(name, "vitrea-calibrated-vial")
  })
  table.insert(index <= 4 and early or late, key)
end

-- Only glass and the first diamond drill bit (diamond.lua) use native
-- production counters. The optical packs must be researchable without
-- any science or mining equipment that depends on their own recipes.
local function unlock(keys)
  local effects = {}
  for _, key in ipairs(keys) do
    effects[#effects+1] = {type = "unlock-recipe", recipe = "vitrea-" .. key}
  end
  return effects
end
local function unit(cost, optics, military, industry)
  local packs = {{"automation-science-pack", 1}, {"logistic-science-pack", 1}}
  if military then packs[#packs+1] = {"military-science-pack", 1} end
  packs[#packs+1] = {"chemical-science-pack", 1}
  if industry then
    packs[#packs+1] = {"production-science-pack", 1}
    packs[#packs+1] = {"utility-science-pack", 1}
  end
  packs[#packs+1] = {"space-science-pack", 1}
  if optics then packs[#packs+1] = {optical, 1} end
  local result = {ingredients = packs, time = 60}
  if type(cost) == "number" then result.count = cost else result.count_formula = cost end
  return result
end
local function scripted(key)
  return {{
    type = "nothing", effect_description = {"modifier-description.vitrea-" .. key},
    use_icon_overlay_constant = false
  }}
end
local function tech(name, prerequisites, effects, fields)
  fields.type, fields.name = "technology", name
  fields.prerequisites, fields.effects = prerequisites, effects
  data:extend({with_portrait(fields)})
end
local discovery = "planet-discovery-vitrea"
local processing = "vitrea-optical-processing"
local precision, metrology = "vitrea-precision-dispensing", "vitrea-industrial-metrology"
local targeting = "vitrea-laser-turret-multi-targeting-"
tech(discovery, {"big-mining-drill", "space-platform-thruster", "lamp", "electric-energy-distribution-1"}, {
  {type = "unlock-space-location", space_location = "vitrea", use_icon_overlay_constant = true},
  {type = "unlock-travel-to-space-platforms", modifier = true},
  {type = "unlock-recipe", recipe = "vitrea-glass"}
}, {unit = unit(1000), essential = true})
tech("vitrea-glassworks", {discovery}, unlock({"glassworks"}),
  {research_trigger = {type = "craft-item", item = "vitrea-glass", count = 50}})
local function starter(cost)
  local u = unit(cost)
  u.time = 30
  return {unit = u}
end
tech(processing, {"vitrea-glassworks"},
  unlock({"light-collector", "light-guide", "light-bridge", "mirror",
          "sand-washing", "glass-from-quartz", "crystal-growth"}), starter(100))
tech(optical, {processing}, unlock({"optical-science-pack","resonant-growth"}),
  starter(200))
tech(precision, {optical, "military-science-pack"}, unlock(early),
  {unit = unit(250, true)})
tech(metrology, {precision, "production-science-pack", "utility-science-pack"}, unlock(late),
  {unit = unit(750, true, false, true)})
tech("vitrea-beam-splitting", {optical}, unlock({"beam-splitter"}),
  {unit = unit(500, true)})
tech("vitrea-concentrator-solar-panel", {optical, "solar-energy"},
  unlock({"concentrator-solar-panel"}), {unit = unit(500, true)})
tech("vitrea-prism-turret", {optical, "laser-turret"}, unlock({"prism-turret"}),
  {unit = unit(750, true, true)})
-- Each branch starts at Prism turret. The two additive speed bonuses
-- change its native cooldown from 180 ticks to 120 and finally to 90.
local prism = "vitrea-prism-turret"
local function prism_upgrades(key)
  local base = prism .. "-" .. key
  for level, cost in ipairs({1000, 2000}) do
    local name = base .. "-" .. level
    local previous = level == 1 and prism or base .. "-1"
    local effects
    if key == "shooting-speed" then
      effects = {{type = "gun-speed", ammo_category = "vitrea-prism", modifier = 0.5}}
    else
      effects = scripted("prism-turret-" .. key .. "-" .. level)
    end
    tech(name, {previous}, effects, {
      unit = unit(cost, true, true), upgrade = true,
      localised_description = {"technology-description." .. name}
    })
  end
end
prism_upgrades("blind-radius")
prism_upgrades("shooting-speed")
prism_upgrades("blind-duration")

tech(targeting .. "1", {"vitrea-beam-splitting", "laser-turret"},
  scripted("two-targets"), {unit = unit(1500, true, true), upgrade = true})
tech(targeting .. "2", {targeting .. "1", metrology},
  scripted("three-targets"), {unit = unit(3000, true, true, true), upgrade = true})
tech("vitrea-laser-turret-efficiency", {targeting .. "2"},
  scripted("laser-efficiency"),
  {unit = unit("1000*2^(L-1)", true, true, true), max_level = "infinite", upgrade = true})
