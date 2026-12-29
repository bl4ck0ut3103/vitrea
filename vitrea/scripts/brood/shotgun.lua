-- Only this turret ejects the signalling casing. Leave every ammunition
-- prototype intact, including shells shared with other mods' turrets.
local M={turret="vitrea-shotgun-turret"}
local pellets={"shotgun-pellet","piercing-shotgun-pellet"}
local counts={[pellets[1]]=12,[pellets[2]]=18}
local pi2=2*math.pi

-- The stationary casing signals twice at the same fixed-point position.
local function key(ev)
  local p=ev.source_position
  return ev.surface_index..":"..p.x..":"..p.y
end

function M.fired(ev,weapon)
  local surface=game.surfaces[ev.surface_index]
  local pos=ev.source_position
  if not (surface and pos) then return end
  local turret=surface.find_entities_filtered{name=M.turret,position=pos,limit=1}[1]
  if not turret or turret.type~="ammo-turret" then return end
  local force=turret.force
  local yaw=turret.orientation*pi2
  local bearing=math.atan2(math.sin(yaw),math.sqrt(2)*math.cos(yaw))/pi2
  local group,speeds={},{}
  local name,quality,angle
  -- The whole fresh volley starts together, with the projected weapon
  -- bearing. Reject any crossing shots or projectiles with live damage.
  for _,p in ipairs(surface.find_entities_filtered{
      type="projectile",name=pellets,force=force,position=pos,radius=.0001}) do
    local point=p.position
    if point.x==pos.x and point.y==pos.y and p.base_damage_modifiers.damage_modifier==0
      and math.abs((p.orientation-bearing+.5)%1-.5)<.001 then
      if not name then name,quality,angle=p.name,p.quality,p.orientation end
      if name~=p.name or quality~=p.quality or angle~=p.orientation then return end
      group[#group+1]=p
      speeds[#speeds+1]=p.speed
    end
  end
  if #group~=counts[name] then return end
  local range,power=weapon(turret,true)
  if not range then return end
  -- After the first projectile update the individual native spread angles
  -- are available. Hold the harmless pellets still through that update.
  for _,p in ipairs(group) do p.speed=0 end
  local due=ev.tick+2
  local pending=storage.vitrea_shells or {}
  storage.vitrea_shells=pending
  local shots=pending[due] or {}
  pending[due]=shots
  shots[key(ev)]={turret=turret,surface=surface,force=force,pos=pos,range=range,
    name="vitrea-turret-"..name,quality=quality,power=power*quality.default_multiplier,
    group=group,speeds=speeds}
end

local function angles(shot)
  if shot.angles then return shot.angles end
  local result={}
  for i,p in ipairs(shot.group) do
    if p.valid then
      result[i]=p.orientation*pi2
      p.destroy()
    end
  end
  shot.group,shot.angles=nil,result
  return result
end

-- Remove the stationary streaks as soon as the engine has resolved the
-- spread. If the casing disappeared, release() still collects the angles.
function M.ready(ev)
  local queue=storage.vitrea_shells
  local shots=queue and queue[ev.tick+1]
  if not (shots and ev.source_position) then return end
  local shot=shots[key(ev)]
  if shot then angles(shot) end
end

local function release(shot)
  local surface,force=shot.surface,shot.force
  local rays=angles(shot)
  if not surface.valid or not force.valid then return end
  local turret=shot.turret
  if not turret.valid or turret.surface~=surface then turret=nil end
  local pos=shot.pos
  for i,a in pairs(rays) do
    surface.create_entity{name=shot.name,force=force,source=turret,position=pos,snap_to_grid=false,
      target={pos.x+shot.range*math.sin(a),pos.y-shot.range*math.cos(a)},
      speed=shot.speeds[i],quality=shot.quality,max_range=shot.range,
      base_damage_modifiers={damage_modifier=shot.power}}
  end
end

function M.tick(tick)
  local pending=storage.vitrea_shells
  local shots=pending[tick]
  if not shots then return end
  for _,shot in pairs(shots) do release(shot) end
  pending[tick]=nil
  if not next(pending) then storage.vitrea_shells=nil end
end
return M
