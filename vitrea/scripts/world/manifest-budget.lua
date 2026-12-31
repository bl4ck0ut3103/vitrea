-- This is a checklist of item types. Never infer that a stack will cover a build.
local B={}
local grades=require("shared.fibre-grades").list
local sources={auto=true,carbon=true,sulfur=true,acid=true,["local"]=true}
-- The starter grid and defences are useful on every route, but optional.
local recommendations={
  {tech="solar-energy",item="solar-panel"},
  {tech="electric-energy-accumulators",item="accumulator"},
  {tech="electric-energy-distribution-2",item="substation"},
  {tech="gun-turret",item="gun-turret"},
  {tech="military-2",item="piercing-rounds-magazine"}
}

local function contents(platform)
  local normal,any={},{}
  if platform then
    local inv=platform.hub.get_inventory(defines.inventory.hub_main)
    for _,s in pairs(inv.get_contents()) do
      any[s.name]=true
      if s.quality=="normal" then normal[s.name]=true end
    end
  end
  return normal,any
end

-- Labs can stay at home. List packs for unfinished lab work separately.
local function forecast(f,r,military)
  local seen={["planet-discovery-vitrea"]=true}
  local function add(name)
    local t=f.technologies[name]
    if seen[name] or not t or t.researched then return end
    seen[name]=true
    for id in pairs(t.prerequisites) do add(id) end
    if not t.prototype.research_trigger then
      for _,it in pairs(t.research_unit_ingredients) do r.packs[it.name]=true end
    end
  end
  for _,id in ipairs{"big-mining-drill","planet-discovery-vitrea"} do
    if f.technologies[id] and not f.technologies[id].researched then r.locks[#r.locks+1]=id end
  end
  for _,entry in ipairs(recommendations) do
    local tech=f.technologies[entry.tech]
    local recipe=f.recipes[entry.item]
    if tech and tech.enabled and not tech.researched and not tech.prototype.hidden
        and recipe and not recipe.enabled then
      r.recommended[#r.recommended+1]=entry
    end
  end
  if r.stage>=2 then add("vitrea-optical-processing") end
  if r.stage>=3 then
    add("vitrea-prismatic-extraction")
    if military then add("vitrea-quartz-sabot-magazine") end
  end
  if r.stage>=4 then add("vitrea-optical-science-pack") end
  if r.stage>=5 then add("rocket-silo") end
end

function B.audit(platform,stage,source,military,force)
  if platform then
    if not (platform.valid and platform.scheduled_for_deletion==0 and platform.hub and platform.hub.valid) then return end
    force=platform.force
  end
  if not force then return end
  local normal,any=contents(platform)
  local port=platform and platform.space_location
  local r={stage=math.min(5,math.max(1,stage or 5)),source=sources[source] and source or "auto",
    rows={},aboard={},locks={},recommended={},packs={},port=port and port.name,hub=platform~=nil}
  r.route=r.port=="vulcanus" or r.port=="gleba"
  forecast(force,r,military)
  local function put(name,ingredient)
    if r.aboard[name]==nil then r.rows[#r.rows+1]=name end
    -- If a machine doubles as a recipe ingredient, check for normal quality.
    if ingredient or r.aboard[name]==nil then
      r.aboard[name]=(ingredient and normal or any)[name] or false
    end
  end
  local function provision(id)
    for _,it in pairs(force.recipes[id].ingredients) do
      if it.type=="item" and it.name~="vitrea-glass" and it.name~="vitrea-prism-core"
          and it.name~="vitrea-crystal-wafer" and it.name~="stone-brick" then
        if (it.name=="vitrea-thermal-matrix" or it.name=="vitrea-light-collector") and not normal[it.name] then
          provision(it.name)
        else
          put(it.name,true)
        end
      end
    end
  end
  local function machine(name)
    if any[name] then put(name) else provision(name) end
  end
  local function equipment(default,alternatives)
    for _,id in ipairs(alternatives) do
      if any[id] then put(id) return end
    end
    put(default)
  end
  for _,id in ipairs{"big-mining-drill","electric-furnace","steel-chest","substation",
    "solar-panel","accumulator","gun-turret","piercing-rounds-magazine"} do put(id) end
  if r.stage>=2 then
    put("cargo-landing-pad")
    equipment("assembling-machine-2",{"assembling-machine-3"})
    equipment("transport-belt",{"turbo-transport-belt","express-transport-belt","fast-transport-belt"})
    equipment("inserter",{"bulk-inserter","fast-inserter"})
    for _,id in ipairs{"chemical-plant","offshore-pump","pipe"} do put(id) end
    machine("vitrea-glassworks")
    machine("vitrea-light-collector")
    local guides=false
    for _,grade in ipairs(grades) do
      if any[grade.guide] then put(grade.guide) guides=true end
    end
    if not guides then put("iron-plate",true) end
  end
  if r.stage>=3 then
    -- Defence accepts any quality. The normal Quartz Sabot recipe needs
    -- magazines of the same quality as the locally produced sand and seeds.
    if military then r.sabot_ready=normal["piercing-rounds-magazine"] or false end
    machine("vitrea-light-boiler")
    machine("vitrea-diamond-press")
    machine("vitrea-crystal-excavator")
    put("tungsten-plate",true)
    if r.source=="auto" then
      r.source=normal.carbon and "carbon" or normal["sulfuric-acid-barrel"] and "acid" or
        normal.sulfur and "sulfur" or "local"
    end
    if r.source=="carbon" then put("carbon",true)
    elseif r.source=="acid" then put("sulfuric-acid-barrel",true)
    else
      if r.source=="sulfur" then put("sulfur",true) end
      put("iron-plate",true)
    end
    r.first_cut=not force.technologies["vitrea-prismatic-extraction"].researched
  end
  if r.stage>=4 then
    provision("vitrea-optical-science-pack")
    r.needs_holmium=not force.technologies["holmium-processing"].researched
  end
  if r.stage>=5 then machine("rocket-silo") provision("rocket-part") end
  return r
end
return B
