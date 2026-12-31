-- The converter points along its output. The opposite side is the input.
-- Use the same cardinal blueprint and collision behavior as the collector,
-- without its restriction to light fissures.
local id="vitrea-wavelength-converter"
local icon="__vitrea__/icons/wavelength-converter.png"
local art="__vitrea__/graphics/converter/"
local sounds=require("__base__.prototypes.item_sounds")
local device=table.deepcopy(data.raw["constant-combinator"]["vitrea-light-collector"])
device.name,device.icon=id,icon
device.minable={mining_time=.5,result=id}
device.max_health=1200
device.collision_box={{-2.35,-2.35},{2.35,2.35}}
device.selection_box={{-2.5,-2.5},{2.5,2.5}}
device.tile_buildability_rules=nil
device.circuit_wire_max_distance=0
device.factoriopedia_description={"vitrea-converter.guide"}
device.factoriopedia_simulation=nil

require("prototypes.optical-faces")(device,"converter")
local pulse={
  type="animation",name="vitrea-converter-pulse",filename=art.."pulse.png",
  width=160,height=160,frame_count=120,line_length=12,animation_speed=1,
  scale=.5,shift={0,-1.875-1/64},draw_as_glow=true,blend_mode="additive"
}

-- Standby draws 100 MW. With light, base demand starts at 100 MW and
-- doubles for every 50 nm reduction, reaching 6,400 MW for 700 to 400 nm.
-- Allow 18 ticks at the maximum 61.334 GW, including weak-input
-- restoration. Runtime scales the actual buffer to the current demand.
local load=table.deepcopy(data.raw["electric-energy-interface"]["vitrea-collector-load"])
load.name,load.icon="vitrea-converter-load",icon
load.collision_box={{-2.34,-2.34},{2.34,2.34}}
load.energy_source={
  type="electric",usage_priority="secondary-input",buffer_capacity="18401MJ",
  input_flow_limit="75GW",output_flow_limit="0W",drain="0W"
}
load.energy_usage,load.energy_production="100MW","0W"
load.working_sound.sound.volume=.19
load.working_sound.max_sounds_per_prototype=2

local item={
  type="item",name=id,icon=icon,icon_size=64,place_result=id,
  subgroup="vitrea-devices",order="d[wavelength-converter]",
  stack_size=1,weight=1000*kg,default_import_location="vitrea",
  inventory_move_sound=sounds.mechanical_inventory_move,
  pick_sound=sounds.mechanical_inventory_pickup,
  drop_sound=sounds.mechanical_inventory_move
}
local recipe={
  type="recipe",name=id,enabled=false,categories={"advanced-crafting"},
  surface_conditions={{property="vitrea",min=1,max=1}},
  energy_required=60,allow_quality=true,allow_productivity=false,
  ingredients={
    {type="item",name="quantum-processor",amount=50},
    {type="item",name="superconductor",amount=100},
    {type="item",name="tungsten-plate",amount=200},
    {type="item",name="vitrea-prism-core",amount=200},
    {type="item",name="vitrea-crystal-wafer",amount=20}
  },
  results={{type="item",name=id,amount=1}}
}
-- Quantum processor is downstream of Aquilo and Cryogenic science pack.
local technology={
  type="technology",name=id,icon=art.."tech.png",icon_size=512,
  prerequisites={"quantum-processor","vitrea-optical-science-pack"},
  effects={{type="unlock-recipe",recipe=id}},
  unit={count=1500,time=60,ingredients={
    {"automation-science-pack",1},{"logistic-science-pack",1},
    {"chemical-science-pack",1},{"production-science-pack",1},
    {"utility-science-pack",1},{"space-science-pack",1},
    {"metallurgic-science-pack",1},{"agricultural-science-pack",1},
    {"electromagnetic-science-pack",1},{"cryogenic-science-pack",1},
    {"vitrea-optical-science-pack",1}
  }}
}
local efficiency={
  type="technology",name="vitrea-converter-efficiency",icon=art.."efficiency.png",icon_size=512,
  prerequisites={"vitrea-wavelength-converter"},upgrade=true,max_level="infinite",
  effects={{type="nothing",effect_description={"vitrea-tuning.saving"},
    icon=art.."efficiency.png",icon_size=512}},
  unit={count_formula="1500*2^(L-1)",time=60,ingredients=table.deepcopy(technology.unit.ingredients)}
}
data:extend{device,load,pulse,item,recipe,technology,efficiency}
