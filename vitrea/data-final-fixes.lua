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
  -- A beam attached to its shooter reuses the first shot's effects. Give
  -- each pulse its own lifetime while retaining the native aim and offsets.
  if attack.type=="beam" then
    beam.add_to_shooter=false
    if not beam.duration or beam.duration==0 or beam.duration>14 then beam.duration=14 end
    -- The runtime AttackParameters omits the rotating barrel offset.
    local offset=attack.source_offset or {0,0}
    data:extend{{type="mod-data",name="vitrea-laser-barrel",data={
      x=offset.x or offset[1],y=offset.y or offset[2],directions=attack.source_direction_count
    }}}
  end
  local effects={{type="script",effect_id="vitrea-laser-volley"}}
  for _,effect in each(beam.source_effects) do
    if effect.effect_id~="vitrea-laser-volley" then effects[#effects+1]=effect end
  end
  beam.source_effects=effects
  -- Leave a little room for idle drain between firing and impact.
  local source=laser.energy_source
  if source.type~="electric" then return end
  local cost=util.parse_energy(attack.ammo_type.energy_consumption or "0J")
  local drain=util.parse_energy(source.drain or "0W")
  local capacity=math.ceil(cost*3)+math.max(1000,math.ceil(drain))
  if not source.buffer_capacity or util.parse_energy(source.buffer_capacity)<capacity then
    laser.energy_source=table.deepcopy(source)
    laser.energy_source.buffer_capacity=(capacity/1000).."kJ"
  end
end

local laser=data.raw["electric-turret"]["laser-turret"]
enable_volleys(laser)
-- Avoid wasting charge or fuel on the immune Glass brood.
local function ignore_brood(turret)
  if not turret then return end
  local mask=turret.ignore_target_mask or {}
  turret.ignore_target_mask=table.deepcopy(mask)
  for _,name in ipairs{"vitrea-brood","vitrea-swarmhost"} do
    local present=false
    for _,other in ipairs(mask) do if other==name then present=true break end end
    if not present then table.insert(turret.ignore_target_mask,name) end
  end
end
ignore_brood(laser)
ignore_brood(data.raw["fluid-turret"]["flamethrower-turret"])

-- The original brood retains its physical and explosion immunities.
-- scripts/brood/combat.lua identifies pellets, rockets and railgun hits
-- from damage events. Magazines use a masked hit with native modifiers.
local function brood_hit(effect)
  -- Keep the actual damage effect's probability, repetitions and modifiers.
  local hit=table.deepcopy(effect)
  hit.damage.type,hit.damage.amount="vitrea-bullet",hit.damage.amount*2
  return {type="nested-result",show_in_tooltip=false,
    action={type="direct",filter_enabled=true,trigger_target_mask={"vitrea-brood"},
      action_delivery={type="instant",target_effects=hit}}}
end

-- Ammo source types may share an entire list, or just an entry inside two
-- different lists. Append once for each original slot in the list we extend.
local function append_hit(seen,list,index,hit)
  local slots=seen[list] or {}
  if slots[index] then return end
  slots[index]=true
  seen[list]=slots
  list[#list+1]=hit
end

local function mark_magazine(t,seen)
  for i,trigger in each(t.action) do
    if trigger.type=="direct" then
      local deliveries=trigger.action_delivery
      for j,delivery in each(deliveries) do
        local effects=delivery.target_effects
        if delivery.type=="instant" then
          for k,effect in each(effects) do
            if effect.type=="damage" and effect.damage.type=="physical" then
              -- Only append to existing arrays. Keep single effects addressable
              -- for mods which subsequently edit target_effects.damage.
              if not effects.type then
                append_hit(seen,effects,k,brood_hit(effect))
              elseif not deliveries.type then
                append_hit(seen,deliveries,j,{type="instant",target_effects=brood_hit(effect)})
              elseif not t.action.type then
                local extra=table.deepcopy(trigger)
                extra.action_delivery.target_effects=brood_hit(effect)
                extra.action_delivery.source_effects=nil
                append_hit(seen,t.action,i,extra)
              end
            end
          end
        end
      end
    end
  end
end
for _,name in ipairs{"firearm-magazine","piercing-rounds-magazine","uranium-rounds-magazine"} do
  local ammo=data.raw.ammo[name]
  if ammo and ammo.ammo_category=="bullet" and ammo.ammo_type then
    -- Other magazines may still reference the original table.
    ammo.ammo_type=table.deepcopy(ammo.ammo_type)
    local seen={}
    if ammo.ammo_type.action then mark_magazine(ammo.ammo_type,seen)
    else for _,t in ipairs(ammo.ammo_type) do mark_magazine(t,seen) end end
  end
end
local resists={}
for name in pairs(data.raw["damage-type"]) do
  if name~="vitrea-bullet" and name~="vitrea-prism" then
    resists[#resists+1]={type=name,percent=100}
  end
end
-- A third-party clone can inherit the brood mask but have its own armour.
local function armour(class,slug)
  local entity=data.raw[class]["vitrea-"..slug]
  if entity then entity.resistances=table.deepcopy(resists) end
end
for _,prefix in ipairs{"","medium-","big-","behemoth-"} do
  armour("unit",prefix.."shard-runner")
  armour("unit",prefix.."shard-thrower")
  armour("unit",prefix.."mirrorback")
  armour("turret",prefix.."crystal-worm")
end
armour("unit","brood-carrier")
armour("unit","burrowing-carrier")
armour("simple-entity-with-force","brood-nest")
armour("simple-entity-with-force","thrower-nest")

-- A Swarmhost also takes the native damage of bullets, pellets, railgun
-- rounds and rockets. Retain the brood's immunity to other damage types,
-- including ones introduced by other mods.
local host=data.raw.unit["vitrea-crystal-swarmhost"]
if host then
  host.resistances={}
  for _,r in ipairs(resists) do
    if r.type~="physical" and r.type~="explosion" then
      host.resistances[#host.resistances+1]=table.deepcopy(r)
    end
  end
end

require("prototypes.orbit")
require("prototypes.export-upgrades")
