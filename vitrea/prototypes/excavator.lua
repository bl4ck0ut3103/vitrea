-- The native drill handles targeting, quality, ore depletion, module rolls,
-- circuits and output. A tool slot meters wear while a separate motor draws
-- electricity, following the same load model as Vitrea's Light collector.
local config=require("shared.config.mining")
local id="vitrea-crystal-excavator"
require("prototypes.cutting-dust")
require("prototypes.mill-signals")
local path="__vitrea-graphics-2__/graphics/crown-mill/"
local icon="__vitrea__/icons/crystal-excavator.png"
local bit="__vitrea__/icons/diamond-drill-bit.png"
local function art(file,w,h,x,y)
  return {filename=path..file..".png",width=w,height=h,scale=.5,shift={x,y}}
end
-- Blender projects 64 source pixels per tile. The atlas compiler records
-- the double-pixel offset from the world anchor for each trimmed frame.
-- Keep the native placement preview and output vector on the same bearing.
-- Full stacks extend higher than a flat belt. Let the outlet hood mask
-- their tops as well, particularly where the north belt passes the race.
local foundation={always_draw=true,render_layer="object"}
local reflected=table.deepcopy(foundation)
local views={base="north_animation",["base-1"]="east_animation",
             ["base-2"]="south_animation",["base-3"]="west_animation"}
-- The camera foreshortens the mill's front wall. Extend the visible load
-- path to the tile edge below it. The cleats form opposing pairs, so their
-- screen projection is the same when mirrored. Only the south discharge
-- has a gap instead of the centre splice. Never draw over the actual belt.
-- The roller deck fills that gap when a player uses inserters, not a belt.
-- "floor" is immediately below Factorio's "transport-belt" render layer.
local rollers=art("roller-deck",96,80,0,3)
local trench={always_draw=true,render_layer="floor",south_animation=rollers}
local function anchor_layer(frame,kind,south)
  local file=south and "cleats-open" or "cleats"
  if kind=="shadow" then file=file.."-shade"
  elseif kind=="paint" then file="cleats-open-paint" end
  local cleat=art(file,512,112,0,178/64)
  if kind=="paint" then cleat.flags={"mask"} end
  if kind=="preview" and south then return {layers={rollers,cleat,frame}} end
  return {layers={cleat,frame}}
end
local expand=table.unpack or unpack
for _,sheet in ipairs{"factory","large","medium","small"} do
  for _,frame in ipairs(require("graphics.crown-mill."..sheet)) do
    local name,page,x,y,w,h,dx,dy=expand(frame)
    local p=art(page==0 and "cores" or sheet.."-"..page,w,h,dx/128,dy/128)
    p.x,p.y=x,y
    local base=name:gsub("%-flip$","")
    if views[base] then
      local body=name==base and foundation or reflected
      -- Factorio draws the cursor over the entire world. Let the ore show
      -- through the deck, then fit the solid deck when the drill is built.
      p=anchor_layer(p,"base",base=="base-2")
      local preview=table.deepcopy(p)
      for _,layer in ipairs(preview.layers) do layer.tint={.32,.32,.32,.32} end
      body[views[base]]=preview
      -- Cancel the one-pixel sorting offset beneath the moving parts.
      for _,layer in ipairs(p.layers) do layer.shift[2]=layer.shift[2]+1/64 end
      p.type,p.name="sprite",id.."-"..name
      data:extend{p}
    else
      local kind=base:match("^[a-z]+")
      if kind=="paint" then p.flags={"mask"} end
      if kind=="paint" or kind=="shadow" or kind=="preview" then
        p=anchor_layer(p,kind,base==kind.."-2")
      end
      p.type,p.name="sprite",id.."-"..name
      data:extend{p}
    end
  end
end
-- The same near rail sits in front of the formation on both a blueprint
-- and a built mill. Keep it separate from the deck behind the crystal.
local rail=table.deepcopy(data.raw.sprite[id.."-race"])
rail.name,rail.type=nil,nil
local rim={always_draw=true,render_layer="higher-object-under"}
for _,face in pairs(views) do rim[face]=rail end
-- Limit nearby simultaneous mills to one of each mechanical transient.
-- The subdued continuous motor remains tied to native drill activity.
local function sound(filename,volume)
  return {filename="__vitrea__/sound/Crown"..filename..".ogg",volume=volume}
end
local cues={
  {"lock","Seat",.61},
  {"feed","Feed",.46},{"back","Return",.41},{"index","Travel",.56},
  {"cut0","Cut0",.64},{"cut1","Cut1",.64},{"cut2","Cut2",.64},
  {"break","Break",.75}
}
for _,cue in ipairs(cues) do
  data:extend{{type="sound",name=id.."-"..cue[1],variations={sound(cue[2],cue[3])},
    audible_distance_modifier=.65,
    aggregation={max_count=1,remove=true,count_already_playing=true,priority="closest"}}}
end
data:extend{
  {type="burner-usage",name="vitrea-cutting",
    empty_slot_sprite={filename=bit,size=64,flags={"gui-icon"}},
    icon={filename=bit,size=64,flags={"icon"}},
    empty_slot_caption={"vitrea-tools.slot"},empty_slot_description={"vitrea-tools.durability"},
    no_fuel_status={"vitrea-tools.missing"},accepted_fuel_key="vitrea-tools.accepted",
    burned_in_key="vitrea-installed-in"}
}
-- Small fragments catch the light above the separate powder pass.
for i,colour in ipairs{{.66,.46,1},{.45,.75,1},{.85,.78,1}} do
  local chip={type="optimized-particle",name="vitrea-cutting-chip-"..i,
    life_time=22,fade_away_duration=9,vertical_acceleration=.007,
    render_layer="higher-object-above",render_layer_when_on_ground="lower-object",
    pictures={{filename="__vitrea__/icons/prismatic-crystal.png",size=64,scale=.033+.009*i,
      tint=colour,draw_as_glow=(i==2)}}}
  data:extend{chip}
  for _,kind in ipairs{"carbonic","sulfur"} do
    local other=table.deepcopy(chip)
    local item=kind=="sulfur" and "sulfur" or "carbon"
    other.name="vitrea-cutting-chip-"..kind.."-"..i
    other.pictures[1].filename=data.raw.item[item].icon
    other.pictures[1].tint=nil
    other.pictures[1].draw_as_glow=i==2 and kind=="sulfur"
    data:extend{other}
  end
