-- Exports and off-world applications of Vitrean optics.
-- Every building is a native machine. There is no scripted power, health,
-- vision or day/night logic and no surface limit on assembly or deployment.
local art=require("prototypes.roadmap-art")
local V="vitrea-"
local optical=V.."optical-science-pack"
local panel="tandem-solar-panel"
local radar="optical-radar"
local cell="pulse-accumulator"
local chip="photonic-processing-unit"
local wall,gate="crystal-wall","crystal-gate"
local function part(name,amount)
  return {type="item",name=name,amount=amount}
end
local function v(name,amount) return part(V..name,amount) end
local function icon(key)
  if key==cell or key==radar then return art.icon(key) end
  return "__vitrea__/icons/"..key..".png"
end

-- Preserve vanilla collision, sounds, rail compatibility and combinator
-- connectors. Item, recipe and mining results must all name the upgrade.
local function building(key,type,base,stack,weight,duration,ingredients,count)
  local source=data.raw[type][base]
  local entity,item=table.deepcopy(source),table.deepcopy(data.raw.item[base])
  local name=V..key
  for _,p in ipairs{item,entity} do
    p.name,p.icon,p.icons,p.icon_size=name,icon(key),nil,64
    p.localised_name={"entity-name."..name}
    p.localised_description={"entity-description."..name}
    p.factoriopedia_simulation=nil
  end
  item.place_result,item.stack_size,item.weight=name,stack,weight*kg
  item.default_import_location="vitrea"
  item.order=(item.order or base).."-vitrea"
  entity.minable=entity.minable or {mining_time=.2}
  entity.minable.results,entity.minable.result,entity.minable.count=nil,name,nil
  entity.next_upgrade=nil
  data:extend{item,entity,{type="recipe",name=name,enabled=false,
    ingredients=ingredients,results={part(name,count or 1)},energy_required=duration,
    categories={"crafting"},allow_quality=true,allow_productivity=false}}
  return entity
end

local pv=building(panel,"solar-panel",V.."concentrator-solar-panel",20,80,20,{
  v("concentrator-solar-panel",2),v("prism-core",2),part("processing-unit",2),part("low-density-structure",4)})
pv.production,pv.max_health="240kW",425
pv.order="d[solar-panel]-c[vitrea-tandem]"
data.raw.item[pv.name].order=pv.order

local station=building(radar,"radar","radar",20,50,15,{
  part("radar",1),v("mirror",4),v("prism-core",2),part("processing-unit",5),
  part("steel-plate",10),v("crystal-wafer",10)})
station.max_health=400
station.max_distance_of_nearby_sector_revealed=6
station.max_distance_of_sector_revealed=18
-- Six times the power preserves both native scan intervals. The main
-- advantage is keeping a 13x13 chunk square visible from a small island.
station.energy_usage,station.energy_per_nearby_scan,station.energy_per_sector="1800kW","1500kJ","60MJ"

local pulse=building(cell,"accumulator","accumulator",10,100,30,{
  part("accumulator",10),part("battery",20),part("supercapacitor",8),
  v("resonance-crystal",2),v("induction-coil",2)})
pulse.max_health=350
pulse.energy_source.buffer_capacity="20MJ"
pulse.energy_source.input_flow_limit,pulse.energy_source.output_flow_limit="10MW","25MW"
art.install_energy()

local barrier=building(wall,"wall","stone-wall",100,10,5,{
  part("stone-wall",5),part("steel-plate",5),v("glass",10),v("prism-core",1)},5)
local door=building(gate,"gate","gate",50,20,4,{
  part("gate",1),part("steel-plate",2),v("glass",3),v("prism-core",1)})
