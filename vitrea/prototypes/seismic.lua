-- Local seismic monitoring and deliberate brood diversion.
local art=require("prototypes.roadmap-art")
local sound=require("__base__.prototypes.item_sounds")
local sensor,beacon="seismic-sensor","resonance-beacon"
local home={{property="vitrea",min=1,max=1}}
local optical="vitrea-optical-science-pack"
local science=require("shared.config.research")
local function part(name,amount)
  return {type="item",name=name,amount=amount}
end
local function station(key,size,hp,weight,seconds,ingredients,cost,prerequisites)
  local id="vitrea-"..key
  local half=size/2
  local item={type="item",name=id,place_result=id,icon=art.icon(key),icon_size=64,
    stack_size=size==1 and 50 or 10,weight=weight*kg,default_import_location="vitrea",
    subgroup="circuit-network",order="z[vitrea]-"..key,
    inventory_move_sound=sound.metal_large_inventory_move,pick_sound=sound.metal_large_inventory_pickup,
    drop_sound=sound.metal_large_inventory_move}
  local recipe={type="recipe",name=id,enabled=false,categories={"vitrea-glassworking"},
    energy_required=seconds,surface_conditions=home,ingredients=ingredients,
    results={part(id,1)},allow_quality=true,allow_productivity=false,maximum_productivity=0}
  local tech={type="technology",name=id,icon=art.tech(key),icon_size=512,
    prerequisites=prerequisites,effects={{type="unlock-recipe",recipe=id}},
    unit=science.unit(cost,"advanced")}
  data:extend{item,recipe,tech}
  return {name=id,icon=item.icon,icon_size=64,surface_conditions=home,
    flags={"placeable-player","player-creation","hide-alt-info"},
    minable={mining_time=.25*size,result=id},max_health=hp,
    resistances={{type="fire",percent=65}},impact_category="metal",
    collision_mask={layers={item=true,object=true,player=true,water_tile=true,["vitrea-guide-layer"]=true}},
    collision_box={{.15-half,.15-half},{half-.15,half-.15}},selection_box={{-half,-half},{half,half}},
    dying_explosion=size==1 and "constant-combinator-explosion" or "medium-explosion",allow_copy_paste=false}
end

local s=station(sensor,1,160,20,5,{part("processing-unit",2),part("vitrea-glass",2),part("copper-cable",4)},
  150,{optical,"circuit-network","production-science-pack","utility-science-pack"})
s.type="constant-combinator"
s.sprites={}
s.activity_led_light_offsets={{0,0},{0,0},{0,0},{0,0}}
s.circuit_wire_connection_points={}
s.circuit_wire_max_distance=9
for i,dir in ipairs{"north","east","south","west"} do
  local face=art.art(sensor)
  face.layers[#face.layers+1]=art.light(sensor)
  s.sprites[dir]=face
  s.circuit_wire_connection_points[i]={
    wire={red={-.1875,-.5625},green={.1875,-.5625}},
    shadow={red={.5625,.0625},green={.9375,.0625}}}
end

local b=station(beacon,3,900,100,20,{part("steel-plate",20),part("engine-unit",10),
    part("processing-unit",10),part("vitrea-industrial-diamond",4),
    part("vitrea-resonance-dampening-foundation",4)},500,
  {"vitrea-"..sensor,"vitrea-seismic-insulation"})
b.type="electric-energy-interface"
-- Input-only electric interfaces do not advance their native animation
-- at full load. Use the first pose for previews, ghosts and power loss.
-- Sort the working body between the idle sprite and the enamel mask.
b.picture=art.art(beacon)
local drive=table.deepcopy(b.picture.layers[1])
drive.type,drive.name="animation","vitrea-resonance-stroke"
drive.line_length,drive.frame_count,drive.animation_speed=10,60,1
drive.shift[2]=drive.shift[2]-1/128
-- Only the extension past the fixed ground shadow needs a moving layer.
local cast={type="animation",name="vitrea-resonance-cast",
  filename="__vitrea__/graphics/roadmap/resonance-beacon-cast.png",
  width=128,height=64,line_length=10,frame_count=60,animation_speed=1,
  draw_as_shadow=true,scale=.5,shift={2.5,.75}}
b.gui_mode="none"
local demand=require("shared.config.enemies").beacon_mw
s.localised_description=require("shared.config.resonance").storm_text("entity-description."..s.name)
b.localised_description={"entity-description."..b.name,tostring(demand)}
b.energy_source={type="electric",usage_priority="secondary-input",buffer_capacity=(demand/10).."MJ",
                 input_flow_limit=(demand*2).."MW",output_flow_limit="0W",drain="0W"}
b.energy_usage,b.energy_production=demand.."MW","0W"
data:extend{s,b,drive,cast}
