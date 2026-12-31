local S=require("shared.spectral")
-- Factorio's implicit description lookup cannot pass the current signal limit.
-- Bind it explicitly on the Vitrea pages that mention a minimum strength.
local function bind(kind,section,names)
  for _,suffix in ipairs(names) do
    local name="vitrea-"..suffix
    data.raw[kind][name].localised_description={section.."-description."..name,tostring(S.percent)}
  end
end
bind("item","item",{"industrial-diamond","resonance-chamber","calibrated-vial"})
bind("assembling-machine","entity",{"light-boiler","diamond-press","glassworks"})
bind("recipe","recipe",{"photothermal-steam"})
bind("technology","technology",{"spectrum-reactor","glassworks","optical-processing","photothermal-compression","industrial-metrology"})
data.raw["tips-and-tricks-item"]["vitrea-guides"].localised_description={
  "tips-and-tricks-item-description.vitrea-guides",tostring(S.percent),tostring(require("shared.config.worldgen").start.primary)}
local labels=require("shared.optical-labels")
for index,grade in ipairs(require("shared.fibre-grades").list) do
  if index>1 then data.raw.technology[grade.splitter_research].localised_description=labels.research(grade) end
end

-- A shared furnace or assembler recipe needs light only in the Glassworks.
local function description(recipe)
  local fields=table.deepcopy(recipe.custom_tooltip_fields or {})
  recipe.custom_tooltip_fields=fields
  -- Combined recipe/item pages show custom fields above the ingredients.
  fields[#fields+1]={order=1,name={"vitrea-spectral.light"},value={"vitrea-spectral.any",tostring(S.percent)},
    show_in_tooltip=true,show_in_factoriopedia=true}
  local light={"vitrea-spectral.recipe"}
  local page=recipe.factoriopedia_description
  recipe.factoriopedia_description=page and {"",page,"\n",light} or light
end
for name,r in pairs(data.raw.recipe) do
  if name:sub(1,7)=="vitrea-" and not r.hidden then
    for _,category in ipairs(r.categories or {}) do
      if category=="vitrea-glassworking" then description(r) break end
    end
  end
end
