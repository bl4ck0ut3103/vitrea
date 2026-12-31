-- Chart only. Diffusion, terrain damping and evolution are handled on Vitrea
-- by resonance.lua. Keep native pollution, tree damage and water tint separate.
local field="vitrea-seismic-resonance"
local layer=table.deepcopy(data.raw["airborne-pollutant"].pollution)
layer.name=field
layer.chart_color={r=199,g=75,b=248,a=211}
layer.affects_evolution=false
layer.affects_water_tint=false
layer.damages_trees=false
data:extend{layer}
data.raw.planet.vitrea.pollutant_type=field
data:extend{{type="sprite",name="vitrea-resonating-nest",
  filename="__vitrea__/icons/resonating-nest.png",size=64}}

local id="vitrea-resonance-dampening-foundation"
local concrete=data.raw.tile["refined-concrete"]
local floor=table.deepcopy(concrete)
floor.name=id
floor.minable.result=id
floor.layer=concrete.layer+1
floor.order="a[artificial]-c[tier-3]-d[vitrea]"
-- The continuous substrate and all perimeter joins belong to the tile renderer.
-- No hidden entities, neighbourhood scans, or edge state to migrate on a save.
local dir="__vitrea__/graphics/landscape/shear-"
local function joints(suffix)
  local layout={}
  for _,joint in ipairs{"side","inner_corner","outer_corner","u_transition","o_transition"} do
    layout[joint]={spritesheet=dir..joint..suffix..".png",count=3,scale=.5}
  end
  return layout
end
floor.variants={
  transition={overlay_layout=joints(""),mask_layout=joints("-mask")},
  material_background={picture=dir.."plate.png",scale=.5,count=1},
  material_texture_width_in_tiles=16,material_texture_height_in_tiles=16
}
floor.tint=nil
floor.map_color={94,88,111}
floor.decorative_removal_probability=1
floor.transitions=nil
floor.transitions_between_transitions=nil
local icon="__vitrea__/icons/shear-plate.png"
local tech_tint={.75,.61,.95}
local badged_icons=require("prototypes.integration").badged_icons
local item=table.deepcopy(data.raw.item["refined-concrete"])
item.name=id
item.order="b[concrete]-f[vitrea]"
item.place_as_tile.result=id
item.weight=15*kg
item.icons=nil
item.icon=icon
item.icon_size=64
local function part(name,amount)
  return {type="item",name=name,amount=amount}
end
local recipe={type="recipe",name=id,enabled=false,energy_required=10,
  categories={"vitrea-glassworking"},ingredients={
    part("refined-concrete",10),part("vitrea-glass",10),part("tungsten-plate",2),
    part("vitrea-industrial-diamond",1),part("plastic-bar",5)
  },results={part(id,10)}}

local first="vitrea-seismic-insulation"
local optical="vitrea-optical-science-pack"
local packs={{"automation-science-pack",1},{"logistic-science-pack",1},{"chemical-science-pack",1},
  {"production-science-pack",1},{"utility-science-pack",1},{"space-science-pack",1},{optical,1}}
local insulation={type="technology",name=first,
  icons=badged_icons(data.raw.technology.concrete,tech_tint,
    {icon="__vitrea__/icons/industrial-diamond.png",icon_size=64,scale=1,shift={-32,-32}}),
  prerequisites={optical,"vitrea-prismatic-extraction","concrete","production-science-pack","utility-science-pack"},
  effects={{type="unlock-recipe",recipe=id}},unit={count=750,time=60,ingredients=packs}}
local drill=data.raw.technology["vitrea-crystal-excavator"]
local suppression={type="technology",name="vitrea-resonance-suppression",
  icons={{icon=drill.icon,icon_size=drill.icon_size,tint=tech_tint},
         {icon=icon,icon_size=64,scale=1,shift={-32,-32}}},
  prerequisites={first},upgrade=true,max_level="infinite",
  effects={{type="nothing",effect_description={"vitrea-resonance.effect"},icon=drill.icon,icon_size=drill.icon_size}},
  unit={count_formula="1000*2^(L-1)",time=60,ingredients=table.deepcopy(packs)}}
data:extend{floor,item,recipe,insulation,suppression}