barrier.max_health,door.max_health=800,700
local function reinforce(entity,kind,percent,decrease)
  local list=entity.resistances
  for _,resistance in ipairs(list) do
    if resistance.type==kind then
      resistance.percent=percent
      if decrease then resistance.decrease=decrease end
      return
    end
  end
  list[#list+1]={type=kind,percent=percent,decrease=decrease}
end
for _,entity in ipairs{barrier,door} do
  entity.resistances=entity.resistances or {}
  reinforce(entity,"physical",30,5)
  reinforce(entity,"explosion",45,15)
  reinforce(entity,"acid",85)
  reinforce(entity,"laser",90)
end

-- The collision geometry, foundations, status lamps, rail beds and gate
-- controls remain native. Glass insets follow each gate blade through all
-- 16 stroke positions. The two leaves avoid the rail across the midline.
local dir="__vitrea__/graphics/exports/"
pv.picture={layers={
  {filename=dir.."tandem.png",width=224,height=224,shift={0,-.25},scale=.5},
  {filename=dir.."tandem-shadow.png",width=448,height=256,shift={1.5,0},scale=.5,draw_as_shadow=true}
}}
-- Graphic replacements may supply single sprites or reuse one table for
-- several orientations. Give each orientation its own set of layers.
local function layers_for(owner,key)
  local graphic=owner[key]
  if not graphic then return end
  local layers=table.deepcopy(graphic.layers or {graphic})
  owner[key]={layers=layers}
  return layers
end
for i,key in ipairs{"single","straight_vertical","straight_horizontal","corner_right_down",
    "corner_left_down","t_up","ending_right","ending_left"} do
  local layers=layers_for(barrier.pictures,key)
  if layers then
    layers[#layers+1]={filename=dir.."wall.png",width=128,height=128,x=(i-1)*128,
      repeat_count=layers[1].variation_count,shift={0,-.25},scale=.5}
  end
end
for _,axis in ipairs{"vertical","horizontal"} do
  local horizontal=axis=="horizontal"
  for _,side in ipairs{"","left","right"} do
    local track=side~=""
    local attribute=track and axis.."_rail_animation_"..side or axis.."_animation"
    local layers=layers_for(door,attribute)
    if layers and layers[1].frame_count==16 then
      local slug=track and not horizontal and "rail-vertical" or axis
      layers[#layers+1]={filename=dir.."gate-"..slug..".png",width=128,
        height=224,line_length=8,frame_count=16,shift={0,horizontal and .125 or 0},scale=.5}
      layers[#layers+1]={filename=dir.."sleeve.png",width=128,height=128,x=horizontal and 128 or 0,
        repeat_count=16,shift={0,-.25},scale=.5}
    end
  end
end

-- One core replaces sixteen green and one red circuit per pair. Retain
-- ordinary processing-unit recycling with no Vitrea salvage. Even at +125%
-- a batch averages 22.5 green and 2.25 red on recycling, below both inputs.
local native=data.raw.item["processing-unit"]
data:extend{{type="recipe",name=V..chip,enabled=false,icon=icon(chip),icon_size=64,
  localised_name={"recipe-name."..V..chip},localised_description={"recipe-description."..V..chip},
  categories={"crafting-with-fluid","electromagnetics"},subgroup=native.subgroup,
  order=(native.order or native.name).."-vitrea",
  ingredients={part("electronic-circuit",24),part("advanced-circuit",3),v("prism-core",1),
    {type="fluid",name="sulfuric-acid",amount=10}},
  results={part("processing-unit",2)},energy_required=16,allow_quality=true,
  allow_productivity=true,maximum_productivity=1.25,auto_recycle=false}}
local bonus={type="change-recipe-productivity",recipe=V..chip,change=.1}
require("prototypes.integration").append_once(data.raw.technology["processing-unit-productivity"],
  "effects",bonus,function(effect) return effect.type==bonus.type and effect.recipe==bonus.recipe end)

local function research(key,prerequisites,unlocks,count,time,extra)
  local packs={{"automation-science-pack",1},{"logistic-science-pack",1},{"chemical-science-pack",1}}
  for _,prefix in ipairs(extra or {}) do packs[#packs+1]={prefix.."-science-pack",1} end
  packs[#packs+1]={"space-science-pack",1}
  packs[#packs+1]={optical,1}
  local effects={}
  for _,name in ipairs(unlocks) do effects[#effects+1]={type="unlock-recipe",recipe=V..name} end
  local picture=(key=="optical-reconnaissance" or key=="pulse-energy-storage") and art.tech(key)
    or "__vitrea__/graphics/technology/"..key..".png"
  data:extend{{type="technology",name=V..key,icon=picture,icon_size=512,
    prerequisites=prerequisites,effects=effects,unit={count=count,time=time,ingredients=packs}}}
end
research("advanced-photovoltaics",{V.."concentrator-solar-panel","utility-science-pack"},
  {panel},1000,45,{"utility"})
research("optical-reconnaissance",{optical,"radar","processing-unit"},{radar},750,30)
research("pulse-energy-storage",{V.."fissure-dynamo","electric-energy-accumulators"},
  {cell},1500,60,{"production","utility","metallurgic","electromagnetic"})
research("photonic-circuitry",{optical,"processing-unit","production-science-pack"},
  {chip},1000,45,{"production"})
research("crystal-reinforcement",{optical,"gate","military-science-pack"},
  {wall,gate},750,30,{"military"})
