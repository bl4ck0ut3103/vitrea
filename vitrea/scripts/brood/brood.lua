-- Shared taxonomy. Life stages are chosen at birth and do not change in combat.
local planet=require("scripts.world.planet")
local M={events={}}
local V=defines.events
local env=require("scripts.world.resonance")
local enemies=require("shared.config.enemies")
local night,host=enemies.night,enemies.host
local NEST,THROW="vitrea-brood-nest","vitrea-thrower-nest"
local HOST="vitrea-crystal-swarmhost"
local tiers={"","medium-","big-","behemoth-"}
local slugs={runner="shard-runner",thrower="shard-thrower",heavy="mirrorback",worm="crystal-worm"}
local threshold=enemies.thresholds
local kinds={[NEST]="nest",[THROW]="nest",[HOST]="swarmhost",
             ["vitrea-brood-carrier"]="carrier",["vitrea-burrowing-carrier"]="carrier"}
local scan={NEST,THROW}
local function ident(kind,stage) return "vitrea-"..tiers[stage]..slugs[kind] end
for kind in pairs(slugs) do
  for i=1,4 do
    local id=ident(kind,i)
    kinds[id]=kind
    if kind=="worm" then scan[#scan+1]=id end
  end
end
M.kinds=kinds
local min,max,floor=math.min,math.max,math.floor
local function state() return storage.vitrea_combat end
local function dist2(a,b) return (a.x-b.x)^2+(a.y-b.y)^2 end
local function eligible(u) return u and u.valid and u.force.name=="enemy" end
function M.unit_name(kind,evo,roll)
  local t=threshold[kind]
  if not t or evo<t[1] then return end
  -- Overlapping generations, with a small residual population of young adults.
  for i=4,2,-1 do
    local share=enemies.tier_share[i]
    local p=share*min(1,.14+.86*(evo-t[i])/min(.21,1-t[i]))
    if evo>=t[i] and roll<p then return ident(kind,i) end
  end
  return ident(kind,1)
end
local raid_limits=enemies.raid
function M.wave_size(evo,dark,roll)
  for _,w in ipairs(enemies.waves) do
    if evo<w[1] then
      local lo=w[2]+(w[4]-w[2])*dark
      local hi=w[3]+(w[5]-w[3])*dark
      return min(raid_limits.colony_cap,floor(lo+roll*(hi-lo)+.5))
    end
  end
end
local mix=enemies.mix
local function composition(evo)
  local i=min(4,floor(4*evo)+1)
  local f=evo*4-i+1
  local a,b=mix[i],mix[i+1]
  return (a[1]+(b[1]-a[1])*f)/100,evo<threshold.heavy[1] and 0 or (a[2]+(b[2]-a[2])*f)/100
end
local function releasing(unit)
  local hosts=storage.vitrea_swarmhosts
  return hosts and hosts.active[unit.unit_number]
end
local function adjust_speed(unit,dark)
  if releasing(unit) then return end
  local speed=unit.prototype.speed*(1+night.speed*dark)
  if math.abs(unit.speed-speed)>.0001 then unit.speed=speed end
end
local function display_nest(r,active,tick)
  local base=r.entity
  local path=base.name==THROW and "vitrea-thrower-nest-" or "vitrea-nest-"
  if r.skin and r.skin.valid then
    if active==r.open then return end
    r.skin.destroy()
  end
  r.open=active
  r.skin=rendering.draw_animation{animation=path..(active and "open" or "idle"),
    surface=base.surface,target=base,animation_frame=active and 0 or base.unit_number%24,
    render_layer="object"}
  if active then
    r.opened=tick
    base.surface.play_sound{path=path.."opening",position=base.position}
  end
end
-- Factorio stores the health bar as a float. Reuse the unrounded shell
-- points while that bar still matches, so pellet hits and growth do not
-- feed the last write's rounding error back into the next calculation.
local function shell_points(r,damage)
  local e=r.entity
  local before=(e.health+damage)*r.shell/e.max_health
  if r.points and math.abs(before-r.points)<=.0005 then return r.points end
  -- Old saves and external health changes have no matching snapshot.
  local whole=floor(before+.5)
  if whole>0 and math.abs(before-whole)<=.0005 then return whole end
  return before
end
local function shell_status(r,points)
  r.points=points
  r.entity.custom_status={diode=defines.entity_status_diode.green,
    label={"vitrea-brood.shell",max(1,math.ceil(points-.00001)),r.shell}}
end
local function grow(r,evo)
  local hp=floor(350+3150*evo*evo+.5)
  if hp~=r.shell then
    local e=r.entity
    local points
    if r.shell then
      local missing=r.shell-shell_points(r,0)
      points=max(1,hp-missing)
      e.health=e.max_health*points/hp
    end
    r.shell=hp
    shell_status(r,points or shell_points(r,0))
  end
end
local function bucket(t,i)
  local b=t[i]
  if not b then b={} t[i]=b end
  return b
end
local function colony(s,e,key)
  local id=key or e.unit_number
  local c=s.groups[id]
  if not c then c={key=id,nests={},worms={},live=0} s.groups[id]=c end
  return c
end
function M.register_nest(e,key,limit)
  if not eligible(e) or kinds[e.name]~="nest" then return end
  local s=state()
  if not s then return end
  local id=e.unit_number
  local r=s.reefs[id] or {entity=e,alert=0,wave=0,live=0}
  if key and r.group and r.group~=key then
    -- A synchronous raised-built callback may have created a temporary solo
    -- registration before the generator handed us the real colony key.
    local previous=s.groups[r.group]
    if previous then
      previous.nests[id]=nil
      if previous.leader==id then previous.leader=next(previous.nests) end
      if not previous.leader and not next(previous.worms) and previous.live==0 then s.groups[r.group]=nil end
    end
  end
  local c=colony(s,e,key or r.group)
  r.id,r.group,r.limit=id,c.key,limit or r.limit
  r.guards=r.guards or {}
  r.live=r.live or 0
  r.ranged=e.name==THROW
  c.nests[id]=r
  c.leader=c.leader or id
  s.reefs[id]=r
  r.slot=r.slot or id%60
  bucket(s.slots,r.slot)[id]=r
  s.fixed[script.register_on_object_destroyed(e)]={id=id,group=c.key}
  if planet.is_vitrea(e.surface) then grow(r,env.evolution(e.surface)) end
  display_nest(r,r.open or false,game.tick)
  return r
end
function M.register_worm(e,key)
  if not eligible(e) or kinds[e.name]~="worm" then return end
  local s,id=state(),e.unit_number
  if not s then return end
  local old=s.worms[id] and s.worms[id].group
  if key and old and key~=old and s.groups[old] then
    local previous=s.groups[old]
    previous.worms[id]=nil
    if not previous.leader and not next(previous.worms) and previous.live==0 then s.groups[old]=nil end
  end
  local c=colony(s,e,key or old)
  local w={entity=e,group=c.key,id=id}
  c.worms[id],s.worms[id]=w,w
  s.fixed[script.register_on_object_destroyed(e)]={id=id,group=c.key,worm=true}
end
function M.add(e)
  if kinds[e.name]=="nest" then M.register_nest(e)
  elseif kinds[e.name]=="worm" then M.register_worm(e) end
end

local function attack(group,target,surface,aim)
  if target and target.valid and target.surface==surface then
    group.set_command{type=defines.command.attack,target=target,distraction=defines.distraction.by_enemy}
  else
    group.set_command{type=defines.command.attack_area,destination=aim,
      radius=12,distraction=defines.distraction.by_enemy}
  end
end
local function patrol(u,home)
  local peaceful=u.surface.peaceful_mode
  u.commandable.set_command{type=defines.command.wander,destination=home,radius=9,
    distraction=peaceful and defines.distraction.by_damage or defines.distraction.by_enemy}
end
local function detach(s,key)
  local record=s.guards[key]
  if not record then return end
  local r=s.reefs[record.nest]
  if r then r.guards[key]=nil end
  s.guards[key],s.watch[record.id]=nil,nil
  s.sentries[record.surface]=s.sentries[record.surface]-1
  return record.unit
end
local MAX_GUARDS=enemies.guard_cap
function M.adopt_guard(nest,unit)
  if not eligible(unit) or not eligible(nest) or unit.surface~=nest.surface then return false end
  local s=state()
  local r=s.reefs[nest.unit_number]
  local idx=unit.surface.index
  local kind=kinds[unit.name]
  if not r or s.watch[unit.unit_number] or (s.sentries[idx] or 0)>=MAX_GUARDS or
    (kind~="runner" and kind~="thrower" and kind~="heavy") then return false end
  local key=script.register_on_object_destroyed(unit)
  local id=unit.unit_number
  local g={unit=unit,id=id,kind=kind,surface=idx,nest=r.id}
  s.guards[key],s.watch[id],r.guards[key]=g,g,g
  s.sentries[idx]=(s.sentries[idx] or 0)+1
  adjust_speed(unit,env.darkness(unit.surface))
  patrol(unit,nest.position)
  return true
end
function M.take_guard(nest,kind)
  local s=state()
  local r=eligible(nest) and s.reefs[nest.unit_number]
  if not r then return end
  for key,g in pairs(r.guards) do
    if g.kind==kind and eligible(g.unit) then return detach(s,key) end
  end
end

local function track(s,unit,c,tick)
  local key=script.register_on_object_destroyed(unit)
  local idx=unit.surface.index
  local rec={surface=idx,group=c and c.key,unit=unit}
  s.members[key]=rec
  bucket(s.march,key%120)[key]=rec
  s.population[idx]=(s.population[idx] or 0)+1
  if c then c.live=c.live+1 end
  table.insert(bucket(s.retreats,tick+10800),key)
end
-- A host's brood counts towards surface pressure even after its nest falls.
-- Do not cut a release short if it crosses the regular raid population cap.
function M.track_runner(unit,tick)
  if not eligible(unit) or unit.name~="vitrea-shard-runner" then return end
  adjust_speed(unit,env.darkness(unit.surface))
  track(state(),unit,nil,tick)
end
local function forget(s,c)
  if c.live==0 and not next(c.nests) and not next(c.worms) then s.groups[c.key]=nil end
end
local function remove_fixed(s,f)
  local c=s.groups[f.group]
  if not c then return end
  if f.worm then
    c.worms[f.id],s.worms[f.id]=nil,nil
  else
    local r=c.nests[f.id]
    if not r then return end
    env.unmark(r)
    c.nests[f.id],s.reefs[f.id]=nil,nil
    if s.slots[r.slot] then s.slots[r.slot][f.id]=nil end
    if c.leader==f.id then
      c.leader=next(c.nests)
      local next_r=c.nests[c.leader]
      if next_r then
        -- Preserve the exact 900-tick deadline if the lead nest falls.
        if r.release and next_r.slot~=r.slot then
          if s.slots[next_r.slot] then s.slots[next_r.slot][next_r.id]=nil end
          next_r.slot=r.slot
          bucket(s.slots,r.slot)[next_r.id]=next_r
        end
        for _,k in ipairs{"alert","release","target","aim","optic","wave","samples","scouted"} do next_r[k]=r[k] end
      end
    end
    for key in pairs(r.guards) do
      local unit=detach(s,key)
      if eligible(unit) then
        local n=c.nests[c.leader]
        if n and eligible(n.entity) then M.adopt_guard(n.entity,unit)
        elseif (s.population[unit.surface.index] or 0)<raid_limits.surface_cap then track(s,unit,nil,game.tick)
        else unit.destroy() end
      end
    end
  end
  forget(s,c)
end
M.events[V.on_object_destroyed]=function(ev)
  local s,key=state(),ev.registration_number
  if not s then return end
  if s.guards[key] then detach(s,key) return end
  local f=s.fixed[key]
  if f then s.fixed[key]=nil remove_fixed(s,f) return end
  local rec=s.members[key]
  if not rec then return end
  s.members[key],s.march[key%120][key]=nil,nil
  s.population[rec.surface]=max(0,s.population[rec.surface]-1)
  local c=s.groups[rec.group]
  if c then
    c.live=max(0,c.live-1)
    for _,r in pairs(c.nests) do r.live=c.live end
    forget(s,c)
  end
end
M.events[V.on_entity_died]=function(ev)
  local e=ev.entity
  if e.valid and kinds[e.name]=="nest" and eligible(e) and planet.is_vitrea(e.surface)
    and ev.force and e.force.is_enemy(ev.force) then env.kill(e.surface) end
end
function M.defend(ev)
  local e,src=ev.entity,ev.cause
  if not e.valid or not kinds[e.name] or ev.final_damage_amount<=0 then return end
  local s,id=state(),e.unit_number
  local nest=s.reefs[id]
  if nest and nest.shell and e.health>0 then
    local points=shell_points(nest,ev.final_damage_amount)-ev.final_damage_amount
    local hp=e.max_health*points/nest.shell
    if hp<=.00001 then
      e.die(ev.force,src and src.valid and src or nil)
      return
    end
    e.health=hp
    shell_status(nest,points)
  end
  -- A projectile can outlive its shooter's stay on Vitrea. Apply shell
  -- damage above, but never send guards to coordinates on another surface.
  if not src or not src.valid or not src.health or src.surface~=e.surface
      or not e.force.is_enemy(src.force) then return end
  local r=s.reefs[id] or s.worms[id] or (s.watch[id] and s.reefs[s.watch[id].nest])
  local c=r and s.groups[r.group]
  if not c or (c.defending or 0)>ev.tick then return end
  c.defending=ev.tick+600
  c.awake=ev.tick+3600
  for _,home in pairs(c.nests) do
    for _,g in pairs(home.guards) do
      if eligible(g.unit) then attack(g.unit.commandable,src,e.surface,src.position) end
    end
  end
end
-- Reuse the same registry across upgrades, including attacks already in flight.
function M.init(s)
  s.fixed=s.fixed or {}
  s.groups=s.groups or {}
  s.guards=s.guards or {}
  s.sentries=s.sentries or {}
  s.watch=s.watch or {}
  s.worms=s.worms or {}
  s.march={}
  s.slots={}
  s.rng=s.rng or game.create_random_generator((game.default_map_gen_settings.seed+309)%4294967296)
  local migrate=not s.members and s.reefs and next(s.reefs)
  s.reefs=s.reefs or {}
  s.members=s.members or {}
  s.population=s.population or {}
  s.raids=s.raids or {}
  s.retreats=s.retreats or {}
  for id,r in pairs(s.reefs) do
    -- Older saves recorded the first target check as a warning stage.
    if r.warned then r.scouted,r.warned=true,nil end
    if not eligible(r.entity) then env.unmark(r) s.reefs[id]=nil end
  end
  for _,surface in pairs(game.surfaces) do
    for _,e in ipairs(surface.find_entities_filtered{name=scan,force="enemy"}) do M.add(e) end
    if migrate and planet.is_vitrea(surface) then
      for _,u in ipairs(surface.find_entities_filtered{type="unit",force="enemy"}) do
        if kinds[u.name] then track(s,u,nil,game.tick) end
      end
    end
  end
  for _,c in pairs(s.groups) do c.live=0 end
  for key,rec in pairs(s.members) do
    rec.group=rec.group or rec.nest
    bucket(s.march,key%120)[key]=rec
    local c=s.groups[rec.group]
    if c then c.live=c.live+1 end
  end
  for _,c in pairs(s.groups) do for _,r in pairs(c.nests) do r.live=c.live end end
  for _,queue in ipairs(s.raids) do
    if queue.reef then
      queue.key=queue.reef.group
      queue.left=(queue.packs-queue.step)*8
      queue.reef=nil
    end
  end
end

local function retire(s,tick)
  local batch=s.retreats[tick]
  if not batch then return end
  s.retreats[tick]=nil
  for _,key in ipairs(batch) do
    local rec=s.members[key]
    local u=rec and rec.unit
    if eligible(u) then
      if releasing(u) or u.surface.find_nearest_enemy{position=u.position,max_distance=64,force=u.force} then
        table.insert(bucket(s.retreats,tick+3600),key)
      else u.destroy() end
    end
  end
end

-- Cache interest for each colony. Distant unexplored sites have no ticking
-- pathfinders. A radar, visiting observer or local industry wakes the site.
local function active(c,r,surface,tick)
  if (c.awake or 0)>tick then return true end
  if (c.check or 0)>tick then return false end
  c.check=tick+300
  local p=r.entity.position
  local visible=false
  for _,player in pairs(game.connected_players) do
    if (player.physical_surface==surface and dist2(p,player.physical_position)<256^2)
      or (player.surface==surface and dist2(p,player.position)<256^2) then visible=true break end
  end
  if not visible then
    local chunk={floor(p.x/32),floor(p.y/32)}
    for _,f in pairs(game.forces) do
      if f.is_enemy(r.entity.force) and f.is_chunk_visible(surface,chunk) then visible=true break end
    end
  end
  if visible or env.near_factory(surface,p) or surface.find_nearest_enemy{position=p,max_distance=160,force=r.entity.force} then
    c.awake=tick+3600
    return true
  end
  return false
end

-- Exit points match the apertures in the two different Blender rigs.
local mouths={{-1.42,2.4},{.33,2.4},{2.42,1.58}}
local tubes={{-2.46,1.35},{1.63,2.45}}
local function outlet(r,name,i)
  local base=r.entity
  local ports=r.ranged and tubes or mouths
  local p=base.position
  for j=0,#ports-1 do
    local offset=ports[1+(i+j)%#ports]
    local spot={p.x+offset[1],p.y+offset[2]}
    local pos=base.surface.find_non_colliding_position(name,spot,2,.4)
    if pos then return pos end
  end
  return base.surface.find_non_colliding_position(name,p,5,.5)
end
local function emerge(r,name,i,pos)
  local base=r.entity
  pos=pos or outlet(r,name,i)
  if not pos then return end
  local p=base.position
  local angle=(.5-math.atan2(pos.x-p.x,pos.y-p.y)/(2*math.pi))%1
  -- Set the initial pose as well as the continuous heading. Unit steering
  -- otherwise interpolates from north in the first few rendered frames.
  local u=base.surface.create_entity{name=name,position=pos,force=base.force,
    direction=floor(angle*16+.5)%16}
  if u then u.orientation=angle end
  return u
end
local function guards(s,c,r,tick,evo,dark)
  local base=r.entity
  local surface,p=base.surface,base.position
  if not planet.is_vitrea(surface) then return end
  local awake=active(c,r,surface,tick) or r.alert>0
  local n=0
  for key,g in pairs(r.guards) do
    local u=g.unit
    if eligible(u) then
      if not awake and tick>(c.awake or 0)+10800 and not
          surface.find_nearest_enemy{position=u.position,max_distance=64,force=u.force} then
        detach(s,key)
        u.destroy()
      else
        adjust_speed(u,dark)
        if (c.defending or 0)<=tick and (not u.commandable.has_command or dist2(p,u.position)>28^2) then
          patrol(u,p)
        end
        n=n+1
      end
    end
  end
  if not awake or (s.sentries[surface.index] or 0)>=MAX_GUARDS then return end
  local cap=r.ranged and 4+floor(4*evo) or 6+floor(6*evo)
  cap=min(cap,r.limit or cap)
  if n>=cap then r.brooding,r.birth=0,nil return end
  local interval=r.ranged and 20-12*evo or 12-8*evo
  r.brooding=(r.brooding or 1)+(1+night.guard_rate*dark)*(1+.5*r.alert/180)/interval*enemies.guard_rate
  if not r.birth and r.brooding<1 then return end
  if not r.birth and not r.open and not r.release then
    r.birth=tick+60
    display_nest(r,true,tick)
    r.close=tick+120
    return
  end
  r.birth=nil
  local kind=r.ranged and "thrower" or (evo>=threshold.heavy[1] and s.rng()<.08 and "heavy" or "runner")
  local name=M.unit_name(kind,evo,s.rng())
  local u=emerge(r,name,s.rng(1,6))
  if u and M.adopt_guard(base,u) then r.brooding=r.brooding-1
  elseif u then u.destroy() end
end

local PACK,INTERVAL=raid_limits.pack,raid_limits.interval
local LOCAL_CAP,SURFACE_CAP=raid_limits.colony_cap,raid_limits.surface_cap
local HOST_RADIUS,HOST_COOLDOWN=host.radius,host.cooldown
function M.swarmhost_chance(evo)
  if evo<host.threshold then return 0 end
  return host.initial+host.increase*min(1,(evo-host.threshold)/host.span)
end
local function hatch_host(s,nest,i,tick)
  local surface=nest.entity.surface
  if not planet.is_vitrea(surface) or env.evolution(surface)<host.threshold then return end
  local pos=outlet(nest,HOST,i)
  if not pos then return end
  -- Keep the birthplace protected even if the host moves away or dies.
  -- Reap expired entries only on a winning roll, never on a global timer.
  local sites=s.host_sites or {}
  s.host_sites=sites
  for j=#sites,1,-1 do
    local site=sites[j]
    if tick>=site.expires then table.remove(sites,j)
    elseif site.surface==surface.index and dist2(site.pos,pos)<=HOST_RADIUS^2 then return end
  end
  if surface.count_entities_filtered{name=HOST,position=pos,radius=HOST_RADIUS,limit=1}>0 then return end
  local unit=emerge(nest,HOST,i,pos)
  if unit then
    sites[#sites+1]={surface=surface.index,pos=unit.position,expires=tick+HOST_COOLDOWN}
    return unit
  end
end
local function launch(s,c,r,tick,evo,dark)
  local wave=r.wave+1
  local total=M.wave_size(evo,dark,s.rng())
  local ranged,heavy=composition(evo)
  local raid={key=c.key,aim=r.aim,target=r.target,optic=r.optic,due=tick,
    left=total,step=0,ranged=ranged,heavy=heavy,evo=evo,offset=s.rng()}
  -- One roll for the entire raid, independent of darkness and pack count.
  local chance=M.swarmhost_chance(evo)
  if chance>0 and s.rng()<chance then raid.host=true end
  s.raids[#s.raids+1]=raid
  for _,n in pairs(c.nests) do
    if eligible(n.entity) then
      display_nest(n,true,tick)
      n.skin.animation_frame=12
      n.skin.animation_speed=0
      n.close=nil
      n.wave,n.last_size=wave,total
    end
  end
end
-- Mix groups at the source. Ranged packs, like runners, share a path and
-- emerge from their own nest. A colony that loses a caste stops making it.
local function source(c,ranged,rng)
  local best,fallback,num=nil,nil,0
  for _,n in pairs(c.nests) do
    if eligible(n.entity) then
      fallback=fallback or n
      if n.ranged==ranged then
        num=num+1
        if num==1 or rng(1,num)==1 then best=n end
      end
    end
  end
  return best or fallback
end
local function hatch(s,raid,tick)
  local c=s.groups[raid.key]
  if not c or not c.leader then return end
  local phase=raid.ranged or 0
  -- Stagger the first ranged pack so small raids can also contain one.
  local offset=raid.offset or .5
  local nest=source(c,floor((raid.step+1)*phase+offset)>floor(raid.step*phase+offset),s.rng)
  if not nest then return end
  local base=nest.entity
  local surface,p=base.surface,base.position
  if surface.no_enemies_mode or surface.peaceful_mode then return end
  local room=min(LOCAL_CAP-c.live,SURFACE_CAP-(s.population[surface.index] or 0))
  if room<=0 then return end
  local px,py=raid.aim.x-p.x,raid.aim.y-p.y
  local length=max(1,math.sqrt(px*px+py*py))
  local dx,dy=px/length,py/length
  raid.step=raid.step+1
  local group
  local dark=env.darkness(surface)
  local count=min(PACK,room,raid.left)
  for i=1,count do
    local kind=nest.ranged and "thrower" or
      (s.rng()<(raid.heavy or 0)/(1-phase) and "heavy" or "runner")
    local name=M.unit_name(kind,raid.evo or 0,s.rng())
    local unit=raid.host and raid.step==1 and i==1 and hatch_host(s,nest,raid.step+i,tick)
      or emerge(nest,name,raid.step+i)
    if unit then
      local pos=unit.position
      if i==1 or i==3 then
        surface.create_trivial_smoke{name="vitrea-reef-dust",position=pos,
          speed={dx*.026,dy*.026},initial_height=.1}
      end
      adjust_speed(unit,dark)
      track(s,unit,c,tick)
      group=group or surface.create_unit_group{position=pos,force=base.force}
      group.add_member(unit)
    end
  end
  for _,n in pairs(c.nests) do n.live=c.live end
  if group then
    local optic=raid.optic
    attack(group,optic and optic.valid and optic or raid.target,surface,raid.aim)
    group.start_moving()
  end
  raid.left=raid.left-count
  if raid.left>0 and room>count then
    raid.due=tick+INTERVAL
    s.raids[#s.raids+1]=raid
  end
end
local GROWTH_RADIUS=112
M.growth_radius=GROWTH_RADIUS
local function in_reach(p,positions)
  if math.abs(p.x)<=130 and math.abs(p.y)<=130 then return false end
  for _,q in ipairs(positions) do
    if dist2(p,q)<=GROWTH_RADIUS^2 then return true end
  end
  return false
end
local function sense(c,r,base,surface,optics)
  local exposure,origin=0,base.position
  local x1,y1,x2,y2=origin.x,origin.y,origin.x,origin.y
  local positions={}
  for _,n in pairs(c.nests) do
    local nest=n.entity
    if eligible(nest) and nest.surface==surface then
      local p=nest.position
      positions[#positions+1]=p
      x1,y1,x2,y2=min(x1,p.x),min(y1,p.y),max(x2,p.x),max(y2,p.y)
      local v=env.agitation(surface,p)
      if v>exposure then exposure,origin=v,p end
    end
  end
  -- One query per colony returns each Glassworks once even where many
  -- nests overlap. Check the actual circles before sampling production.
  local machines=surface.find_entities_filtered{name="vitrea-glassworks",
    area={{x1-GROWTH_RADIUS,y1-GROWTH_RADIUS},{x2+GROWTH_RADIUS,y2+GROWTH_RADIUS}}}
  if #machines==0 then r.samples=nil return exposure,origin,0 end
  local target,optic
  local seen,samples={},{}
  local delta=0
  for _,machine in ipairs(machines) do
    if in_reach(machine.position,positions) and not machine.disabled_by_script and base.force.is_enemy(machine.force) then
      local recipe=machine.get_recipe()
      if recipe and recipe.name=="vitrea-crystal-growth" then
        -- A brownout or isolated energy buffer can report a power status while
        -- production is still advancing. Count progress, including wraps.
        local id=machine.unit_number
        local value=machine.products_finished+machine.crafting_progress
        local previous=r.samples and r.samples[id]
        samples[id]=value
        if machine.status==defines.entity_status.working or
          (previous and value>previous) or (not previous and machine.crafting_progress>0 and machine.energy>0) then
          target=target or machine
          delta=delta+2
          for _,part in pairs(optics and optics.active_optics(machine) or {}) do
            if part.valid and not seen[part.unit_number] then
              if machine==target then optic=optic or part end
              delta=delta+0.5
              seen[part.unit_number]=true
            end
          end
        end
      end
    end
  end
  r.samples=samples
  return exposure,origin,delta,target,optic
end
local function incoming(c,r,tick,surface)
  if tick>=r.release-60 then
    for _,n in pairs(c.nests) do
      if eligible(n.entity) then display_nest(n,true,tick) n.close=nil end
    end
  end
  if tick>=r.release then
    launch(state(),c,r,tick,env.evolution(surface),env.darkness(surface))
    r.release,r.alert,r.target,r.optic,r.aim,r.scouted=nil,0,nil,nil,nil,nil
  end
end
local function update_attack(c,r,tick,base,surface,dark,optics)
  if surface.peaceful_mode then
    r.release,r.alert,r.target,r.optic,r.aim,r.scouted=nil,0,nil,nil,nil,nil
    return
  end
  if r.release then return incoming(c,r,tick,surface) end
  local exposure,origin,delta,target,optic=sense(c,r,base,surface,optics)
  -- Light enters exposure only after dusk. Increased sensitivity also
  -- affects the continuously active seismic and crystal-growth senses.
  local gain=(delta+exposure*(1+night.exposure*dark)-1)*(1+night.alert*dark)
  r.alert=min(180,max(0,r.alert+max(gain,-1)))
  if r.alert<36 then r.scouted=nil end
  if r.alert<144 then return end
  c.awake=tick+3600
  -- Scout once at 144 and commit at 180. Both checks can roll for a
  -- competing Resonance beacon, so skipping the first changes raid RNG.
  if r.alert<180 and r.scouted then return end
  local chosen=env.target(surface,origin,base.force,target,state().rng)
  if not chosen or not chosen.valid or not base.force.is_enemy(chosen.force) then
    r.alert=min(179,r.alert)
    return
  end
  if r.alert<180 then r.scouted=true return end
  -- A diverted pack must not retain the growth chamber's priority optic.
  if chosen~=target then optic=nil end
  -- Keep the preparation time and the collector's W signal. Factorio
  -- handles damage and destruction alerts when the pack reaches a target.
  r.release,r.target,r.aim,r.optic=tick+900,chosen,chosen.position,optic
end
local function update(s,r,tick,optics)
  local base=r.entity
  local surface=base.surface
  -- Never scan for growing crystals or schedule new raids outside Vitrea.
  -- A release already in flight still owns its original launch deadline.
  if not planet.is_vitrea(surface) and not r.release then env.unmark(r) return end
  if surface.no_enemies_mode then base.destroy() return end
  local c=s.groups[r.group]
  if not c then return end
  local evo,dark=env.evolution(surface),env.darkness(surface)
  if r.open and ((surface.peaceful_mode and not r.close) or (r.close and tick>=r.close)) then
    display_nest(r,false,tick)
    r.close,r.opened=nil,nil
  end
  if planet.is_vitrea(surface) then grow(r,evo) env.mark(surface,r) end
  guards(s,c,r,tick,evo,dark)
  if c.leader~=r.id then return end
  if dark>.6 and (c.awake or 0)>tick and tick>=(s.call or 0) and s.rng()<.02 then
    surface.play_sound{path="vitrea-night-call",position=base.position,volume_modifier=.38*dark}
    s.call=tick+2400
  end
  update_attack(c,r,tick,base,surface,dark,optics)
  for _,n in pairs(c.nests) do
    n.alert,n.release,n.wave=r.alert,r.release,r.wave
  end
end
function M.tick(s,tick,optics)
  local slot=s.slots[tick%60]
  if slot then
    for _,r in pairs(slot) do
      if eligible(r.entity) then update(s,r,tick,optics) else env.unmark(r) end
    end
  end
  -- One shared route per pack. A saturated colony discards its unhatched
  -- wave, so there is no delayed burst after a wall clears.
  for i,q in ipairs(s.raids) do
    if tick>=q.due then
      table.remove(s.raids,i)
      hatch(s,q,tick)
      local c=s.groups[q.key]
      if c and q.due<=tick then
        for _,n in pairs(c.nests) do
          if n.open and n.skin and n.skin.valid then
            -- Finish the closing half exactly on this nest’s next update.
            local duration=60+(n.slot-tick)%60
            n.skin.animation_speed=60/duration
            n.close=tick+duration
          end
        end
      end
      break
    end
  end
  local march=s.march[tick%120]
  if march then
    for _,rec in pairs(march) do
      local u=rec.unit
      if eligible(u) then
        if u.surface.no_enemies_mode then u.destroy()
        else adjust_speed(u,env.darkness(u.surface)) end
      end
    end
  end
  if s.retreats[tick] then retire(s,tick) end
end
return M
