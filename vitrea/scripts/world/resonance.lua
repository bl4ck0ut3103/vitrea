-- Physical vibration diffuses between chunks. Light has no memory and reaches
-- a colony only after dusk. Both fields belong exclusively to Vitrea.
local M={events={}}
local storms=require("scripts.world.storm-cycle")
local BEACON="vitrea-resonance-beacon"
local V,S=defines.events,defines.entity_status
local floor,sqrt,min,max=math.floor,math.sqrt,math.min,math.max
local FIELD="vitrea-seismic-resonance"
local FOUNDATION="vitrea-resonance-dampening-foundation"
local SUPPRESSION="vitrea-resonance-suppression"
local MILL,COL,GLASS="vitrea-crystal-excavator","vitrea-light-collector","vitrea-glassworks"
local AMP,CONV="vitrea-amplifying-splitter","vitrea-wavelength-converter"
local BOILER,PRESS="vitrea-light-boiler","vitrea-diamond-press"
local K,D,R="vitrea-solar-kiln","vitrea-fissure-dynamo","vitrea-spectrum-reactor"

-- Mechanical units per minute at full load, then nocturnal light at 550 nm.
local rates={
  [BEACON]={900,0},
  [MILL]={120,0},[COL]={2,5},[GLASS]={35,15},[AMP]={75,40},[CONV]={60,30},
  [BOILER]={16,10},[PRESS]={65,0},
  [K]={80,20},[D]={180,35},[R]={400,100},["chemical-plant"]={8,0},
  ["big-mining-drill"]={35,0},["assembling-machine"]={5,0},["mining-drill"]={10,0},
  furnace={4,0},generator={12,0},inserter={.1,0},lamp={0,1},radar={0,2}
}
local coupling={
  ["vt-crystal-ridge"]=1.5,["vt-crystal-reef"]=1.3,["vt-glass-crest"]=1.2,
  ["vt-mica-shale"]=1.1,["vt-quartz-dust"]=.75,["vt-dune"]=.5,["vt-dune-crest"]=.5,
  water=.2,deepwater=.2,["out-of-map"]=0,[FOUNDATION]=.25
}
local spectrum={[400]=2.5,[450]=2,[500]=1.5,[550]=1,[600]=.8,[650]=.6,[700]=.4}
local function color(nm) return spectrum[nm] or 1 end
-- One full stroke needs a sustained feed. Do not bait a pack from
-- residual vibration after the grid goes dark.
function M.running(e)
  return e.active and not e.to_be_deconstructed() and e.energy>=25e6/60-1
end
local function active(r)
  local e,id,name=r.entity,r.id,r.name
  if name==BEACON then
    return M.running(e) and 1 or 0,0
  elseif name==COL then
    -- A scanner can be unpowered while its passive optics still carry light.
    local c=storage.vitrea_optics.sources[id]
    if c and c.linked then
      return c.powered and 1 or 0,(c.powered or (c.valid or 0)>0) and color(c.band.nm) or 0
    end
  elseif name==MILL then
    local m=storage.vitrea_excavators[r.mill]
    if m and m.working then return 1,0 end
  elseif name==CONV or name==AMP then
    local c=storage.vitrea_converters[id]
    if c and c.powered and c.input then return 1,color(c.amplifier and c.input or c.nm) end
  elseif name==D or name==R or name==K then
    local p=storage.vitrea_plants[id]
    if p and p.limit>0 then
      local load=p.flow or 0
      if name==K then
        local grid=e.electric_network
        load=grid and p.mw*grid.parent_network.flow_last_tick.primary_output_usage or 0
      end
      local ratio=min(1,max(0,load/p.limit))
      local hue=name==R and (color(p.lnm)+color(p.rnm))/2 or 1
      return ratio,ratio*hue
    end
  elseif r.kind=="generator" then
    return min(1,e.energy_generated_last_tick/r.capacity),0
  elseif e.status==S.working then
    if name==GLASS or name==BOILER then
      local shop=storage.vitrea_optics.shops[id]
      if name==BOILER then
        local chosen=shop and shop.active_hit
        return 1,chosen and color(chosen.nm) or 0
      end
      local hits=shop and shop.hits
      if hits and #hits>0 then
        local n=0
        for _,h in ipairs(hits) do n=n+color(h.nm) end
        return 1,n/#hits
      end
    end
    return 1,1
  end
  return 0,0
