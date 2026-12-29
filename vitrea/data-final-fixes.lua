local function each(v)
  return ipairs(v and v.type and {v} or v or {})
end

-- Mods such as Velora clone the stock turret during data.lua. Keep its direct
-- action and beam delivery addressable even after the last loading stage.
local function primary_beam(ammo)
  for _,action in each(ammo and ammo.action) do
    if action.type=="direct" then
      for _,delivery in each(action.action_delivery) do
        if delivery.type=="beam" then return delivery end
      end
    end
  end
end

local function enable_volleys(laser)
  local attack=laser and laser.attack_parameters
  if not attack or (attack.type~="beam" and attack.type~="projectile") then return end
  -- Some mods share the attack or energy source with another turret.
  attack=table.deepcopy(attack)
  local beam=primary_beam(attack.ammo_type)
  if not beam then return end
  laser.attack_parameters=attack
  -- A continuous beam fires its source effects only once. Use a short pulse
  -- per shot so the callback precedes each debit and the following damage.
  if attack.type=="beam" then
    attack.type="projectile"
    attack.projectile_creation_distance=0
    attack.projectile_center={0,-1}
    attack.ammo_type.target_type="entity"
    beam.duration=14
    beam.source_offset={0,-0.4}
    attack.source_direction_count,attack.source_offset=nil,nil
  end
  local effects={{type="script",effect_id="vitrea-laser-volley"}}
  for _,effect in each(beam.source_effects) do effects[#effects+1]=effect end
  beam.source_effects=effects
  -- Allow three 800 kJ pulses without reducing a larger modded reserve.
  local source=laser.energy_source
  if source.type=="electric" and (not source.buffer_capacity or util.parse_energy(source.buffer_capacity)<2401000) then
    laser.energy_source=table.deepcopy(source)
    laser.energy_source.buffer_capacity="2401kJ"
  end
end

local laser=data.raw["electric-turret"]["laser-turret"]
enable_volleys(laser)
-- Avoid wasting charge or fuel on the immune Glass brood.
for _,turret in pairs{laser,data.raw["fluid-turret"]["flamethrower-turret"]} do
  turret.ignore_target_mask=table.deepcopy(turret.ignore_target_mask or {})
  table.insert(turret.ignore_target_mask,"vitrea-brood")
end

-- Physical damage is also used for melee, shotgun pellets and cannon shells.
-- A second, mask-limited bullet hit lets the engine apply the firing weapon's
-- modifiers without also admitting those other attacks or buffing Nauvis DPS.
local function mark_magazine(t)
  for _,trigger in each(t.action) do
    if trigger.type=="direct" then
      for _,delivery in each(trigger.action_delivery) do
        if delivery.type=="instant" then
          local original=delivery.target_effects
          local effects={}
          for _,effect in each(original) do
            effects[#effects+1]=effect
            if effect.type=="damage" and effect.damage.type=="physical" then
              effects[#effects+1]={
                type="nested-result",show_in_tooltip=false,
                -- Direct triggers ignore target masks unless filtering is enabled.
                action={type="direct",filter_enabled=true,trigger_target_mask={"vitrea-brood"},
                  action_delivery={type="instant",target_effects={
                    type="damage",damage={type="vitrea-bullet",amount=effect.damage.amount*2}
                  }}}
              }
            end
          end
          if original then delivery.target_effects=effects end
        end
      end
    end
  end
end
for _,ammo in pairs(data.raw.ammo) do
  if ammo.ammo_category=="bullet" and ammo.ammo_type then
    ammo.ammo_type=table.deepcopy(ammo.ammo_type)
    if ammo.ammo_type.action then mark_magazine(ammo.ammo_type)
    else for _,t in ipairs(ammo.ammo_type) do mark_magazine(t) end end
  end
end
local resists={}
for name in pairs(data.raw["damage-type"]) do
  if name~="vitrea-bullet" and name~="vitrea-prism" then
    resists[#resists+1]={type=name,percent=100}
  end
end
-- The hidden vitrea-burrowing-carrier inherits the same brood mask. Apply
-- the armour after all variants have been registered, including that form.
for _,class in ipairs{"unit","simple-entity-with-force","turret"} do
  for _,entity in pairs(data.raw[class]) do
    for _,mask in ipairs(entity.trigger_target_mask or {}) do
      if mask=="vitrea-brood" then
        entity.resistances=table.deepcopy(resists)
        break
      end
    end
  end
end

require("prototypes.orbit")
