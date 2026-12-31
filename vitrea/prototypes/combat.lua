-- Leave the stock turret available for other mods to clone until final fixes.
local combat = require("shared.config.combat")
local prism, seconds = combat.prism, combat.seconds
local gun = table.deepcopy(data.raw["electric-turret"]["laser-turret"])
-- A separate category keeps laser speed/damage technologies from changing the
-- prism cycle. The surrounding flash deals no damage.
gun.name = "vitrea-prism-turret"
gun.localised_description = {"vitrea-prism.description", tostring(prism.damage), tostring(prism.energy_mj),
  tostring(prism.radius[1]), tostring(prism.radius[3]), seconds(prism.duration[1]), seconds(prism.duration[3]),
  seconds(prism.cooldown[1]), seconds(prism.cooldown[3])}
data.raw.item[gun.name].localised_description = table.deepcopy(gun.localised_description)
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
  type="electric", buffer_capacity=prism.buffer_mj.."MJ", input_flow_limit=prism.input_mw.."MW",
  drain=prism.drain_kw.."kW", usage_priority="primary-input"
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
-- The 64-angle overlay contains only fixed panels visible throughout the
-- focus stroke. Follow Factorio's own orientation and projection.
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
  local base="__vitrea__/graphics/prism-turret"
  if charging then
    -- Twelve outward ticks, then twelve back to the exact beam origin.
    -- Reuse the same 13 physical positions on the return stroke.
    local travel={2,3,4,5,6,7,8,9,10,11,12,13,12,11,10,9,8,7,6,5,4,3,2,1}
    return {layers={
      {filename=base.."-focus-sheet.png",width=152,height=152,shift={0,-56/64},
       scale=.5,direction_count=64,frame_count=13,line_length=26,frame_sequence=travel},
      {filename=base.."-crown.png",flags={"mask"},tint=steel,
       width=192,height=192,shift={0,-.5625},scale=.5,direction_count=64,
       frame_count=1,line_length=8,repeat_count=24},
      {filename=base.."-focus-shadow.png",draw_as_shadow=true,
       width=192,height=128,shift={76/64,4/64},scale=.5,direction_count=64,
       frame_count=13,line_length=26,frame_sequence=travel}
    }}
  end
  local head={filename=base.."-sheet.png",
    width=192,height=192,scale=.5,direction_count=64,line_length=8,frame_count=1,shift={0,-.5625}}
  local mask=table.deepcopy(head)
  mask.filename=base.."-mask.png"
  mask.flags={"mask"}
  mask.tint=steel
  return {layers={head,mask,
    {filename=base.."-shadow.png",draw_as_shadow=true,
     width=320,height=192,scale=.5,direction_count=64,line_length=8,frame_count=1,shift={1,0}}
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
  type="projectile",cooldown=prism.cooldown[1], range=prism.range, ammo_category="vitrea-prism",
  projectile_creation_distance=0, projectile_center={0,-0.75},
  health_penalty=-5, range_mode="center-to-bounding-box",
  sound=prism_sound("Pulse",.23,5,.53,2),
  ammo_type={energy_consumption=prism.energy_mj.."MJ",target_type="entity",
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
