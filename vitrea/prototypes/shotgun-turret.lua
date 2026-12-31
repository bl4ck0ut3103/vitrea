local art=require("graphics.shotgun-turret.animation")
local combat=require("shared.config.combat")
local science=require("shared.config.research")
local params=combat.shotgun
local sounds=require("__base__.prototypes.item_sounds")
local name="vitrea-shotgun-turret"
local icon="__vitrea__/icons/shotgun-turret.png"
local turret=table.deepcopy(data.raw["ammo-turret"]["gun-turret"])
turret.name=name
turret.icon,turret.icon_size,turret.icons=icon,64,nil
turret.minable={mining_time=.5,result=name}
turret.fast_replaceable_group,turret.next_upgrade=nil,nil
turret.max_health=800
turret.inventory_size,turret.automated_ammo_count=1,10
turret.rotation_speed=.015

-- Share the Gun Turret mount and Vitrea's stationary collar. The owner's
-- lacquer follows the new 64-direction head independently of the recoil.
turret.graphics_set=table.deepcopy(data.raw["electric-turret"]["vitrea-prism-turret"].graphics_set)
turret.water_reflection=nil
turret.drawing_box_vertical_extension=1
turret.folded_animation,turret.folding_animation=art.fold,art.fold
turret.prepared_animation,turret.preparing_animation=art.idle,art.idle
turret.preparing_sound,turret.folding_sound=nil,nil
-- Factorio releases the pellets at the end of the attacking phase.
-- Begin the 28-frame muzzle flash, recoil and pump stroke on release.
turret.attacking_animation,turret.attacking_speed=art.idle,1
turret.ending_attack_animation=table.deepcopy(art.fire)
for _,layer in ipairs(art.flare.layers) do
  table.insert(turret.ending_attack_animation.layers,layer)
end
turret.ending_attack_speed=.03572
turret.start_attacking_only_when_can_shoot=true
local crown=table.deepcopy(art.paint)
crown.type,crown.name="rotated-animation","vitrea-shotgun-crown"

-- Shells already place their flash one tile ahead and supply their own
-- projectile height. Keeping the origin low preserves point-blank hits.
local shotgun=data.raw.gun.shotgun.attack_parameters
-- The marker stays over the shot origin. It reports the launch immediately
-- and lands one tick later, when the engine has resolved the pellet spread.
local marker={type="optimized-particle",name="vitrea-shotgun-pulse",life_time=5,
  pictures={{filename="__core__/graphics/empty.png",size=1}},
  vertical_acceleration=-.001,regular_trigger_effect_frequency=6,
  ended_on_ground_trigger_effect={type="script",effect_id="vitrea-shotgun-ready"},
  ended_in_water_trigger_effect={type="script",effect_id="vitrea-shotgun-ready"},
  regular_trigger_effect={
    {type="script",effect_id="vitrea-shotgun-fired"},
    {type="create-particle",particle_name="shotgun-shell-particle",only_when_visible=true,
      initial_height=1,initial_vertical_speed=.055,initial_vertical_speed_deviation=.01,
      frame_speed=.4,frame_speed_deviation=.1,speed_from_center=.065,
      speed_from_center_deviation=.03,offset_deviation={{-.05,-.05},{.05,.05}}}
  }}
turret.attack_parameters={
  type="projectile",ammo_category="shotgun-shell",cooldown=params.cooldown,range=params.range,
  -- The original shot is inert. The turret's own pellets carry the damage.
  damage_modifier=0,
  projectile_creation_distance=.12,projectile_center={0,0},
  sound=table.deepcopy(shotgun.sound),
  shell_particle={name=marker.name,creation_distance=0,speed=0,starting_frame_speed=1,
    height=.014,vertical_speed=-.01},
  health_penalty=10,threatening_asteroid_penalty=-20
}

local function shell(order,id,amount)
  return {order=order,name={"","[item="..id.."] ",{"item-name."..id}},
    value=amount,show_in_tooltip=false,show_in_factoriopedia=true}
end
turret.factoriopedia_description={"vitrea-shotgun.guide"}
local function piercing(kind)
  return params.pellets.." × "..table.concat(combat.damage["vitrea-pellet-"..kind]," / ")
end
turret.custom_tooltip_fields={
  {order=1,name={"vitrea-shotgun.damage"},value={"vitrea-shotgun.full"}},
  shell(2,"shotgun-shell","12 × 8"),
  shell(3,"piercing-shotgun-shell","18 × 12"),
  shell(4,"vitrea-quartz-sabot-shells",piercing("sabot")),
  shell(5,"vitrea-crystal-lance-shells",piercing("lance"))
}

-- Only this turret's replacement pellets may pass through allied structures.
-- Leave the ammunition and the projectiles used by other weapons intact.
local function pellet(name)
  local p=table.deepcopy(data.raw.projectile[name])
  p.name="vitrea-turret-"..name
  p.force_condition="enemy"
  return p
end

data:extend{
  crown,turret,marker,
  pellet("shotgun-pellet"),pellet("piercing-shotgun-pellet"),
  {type="item",name=name,icon=icon,icon_size=64,place_result=name,default_import_location="vitrea",
    subgroup="turret",order="b[turret]-aa[vitrea-shotgun]",stack_size=10,weight=100*kg,
    inventory_move_sound=sounds.turret_inventory_move,pick_sound=sounds.turret_inventory_pickup,
    drop_sound=sounds.turret_inventory_move},
  {type="recipe",name=name,categories={"advanced-crafting"},enabled=false,energy_required=20,
    allow_quality=true,allow_productivity=false,
    ingredients={
      {type="item",name="gun-turret",amount=1},
      {type="item",name="shotgun",amount=2},
      {type="item",name="vitrea-prism-core",amount=2},
      {type="item",name="steel-plate",amount=8},
      {type="item",name="advanced-circuit",amount=4}
    },results={{type="item",name=name,amount=1}}},
  {type="technology",name=name,icon="__vitrea__/graphics/technology/shotgun-turret.png",icon_size=512,
    prerequisites={"gun-turret","vitrea-quartz-sabot-shells","vitrea-optical-science-pack"},
    effects={{type="unlock-recipe",recipe=name}},
    unit=science.unit(300,"defence","fast")}
}
