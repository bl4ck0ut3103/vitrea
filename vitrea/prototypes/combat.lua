-- The Glass Brood is independent of Nauvis spawner evolution.
-- Only the stock laser's reserve and its on-shot callback are changed.
local laser = data.raw["electric-turret"]["laser-turret"]
local gun = table.deepcopy(laser)
local attack = laser.attack_parameters
local shot = attack.ammo_type.action
-- The continuous native attack reuses a single beam between shots. Dispatch
-- separate, short, native laser pulses so every volley gets its own callback
-- *before* the 800 kJ debit, then a damage event on impact one tick later.
if attack.type == "beam" and shot.type == "direct" and shot.action_delivery.type == "beam" then
  attack.type = "projectile"
  attack.projectile_creation_distance = 0
  attack.projectile_center = {0,-1}
  attack.ammo_type.target_type = "entity"
  shot.action_delivery.duration = 14
  shot.action_delivery.source_offset = {0,-0.4}
  attack.source_direction_count,attack.source_offset = nil,nil
end
-- Electric turret buffers are prototype constants. A full volley must fit in
-- the buffer, while charging rate, idle drain and native shot cost stay stock.
laser.energy_source.buffer_capacity = "2401kJ"
local pulse = {type="direct",action_delivery={type="instant",
  target_effects={{type="script",effect_id="vitrea-laser-volley"}}}}
if shot.type then
  attack.ammo_type.action = {pulse, shot}
else
  table.insert(shot, 1, pulse)
end

-- A separate category keeps laser speed/damage technologies from changing the
-- prism cycle. The surrounding flash deals no damage.
gun.name = "vitrea-prism-turret"
gun.icon = "__vitrea__/icons/prism-turret.png"
gun.icons, gun.icon_size = nil, 64
gun.minable = {mining_time=0.5,result=gun.name}
gun.fast_replaceable_group, gun.next_upgrade = nil, nil
gun.max_health = 1800
local standard = data.raw["ammo-turret"]["gun-turret"]
gun.collision_box = table.deepcopy(standard.collision_box)
gun.selection_box = table.deepcopy(standard.selection_box)
gun.rotation_speed = 0.015
gun.energy_source = {
  type="electric", buffer_capacity="3.1MJ", input_flow_limit="2.4MW",
  drain="50kW", usage_priority="primary-input"
}
-- Exact Gun turret mount, including its native colour mask and shifts.
gun.graphics_set = {base_visualisation=table.deepcopy(standard.graphics_set.base_visualisation)}
-- An independent thrust collar under the original mount. Its stationary
-- front shoes stay put when the prism rotates. No change to the Gun turret.
local mount=gun.graphics_set.base_visualisation.animation
-- Turret runtime tint means force colour, even when two players build
-- different turrets. Keep the bare metal and animate the owner's lacquer
-- separately. The painter offsets its targets by one source pixel.
local steel={.47,.45,.43,1}
local enamel
if mount and mount.layers then
  for _,part in ipairs(mount.layers) do
    if part.apply_runtime_tint then
      enamel=table.deepcopy(part)
      part.apply_runtime_tint=nil
      part.tint=steel
      break
    end
  end
  local collar={filename="__vitrea-graphics-2__/graphics/crown-mill/turret-ring.png",
    width=160,height=96,shift={0,24/64},scale=.5}
  local shade=table.deepcopy(collar)
  shade.filename="__vitrea-graphics-2__/graphics/crown-mill/turret-ring-shade.png"
  shade.draw_as_shadow=true
  table.insert(mount.layers,1,collar)
  table.insert(mount.layers,1,shade)
end
enamel=enamel or {filename="__core__/graphics/empty.png",size=1}
enamel.type,enamel.name="sprite","vitrea-prism-turret-paint-0"
enamel.line_length,enamel.apply_runtime_tint=nil,nil
local shift=enamel.shift or {0,0}
enamel.shift={shift.x or shift[1],(shift.y or shift[2])-1/64}
-- The 64-angle overlay contains only panels visible throughout the three
-- charge positions. Follow Factorio's own orientation and projection.
data:extend{enamel,{type="rotated-animation",name="vitrea-prism-crown",
  filename="__vitrea__/graphics/prism-turret-crown.png",flags={"mask"},
  width=192,height=192,scale=.5,direction_count=64,line_length=8,
  frame_count=1,shift={0,-.5625-1/64},apply_projection=true}}
gun.drawing_box_vertical_extension = 1.0
gun.energy_glow_animation, gun.water_reflection = nil, nil
gun.glow_light_intensity = 0
-- Let the engine choose another take at each trigger. A battery of
-- prisms shares two nearby flash voices and one quiet iris movement.
local function prism_sound(key,volume,count,reach,limit)
  local sound={variations={},allow_random_repeat=false,audible_distance_modifier=reach}
  for i=1,count do
    local suffix=i==1 and "" or tostring(i)
    sound.variations[i]={filename="__vitrea__/sound/Works"..key..suffix..".ogg",
      volume=volume,min_speed=.975,max_speed=1.025}
  end
  if limit then
    sound.aggregation={max_count=limit,remove=true,count_already_playing=true,priority="closest"}
  end
  return sound
