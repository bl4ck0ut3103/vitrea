-- The switch uses the assembling machine's native four-way blueprint,
-- reflection and circuit connector, but cannot craft or accept modules.
local art=require("prototypes.roadmap-art")
local name="vitrea-optical-switch"
local icon=art.icon("optical-switch")
local catalog=data.raw.item["vitrea-light-collector"]
local item=table.deepcopy(catalog)
item.name,item.icon,item.place_result=name,icon,name
item.stack_size,item.weight,item.order=25,40*kg,"b-c"
local tech=table.deepcopy(data.raw.technology["vitrea-optical-processing"])
tech.name=name
tech.icon,tech.icons,tech.icon_size=art.tech("optical-switch"),nil,512
tech.order="b[optical-switch]"
tech.prerequisites={"vitrea-optical-processing","circuit-network"}
tech.effects={{type="unlock-recipe",recipe=name}}
tech.unit.count=100
local function part(n,q) return {type="item",name=n,amount=q} end
local recipe={type="recipe",name=name,enabled=false,energy_required=4,
  ingredients={part("vitrea-mirror",3),part("steel-plate",4),part("advanced-circuit",2),
    part("iron-gear-wheel",4),part("copper-cable",8)},results={part(name,1)}}
local function hardware(mirror)
  local poses,plugs={},{}
  for i,key in ipairs{"north","east","south","west"} do
    poses[key]=art.switch(i-1,mirror)
    local pt=art.switch_wire and art.switch_wire(i-1,mirror) or {.55,-.31}
    plugs[i]={variation=18,main_offset=pt,shadow_offset={pt[1]+.89,pt[2]+.83},show_shadow=true}
  end
  return {animation=poses},circuit_connector_definitions.create_vector(universal_connector_template,plugs)
end
local forward,wire=hardware(false)
local mirrored,rev=hardware(true)
local switch={type="assembling-machine",name=name,icon=icon,icon_size=64,
  flags={"placeable-player","player-creation","hide-alt-info"},allow_copy_paste=true,
  minable={mining_time=.2,result=name},max_health=350,impact_category="metal",
  resistances={{type="fire",percent=65}},dying_explosion="medium-explosion",
  collision_box={{-.86,-.86},{.86,.86}},selection_box={{-1,-1},{1,1}},
  collision_mask=table.deepcopy(data.raw["constant-combinator"]["vitrea-light-collector"].collision_mask),
  energy_source={type="electric",usage_priority="secondary-input",drain="60kW"},
  energy_usage="60kW",quality_affects_energy_usage=false,
  module_slots=0,quality_affects_module_slots=false,allowed_effects={},
  effect_receiver={uses_beacon_effects=false,uses_module_effects=false},
  -- Factorio enables native orientation and reflection on assemblers
  -- with fluid boxes. This sealed cavity has no inlet, pipe or contents.
  fluid_boxes_off_when_no_fluid_recipe=false,show_fluid_visualization_when_in_cursor=false,
  fluid_boxes={{production_type="input",volume=1,pipe_connections={}}},
  crafting_categories={name},crafting_speed=1,show_recipe_icon=false,show_recipe_icon_on_map=false,
  graphics_set=forward,graphics_set_flipped=mirrored,use_mirroring=true,
  circuit_wire_max_distance=9,circuit_connector=wire,circuit_connector_flipped=rev,
  default_recipe_finished_signal={type="virtual",name="signal-A"}}
data:extend{{type="recipe-category",name=name},switch,item,tech,recipe}

-- The private manual wavelength lives in an inactive section. Both red
-- and green wires can now serve as inputs without broadcasting that value.
local converter=data.raw["constant-combinator"]["vitrea-wavelength-converter"]
converter.circuit_wire_max_distance=9
converter.allow_copy_paste=true
