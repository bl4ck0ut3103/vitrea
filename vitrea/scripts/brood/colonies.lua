-- Vitrea's separate, free-standing colonies. Only the nest/worm registry
-- in combat.lua owns permanent entities. A single travelling colony holds
-- transient references until it settles, is intercepted, or turns back.
local planet=require("scripts.world.planet")
local M={events={}}
local V=defines.events
local resonance=require("scripts.world.resonance")
local combat=require("scripts.brood.combat")
local enemies=require("shared.config.enemies")
local RUN,THROW,CARRIER="vitrea-brood-nest","vitrea-thrower-nest","vitrea-brood-carrier"
local DIGGING="vitrea-burrowing-carrier"
local CRYSTAL={"vitrea-prismatic-crystal","vitrea-sulfur-crystal","vitrea-carbonic-crystal"}
local NESTS={RUN,THROW}
local floor,min,max=math.floor,math.min,math.max
local function sq(p,q) return (p.x-q.x)^2+(p.y-q.y)^2 end
local function radial(p) return math.sqrt(p.x*p.x+p.y*p.y) end
local function box(p,r) return {{p.x-r,p.y-r},{p.x+r,p.y+r}} end
local function chunk(p) return {x=floor(p.x/32),y=floor(p.y/32)} end
local function at(x,y) return {x=floor(x)+.5,y=floor(y)+.5} end
local function live(e) return e and e.valid and e.force.name=="enemy" end
local function options(s)
  local map=s.map_gen_settings
  local c=map.autoplace_controls["enemy-base"] or game.default_map_gen_settings.autoplace_controls["enemy-base"] or {}
  return max(180,180*(map.starting_area or 1)),c.frequency or 1,c.size or 1,map.seed
end