end
gun.preparing_sound,gun.folding_sound=nil,nil
gun.rotating_sound={sound=prism_sound("Slew",.16,1,.32,2),fade_ticks=6}
gun.starting_attack_sound=prism_sound("Focus",.18,3,.36,1)
local function pose(charging)
  local base="__vitrea__/graphics/prism-turret"..(charging and "-focus" or "")
  local count,columns=charging and 3 or 1,charging and 12 or 8
  local head={filename=base.."-sheet.png",
    width=192,height=192,scale=.5,direction_count=64,line_length=columns,frame_count=count,shift={0,-.5625}}
  local mask=table.deepcopy(head)
  mask.filename=base.."-mask.png"
  mask.flags={"mask"}
  mask.tint=steel
  return {layers={head,mask,
    {filename=base.."-shadow.png",draw_as_shadow=true,
     width=320,height=192,scale=.5,direction_count=64,line_length=columns,frame_count=count,shift={1,0}}
  }}
end
gun.folded_animation, gun.prepared_animation = pose(), pose()
gun.preparing_animation, gun.folding_animation = pose(), pose()
gun.preparing_speed, gun.folding_speed = 0.1, 0.1
-- Round the wind-up speed up slightly. At exactly 1/24 the engine can
-- spend an extra tick preparing its second shot at double speed.
gun.starting_attack_animation, gun.starting_attack_speed = pose(true), 0.042
gun.start_attacking_only_when_can_shoot = true
gun.allow_turning_when_starting_attack = true
gun.can_retarget_while_starting_attack = false
gun.attack_parameters = {
  type="projectile",cooldown=180, range=36, ammo_category="vitrea-prism",
  projectile_creation_distance=0, projectile_center={0,-0.75},
  health_penalty=-5, range_mode="center-to-bounding-box",
  sound=prism_sound("Pulse",.23,5,.53,2),
  ammo_type={energy_consumption="3MJ",target_type="entity",
    action={type="direct",action_delivery={type="instant",
      target_effects={{type="script",effect_id="vitrea-prism-flash"}}}}}
}
data:extend{
  {type="ammo-category",name="vitrea-prism",subgroup="ammo-category",icon=gun.icon,icon_size=64},gun,
  -- One audio voice per active beam. Its lifetime comes from the same
  -- research snapshot as the line layers, with no periodic damage action.
  {type="beam",name="vitrea-prism-beam",flags={"not-on-map"},hidden=true,
    width=.25,damage_interval=1,graphics_set={},action_triggered_automatically=false,
    working_sound={sound={category="weapon",filename="__vitrea__/sound/WorksBeam.ogg",
                          volume=.37,audible_distance_modifier=.57},
      max_sounds_per_prototype=2,fade_in_ticks=1,fade_out_ticks=0,use_doppler_shift=false}},
  {type="animation",name="vitrea-prism-contact",filename="__vitrea__/graphics/prism-contact.png",
    size=128,scale=.5,frame_count=24,line_length=6,draw_as_glow=true},
  {type="animation",name="vitrea-flash-ring",filename="__vitrea__/graphics/flash-ring.png",
    size=192,scale=0.367,frame_count=16,line_length=4,draw_as_glow=true},
  {type="animation",name="vitrea-dazzled",filename="__vitrea__/graphics/dazzled.png",
    size=96,scale=0.5,frame_count=16,line_length=4,draw_as_glow=true}
}

local powder=table.deepcopy(data.raw["trivial-smoke"]["light-smoke"])
powder.name="vitrea-reef-dust"
powder.color={r=.56,g=.41,b=.56,a=.38}
powder.duration,powder.fade_in_duration,powder.fade_away_duration=40,5,32
powder.start_scale,powder.end_scale=.37,1.05
powder.affected_by_wind=false
data:extend{powder}

data:extend({
  {type="damage-type",name="vitrea-bullet"},
  {type="damage-type",name="vitrea-prism"},
  {type="trigger-target-type",name="vitrea-brood"}
})
require("prototypes.brood-strains")
-- Avoid consuming charge or fuel on immune targets. Other creatures are
-- unaffected, including enemies beside a Mirrorback.
for _,turret in ipairs{laser,data.raw["fluid-turret"]["flamethrower-turret"]} do
  turret.ignore_target_mask=table.deepcopy(turret.ignore_target_mask or {})
  table.insert(turret.ignore_target_mask,"vitrea-brood")
end
