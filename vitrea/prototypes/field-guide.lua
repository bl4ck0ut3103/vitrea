-- Discovery and building actions unlock the same lessons used in the
-- Factoriopedia. Simulations run on their own map with Vitrea's real scripts.
local mining=require("shared.config.mining")
local function simulation(topic,compact)
  local update=('vitrea_lesson("%s",%s)'):format(topic,tostring(compact))
  if topic=="excavation" then
    update=('vitrea_lesson("excavation",%s,nil,%g,%g,%g)'):format(tostring(compact),
      mining.power_mw,mining.batch,mining.batch/mining.prismatic_rate)
  end
  return {
    mods={"vitrea"},planet="vitrea",checkboard=true,
    init_file="__vitrea__/field-guide/scenes.lua",
    update=update,
    init_update_count=2,volume_modifier=.28,hide_health_bars=true,
    hide_factoriopedia_gradient=true
  }
end

local function research(name) return {type="research",technology=name} end
local function lesson(name,tag,order,trigger,skip)
  local title=name=="briefing"
  data:extend{{
    type="tips-and-tricks-item",name="vitrea-"..name,category="vitrea",
    order=order,tag=tag,is_title=title,indent=title and 0 or 1,
    trigger=trigger,skip_trigger=skip,
    simulation=not title and simulation(name,false) or nil
  }}
end
data:extend{{type="tips-and-tricks-item-category",name="vitrea",order="k-[space-age]-vitrea"}}
lesson("briefing","[planet=vitrea]","a",research("planet-discovery-vitrea"),
  {type="change-surface",surface="vitrea"})
lesson("washing","[recipe=vitrea-sand-washing]","b",{type="change-surface",surface="vitrea"},
  {type="set-recipe",recipe="vitrea-sand-washing",any_quality=true,count=1})
lesson("guides","[item=vitrea-light-guide]","c",research("vitrea-glassworks"),
  research("vitrea-optical-science-pack"))
lesson("excavation","[item=vitrea-crystal-excavator]","d",research("vitrea-photothermal-compression"),
  research("vitrea-prismatic-extraction"))
lesson("warning","[entity=vitrea-brood-nest]","e",research("vitrea-optical-science-pack"),
  {type="kill",entity="vitrea-shard-runner",count=1})

local S=require("shared.spectral")
local labels=require("shared.optical-labels")
local quality=require("shared.config.quality")
data.raw["tips-and-tricks-item"]["vitrea-excavation"].localised_description={
  "tips-and-tricks-item-description.vitrea-excavation",tostring(S.percent),tostring(mining.power_mw)}
local bit_life=mining.bit_energy_mj/mining.power_mw
local legendary=data.raw.quality.legendary
local drill_help={"vitrea-field.drill",tostring(mining.power_mw),tostring(mining.buffer_slots),
  tostring(mining.batch),tostring(mining.bulk_rate),tostring(mining.prismatic_rate),tostring(mining.output_limit)}
local bit_help={"vitrea-field.bits",tostring(bit_life),tostring(bit_life*quality.wear_per_level),
  tostring(bit_life*quality.wear_factor(legendary and legendary.level or 5))}
local function help(kind,name,key,topic)
  local p=assert(data.raw[kind][name])
  p.factoriopedia_description=key=="drill" and drill_help or key=="bits" and bit_help or labels.field(key)
  if topic then p.factoriopedia_simulation=simulation(topic,true) end
end
help("planet","vitrea","landing")
-- Recipes and inventory-only entries have no simulation viewport in 2.1.
-- Show the wash line on the source deposit's Factoriopedia page.
help("resource","vitrea-prismatic-sand","sand","washing")
help("recipe","vitrea-sand-washing","washing")
data.raw.recipe["vitrea-sand-washing"].localised_description={"vitrea-field.washing"}
help("item","vitrea-quartz-sand","washing")
help("item","vitrea-seed-crystal","washing")
help("assembling-machine","vitrea-glassworks","growth","guides")
help("recipe","vitrea-crystal-growth","crystal-growth")
help("constant-combinator","vitrea-light-collector","signals")
help("simple-entity-with-owner","vitrea-light-guide","guide")
help("constant-combinator","vitrea-light-bridge","bridge")
help("constant-combinator","vitrea-beam-splitter","splitter")
help("mining-drill","vitrea-crystal-excavator","drill","excavation")
help("item","vitrea-diamond-drill-bit","bits")
help("assembling-machine","vitrea-light-boiler","boiler")
help("assembling-machine","vitrea-diamond-press","press")
help("item","vitrea-industrial-diamond","press")
help("recipe","vitrea-cut-diamond","polish")
help("item","vitrea-cut-diamond","polish")
help("recipe","vitrea-crystal-crushing","crushing")
help("simple-entity-with-force","vitrea-brood-nest","warning","warning")
help("unit","vitrea-shard-runner","defence","warning")
help("unit","vitrea-shard-thrower","defence")
help("unit","vitrea-mirrorback","defence")
help("item","vitrea-prism-core","core")
help("item","vitrea-optical-science-pack","science")