local fields={"vt_u","vt_v","vt_dx","vt_dy","vt_remote","vt_colony_heart_u","vt_colony_heart_v","vt_colony_habitat"}
-- Optical cells are at least 306 tiles across. Sample the centre and its
-- neighbours to include outposts near a seam without generating new chunks.
local function habitat(s,p,pad)
  local d=145+pad
  local samples={p}
  for y=-1,1 do for x=-1,1 do
    if x~=0 or y~=0 then samples[#samples+1]={p.x+x*d,p.y+y*d} end
  end end
  local t=s.calculate_tile_properties(fields,samples)
  local u,v=t.vt_u[1],t.vt_v[1]
  for i=1,#samples do
    if t.vt_remote[i]>0 then
      local du,dv=u-t.vt_colony_heart_u[i],v-t.vt_colony_heart_v[i]
      if du*du+dv*dv<d*d then return end
      -- Leave the entire collector-to-collector route available.
      if max(math.abs(u-t.vt_u[i]+t.vt_dx[i]),math.abs(v-t.vt_v[i]+t.vt_dy[i]))<79+pad then return end
    end
  end
  return t.vt_colony_habitat[1]
end

local natural={}
for _,name in ipairs{"shale-basin","mica-shale","quartz-dust","dune","dune-crest","lagoon-shore",
                     "crystal-reef","crystal-ridge","brood-reef","brood-nest"} do
  natural["vt-"..name]=true
end
local function clear(s,p,name)
  if not natural[s.get_tile(p).name] or
     s.count_entities_filtered{area=box(p,2.7),type="resource",limit=1}>0 or
     s.count_entities_filtered{area=box(p,(name==RUN or name==THROW) and 8.5 or 5.6),name=CRYSTAL,limit=1}>0 then return false end
  return s.can_place_entity{name=name,position=p,force="enemy"}
end
-- A ragged mantle ties the colony to the same strata as the original reefs.
-- Leave cliffs, water, player floors and outpost markers entirely untouched.
local function mantle(s,sites,bounds)
  local changes,seen={},{}
  for _,p in ipairs(sites) do
    for y=floor(p.y)-6,floor(p.y)+6 do
      for x=floor(p.x)-6,floor(p.x)+6 do
        if not bounds or (x>=bounds.x and x<bounds.x+32 and y>=bounds.y and y<bounds.y+32) then
          local d=(x+.5-p.x)^2+(y+.5-p.y)^2
          if d<26+5*math.sin(y*.68+x*.43)+3*math.sin(x*.96-y*.62) then
            local key=x*2097152+y
            if seen[key] then
              if d<=8 then seen[key].name="vt-brood-nest" end
            else
              local tile=s.get_tile(x,y).name
              if natural[tile] and tile~="vt-brood-nest" then
                local item={name=d<=8 and "vt-brood-nest" or "vt-brood-reef",position={x,y}}
                changes[#changes+1]=item
                seen[key]=item
              end
            end
          end
        end
      end
    end
  end
  if #changes>0 then
    -- Clear only the decorative layer of the tiles that become reef. Initial
    -- landscape placement runs after this step and leaves new chambers clear.
    -- Let the engine rebuild transition masks and resolve one-tile holes.
    -- The same path is used by new wild colonies and settling carriers.
    s.set_tiles(changes,true,"abort_on_collision",true,false)
  end
end
local function plant(s,p,name,id,cap)
  if not clear(s,p,name) then return end
  local e=s.create_entity{name=name,position=p,force="enemy",create_build_effect_smoke=false}
  if e then
    if cap then combat.register_nest(e,id,cap) else combat.register_worm(e,id) end
    return e
  end
end

-- Each 128-tile sector owns one possible colony. Larger colonies straddle a
-- randomly selected interior seam, with fixed quotas per quadrant. All rolls
-- and all collision tests are local, including when a single chunk is trimmed.
--                        runners  throwers worms   guards
local populations={{1,2,   0,1,   0,2,    8,16},
                   {3,5,   1,2,   2,5,   24,48},
                   {6,10,  2,4,   5,10,  48,96},
                   {12,20, 5,8,  10,18, 96,160}}
local function generate(ev)
  local s,c=ev.surface,ev.position
  if not planet.is_vitrea(s) or s.no_enemies_mode then return end
  local start,freq,size,seed=options(s)
  if freq<=0 or size<=0 then return end
  for _,tile in ipairs(s.find_tiles_filtered{name="vt-brood-heart",area=ev.area}) do
    local p=tile.position
    local center=at(p.x,p.y)
    if radial(center)>=start then
      local pos=s.find_non_colliding_position(RUN,center,5,.5)
      if pos and radial(pos)>=start and s.count_entities_filtered{area=box(pos,2.4),type="resource",limit=1}==0 then
        local nest=s.create_entity{name=RUN,position=pos,force="enemy"}
        if nest then combat.register_nest(nest) end
      end
    end
  end
  local sx,sy=floor(c.x/4),floor(c.y/4)
  local rng=game.create_random_generator((seed*65537+sx*83492791+sy*49979687+9719)%4294967296)
  rng() rng() rng()
  local chance=rng()
  if chance>.68*freq^.65 then return end
  local seamx,seamy=4*sx+rng(1,3),4*sy+rng(1,3)
  local a,b=seamx-c.x,seamy-c.y
  if a<0 or a>1 or b<0 or b>1 then return end
  local seam=at(32*seamx,32*seamy)
  local r=radial(seam)
  local tier=r<500 and 1 or r<1500 and 2 or r<3000 and 3 or 4
  if tier>1 and rng()<.33 then tier=tier-1 end
  local counts=populations[tier]
  local function roll(i) return floor(rng(counts[i],counts[i+1])*min(1.7,size^.47)+.5) end
  local runners,throwers,worms,guards=max(1,roll(1)),roll(3),roll(5),roll(7)
  local n=runners+throwers
  local parts=n+worms<=7 and 1 or 4
  local q=(a+b*2+rng(0,3))%4
  local pad=parts==1 and 18 or min(40,23+floor((n+worms)/3))
  if parts==1 then
    if q~=0 then return end
    seam=at(c.x*32+16,c.y*32+16)
  end
  if radial(seam)<start+pad then return end
  local score=habitat(s,seam,pad)
  if not score or chance>(.36+.32*score)*freq^.65 then return end
  local id="wild:"..sx..":"..sy
  local origin=ev.area.left_top
  local placed,sites={},{}
  local evo=resonance.evolution(s)
  local function place(name,cap)
    for i=1,36 do
      local p=at(origin.x+rng(4,27),origin.y+rng(4,27))
      local d=sq(seam,p)
      local ok=d<=pad^2 and (i>12 or d<=pad^2*.62)
      for _,other in ipairs(placed) do
        if sq(p,other)<(cap and 43 or 23) then ok=false break end
      end
      if ok and plant(s,p,name,id,cap) then
        placed[#placed+1]=p
        if cap then sites[#sites+1]=p end
        return
      end
    end
  end
  for i=q+1,n,parts do
    place(i<=runners and RUN or THROW,max(1,floor(i*guards/n)-floor((i-1)*guards/n)))
  end
  if #sites==0 then return end
  mantle(s,sites,origin)
  for i=q+1,worms,parts do place(combat.unit_name("worm",evo,rng())) end
end
M.events[V.on_chunk_generated]=generate

-- Default Vitrea progression, in minutes and total bodies (carriers included).
-- Custom map values override these columns independently, just as on Nauvis.
function M.expansion_limits(evo)
  local x=game.map_settings.enemy_expansion
  local bands=enemies.expansion
  local band=min(#bands,1+floor(#bands*evo))
  local row=bands[band]
  local lo,hi=x.min_expansion_cooldown,x.max_expansion_cooldown
  if lo==36000 and hi==216000 then
    local ticks=3600*enemies.expansion_cooldown
    lo,hi=floor(row[1]*ticks+.5),floor(row[2]*ticks+.5)
  end
  local small,big=row[3],row[4]
  if x.settler_group_min_size~=5 or x.settler_group_max_size~=10 or x.evolution_group_size_factor~=8 then
    local k=x.evolution_group_size_factor^evo
    small,big=max(2,floor(x.settler_group_min_size*k)),max(2,floor(x.settler_group_max_size*k))
  end
  local far=x.max_expansion_distance==5 and 7 or x.max_expansion_distance
  return {lo=lo,hi=max(lo,hi),small=min(enemies.party_cap,small),big=min(enemies.party_cap,max(small,big)),
          carriers=band,near=32*min(x.min_expansion_distance,far),far=32*far}
end
local mobile={character=true,car=true,["spider-vehicle"]=true,unit=true,
  ["logistic-robot"]=true,["construction-robot"]=true,["combat-robot"]=true,
  corpse=true,projectile=true,["item-entity"]=true}
local function protected(s,p,radius)
  for _,e in ipairs(s.find_entities_filtered{position=p,radius=radius,force={"enemy","neutral"},invert=true}) do
    if not mobile[e.type] and (e.health or e.type=="entity-ghost") then return true end
  end
  return false
end
local function occupied(s,p)
  return protected(s,p,24) or s.count_entities_filtered{name=NESTS,position=p,radius=48,limit=1}>0
end
local function candidate(s,p,start)
  if radial(p)<start+16 then return end
  for x=-1,1,2 do for y=-1,1,2 do
    if not s.is_chunk_generated(chunk({x=p.x+16*x,y=p.y+16*y})) then return end
  end end
  if not clear(s,p,RUN) or occupied(s,p) then return end
  local score=habitat(s,p,16)
  if not score then return end
  -- Keep distance from defended factories. Empty mineral ground and old
  -- brood reefs can be reclaimed after the player withdraws.
  local ex=game.map_settings.enemy_expansion
  local function nearby(name,r)
    return r>0 and s.count_entities_filtered{position=p,radius=r,name=name,limit=1}>0
  end
  if nearby(CRYSTAL,40) then score=score+.4 end
  if nearby(NESTS,min(256,32*ex.friendly_base_influence_radius)) then score=score-.25 end
  if protected(s,p,min(192,32*ex.enemy_building_influence_radius)) then score=score-.65 end
  return score
end
-- A small reservoir avoids sorting or indexing the whole planet. Do this
-- once per expansion attempt, never on a combat or map-generation tick.
local function choose(s,rng,rule,start)
  local sample,n={},0
  if rule.far<1 then return end
  for _,r in pairs(storage.vitrea_combat.reefs) do
    local e=r.entity
    if live(e) and e.surface==s then
      n=n+1
      local i=n<=6 and n or rng(1,n)
      if i<=6 then sample[i]=e end
    end
  end
  local from,target,priority
  for _,base in ipairs(sample) do
    local o=base.position
    for i=1,16 do
      local a=rng()*2*math.pi
      local d=rng(rule.near,rule.far)
      local p=at(o.x+d*math.cos(a),o.y+d*math.sin(a))
      local ds=sq(p,o)
      if ds<=rule.far^2 and ds>=(rule.near-1)^2 then
        local score=candidate(s,p,start)
        if score then
          score=score+.65*rng()
          if not priority or score>priority then priority,from,target=score,base,p end
        end
      end
    end
  end
  return from,target
end
local function move(u,p,r,distraction)
  u.set_command{type=defines.command.go_to_location,destination=p,radius=r,
                distraction=distraction or defines.distraction.none}
end
local function born(s,base,name,rng)
  local a=rng()*2*math.pi
  local o=base.position
  local p=s.find_non_colliding_position(name,{o.x+5*math.cos(a),o.y+5*math.sin(a)},5,.5)
  if p then return s.create_entity{name=name,position=p,force="enemy",create_build_effect_smoke=false} end
end
local function dispatch(s,base,p,rule,rng,evo,tick)
  local size=rng(rule.small,rule.big)
  local speed=1+enemies.night.speed*resonance.darkness(s)
  local party={origin=base,home=base.position,target=p,carriers={},escorts={},alerts={},
    stage="march",expires=tick+max(10800,rule.far*35),evo=evo}
  -- Each carrier walks to a different footprint. One group for all the
  -- guards shares a path without dragging the carriers into combat.
  local angle=rng()*2*math.pi
  for i=1,min(rule.carriers,size-1) do
    local a=angle+i*math.pi*.5
    local dst=i==1 and p or at(p.x+9*math.cos(a),p.y+9*math.sin(a))
    if sq(dst,base.position)<=rule.far^2 and clear(s,dst,RUN) then
      local u=born(s,base,CARRIER,rng)
      if u then
        u.speed=u.prototype.speed*speed
        move(u.commandable,dst,.35)
        local nest=(i%3==0 or (i>1 and rng()<.2)) and THROW or RUN
        party.carriers[#party.carriers+1]={unit=u,site=dst,name=nest}
      end
    end
  end
  if #party.carriers==0 then return end
  local group
  for i=1,size-#party.carriers do
    local kind=i%8==0 and evo>=enemies.thresholds.heavy[1] and "heavy" or i%4==0 and "thrower" or "runner"
    local u=combat.take_guard(base,kind) or born(s,base,combat.unit_name(kind,evo,rng()),rng)
    if u then
      u.speed=u.prototype.speed*speed
      group=group or s.create_unit_group{position=u.position,force="enemy"}
      group.add_member(u)
      party.escorts[#party.escorts+1]=u
    end
  end
  if not group then
    for _,c in ipairs(party.carriers) do c.unit.destroy() end
    return
  end
  move(group,p,7,defines.distraction.by_enemy)
  group.start_moving()
  party.group,party.inspect=group,tick+600
  return party
end

local function warn(s,a,u)
  local c=chunk(u.position)
  for _,force in pairs(game.forces) do
    if not a.alerts[force.index] and #force.connected_players>0 and force.is_enemy(u.force)
        and force.is_chunk_visible(s,c) then
      force.add_custom_alert(u,{type="entity",name=CARRIER},{"vitrea-expansion."..a.stage},true)
      a.alerts[force.index]=true
    end
  end
end
local function detach(a)
  if a.group and a.group.valid then a.group.destroy() end
  a.group=nil
end
local function end_dig(c)
  if c.art and c.art.valid then c.art.destroy() end
  c.art=nil
end
-- Change only the pose at the carrier's true feet. The proxy inherits
-- the wound state and remains a real, shootable enemy during the descent.
local function pose(c,name)
  local u=c.unit
  local e=u.surface.create_entity{name=name,position=u.position,force=u.force,
    create_build_effect_smoke=false}
  if not e then return false end
  e.health=u.health
  e.orientation=u.orientation
  u.destroy()
  c.unit=e
  return true
end
local function turn_back(a,tick)
  detach(a)
  a.stage="return"
  a.expires=tick+10800
  for _,c in ipairs(a.carriers) do
    end_dig(c)
    if live(c.unit) and c.unit.name==DIGGING and not pose(c,CARRIER) then c.unit.destroy() end
    if live(c.unit) then move(c.unit.commandable,a.home,5) end
  end
  for _,u in ipairs(a.escorts) do if live(u) then move(u.commandable,a.home,5) end end
end
local function room(nest)
  local r=storage.vitrea_combat.reefs[nest.unit_number]
  return r and table_size(r.guards)<(r.limit or 12)
end
local function returning(a,tick,remove)
  local waiting=false
  local function restore(u,guard)
    if not live(u) then return end
    -- Older saves can still list a guard that the nest already took back.
    if guard and storage.vitrea_combat.watch[u.unit_number] then return true end
    if remove then u.destroy()
    elseif sq(u.position,a.home)<13^2 then
      if guard and live(a.origin) and room(a.origin) and combat.adopt_guard(a.origin,u) then return true end
      u.destroy()
    elseif tick>=a.expires then u.destroy()
    else waiting=true end
  end
  for _,c in ipairs(a.carriers) do restore(c.unit) end
  for i=#a.escorts,1,-1 do
    if restore(a.escorts[i],true) then table.remove(a.escorts,i) end
  end
  return waiting
end
local function settle(s,a,state,tick)
  state.serial=state.serial+1
  local id="settled:"..state.serial
  local sites,nests={},{}
  for _,c in ipairs(a.carriers) do
    end_dig(c)
    if c.dig and live(c.unit) and sq(c.unit.position,c.site)<=1.25^2 then
      local p=c.unit.position
      c.unit.destroy()
      -- Escorts still inside the shell become part of it. Limit this to
      -- members of this expedition, never displace a player or other units.
      for _,u in ipairs(a.escorts) do
        if live(u) and (sq(u.position,p)<4^2 or sq(u.position,c.site)<4^2) then u.destroy() end
      end
      local cap=8+floor(a.evo*6)
      local nest=plant(s,p,c.name,id,cap) or plant(s,c.site,c.name,id,cap)
      if nest then
        sites[#sites+1]=nest.position
        nests[#nests+1]=nest
      end
    end
  end
  if #nests>0 then
    mantle(s,sites)
    -- A worm costs one surviving escort at the destination. Never create
    -- a worm for a unit that fell en route or stayed behind a wall.
    local left=min(#nests,1+floor(a.evo*3))
    for i=#a.escorts,1,-1 do
      local u=a.escorts[i]
      if live(u) and sq(u.position,a.target)<18^2 then
        if left>0 and sq(u.position,a.target)>5^2 then
          local p=at(u.position.x,u.position.y)
          local name=combat.unit_name("worm",a.evo,state.rng())
          u.destroy()
          if plant(s,p,name,id) then left=left-1 end
        else
          for _,nest in ipairs(nests) do
            if room(nest) and combat.adopt_guard(nest,u) then table.remove(a.escorts,i) break end
          end
        end
      end
    end
  end
  turn_back(a,tick)
end
local function advance(s,state,tick,enabled)
  local a=state.party
  if not enabled and a.stage~="return" then turn_back(a,tick) end
  if a.stage=="return" then
    if not returning(a,tick,s.no_enemies_mode) then state.party=nil end
    return
  end
  local speed=1+enemies.night.speed*resonance.darkness(s)
  local guards,close=0,0
  if a.stage=="march" and a.group and tick>=a.inspect then
    -- A formation may be too wide for a reef pass that individual units
    -- can navigate. Split stranded groups once, without bypassing walls.
    if not a.group.valid or not a.group.has_command or sq(a.group.position,a.home)<16^2 then
      detach(a)
      for _,u in ipairs(a.escorts) do
        if live(u) then move(u.commandable,a.target,8,defines.distraction.by_enemy) end
      end
    else a.inspect=tick+600 end
  end
  for _,u in ipairs(a.escorts) do
    if live(u) then
      u.speed=u.prototype.speed*speed
      guards=guards+1
      if sq(u.position,a.target)<=18^2 then close=close+1 end
    end
  end
  local carriers,arrived=0,0
  for _,c in ipairs(a.carriers) do
    local u=c.unit
    if live(u) then
      u.speed=u.prototype.speed*speed
      carriers=carriers+1
      if a.stage~="dig" then warn(s,a,u) end
      if sq(u.position,c.site)<=1.25^2 then
        arrived=arrived+1
        if not c.holding then
          u.commandable.set_command{type=defines.command.stop,distraction=defines.distraction.none,ticks_to_wait=7200}
          c.holding=true
        end
      elseif c.holding or not u.commandable.has_command then
        c.holding=nil
        move(u.commandable,c.site,.35)
      end
    else end_dig(c) end
  end
  if carriers==0 or guards==0 or tick>=a.expires or occupied(s,a.target) then
    turn_back(a,tick)
  elseif a.stage=="march" and arrived>0 and close>0 then
    a.stage,a.alerts="fortify",{}
    a.ready=tick+state.rng(30,90)*60
    a.expires=a.ready+1800
    detach(a)
    for i,u in ipairs(a.escorts) do
      if live(u) then
        -- Guard the perimeter, keeping the projected nest footprints clear.
        local theta=2.39996323*i
        local p=at(a.target.x+14*math.cos(theta),a.target.y+14*math.sin(theta))
        u.commandable.set_command{type=defines.command.attack_area,destination=p,
          radius=3,distraction=defines.distraction.by_enemy}
      end
    end
  elseif a.stage=="fortify" and tick>=a.ready and arrived>0 and close>0 then
    a.stage,a.ready="dig",tick+120
    for _,c in ipairs(a.carriers) do
      if live(c.unit) and c.holding and pose(c,DIGGING) then
        c.dig=true
        c.unit.commandable.set_command{type=defines.command.stop,distraction=defines.distraction.none,ticks_to_wait=180}
        c.art=rendering.draw_animation{animation="vitrea-carrier-burrow",surface=s,target=c.unit,
          animation_frame=0,animation_speed=1,time_to_live=120,render_layer="object"}
        s.play_sound{path="vitrea-carrier-dig",position=c.unit.position}
      end
    end
  elseif a.stage=="dig" and tick>=a.ready then
    if close>0 and arrived>0 then settle(s,a,state,tick) else turn_back(a,tick) end
  end
end
function M.init()
  storage.vitrea_colonies=storage.vitrea_colonies or {serial=0}
end
local function reset(ev)
  if storage.vitrea_colonies and ev.surface_index==storage.vitrea_colonies.surface then
    storage.vitrea_colonies={serial=storage.vitrea_colonies.serial}
  end
end
M.events[V.on_surface_cleared]=reset
M.events[V.on_surface_deleted]=reset
function M.tick(ev)
  if ev.tick%60~=0 then return end
  local s=planet.surface()
  if not s then return end
  local state=storage.vitrea_colonies
  local ex=game.map_settings.enemy_expansion
  local enabled=ex.enabled and not s.peaceful_mode and not s.no_enemies_mode
  if not enabled and not state.party then return end
  local start,freq,size,seed=options(s)
  enabled=enabled and freq>0 and size>0
  if state.party then advance(s,state,ev.tick,enabled) return end
  if not enabled or not next(storage.vitrea_combat.reefs) then return end
  if not state.rng then
    state.surface=s.index
    state.rng=game.create_random_generator((seed+97289711)%4294967296)
  end
  local evo=resonance.evolution(s)
  local rule=M.expansion_limits(evo)
  -- Count night a little faster without cutting below the minimum cooldown.
  if not state.wait then state.wait=state.rng(rule.lo,rule.hi) state.elapsed=0 end
  state.elapsed=state.elapsed+60
  state.wait=state.wait-60*(1+enemies.night.expansion*resonance.darkness(s))
  if state.elapsed<rule.lo or (state.wait>0 and state.elapsed<rule.hi) then return end
  state.wait=nil
  local base,p=choose(s,state.rng,rule,start)
  if base then state.party=dispatch(s,base,p,rule,state.rng,evo,ev.tick) end
end

return M
