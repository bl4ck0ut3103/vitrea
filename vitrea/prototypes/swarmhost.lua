local name="vitrea-crystal-swarmhost"
local function sound(kind,volume)
  local base="__vitrea__/sound/brood/swarmhost-"..kind
  local s={category="enemy",variations={}}
  if kind=="walk" then
    s.variations[1]={filename=base..".ogg",volume=volume}
  else
    for i=1,2 do
      s.variations[i]={filename=base.."-"..i..".ogg",volume=volume}
    end
    s.aggregation={max_count=kind=="death" and 2 or 3,remove=true,count_already_playing=true}
  end
  return s
end

-- Rotated unit sprites and the scripted shell animation share a camera.
-- Each row starts with a new bearing, clockwise from north.
local function motion(state,frames,rate,bearing)
  local file="__vitrea__/graphics/swarmhost/"..state
  local function layer(suffix,size,scale,shift)
    return {filename=file..suffix..".png",usage="enemy",size=size,scale=scale,shift=shift,
      line_length=frames,frame_count=frames,animation_speed=rate,
      direction_count=not bearing and 16 or nil,y=(bearing or 0)*size}
  end
  local shadow=layer("-shadow",160,2.5,{1.75,0})
  shadow.draw_as_shadow=true
  local layers={shadow,layer("",288,1,{0,-1.07})}
  if state~="fall" then
    layers[3]=layer("-glow",144,2,{0,-1.07})
    layers[3].draw_as_glow=true
  end
  return {layers=layers}
end

local host=table.deepcopy(data.raw.unit["vitrea-behemoth-mirrorback"])
host.name=name
host.icon="__vitrea__/icons/crystal-swarmhost.png"
host.max_health=6800
host.movement_speed=.08
host.distance_per_frame=2.4/16
host.collision_box={{-1.45,-1.45},{1.45,1.45}}
host.selection_box={{-3.4,-3.8},{3.4,2.4}}
host.run_animation=motion("run",16,1)
host.working_sound={sound=sound("walk",.45),max_sounds_per_prototype=2,fade_in_ticks=8,fade_out_ticks=12}
host.dying_sound=sound("death",.62)
-- Unlike the older strains, this armour admits the magazine's original
-- physical hit. Do not apply a second hit via the brood-only ammo mask.
host.trigger_target_mask={"common","ground-unit","vitrea-swarmhost"}
host.resistances=nil

local attack=host.attack_parameters
-- Measure reach from the collision box so the jaws meet the target.
-- At .22 frames per tick the 30-tick wind-up reaches impact frame 6.
attack.range=1.5
attack.cooldown=66
attack.cooldown_deviation=0
attack.warmup=30
attack.animation=motion("attack",12,.22)
attack.sound=nil
attack.ammo_type={target_type="entity",action={type="direct",
  action_delivery={type="instant",
    source_effects={type="play-sound",sound=sound("attack",.55)},
    target_effects={type="damage",damage={type="physical",amount=130}}
  }}}

local corpse=table.deepcopy(data.raw.corpse[host.corpse])
host.corpse=name.."-corpse"
corpse.name,corpse.icon=host.corpse,host.icon
corpse.animation=motion("fall",12,1)
corpse.dying_speed=.025
data:extend{{type="trigger-target-type",name="vitrea-swarmhost"},host,corpse}

-- One 60-tick cycle per wave. Keep the fine cracks lit as the plates lift.
for i=0,15 do
  local shell=motion("release",15,.25,i)
  shell.type,shell.name="animation","vitrea-swarmhost-open-"..i
  data:extend{shell}
end
for kind,volume in pairs{open=.55,release=.57} do
  local s=sound(kind,volume)
  s.type,s.name="sound","vitrea-swarmhost-"..kind
  data:extend{s}
end
