-- One clutch per host. Only hosts in their four-second release are ticked.
local brood=require("scripts.brood.brood")
local M={events={}}
local HOST,RUNNER="vitrea-crystal-swarmhost","vitrea-shard-runner"
local CYCLE,WAVES,FIRST,COUNT=60,4,25,25
local V=defines.events

-- Stopping movement still allows the host to turn towards a melee target.
-- All 16 plate animations have the same frame clock, one loop per wave.
local function face(r)
  local direction=math.floor(r.host.orientation*16+.5)%16
  if r.direction==direction then return end
  r.direction=direction
  local angle=direction*math.pi/8
  r.side_x,r.side_y=math.cos(angle),math.sin(angle)
  local animation="vitrea-swarmhost-open-"..direction
  if not r.plates then
    r.plates=rendering.draw_animation{animation=animation,surface=r.host.surface,target=r.host,
      animation_frame=0,time_to_live=CYCLE*WAVES,render_layer="higher-object-above"}
  elseif r.plates.valid then
    r.plates.animation=animation
  end
end

local function open(host)
  host.surface.play_sound{path="vitrea-swarmhost-open",position=host.position}
end

M.events[V.on_entity_damaged]=function(ev)
  local host=ev.entity
  if not host.valid or host.name~=HOST or ev.final_damage_amount<=0 or host.health<=0 then return end
  local s=storage.vitrea_swarmhosts
  local id=host.unit_number
  if s and s.spent[id] then return end
  if not ev.force or not host.force.is_enemy(ev.force) then return end
  if not s then
    s={active={},spent={}}
    storage.vitrea_swarmhosts=s
  end
  s.spent[id]=script.register_on_object_destroyed(host)
  local r={host=host,start=ev.tick,speed=host.speed,force=host.force}
  s.active[id]=r
  -- Keep the AI command, unit group and any independent Prism stun intact.
  host.speed=0
  face(r)
  open(host)
  local attacker=ev.cause
  if attacker and attacker.valid and attacker.surface==host.surface and host.force.is_enemy(attacker.force) then
    r.target,r.aim=attacker,attacker.position
  else
    local p=host.position
    r.aim={x=p.x+24*r.side_y,y=p.y-24*r.side_x}
  end
end

M.events[V.on_object_destroyed]=function(ev)
  local s=storage.vitrea_swarmhosts
  local id=ev.useful_id
  if s and s.spent[id]==ev.registration_number then
    s.spent[id],s.active[id]=nil,nil
  end
end

-- Try the staggered exits on both flanks. Stay immediately beside the
-- host's square collision box, even on diagonals. Never search outwards
-- through a wall or onto a different shore if an exit is occupied.
local slots={0,.72,1.26,.36,1.00}
local function release(r,tick,index)
  local h=r.host
  local p,surface,force=h.position,h.surface,h.force
  local target=r.target
  if target and target.valid and target.health and target.surface==surface and force.is_enemy(target.force) then
    r.aim=target.position
  else
    target=nil
  end
  local side=index%2==0 and 1 or -1
  for i=0,5 do
    local back=slots[(index+math.floor(i/2))%#slots+1]
    local dx,dy=side*1.8*r.side_x-back*r.side_y,side*1.8*r.side_y+back*r.side_x
    side=-side
    local scale=1.8/math.max(math.abs(dx),math.abs(dy))
    local at={x=p.x+scale*dx,y=p.y+scale*dy}
    if surface.can_place_entity{name=RUNNER,position=at,force=force} then
      local unit=surface.create_entity{name=RUNNER,position=at,force=force}
      if unit then
        brood.track_runner(unit,tick)
        unit.orientation=math.atan2(r.aim.x-at.x,at.y-r.aim.y)/(2*math.pi)%1
        if target then
          unit.commandable.set_command{type=defines.command.attack,target=target,distraction=defines.distraction.by_enemy}
        else
          unit.commandable.set_command{type=defines.command.attack_area,destination=r.aim,
            radius=12,distraction=defines.distraction.by_enemy}
        end
      end
      return
    end
  end
end

function M.tick(ev)
  local s=storage.vitrea_swarmhosts
  if not s then return end
  for id,r in pairs(s.active) do
    local host=r.host
    local age=ev.tick-r.start
    if not host.valid or host.health<=0 then
      s.active[id]=nil
    elseif age>=WAVES*CYCLE or host.force~=r.force then
      -- A captured host must not turn its remaining clutch into allies.
      if r.plates.valid then r.plates.destroy() end
      if host.speed==0 then host.speed=r.speed end
      s.active[id]=nil
    elseif age>0 then
      local t=age%CYCLE
      face(r)
      if t==0 then open(host) end
      if t==FIRST then host.surface.play_sound{path="vitrea-swarmhost-release",position=host.position} end
      if t>=FIRST and t<FIRST+COUNT then release(r,ev.tick,t-FIRST) end
    end
  end
end

return M