end

-- Factorio positions are bounded by +/- 1,000,000 tiles. A signed 16-bit
-- chunk coordinate thus fits each half of a numeric key without collisions.
local STEP=65536
local function key(p) return floor((p.x or p[1])/32)*STEP+floor((p.y or p[2])/32) end
local function coords(k)
  local x=floor((k+32768)/STEP)
  return x,k-x*STEP
end
local adjacent={1,-1,STEP,-STEP}
local rays={}
for x=-6,6 do
  for y=-6,6 do
    local d=x*x+y*y
    if d<36 then rays[x*STEP+y]=(1-d/36)/(1+d/6.25) end
  end
end
local function state(s)
  local f=storage.vitrea_resonance
  if f and s.index==f.index then return f end
end
function M.darkness(s)
  if s.always_day or s.name~="vitrea" then return 0 end
  local t=s.daytime
  if t<=s.dusk or t>=s.dawn then return 0 end
  if t<s.evening then return (t-s.dusk)/(s.evening-s.dusk) end
  if t>s.morning then return (s.dawn-t)/(s.dawn-s.morning) end
  return 1
end
function M.evolution(s)
  local f=state(s)
  return f and f.evolution or 0
end
function M.sample(s,p)
  local f=state(s)
  if not f then return 0,0 end
  local k=key(p)
  return f.field[k] or 0,(f.light[k] or 0)*M.darkness(s)
end
-- Map-only glyphs use the nest's own update slot and lifetime. They never
-- add map pins or show an expansion to a force with no current radar view.
local SIGNAL="vitrea-resonating-nest"
function M.unmark(r)
  if not r.echo then return end
  if r.echo.valid then r.echo.destroy() end
  r.echo,r.seen=nil,nil
