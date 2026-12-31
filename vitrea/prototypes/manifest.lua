-- The landing window is also the entry point to the hands-on optical lessons.
data:extend{{
  type="shortcut",name="vitrea-landing-manifest",order="z[vitrea]-a",
  action="lua",icon="__vitrea__/icons/light-collector.png",icon_size=64,
  small_icon="__vitrea__/icons/light-collector.png",small_icon_size=64,
  localised_name={"vitrea-manifest.title"}
}}
-- Keep existing descriptions, including support added by other prototype modules.
local labels=require("shared.optical-labels")
local function add(kind,name,topic,entry)
  local e=data.raw[kind] and data.raw[kind][name]
  if not e then return end
  e.factoriopedia_description={"",e.factoriopedia_description or "",e.factoriopedia_description and "\n" or "",
    entry and labels.manifest(entry) or {"recipe-description."..name},{"vitrea-manifest.practice"}}
  if topic then
    e.factoriopedia_simulation={mods={"vitrea"},planet="vitrea",checkboard=true,
      init_file="__vitrea__/field-guide/scenes.lua",update=('vitrea_lesson("%s",true)'):format(topic),
      init_update_count=2,volume_modifier=0,hide_health_bars=true,hide_factoriopedia_gradient=true}
  end
end
add("constant-combinator","vitrea-light-collector","guides","source-help")
add("simple-entity-with-owner","vitrea-light-guide","drawing","guide-help")
add("constant-combinator","vitrea-light-bridge","bridges","bridge-help")
add("constant-combinator","vitrea-wavelength-converter","convert","converter-help")
add("constant-combinator","vitrea-beam-splitter","divert","split-help")
add("constant-combinator","vitrea-amplifying-splitter","amplify","amp-help")
add("assembling-machine","vitrea-optical-switch","switch","switch-help")
add("assembling-machine","vitrea-glassworks",nil,"range-help")
-- Recipes and inventory-only items have no simulation viewport in Factorio.
-- The 50% entity carries the live no-light assembly line.
data:extend{{type="tips-and-tricks-item",name="vitrea-drawing",category="vitrea",
  order="b2",tag="[item=vitrea-glass-fibre]",indent=1,
  trigger={type="research",technology="vitrea-optical-processing"},
  skip_trigger={type="set-recipe",recipe="vitrea-glass-fibre",any_quality=true,count=1},
  simulation={mods={"vitrea"},planet="vitrea",checkboard=true,
    init_file="__vitrea__/field-guide/scenes.lua",update='vitrea_lesson("drawing",false)',
    init_update_count=2,volume_modifier=.28,hide_health_bars=true,hide_factoriopedia_gradient=true}}}
for _,grade in ipairs(require("shared.fibre-grades").list) do
  local reel=grade.prefix.."glass-fibre"
  add("item",reel,nil,"draw-"..grade.purity)
  -- The recipe page gets its light requirement from prototypes.spectral.
  add("recipe",reel)
  -- The matching hardware pages are registered with the entities in fibre-hardware.
end
add("recipe","vitrea-clarified-glass",nil,"fining")
add("recipe","vitrea-optical-preform",nil,"preform")
add("recipe","vitrea-ultra-low-loss-preform",nil,"cryo")
