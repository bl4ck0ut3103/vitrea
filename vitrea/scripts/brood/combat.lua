-- Vitrea combat. No idle laser scan. Each stock pulse pairs one pre-debit
-- trigger with its native damage event, including after a save/load boundary.
local planet=require("scripts.world.planet")
local M = {events={}}
local ports=require("shared.optical-ports")
local V = defines.events
local HEAVY = "vitrea-mirrorback"
local brood=require("scripts.brood.brood")
local preview=require("scripts.brood.prism-preview")
local combat=require("shared.config.combat")
local prism=combat.prism
local BROOD=brood.kinds
for _,k in ipairs{"unit_name","wave_size","register_nest","register_worm","adopt_guard","take_guard"} do
  M[k]=brood[k]
end
for event,fn in pairs(brood.events) do M.events[event]=fn end
local GUN = "vitrea-prism-turret"
local TECH = "vitrea-laser-turret-multi-targeting-"
local optics
function M.bind_optics(module) optics=module end
local function state() return storage.vitrea_combat end
local function dist2(a,b)
  return (a.x-b.x)^2 + (a.y-b.y)^2
end
local function pulse(t,to,duration,tick)
  local p = t.position
  local surface=t.surface
  -- Match RotatedAnimation.apply_projection before rounding to a head pose.
  -- The slide returns to the idle stop on the very tick the beam appears.
  -- These are the projected radii and height of the Blender flash aperture.
  local yaw=t.orientation*2*math.pi
  local pose=math.floor(math.atan2(math.sin(yaw),math.sqrt(2)*math.cos(yaw))*32/math.pi+.5)
  local a=pose*math.pi/32
  local offset={.8778538073*math.sin(a),-.8963041317-.7243993555*math.cos(a)}
  local x,y=offset[1],offset[2]
  -- The rear-facing lens is behind the upper lip. Trim the occluded part
  -- of the ray along its own axis. At due north the bezel hides 15.4 px
  -- at 64 px/tile. Its projected depth falls to zero at a side view.
  if math.cos(a)>0 then
    local dx,dy=to.x-(p.x+x),to.y-(p.y+y)
    local length=math.sqrt(dx*dx+dy*dy)
    if length>0 then
      local fraction=math.min(.6,.24*math.cos(a)/length)
      x,y=x+fraction*dx,y+fraction*dy
    end
  end
  local from={entity=t,offset={x,y}}
  rendering.draw_animation{animation="vitrea-flash-ring",surface=surface,target=from,
    animation_frame=0,x_scale=.24,y_scale=.24,animation_speed=1.6,time_to_live=10,render_layer="light-effect"}
  local ray=ports.ray({x=p.x+x,y=p.y+y},to,"prism")
  ray.surface,ray.time_to_live=surface,duration
  local layers={rendering.draw_animation(ray)}
  local function contact(target,size)
    layers[#layers+1]=rendering.draw_animation{animation="vitrea-prism-contact",surface=surface,
      target=target,x_scale=size,y_scale=size,time_to_live=duration,render_layer="light-effect"}
  end
  contact(from,.43)
  contact(to,.62)
  -- The native beam owns the positional loop. Neither its sound nor the
  -- graphics deliver an attack. They expire with this shot's blind window.
  local audio=surface.create_entity{name="vitrea-prism-beam",force=t.force,position=p,
    source=t,source_offset=offset,target_position=to,duration=duration}
  local active=state().beams
  active[#active+1]={turret=t,angle=t.orientation,lines=layers,sound=audio,release=tick+duration}
end

-- Engine beam expiry and render TTL are processed in different phases.
-- Retire both at the actual wake tick, even if the primary enemy died.
-- Only active shots need attention, never idle turrets.
local function hold_beams(s,tick)
  local active=s.beams
  for i=#active,1,-1 do
    local b=active[i]
    if tick>=b.release or not b.turret.valid then
      if b.sound and b.sound.valid then b.sound.destroy() end
      for _,line in ipairs(b.lines) do if line.valid then line.destroy() end end
      active[i]=active[#active]
      active[#active]=nil
    elseif b.turret.orientation~=b.angle then
      -- A kill can trigger early target acquisition. Keep the lens on
      -- the original impact until the existing discharge is complete.
      b.turret.orientation=b.angle
    end
  end
end

-- Read the final prototype once per load. Other mods may change the price
-- or add deliveries even after our data-final-fixes stage.
local laser
local function laser_settings(t)
  if laser then return laser end
  local proto=t.prototype
  local attack=proto.attack_parameters
  local ammo=attack.ammo_type or {}
  local barrel=prototypes.mod_data["vitrea-laser-barrel"]
  laser={cost=ammo.energy_consumption or 0,attack=proto.attack_target_mask,
    ignore=proto.ignore_target_mask or {},allowed={},min_range2=(attack.min_range or 0)^2,
    barrel=barrel and barrel.data}
  for _,action in ipairs(ammo.action or {}) do
    for _,delivery in ipairs(action.action_delivery or {}) do
      if delivery.type=="beam" then
        for _,fx in ipairs(delivery.source_effects or {}) do
          if fx.effect_id=="vitrea-laser-volley" then
            laser.beam=delivery.beam
            laser.offset=delivery.source_offset or {0,0}
            laser.duration=math.max(1,math.min(14,delivery.duration or 14))
            laser.trim=attack.type=="beam" and delivery.beam=="laser-beam" and not delivery.add_to_shooter
            return laser
          end
        end
      end
    end
  end
  return laser
end

-- The beam delivery has a fixed offset. The barrel offset rotates with the
-- projected and quantised pose of the turret head.
local function laser_origin(t)
  local p=t.position
  local b=laser.barrel
  if not b then return {p.x,p.y-.8} end
  local yaw=t.orientation*2*math.pi
  local angle=math.atan2(math.sin(yaw),math.sqrt(2)*math.cos(yaw))
  local count=b.directions
  if count and count>0 then
    local step=2*math.pi/count
    angle=math.floor(angle/step+.5)*step
  end
  local x,y=b.x,b.y
  local c,s=math.cos(angle),math.sin(angle)
  local d=laser.offset
  return {p.x+(d.x or d[1])+x*c-y*s,
          p.y+(d.y or d[2])+(x*s+y*c)/math.sqrt(2)}
end

local function laser_pulse(surface,from,to,lines)
  local function line(width,color)
    lines[#lines+1]=rendering.draw_line{surface=surface,from=from,to=to,time_to_live=laser.duration,
      width=width,color=color}
  end
  line(4,{.79,.05,.13,.8})
  line(1.5,{1,.8,.81,1})
end

local function can_target(e)
  local name=e.name
  if laser.allowed[name]~=nil then return laser.allowed[name] end
  local allowed=not laser.attack
  for mask in pairs(e.prototype.trigger_target_mask) do
    if laser.ignore[mask] then allowed=false break end
    if laser.attack and laser.attack[mask] then allowed=true end
  end
  laser.allowed[name]=allowed
  return allowed
end

-- Keep only the best two candidates, respecting both priority lists and
-- diplomacy. Stable ordering for ties comes from the deterministic search.
local target_types={"unit","spider-unit","unit-spawner","turret","ammo-turret","electric-turret",
  "fluid-turret","artillery-turret","character","car","spider-vehicle","simple-entity-with-force",
  "asteroid","segment","segmented-unit"}
local function nearby(t,main)
  local pos,force = t.position,t.force
  local range=t.prototype.turret_range * t.quality.range_multiplier
  local priority,strict={},t.ignore_unprioritised_targets
  for i,proto in pairs(t.priority_targets) do priority[proto.name]=i end
  local found,scores={},{}
  for _,e in ipairs(t.surface.find_entities_filtered{type=target_types,position=pos,radius=range}) do
    if e~=main and e.destructible and e.health and e.health>0 and
      not BROOD[e.name] and
      (not strict or priority[e.name]) and e.is_military_target and force.is_enemy(e.force) and can_target(e) then
      local distance=dist2(pos,e.position)
      local score=(priority[e.name] or 1000)*1000000+distance
      if distance>=laser.min_range2 and score<(scores[2] or math.huge) then
        if score<(scores[1] or math.huge) then
          scores[2],found[2]=scores[1],found[1]
          scores[1],found[1]=score,e
        else
          scores[2],found[2]=score,e
        end
      end
    end
  end
  return found
end

local function prepare_volley(t,tick)
  -- At high firing speeds the previous pulse can still be visible. Retire
  -- only the spent stock beam and the lines belonging to that same shot.
  local shots=state().shots
  local last=shots[t.unit_number]
  local settings=laser_settings(t)
  if last and last.beam then
    if settings.trim and last.beam.valid then last.beam.destroy() end
    if last.lines then
      for _,line in ipairs(last.lines) do if line.valid then line.destroy() end end
    end
  end
  local tech=t.force.technologies
  local extra=tech[TECH.."2"].researched and 2 or (tech[TECH.."1"].researched and 1 or 0)
  local research=tech["vitrea-laser-turret-efficiency"]
  local level=math.max(0,research.level-(research.researched and 0 or 1))
  local cost=settings.cost
  local price=combat.laser_cost(cost,level)
  if price>0 then extra=math.max(0,math.min(extra,math.floor(t.energy/price)-1)) end
  shots[t.unit_number]={tick=tick,price=price,credit=cost-price,
    extra=extra,target=t.shooting_target}
end

local function fire_extras(t,ev)
  local s=state()
  local pending=s.shots[t.unit_number]
  if not pending or pending.beam or ev.tick-pending.tick>1 then return end
  -- An instant hit or a secondary beam can arrive before the primary one.
  local source=ev.source
  if not source or not source.valid or source.type~="beam" or
    source.name~=laser_settings(t).beam or (pending.target and pending.target~=ev.entity) then return end
  -- Mark the shot before damage(), which synchronously emits its own event.
  pending.beam=source
  -- A save from 1.0.3 can still have a shot in flight at the old price.
  local credit=pending.credit or math.max(0,math.min(800000,laser.cost)-pending.price)
  local n=pending.extra
  if pending.price>0 then n=math.min(n,math.floor((t.energy+credit)/pending.price)) end
  local selected=n>0 and nearby(t,ev.entity) or {}
  n=math.min(n,#selected)
  -- The engine has already charged for the primary pulse.
  if credit>0 or n*pending.price>0 then t.energy=math.max(0,t.energy+credit-n*pending.price) end
  if n==0 then return end
  local from=laser_origin(t)
  pending.lines={}
  for i=1,n do
    local e=selected[i]
    if e.valid and t.valid then
      laser_pulse(t.surface,from,e.position,pending.lines)
      e.damage(ev.original_damage_amount,t.force,"laser",t,t)
    elseif t.valid then
      t.energy=t.energy+pending.price
    end
  end
end

-- Prism flash. The beam spends its energy at one point. Scattered light
-- briefly dazzles hostile creatures without damaging other targets.
-- Resolve upgrades on impact for the firing force, including existing turrets.
function M.flash_settings(force)
  local tech = force.technologies
  local radius = tech[GUN.."-blind-radius-2"].researched and 3
              or tech[GUN.."-blind-radius-1"].researched and 2 or 1
  local duration = tech[GUN.."-blind-duration-2"].researched and 3
                or tech[GUN.."-blind-duration-1"].researched and 2 or 1
  return prism.radius[radius], prism.duration[duration]
end
preview.register(M.events,M.flash_settings)

local function stun(s,unit,tick,duration)
  local id=unit.unit_number
  if not id then return end
  local current=s.blind[id]
  if not current and unit.disabled_by_script then return end
  local release=tick+duration
  -- A shorter flash from another force cannot end an existing stun early.
  if current and current.release>=release then return end
  if not current then
    unit.disabled_by_script=true
    if not unit.disabled_by_script then return end
    current={unit=unit}
    s.blind[id]=current
  end
  current.release=release
  -- Refresh a single deadline. Work per tick is proportional to expirations.
  local due=s.wake[release] or {}
  due[#due+1]=id
  s.wake[release]=due
  if current.marker and current.marker.valid then current.marker.destroy() end
  current.marker=rendering.draw_animation{animation="vitrea-dazzled",surface=unit.surface,
    target={entity=unit,offset={0,-1}},animation_speed=0.55,render_layer="light-effect",time_to_live=duration}
end

local function flash(t,e,tick)
  local surface,at,force=e.surface,e.position,t.force
  if not force.is_enemy(e.force) then return end
  local radius,duration=M.flash_settings(force)
  pulse(t,at,duration,tick)
  rendering.draw_animation{animation="vitrea-flash-ring",surface=surface,target=at,
    animation_frame=0,x_scale=radius,y_scale=radius,time_to_live=16,render_layer="light-effect"}
  -- Keep the impact point even if this hit kills the primary target.
  e.damage(prism.damage,force,BROOD[e.name] and "vitrea-prism" or "laser",t,t)
  local s=state()
  for _,unit in ipairs(surface.find_entities_filtered{position=at,radius=radius,type={"unit","spider-unit"}}) do
    if unit.valid and unit.health>0 and force.is_enemy(unit.force) and
       dist2(at,unit.position)<=radius*radius then
      stun(s,unit,tick,duration)
    end
  end
end

local function wake(s,tick)
  local ids=s.wake[tick]
  if not ids then return end
  s.wake[tick]=nil
  for _,id in ipairs(ids) do
    local entry=s.blind[id]
    if entry and entry.release==tick then
      if entry.unit.valid then entry.unit.disabled_by_script=false end
      if entry.marker and entry.marker.valid then entry.marker.destroy() end
      s.blind[id]=nil
    end
  end
end

-- Projectiles dispatch their terminal actions both on impact and on expiry.
-- Sample the original target before native damage can kill it. Only heavy
-- hits have a synchronous area action, bracketed to allow nested triggers.
local contacts={}
local splinters={["vitrea-shard-splash-10"]=10,["vitrea-shard-splash-18"]=18}
local function shard_contact(ev)
  local target=ev.target_entity
  local hit=target and target.valid and target.health and target.health>0
  if ev.effect_id=="vitrea-shard-heavy" then contacts[#contacts+1]=hit and target or false end
  game.surfaces[ev.surface_index].create_entity{
    name=hit and "vitrea-shard-burst" or "vitrea-shard-fracture",position=ev.target_position,
    snap_to_grid=false}
end

M.events[V.on_script_trigger_effect]=function(ev)
  local id=ev.effect_id
  if id=="vitrea-shard-contact" or id=="vitrea-shard-heavy" then
    return shard_contact(ev)
  elseif id=="vitrea-shard-end" then
    contacts[#contacts]=nil
    return
  elseif splinters[id] then
    local primary,victim=contacts[#contacts],ev.target_entity
    if primary and victim and victim.valid and victim~=primary and victim.health then
      local cause=ev.cause_entity or ev.source_entity
      if cause and not cause.valid then cause=nil end
      local force=cause and cause.force or game.forces.enemy
      local damage=splinters[id]*(1+force.get_ammo_damage_modifier("biological"))
      victim.damage(damage,force,"physical",cause)
    end
    return
  end
  local t=ev.cause_entity or ev.source_entity
  if not t or not t.valid then return end
  if ev.effect_id=="vitrea-laser-volley" and t.name=="laser-turret" then
    prepare_volley(t,ev.tick)
  elseif ev.effect_id=="vitrea-prism-flash" and t.name==GUN then
    local target=ev.target_entity or t.shooting_target
    if target and target.valid and target.health then flash(t,target,ev.tick) end
  end
end

-- A line hit comes straight from its shooter. The selected stack is still
-- present during every hit of the shot, including the last round.
local function equipped(source,inventory,index,name)
  local slots=source.get_inventory(inventory)
  local stack=slots and index and index>0 and index<=#slots and slots[index]
  return stack and stack.valid_for_read and stack.name==name and stack
end

-- Scripts can attribute unrelated physical damage to a loaded railgun.
-- Read its native line hits once per weapon, after all mods load.
local rail_specs={}
local function rail_spec(mode)
  if rail_specs[mode] then return rail_specs[mode] end
  local ammo=prototypes.item["railgun-ammo"]
  local gun=mode=="turret" and prototypes.entity["railgun-turret"] or prototypes.item["railgun"]
  local attack=gun and gun.attack_parameters
  if not attack or not ammo or ammo.type~="ammo" or not ammo.ammo_category then return end
  local round=ammo.get_ammo_type(mode)
  local spec={hits={},category=ammo.ammo_category.name}
  for _,trigger in ipairs(round and round.action or {}) do
    if trigger.type=="line" then
      for _,delivery in ipairs(trigger.action_delivery or {}) do
        if delivery.type=="instant" then
          for _,hit in ipairs(delivery.target_effects or {}) do
            if hit.type=="damage" and hit.damage.type=="physical" and hit.damage.amount>0 then
              spec.hits[#spec.hits+1]=hit.damage.amount*(attack.damage_modifier or 1)
            end
          end
        end
      end
    end
  end
  rail_specs[mode]=spec
  return spec
end

local function railgun(source,amount)
  local turret=source.name=="railgun-turret"
  local ammo
  if turret then
    if source.type~="ammo-turret" then return false end
    ammo=equipped(source,defines.inventory.turret_ammo,1,"railgun-ammo")
  else
    if source.type~="character" or source.shooting_state.state==defines.shooting.not_shooting then return false end
    local index=source.selected_gun_index
    if not equipped(source,defines.inventory.character_guns,index,"railgun") then return false end
    ammo=equipped(source,defines.inventory.character_ammo,index,"railgun-ammo")
  end
  if not ammo then return false end
  local spec=rail_spec(turret and "turret" or "player")
  if not spec then return false end
  -- Match the loaded round, allowing for the engine's float rounding.
  -- This check never replaces the damage amount reported by the engine.
  local force=source.force
  local multiplier=ammo.quality.default_multiplier*(1+force.get_ammo_damage_modifier(spec.category))
  if turret then multiplier=multiplier*(1+force.get_turret_attack_modifier(source.name)) end
  for _,base in ipairs(spec.hits) do
    if math.abs(amount-base*multiplier)<=amount*.00001 then return true end
  end
  return false
end

local projectiles={
  rocket="explosion",["explosive-rocket"]="explosion",
  ["shotgun-pellet"]="physical",["piercing-shotgun-pellet"]="physical",
  ["vitrea-turret-shotgun-pellet"]="physical",["vitrea-turret-piercing-shotgun-pellet"]="physical"
}
local function penetrate(ev)
  local kind=BROOD[ev.entity.name]
  if not kind or kind=="swarmhost" then return end
  local source=ev.source
  if not source or not source.valid then return end
  local damage=ev.damage_type.name
  if projectiles[source.name]~=damage and
    not (damage=="physical" and source==ev.cause and railgun(source,ev.original_damage_amount)) then return end
  -- The native hit already includes weapon, quality and research bonuses.
  -- Preserve the projectile even when its shooter died during flight.
  local cause=ev.cause
  ev.entity.damage(ev.original_damage_amount,ev.force or source.force,"vitrea-bullet",
    source,cause and cause.valid and cause or nil)
end

M.events[V.on_entity_damaged]=function(ev)
  local e,src=ev.entity,ev.cause
  if not e.valid or not state() then return end
  brood.defend(ev)
  local cause=src and src.valid and src.name
  if cause=="laser-turret" and ev.damage_type.name=="laser" then fire_extras(src,ev)
  elseif ev.final_damage_amount==0 and ev.original_damage_amount>0 then penetrate(ev) end
end

local function add(e)
  if not e or not e.valid or not state() then return end
  brood.add(e)
  if e.name==GUN and not next(e.priority_targets) then
    for i,name in ipairs{"vitrea-behemoth-mirrorback","vitrea-big-mirrorback","vitrea-medium-mirrorback",
                        HEAVY,"behemoth-biter","big-biter"} do
      e.set_priority_target(i,name)
    end
  end
end
function M.init()
  preview.init(M.flash_settings)
  local s=state() or {}
  storage.vitrea_combat=s
  for _,c in pairs(s.clouds or {}) do
    if c.ring and c.ring.valid then c.ring.destroy() end
  end
  s.clouds,s.fracture=nil,nil
  s.blind=s.blind or {}
  s.wake=s.wake or {}
  s.beams=s.beams or {}
  s.shots=s.shots or {}
  brood.init(s)
  for _,surface in pairs(game.surfaces) do
    for _,e in ipairs(surface.find_entities_filtered{name=GUN}) do add(e) end
  end
end

for _,id in ipairs{V.on_built_entity,V.on_robot_built_entity,V.on_space_platform_built_entity,
                   V.script_raised_built,V.script_raised_revive} do
  M.events[id]=function(ev) add(ev.entity) end
end
M.events[V.on_entity_cloned]=function(ev) add(ev.destination) end

-- Build at most one snapshot per sampling tick. Only reefs with a nonzero
-- reading can change a collector's A signal. Never search the full set of
-- buildings in a 160-tile circle for every collector.
local ALERT_RADIUS=brood.growth_radius+48
local sampled,snapshot,origin
local function sector(x,y) return math.floor(x/ALERT_RADIUS)*32768+math.floor(y/ALERT_RADIUS) end
local function read_alarm(e,warning)
  local s=state()
  if not s or not planet.is_vitrea(e.surface) or e.surface.peaceful_mode or e.surface.no_enemies_mode then return 0 end
  if sampled~=game.tick or origin~=s then
    sampled,snapshot,origin=game.tick,{},s
    for _,r in pairs(s.reefs) do
      if (r.alert>=1 or r.release) and r.entity.valid and planet.is_vitrea(r.entity.surface) then
        local p=r.entity.position
        local k=sector(p.x,p.y)
        local b=snapshot[k] or {}
        b[#b+1]={p=p,reef=r}
        snapshot[k]=b
      end
    end
  end
  if not next(snapshot) then return 0 end
  local p,highest,seconds=e.position,0,nil
  local cell=sector(p.x,p.y)
  for i=-1,1 do
    for j=-1,1 do
      local b=snapshot[cell+i*32768+j]
      if b then
        for _,n in ipairs(b) do
          if n.reef.entity.valid and dist2(p,n.p)<=ALERT_RADIUS^2 then
            highest=math.max(highest,n.reef.alert)
            if n.reef.release then seconds=math.min(seconds or 15,math.ceil((n.reef.release-game.tick)/60)) end
          end
        end
      end
    end
  end
  if warning then return math.max(0,seconds or 0) end
  return math.floor(highest)
end

function M.alert(e) return read_alarm(e,false) end
function M.warning(e) return read_alarm(e,true) end

function M.tick(ev)
  local s,tick=state(),ev.tick
  -- Earlier playtest builds used the same mod version and had no raid queue.
  if not s.beams or not s.groups then M.init() end
  if s.beams[1] then hold_beams(s,tick) end
  wake(s,tick)
  brood.tick(s,tick,optics)
  if tick%15~=0 then return end
  for id,shot in pairs(s.shots) do if shot.tick<tick-15 then s.shots[id]=nil end end
end

return M
