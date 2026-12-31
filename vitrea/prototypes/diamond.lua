-- Carbon and Tungsten plates are already available from the Vulcanus chain.
-- Do not gate starter tools on deposits that require those tools to mine.
local sounds = require("__base__.prototypes.item_sounds")
local mill = require("shared.config.mining")
local quality = require("shared.config.quality")
local lifetime = mill.bit_energy_mj / mill.power_mw
local legendary = data.raw.quality.legendary
local badge = require("prototypes.recipe-icons")
local with_portrait = require("prototypes.technology-art")
local function icon(key) return "__vitrea__/icons/" .. key .. ".png" end
local diamond = "vitrea-industrial-diamond"
local cut = "vitrea-cut-diamond"
local boiler, press = "vitrea-light-boiler", "vitrea-diamond-press"
local glass = "vitrea-glassworking"
local bit = "vitrea-diamond-drill-bit"
local drill = "vitrea-crystal-excavator"
local crushing = "vitrea-crystal-crushing"
local home = {{property = "vitrea", min = 1, max = 1}}
local steam_temperature = 500

local function item(name, sound, size, mass, spec)
  spec.type, spec.name = "item", name
  spec.icon, spec.icon_size = icon(name:sub(8)), 64
  spec.stack_size, spec.weight = size, mass * kg
  spec.inventory_move_sound = sounds[sound .. "_inventory_move"]
  spec.pick_sound = sounds[sound .. "_inventory_pickup"]
  spec.drop_sound = spec.inventory_move_sound
  spec.auto_recycle = false
  return spec
end

data:extend({
  {type = "recipe-category", name = "vitrea-photothermal"},
  {type = "recipe-category", name = "vitrea-compression"},
  {type = "fuel-category", name = "vitrea-drill-bit"},
  item(boiler, "mechanical", 5, 200, {
    subgroup = "vitrea-devices", order = "a-boiler", default_import_location = "vitrea", place_result = boiler
  }),
  item(press, "mechanical", 5, 200, {
    subgroup = "vitrea-devices", order = "a-press", default_import_location = "vitrea", place_result = press
  }),
  item(diamond, "brick", 100, 1, {
    subgroup = "vitrea-processes", order = "g[industrial-diamond]", default_import_location = "vitrea"
  }),
  item(cut, "brick", 100, 1, {
    subgroup = "vitrea-processes", order = "g[industrial-diamond]-a", default_import_location = "vitrea"
  }),
  item(bit, "metal_small", 50, 5, {
    subgroup = "vitrea-processes", order = "h[diamond-drill-bit]",
    default_import_location = "vitrea",
    localised_description = {"item-description." .. bit, tostring(lifetime),
      tostring(quality.wear_per_level * 100), tostring(lifetime * quality.wear_factor(legendary and legendary.level or 5))},
    -- The dedicated burner slot tracks cutter wear. Motors draw grid power.
    fuel_categories = {"vitrea-drill-bit"}, fuel_value = mill.bit_energy_mj .. "MJ"
  }),
  item(drill, "drill", 5, 200, {
    subgroup = "extraction-machine", order = "a[items]-d[crystal-excavator]",
    localised_description = {"item-description." .. drill, tostring(mill.power_mw)},
    default_import_location = "vitrea", place_result = drill
  })
})

local function part(name, amount) return {type = "item", name = name, amount = amount} end
local tools, mining = {}, {}
local extraction = {{type = "unlock-recipe", recipe = "vitrea-crystal-wafer"}}
local unlock_stage = {[drill] = mining, [crushing] = extraction}
local function recipe(name, category, seconds, inputs, spec)
  local r = spec or {}
  r.name, r.type, r.enabled = name, "recipe", false
  r.categories, r.energy_required, r.ingredients = r.categories or {category}, seconds, inputs
  r.results = r.results or {part(name, 1)}
  r.localised_name = {"recipe-name." .. name}
  -- The Excavator's single recipe has a 50% ceiling. Its base bonus comes
  -- only from the Glassworks. Neither machine can add productivity modules.
  r.allow_quality = true
  r.allow_productivity = name ~= drill and name ~= boiler and name ~= press
  if name == drill then r.maximum_productivity = .5 end
  r.auto_recycle = false
  data:extend({r})
  local unlocks = unlock_stage[name] or tools
  unlocks[#unlocks + 1] = {type = "unlock-recipe", recipe = name}
end

recipe(boiler, "advanced-crafting", 12, {
  part("vitrea-thermal-matrix",2), part("vitrea-light-collector",1), part("pipe",10),
  part("iron-gear-wheel",5), part("advanced-circuit",10)
}, {surface_conditions = home})
recipe(press, "advanced-crafting", 15, {
  part("steel-plate",20), part("pipe",15), part("engine-unit",8),
  part("processing-unit",5), part("vitrea-glass",8)
}, {surface_conditions = home})
data:extend{{
  type = "recipe", name = "vitrea-photothermal-steam", categories = {"vitrea-photothermal"},
  enabled = false, energy_required = 1, allow_quality = false, allow_productivity = false,
  auto_recycle = false, surface_conditions = home,
  ingredients = {{type = "fluid", name = "water", amount = 100}},
  results = {{type = "fluid", name = "steam", amount = 100, temperature = steam_temperature}},
  subgroup = "fluid-recipes", order = "z[vitrea-steam]",
  localised_name = {"recipe-name.vitrea-photothermal-steam"}
}}
tools[#tools + 1] = {type = "unlock-recipe", recipe = "vitrea-photothermal-steam"}
tools[#tools + 1] = {type = "unlock-recipe", recipe = "vitrea-thermal-matrix"}

recipe(diamond, "vitrea-compression", 10, {
  part("carbon", 50), {type = "fluid", name = "steam", amount = 1000, minimum_temperature = steam_temperature}
})
recipe(cut, glass, 2, {
  part(diamond, 1), {type = "fluid", name = "water", amount = 200}
})
recipe(bit, "advanced-crafting", 4, {
  part(cut, 5), part("tungsten-plate", 5)
})
recipe(drill, "advanced-crafting", 30, {
  part("big-mining-drill", 1), part("steel-plate", 30), part("electric-engine-unit", 12),
  part("advanced-circuit", 20), part("vitrea-glass", 12)
}, {surface_conditions = home, categories = {"advanced-crafting",glass}})
recipe(crushing, "advanced-crafting", 4, {part("vitrea-prismatic-crystal", 1)}, {
  surface_conditions = home, subgroup = "vitrea-processes", order = "b[crystal-crushing]",
  -- Two growth charges in the same 8:1 ratio as Sand washing.
  results = {part("vitrea-quartz-sand", 16), part("vitrea-seed-crystal", 2)},
  icons = badge("vitrea-quartz-sand", "vitrea-prismatic-crystal")
})

local compression = "vitrea-photothermal-compression"
data:extend({with_portrait{
  type = "technology", name = compression,
  prerequisites = {"vitrea-optical-processing", "tungsten-steel"}, effects = tools,
  unit = require("shared.config.research").unit(400, "starter")
},with_portrait{
  type = "technology", name = drill,
  prerequisites = {compression}, effects = mining,
  research_trigger = {type = "craft-item", item = bit, count = 1}
},{
  type = "technology", name = "vitrea-prismatic-extraction",
  icon = "__vitrea__/graphics/reefs/large-1.png", icon_size = 384,
  prerequisites = {drill}, effects = extraction,
  research_trigger = {type = "mine-entity", entities = {"vitrea-prismatic-crystal"}}
}})

data.raw.technology[drill].localised_description = {"technology-description." .. drill, tostring(mill.power_mw)}
require("prototypes.diamond-works")
