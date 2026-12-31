-- The collector provides the 3x3 footprint and cardinal blueprint rotation.
-- The four floor-level ports can each receive a beam or send one out.
local id="vitrea-amplifying-splitter"
local converter="vitrea-wavelength-converter"
local pump=require("shared.optical-power")
local optical=require("shared.config.power").optical
local science=require("shared.config.research")
local icon="__vitrea__/icons/amplifying-splitter.png"
local art="__vitrea__/graphics/amplifier/"
local device=table.deepcopy(data.raw["constant-combinator"]["vitrea-light-collector"])
device.name,device.icon=id,icon
device.minable={mining_time=.5,result=id}
device.max_health=900
device.tile_buildability_rules=nil
device.circuit_wire_max_distance=0
device.localised_description={"entity-description."..id,tostring(pump.standby_mw),tostring(optical.extra_outlet*100)}
device.factoriopedia_description={"vitrea-amplifier.guide",tostring(require("shared.spectral").percent),
  tostring(pump.amplifier(1,0,1)/1000),tostring(pump.amplifier(1,0,2)/1000),tostring(pump.amplifier(1,0,3)/1000),
  tostring(pump.standby_mw),tostring(optical.surcharge_min_mw/1000),tostring(optical.surcharge_max_mw/1000),
  tostring(pump.factor(2)),tostring(pump.factor(3))}
device.factoriopedia_simulation=nil

require("prototypes.optical-faces")(device,"amplifier")
local pulse={
  type="animation",name="vitrea-amplifier-pulse",filename=art.."arc-crystal.png",
  width=96,height=112,frame_count=120,line_length=12,animation_speed=1,
  scale=.5,shift={0,-.5-3/64},draw_as_glow=true,blend_mode="additive"
}

-- Size the prototype for the peak demand including the weak-input penalty.
local limits=pump.amplifier_limits
local load=table.deepcopy(data.raw["electric-energy-interface"]["vitrea-converter-load"])
load.name,load.icon="vitrea-amplifier-load",icon
load.collision_box={{-1.34,-1.34},{1.34,1.34}}
load.energy_source.buffer_capacity=limits.buffer_mj.."MJ"
load.energy_source.input_flow_limit=limits.flow_gw.."GW"
load.energy_usage=pump.standby_mw.."MW"

-- Keep the converter's one-per-rocket logistics and Vitrea-only assembly.
local item=table.deepcopy(data.raw.item[converter])
item.name,item.icon,item.place_result=id,icon,id
item.order="e[amplifying-splitter]"
local recipe=table.deepcopy(data.raw.recipe[converter])
recipe.name=id
recipe.ingredients={
  {type="item",name=converter,amount=1},
  {type="item",name="vitrea-beam-splitter",amount=2},
  {type="item",name="quantum-processor",amount=25},
  {type="item",name="superconductor",amount=50},
  {type="item",name="vitrea-prism-core",amount=100},
  {type="item",name="tungsten-plate",amount=50},
  {type="item",name="vitrea-crystal-wafer",amount=15}
}
recipe.results={{type="item",name=id,amount=1}}
local technology={
  type="technology",name=id,icon=art.."tech.png",icon_size=512,
  prerequisites={converter,"vitrea-beam-splitting"},
  effects={{type="unlock-recipe",recipe=id}},
  unit=science.unit(2000,"cryogenic")
}
data:extend{device,load,pulse,item,recipe,technology}