end
function M.mark(s,r)
  local f=state(s)
  if not f or not next(f.field) then return M.unmark(r) end
  local p=r.entity.position
  if not f.field[key(p)] then return M.unmark(r) end
  local chunk={floor(p.x/32),floor(p.y/32)}
  local viewers,changed={},false
  for _,force in pairs(game.forces) do
    if force.is_enemy(r.entity.force) and force.is_chunk_visible(s,chunk) then
      viewers[#viewers+1]=force
      if not r.seen or r.seen[#viewers]~=force then changed=true end
    end
  end
  -- In Factorio, an empty forces array would make this visible to everyone.
  if #viewers==0 then return M.unmark(r) end
  if not (r.echo and r.echo.valid) then
    r.echo=rendering.draw_sprite{sprite=SIGNAL,surface=s,target=r.entity,
      render_mode="chart",sprite_width=7,sprite_height=7,forces=viewers}
    r.seen=viewers
  elseif changed or #r.seen~=#viewers then
    r.echo.forces=viewers
    r.seen=viewers
  end
end
function M.near_factory(s,p)
  local f=state(s)
  if not f or not next(f.groups) then return false end
  local k=key(p)
  for i=-5,5 do
    for j=-5,5 do
      if f.groups[k+i*STEP+j] and i*i+j*j<=32 then return true end
    end
  end
  return false
end
function M.agitation(s,p)
  local r,l=M.sample(s,p)
  -- The storm changes how strongly nests react, not the physical field,
  -- pollution accounting or the light detector.
  return min(10,(storms.active(s) and 4.95 or 3.3)*sqrt(r)+1.65*sqrt(l))
end
function M.target(s,p,enemy,preferred,rng)
  local f=state(s)
  if not f then return preferred end
  local night=M.darkness(s)
  local px,py=p.x or p[1],p.y or p[2]
  local best,winner=0,nil
  local lure,beacon=0,nil
  -- Resolve a target only when forming an attack. Distance is applied to
  -- actual machine positions, avoiding a bias to either side of chunk edges.
  for k,g in pairs(f.groups) do
    local x,y=coords(k)
    if math.abs(x*32+16-px)<=528 and math.abs(y*32+16-py)<=528 then
      for _,r in pairs(g.machines) do
        if r.entity.valid and (r.vibration>0 or r.light*night>0) then
          local d=((r.x-px)^2+(r.y-py)^2)/1024
          local score=r.vibration/(1+d/5)^2
          if d<36 then score=score+6*night*r.light*(1-d/36)/(1+d/6.25) end
          if d<=256 and (not enemy or enemy.is_enemy(r.entity.force)) then
            if r.name==BEACON then
              if score>lure and M.running(r.entity) then lure,beacon=score,r.entity end
            elseif score>best then
              best,winner=score,r.entity
            end
          end
        end
      end
    end
  end
  -- The loudest operating beacon competes with the normal target. A
  -- working growth chamber keeps a draw even when its load is tiny.
  -- One roll per decision avoids multiplying the odds by spamming beacons.
  if not beacon then return preferred or winner end
  if not (winner or preferred) then return beacon end
  local competition=preferred and max(120,best) or best
  local chance=min(.8,lure/(lure+competition))
  if rng and rng()<chance or not rng and chance>=.5 then return beacon end
  return preferred or winner
end

-- A machine emits through its entire footprint. Cache it until the paving,
-- position or orientation changes. Sampling and removal are staggered.
local function contact(s,e)
  local b=e.bounding_box
  local sum,count=0,0
  for y=floor(b.left_top.y),math.ceil(b.right_bottom.y)-1 do
    for x=floor(b.left_top.x),math.ceil(b.right_bottom.x)-1 do
      sum=sum+(coupling[s.get_tile(x,y).name] or 1)
      count=count+1
    end
  end
  return count==0 and 1 or sum/count
end
local function detach(f,r)
  local g=f.groups[r.chunk]
  g.machines[r.id]=nil
  g.vibration=g.vibration-r.vibration
  g.light=g.light-r.light
  if not next(g.machines) then f.groups[r.chunk]=nil end
  f.slots[r.id%60][r.id]=nil
end
local function register(e)
  if not e or not e.valid or not e.unit_number then return end
  if not storage.vitrea_resonance and e.surface.name=="vitrea" then M.init() end
  local f=storage.vitrea_resonance
  if not f then return end
  local id=e.unit_number
  local slot=f.slots[id%60]
  if slot[id] then detach(f,slot[id]) end
  if e.surface.index~=f.index or e.force.name=="neutral" or e.force.name=="enemy" then return end
  if not f.settled and e.prototype.has_flag("player-creation") and e.type~="entity-ghost" then f.settled=true end
  local name,kind=e.name,e.type
  local rate=rates[name] or rates[kind]
  if not rate then return end
  local pos=e.position
  local k=key(pos)
  local g=f.groups[k] or {machines={},vibration=0,light=0}
  local r={entity=e,id=id,name=name,kind=kind,x=pos.x,y=pos.y,chunk=k,
    vibration=0,light=0,base=rate[1],glow=rate[2]}
  if kind=="generator" then r.capacity=max(1,e.prototype.get_max_power_output(e.quality) or 0) end
  if name==MILL then r.mill=script.register_on_object_destroyed(e) end
  f.groups[k]=g
  g.machines[id]=r
  slot[id]=r
  f.settled=true
end
local function sample_slot(s,f,slot)
  local factors={}
  for _,r in pairs(slot) do
    local e=r.entity
    if not e.valid or e.surface.index~=f.index then
      detach(f,r)
    else
      local force=e.force
      local i=force.index
      if not factors[i] then
        local tech=force.technologies[SUPPRESSION]
        local n=tech and (tech.level-(tech.researched and 0 or 1)) or 0
        factors[i]=1-.5*n/(n+5)
      end
      if not r.contact then r.contact=contact(s,e) end
      local rate,hue=active(r)
      local vibration=rate*r.base*r.contact*factors[i]
      local light=hue*r.glow
      if vibration~=r.vibration or light~=r.light then
        local g=f.groups[r.chunk]
        g.vibration=g.vibration+vibration-r.vibration
        g.light=g.light+light-r.light
        r.vibration,r.light=vibration,light
      end
    end
  end
end

local function paving(ev)
  local f=storage.vitrea_resonance
  if not f or ev.surface_index~=f.index then return end
  local dirty={}
  for _,t in ipairs(ev.tiles) do
    local k=key(t.position)
    if not dirty[k] then
      dirty[k]=true
      f.terrain[k]=nil
      for x=-1,1 do
        for y=-1,1 do
          local g=f.groups[k+x*STEP+y]
          if g then for _,r in pairs(g.machines) do r.contact=nil end end
        end
      end
    end
  end
end
for _,id in ipairs{V.on_player_built_tile,V.on_robot_built_tile,V.on_player_mined_tile,
                   V.on_robot_mined_tile,V.script_raised_set_tiles} do M.events[id]=paving end
local function placed(ev)
  local e=ev.destination or ev.entity
  -- A teleport can move a registered machine off Vitrea. For ordinary
  -- construction elsewhere, skip even the emitter registry lookup.
  if e and e.valid and (ev.name==V.script_raised_teleported or e.surface.name=="vitrea") then
    register(e)
  end
end
for _,id in ipairs{V.on_built_entity,V.on_robot_built_entity,V.script_raised_built,
                   V.script_raised_revive,V.on_entity_cloned,V.script_raised_teleported,
                   V.on_player_rotated_entity} do M.events[id]=placed end

-- Store only generated chunks in the moving front. A conservative four-way
-- transfer propagates farther over rock. Water, sand and concrete cost energy.
local function ground(s,f,k)
  local ground=f.terrain[k]
  if ground then return ground end
  local x,y=coords(k)
  if not s.is_chunk_generated{x,y} then return end
  local sum=0
  for i=4,28,8 do
    for j=4,28,8 do sum=sum+(coupling[s.get_tile(x*32+i,y*32+j).name] or 1) end
  end
  ground={position={x*32+16,y*32+16},spread=min(.9,.6*sum/16)}
  f.terrain[k]=ground
  return ground
end
local function advance(s,f,night)
  local front,light={},{}
  local total,brightness=0,0
  for k,g in pairs(f.groups) do
    if g.vibration>1e-6 then
      local q=g.vibration/60
      total=total+q
      f.field[k]=(f.field[k] or 0)+q
    end
    if night>0 and g.light>1e-6 then
      brightness=brightness+night*g.light
      for offset,falloff in pairs(rays) do
        local dest=k+offset
        light[dest]=(light[dest] or 0)+falloff*g.light
      end
    end
  end
  for k,q in pairs(f.field) do
    local bed=ground(s,f,k)
    if bed then
      local moved=q*bed.spread
      front[k]=(front[k] or 0)+(q-moved)*.979
      for _,delta in ipairs(adjacent) do
        local n=k+delta
        front[n]=(front[n] or 0)+moved*.979/4
      end
    end
  end
  for k,q in pairs(front) do
    if q<.005 or not ground(s,f,k) then front[k]=nil end
  end
  f.field,f.light=front,light
  return total,brightness
end

-- Pollutant amounts are display intensities. set_pollution never adds native
-- evolution or pollution statistics. Redraw only the visible front and its
-- old boundary to clear any diffusion by the native chart system.
local function chart(s,f,tick)
  if not s.pollutant_type or s.pollutant_type.name~=FIELD then return end
  local intensity=83+13*math.sin(tick*math.pi/150)
  local visible,changes={},{}
  local threshold=game.map_settings.pollution.min_to_diffuse
  for k,q in pairs(f.field) do
    local cell=ground(s,f,k)
    if cell then
      local pos=cell.position
      -- Display even the quiet fringe down to the actual propagation
      -- cutoff. The offset is visual only, never fed back into a nest.
      local amount=18+intensity*sqrt(q)
      visible[k]=pos
      if amount>=threshold then
        for _,delta in ipairs(adjacent) do
          local j=k+delta
          local bed=f.terrain[j]
          if not bed then
            -- Never send the display layer beyond the frontier. The real
            -- vibration field is independent of the chart intensity.
            amount=min(amount,.45*threshold)
          elseif not f.field[j] then f.drawn[j]=bed.position end
        end
      end
      changes[#changes+1]={pos,amount}
    end
  end
  for k,pos in pairs(f.drawn) do
    if not visible[k] then
      changes[#changes+1]={pos,0}
      if not f.field[k] then f.terrain[k]=nil end
    end
  end
  f.drawn=visible
  f.chart_updates=changes
end

-- Keep the physical field synchronous, but spread map writes across frames.
-- A large factory otherwise forces every native pollution write onto one tick.
local function paint(s,f,tick)
  local phase=tick%30
  if phase==0 then chart(s,f,tick) end
  local changes=f.chart_updates
  if not changes then return end
  for i=phase+1,#changes,30 do
    local entry=changes[i]
    local pos=entry[1]
    local x,y=floor(pos[1]/32),floor(pos[2]/32)
    -- A deleted chunk can be regenerated before its scheduled map write.
    -- Only a cell still in the physical front may receive a positive value.
    if (entry[2]==0 or f.field[x*STEP+y]) and s.is_chunk_generated{x,y} then
      s.set_pollution(pos,entry[2])
    end
  end
  if phase==29 then f.chart_updates=nil end
end

-- The raw pressure is additive. Its derivative in evolution space falls as
-- (1-evolution)^2. Respect map sliders without inheriting Nauvis's playtime.
local function evolve(s,f,amount)
  if game.map_settings.enemy_evolution.enabled then
    f.pressure=f.pressure+amount
    f.evolution=f.pressure/(1+f.pressure)
  else
    f.evolution=0
  end
  game.forces.enemy.set_evolution_factor(f.evolution,s)
end
function M.kill(s)
  local f=state(s)
  if f then
    f.settled=true
    evolve(s,f,.25*game.map_settings.enemy_evolution.destroy_factor)
  end
end

local function reset(s,old)
  if not s or s.name~="vitrea" then return end
  local f={index=s.index,slots={},groups={},light={},terrain={},field={},drawn={},pressure=0,evolution=0}
  storage.vitrea_resonance=f
  f.storm_epoch=game.tick
  for i=0,59 do f.slots[i]={} end
  if old and old.index==s.index then
    f.storm_epoch=old.storm_epoch or game.tick
    f.field,f.drawn=old.field,old.drawn
    -- Deferred erasures are no longer in drawn. Complete this same map
    -- pass after an upgrade to avoid leaving stale violet cells behind.
    f.chart_updates=old.chart_updates
    f.settled,f.pressure=old.settled,old.pressure
  end
  evolve(s,f,0)
end
function M.init()
  local s=game.surfaces.vitrea
  if not s then storage.vitrea_resonance=nil return end
  reset(s,storage.vitrea_resonance)
  -- One migration scan. Game ticks never scan players' factories globally.
  local kinds={"assembling-machine","furnace","mining-drill","generator","inserter","lamp",
    "radar","constant-combinator","electric-energy-interface","burner-generator","container"}
  for _,e in ipairs(s.find_entities_filtered{type=kinds}) do register(e) end
end
M.events[V.on_surface_created]=function(ev) reset(game.surfaces[ev.surface_index]) end
M.events[V.on_pre_surface_deleted]=function(ev)
  local f=storage.vitrea_resonance
  if f and f.index==ev.surface_index then storage.vitrea_resonance=nil end
end
M.events[V.on_surface_cleared]=M.events[V.on_surface_created]
M.events[V.on_pre_chunk_deleted]=function(ev)
  local f=storage.vitrea_resonance
  if not f or f.index~=ev.surface_index then return end
  for _,p in ipairs(ev.positions) do
    local k=p.x*STEP+p.y
    f.field[k],f.drawn[k],f.terrain[k],f.light[k]=nil,nil,nil,nil
  end
end
function M.tick(ev)
  local f=storage.vitrea_resonance
  -- A scenario can create a planet during its own on_init before the
  -- on_surface_created handler is active.
  if not f and ev.tick%60==0 and game.surfaces.vitrea then
    M.init()
    f=storage.vitrea_resonance
  end
  if not f then return end
  local s=game.surfaces[f.index]
  local slot=ev.tick%60
  sample_slot(s,f,f.slots[slot])
  if slot==0 then
    local mechanical,light=advance(s,f,M.darkness(s))
    local settings=game.map_settings.enemy_evolution
    local time=f.settled and settings.time_factor or 0
    evolve(s,f,.15*time+settings.pollution_factor*(.50*mechanical+.10*light))
  end
  paint(s,f,ev.tick)
end
return M