end
-- The full deck and moving parts attach in the same build event.
local reference=data.raw["mining-drill"]["electric-mining-drill"]
local drill={
  type="mining-drill",name=id,icon=icon,icon_size=64,
  localised_description={"entity-description."..id,tostring(config.batch),tostring(config.prismatic_rate),
    tostring(config.bulk_rate),tostring(config.output_limit),tostring(config.buffer_slots)},
  additional_pastable_entities={"requester-chest"},
  flags={"placeable-player","player-creation"},max_health=1500,
  build_sound=table.deepcopy(data.raw["utility-sounds"].default.build_huge),
  impact_category="metal",dying_explosion="big-explosion",
  minable={mining_time=.7,result=id},
  collision_box={{-3.34,-3.34},{3.34,3.34}},selection_box={{-3.5,-3.5},{3.5,3.5}},
  surface_conditions={{property="vitrea",min=1,max=1}},
  energy_source={type="burner",fuel_categories={"vitrea-drill-bit"},fuel_inventory_size=1,
    burner_usage="vitrea-cutting",effectivity=1,hide_from_stats=true},
  energy_usage=config.power_mw.."MW",
  resource_categories={"vitrea-reef"},require_resources_to_place=true,
  resource_searching_radius=.49,resource_drain_rate_percent=100,
  quality_affects_mining_radius=false,quality_affects_module_slots=false,
  mining_speed=config.mining_speed,vector_to_place_result={0,0},module_slots=config.module_slots,
  -- The feed governor meters research before the engine advances. Keep
  -- even a same-tick module or beacon change below a single native cycle
  -- (6/80 regular, 12/80 bonus). Never queue uncapped research output.
  uses_force_mining_productivity_bonus=false,
  effect_receiver={speed_limits={low=config.min_effect,high=config.max_speed_bonus},
    productivity_limits={low=config.min_effect,high=config.max_productivity_bonus}},
  allowed_effects={"quality","speed","productivity","pollution","consumption"},
  circuit_wire_max_distance=12,circuit_connector=table.deepcopy(reference.circuit_connector),
  placeable_position_visualization=table.deepcopy(data.raw["mining-drill"].pumpjack.placeable_position_visualization),
  use_mirroring=true,
  graphics_set_flipped={animation={filename="__core__/graphics/empty.png",size=1},
    working_visualisations={reflected,trench,rim}},
  graphics_set={animation={filename="__core__/graphics/empty.png",size=1},
    working_visualisations={foundation,trench,rim}},
  working_sound={sound=sound("Idle",.38),max_sounds_per_prototype=2,fade_in_ticks=12,fade_out_ticks=15},
  open_sound=reference.open_sound,close_sound=reference.close_sound,
  resistances={{type="fire",percent=70}}
}
-- Only the Crown Mill seats over a solid crystal root. Keep collisions
-- against belts, structures, the light network and ground rail signals.
drill.collision_mask=require("collision-mask-util").get_default_mask("mining-drill")
drill.collision_mask.layers.is_lower_object=nil
drill.collision_mask.layers.floor=true
local motor=table.deepcopy(data.raw["electric-energy-interface"]["vitrea-collector-load"])
motor.name="vitrea-excavator-drive"
motor.localised_name={"entity-name."..id}
motor.icon=icon
motor.collision_box=table.deepcopy(drill.collision_box)
-- Eight productivity modules plus speed beacons can exceed 8 MW.
motor.energy_source.buffer_capacity="5MJ"
motor.energy_source.input_flow_limit="80MW"
motor.energy_source.emissions_per_minute={pollution=8}
motor.energy_usage="0W"
motor.working_sound=nil
local buffer={
  type="container",name="vitrea-excavator-buffer",icon=icon,icon_size=64,
  localised_name={"vitrea-buffer.title"},flags=table.deepcopy(motor.flags),
  hidden=true,hidden_in_factoriopedia=true,selectable_in_game=false,
  collision_box={{-.4,-.4},{.4,.4}},collision_mask={layers={}},
  allow_copy_paste=false,inventory_size=config.buffer_slots,quality_affects_inventory_size=false,
  picture={filename="__core__/graphics/empty.png",size=1}
}
data:extend{drill,motor,buffer}

-- A real, matching belt tile underneath the outlet lets the adjacent
-- player belt draw its continuous section and move stacked items natively.
for _,name in ipairs{"transport-belt","fast-transport-belt","express-transport-belt","turbo-transport-belt"} do
  local src=data.raw["transport-belt"][name]
  if src then
    local belt={
      type="transport-belt",name="vitrea-excavator-"..name,icon=icon,icon_size=64,
      localised_name={"entity-name."..id},flags=table.deepcopy(motor.flags),
      collision_box={{-.4,-.4},{.4,.4}},collision_mask={layers={transport_belt=true}},
      hidden=true,hidden_in_factoriopedia=true,selectable_in_game=false,
      allow_copy_paste=false,speed=src.speed,belt_animation_set=table.deepcopy(src.belt_animation_set),
      animation_speed_coefficient=src.animation_speed_coefficient,
    }
    data:extend{belt}
  end
end
