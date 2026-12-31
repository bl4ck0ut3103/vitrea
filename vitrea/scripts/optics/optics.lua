-- Rebuild the affected guide networks when topology changes. Power
-- interruptions only re-solve connections in the same network.
local combat=require("scripts.brood.combat")
local resonance=require("scripts.world.resonance")
local net=require("scripts.optics.guide-index")
local fissures=require("scripts.world.fissures")
local paint=require("scripts.paint")
local converter=require("scripts.optics.converter")
local grades=require("shared.fibre-grades")
local receiver=require("scripts.optics.fibre-pair")
local S=require("shared.spectral")
local planner=require("scripts.optics.light-planner")
local iris=require("scripts.optics.glassworks-iris")
local budget=require("scripts.optics.light-budget")
local optical_labels=require("shared.optical-labels")
local spectrum=require("shared.config.wavelengths")
local bridge_version=9
local spectral_version=3
-- Cached paths include grade-dependent losses and the collector's saved
-- band. Compute the key once per script load, never once per network.
local function routing_key()
  local key={S.percent,budget.bend_share,grades.unit}
  for _,b in ipairs(spectrum.list) do
    key[#key+1]=table.concat({b.nm,b.range,b.bonus,b.loss,b.bridge},",")
  end
  for _,g in ipairs(grades.list) do
    key[#key+1]=table.concat({g.cost,g.split_share,g.triple_share,g.tee_share,g.cross_share},",")
  end
  return table.concat(key,"/")
end
local settings_key=routing_key()
local M={events={}}
local V=defines.events
local diode=defines.entity_status_diode
local COL,LOAD="vitrea-light-collector","vitrea-collector-load"
local POWER="vitrea-spectrum-reactor"
local SHOP="vitrea-glassworks"
local PRESS="vitrea-diamond-press"
local BOILER="vitrea-light-boiler"
-- These recipes display the vessel instead of the mechanical press.
-- This distinction controls sound independently of the light input.
local vessel={
  ["vitrea-crystal-growth"]=true,["vitrea-resonance-crystal"]=true,
  ["vitrea-optical-preform"]=true
}
local function state() return storage.vitrea_optics end
local cardinal=require("scripts.optics.light-grid").direction
local function remove_graphics(c)
  for _,o in ipairs(c.graphics or {}) do if o.valid then o.destroy() end end
  c.graphics={}
end
local function clear_collector_art(c)
  if c.disc and c.disc.valid then c.disc.destroy() end
  if c.filter and c.filter.valid then c.filter.destroy() end
  if c.outlet and c.outlet.valid then c.outlet.destroy() end
  c.disc,c.filter,c.outlet=nil,nil,nil
end
-- Both lenses sort one sprite pixel in front of the metalwork and below
-- the guide coupling. Moving parts share the rotor's animation clock.
local function lens(c,name,animated)
  local e=c.entity
  local layer={surface=e.surface,target={entity=e,offset={0,1/64}},
               render_layer="object",tint=c.band.hue}
  if animated then
    layer.animation,layer.animation_offset=name..c.direction,0
    return rendering.draw_animation(layer)
  end
  layer.sprite=name..c.direction
  return rendering.draw_sprite(layer)
end
local function collector_art(c,live,engage)
  local e=c.entity
  clear_collector_art(c)
  if live then
    c.disc=rendering.draw_animation{
      animation="vitrea-light-collector-disc-"..c.direction,target=e,surface=e.surface,
      animation_offset=0,render_layer="object"}
    if engage then e.surface.play_sound{path="vitrea-works-Engage",position=e.position} end
  end
  if c.fissure then
    c.filter=lens(c,live and "vitrea-light-collector-filter-" or "vitrea-light-collector-filter-idle-",live)
    if c.direction~=0 then
      c.outlet=lens(c,"vitrea-light-collector-outlet-",live and c.direction==2)
    end
  end
end
local function disconnect(c)
  local s=state()
  local map=s.maps[c.surface]
  if map and c.id then net.forget(map,c.id) end
  if c.slot then s.alerts[c.slot][c.id]=nil end
  clear_collector_art(c)
  remove_graphics(c)
  if c.load and c.load.valid then c.load.destroy() end
end
local function attach(c)
  local e=c.entity
  local load=e.surface.find_entity(LOAD,e.position)
  if not load then
    load=e.surface.create_entity{name=LOAD,position=e.position,force=e.force,
                                 create_build_effect_smoke=false}
  end
  if load then
    load.destructible=false
    load.operable=false
    load.force=e.force
  end
  c.load=load
end
-- EffectValue is fixed to four decimal places. Change only our contribution
-- to the current local speed, leaving modules and other local effects alone.
local function set_bonus(r,points)
  local prior=r.bonus or 0
  if prior==points or not r.entity.valid then return end
  local effect=r.entity.local_effect or {}
  local speed=math.floor((effect.speed or 0)*10000+.5)
  effect.speed=(speed+(points-prior)*100)/10000
  r.entity.local_effect=effect
  r.bonus=points
end
local function add(e)
  if not e or not e.valid then return end
  local s=state()
  local name,id,index=e.name,e.unit_number,e.surface.index
  local map=s.maps[index]
  if map and name=="vitrea-light-fissure" then
    -- Editors can add a fissure beneath a collector of any quality.
    local collector=e.surface.find_entities_filtered{name=COL,position=e.position,limit=1}[1]
    local c=collector and s.sources[collector.unit_number]
    if c then c.fissure=nil end
  end
  if not net.member[name] then
    if map then net.queue(map,e,false) end
    return
  end
  if not map then map=net.new() s.maps[index]=map end
  net.queue(map,e,false)
  if name==COL then
    local c=s.sources[id]
    if not c then
      local slot=s.next_alert
      s.next_alert=(slot+10)%60
      c={entity=e,hits={},surface=index,id=id,slot=slot,direction=cardinal(e)}
      s.alerts[slot][id]=c
      s.sources[id]=c
    end
    c.band,c.fissure=fissures.at(e)
    -- Turning with R requires operable even for a read-only collector.
    e.operable=true
    if not c.load or not c.load.valid then attach(c) end
    return c.load
  elseif grades.kind(name)=="vitrea-light-guide" then
    -- Neighbours choose the channel shape. Only lock the placed tile.
    -- A prototype rotation ban would also lock every blueprint containing it.
    e.rotatable=false
  elseif name==POWER then
    s.reactors[id]={entity=e,hits={},incoming=0,direction=cardinal(e)}
  elseif name==SHOP or name==BOILER or name==PRESS then
    if s.shops[id] then set_bonus(s.shops[id],0) iris.remove(s,id) end
    s.shops[id]={entity=e,reason=name~=PRESS and "unverified" or nil,hits={},incoming=0,changed=true,bonus=0}
    -- A freshly placed or cloned machine can receive a recipe and its
    -- ingredients before its first poll. Wait for verified local inputs.
    if name~=PRESS then e.disabled_by_script=true end
  elseif e.type=="constant-combinator" then
    -- Keep native rotation available. tuning.lua handles GUI access.
    e.operable=true
  end
end
local function remove(e)
  if not e or not e.valid then return end
  local s=state()
  local id=e.unit_number
  local map=s.maps[e.surface.index]
  if map then net.queue(map,e,true) end
  if id then
    if s.sources[id] then disconnect(s.sources[id]);s.sources[id]=nil end
    if s.shops[id] then set_bonus(s.shops[id],0) iris.remove(s,id) end
    s.shops[id]=nil
    s.reactors[id]=nil
  end
end

-- Keep player logistic groups untouched even if a blueprint had custom filters.
local signals={"signal-V","signal-B","signal-M","signal-A","signal-R","signal-L","signal-E","signal-D","signal-W"}
local function rounded(x) return math.floor(x+.5) end
local function notify(c,alert)
  local live=c.powered
  if not live then alert=0 end
  local valid,blocked,margin=live and c.valid or 0,live and c.blocked or 0,live and c.margin or 0
  local r,l,e,d,w=0,0,0,0,0
  if live then
    local surface=c.entity.surface
    r,l=resonance.sample(surface,c.entity.position)
    r,l=rounded(r),rounded(l)
    e,d=rounded(resonance.evolution(surface)*100),rounded(resonance.darkness(surface)*100)
    w=combat.warning and combat.warning(c.entity) or 0
  end
  if c.sent_valid==valid and c.sent_blocked==blocked and c.sent_margin==margin and c.sent_alert==alert
    and c.sent_r==r and c.sent_l==l and c.sent_e==e and c.sent_d==d and c.sent_w==w then return end
  local values={valid,blocked,margin,alert,r,l,e,d,w}
  local cb=c.entity.get_or_create_control_behavior()
  local section=cb.get_section(1) or cb.add_section()
  if not section or not section.is_manual or section.group~="" then return end
  local filters={}
  for i,name in ipairs(signals) do
    filters[i]={value={type="virtual",name=name,quality="normal"},min=values[i]}
  end
  section.filters=filters
  -- Keep the four-value scanner readout compatible with earlier saves.
  c.readout=table.concat(values,",",1,4)
  c.sent_valid,c.sent_blocked,c.sent_margin,c.sent_alert=valid,blocked,margin,alert
  c.sent_r,c.sent_l,c.sent_e,c.sent_d,c.sent_w=r,l,e,d,w
end

local function report(c)
  notify(c,combat.alert(c.entity))
  if not c.linked or not c.valid then return end
  local text={"vitrea-optics.aligned",c.valid,c.blocked,c.margin}
  if c.valid==0 and next(c.reasons) then text={"vitrea-optics."..next(c.reasons),S.percent} end
  if not c.powered then text={"vitrea-optics.passive",text} end
  local usable,cap=optical_labels.ranges(c.band.nm)
  c.entity.custom_status={
    diode=c.valid==0 and diode.red or (not c.powered or c.blocked>0) and diode.yellow or diode.green,
    label={"vitrea-optics.source",c.band.nm,fissures.signed(c.band.bonus),cap,text,usable}}
end

local function poll_source(c)
  local e=c.entity
  local map=state().maps[c.surface]
  if not c.load or not c.load.valid then attach(c) end
  -- A fissure shines continuously. Only the scanner and circuit readout
  -- need electricity. Losing them must not disconnect the optical path or
  -- change the electrical demand of the very converter loading this grid.
  local linked=not e.to_be_deconstructed()
  local power=linked and c.load~=nil and c.load.valid and c.load.energy>=2500
  local dir=cardinal(e)
  local turned=dir~=c.direction
  if turned then
    paint.sync(e,false)
    net.queue(map,e,false)
  end
  local resample=c.fissure==nil or (c.fissure and not c.fissure.valid)
  if resample then c.band,c.fissure=fissures.at(e) end
  local reroute=turned or c.linked~=linked or resample
  local scanner=power~=c.powered
  c.direction,c.powered,c.linked=dir,power,linked
  -- Existing saves can have a working scanner but no outlet tint yet.
  local missing=c.fissure and dir~=0 and not c.outlet
  if turned or scanner or resample or missing then collector_art(c,power,turned or scanner) end
  if reroute then
    net.power(map,c.id)
    if not linked then
      remove_graphics(c)
      c.hits,c.valid,c.blocked,c.reasons,c.margin={},0,0,{},0
      e.custom_status=nil
      notify(c,0)
    end
  elseif scanner and linked then
    report(c)
  end
end

local function resolve(s)
  -- Script-only updates can leave live routes and ghost previews cached.
  if s.settings_key~=settings_key or s.bridge_version~=bridge_version then
    planner.reset_windows()
    for _,c in pairs(s.sources) do
      -- Retain the site's wavelength, replacing only the old band data.
      if c.band then c.band=spectrum.bands[c.band.nm] end
      c.plans=nil
    end
    for index,map in pairs(s.maps) do s.maps[index]=net.reload(map) end
    planner.invalidate()
    s.settings_key,s.bridge_version=settings_key,bridge_version
  end
  for _,map in pairs(s.maps) do net.resolve(map,s.sources,report) end
end

local function receive(c,shops,reactors)
  for _,hit in ipairs(c.hits) do
    if hit.machine.valid then
      local r=shops[hit.machine.unit_number] or reactors[hit.machine.unit_number]
      if r then
        local i=r.incoming+1
        r.incoming=i
        if r.hits[i]~=hit then r.hits[i]=hit r.changed=true end
      end
    else
      net.queue(state().maps[c.surface],c.entity,false)
    end
  end
  -- The solver reports weak terminals as blocked paths. Retain their
  -- measurements for diagnostics without counting them as live inputs.
  if c.reasons and c.reasons.weak then
    for _,ray in ipairs(c.plans or {}) do
      if ray.reason=="weak" and (ray.kind==SHOP or ray.kind==PRESS) and ray.machine.valid then
        local r=shops[ray.machine.unit_number]
        if r then
          r.weak_hits=r.weak_hits or {}
          local i=(r.weak_incoming or 0)+1
          r.weak_incoming=i
          if r.weak_hits[i]~=ray then r.weak_hits[i]=ray r.changed=true end
        end
      end
    end
  end
end

local function sample_work(s,record)
  local recipe=record.entity.get_recipe()
  local is_vessel=recipe~=nil and vessel[recipe.name]==true
  iris.sample(s,record,is_vessel)
  return is_vessel
end

local function poll_machine(record,refresh,sample)
  local e=record.entity
  -- A solved path is immutable until its component or supply changes.
  -- Reuse the identities and the list of exposed parts across samples.
  local hits=record.hits
  if refresh then
    if record.incoming<#hits then
      for i=#hits,record.incoming+1,-1 do hits[i]=nil end
      record.changed=true
    end
    record.incoming=0
  end
  if e.name==BOILER then
    -- One usable signal drives the heat exchanger. A second connection
    -- offers redundancy, never stacked speed or extra steam per batch.
    if record.changed then
      local best
      for _,hit in ipairs(hits) do
        if not best or hit.bonus>best.bonus or (hit.bonus==best.bonus and hit.power>best.power) then
          best=hit
        end
      end
      record.active_hit,record.parts,record.changed=best,best and best.parts,false
      set_bonus(record,best and best.bonus or 0)
      e.disabled_by_script=not best
      e.custom_status=not best and {diode=diode.red,label={"vitrea-industry.missing-light",S.percent}} or nil
      record.reason=not best and "missing" or nil
    end
    return
  end
  if refresh and record.weak_hits then
    local count=record.weak_incoming or 0
    if count<#record.weak_hits then
      for i=#record.weak_hits,count+1,-1 do record.weak_hits[i]=nil end
      record.changed=true
    end
    if count==0 then record.weak_hits=nil end
    record.weak_incoming=nil
  end
  -- The selected port drives speed, the work beam and the exposed parts.
  -- Recipe changes and settings pastes cannot invalidate a usable input.
  if record.changed then
    local parts,reason,score,chosen=receiver.select(hits)
    if not chosen and record.weak_hits then reason="weak" end
    record.active_hit,record.parts,record.changed=chosen,parts,false
    set_bonus(record,score or 0)
    -- Only Glassworks needs a beam to run. Steam drives the press even
    -- on planets without fissures, so leave its enable flag untouched.
    if e.name==SHOP then
      local stop=reason~=nil
      if e.disabled_by_script~=stop then e.disabled_by_script=stop end
      if record.reason~=reason then
        e.custom_status=stop and {diode=diode.red,label=S.status(reason)} or nil
        record.reason=reason
      end
    end
  end
  if e.name==PRESS then return end
  local is_vessel=sample_work(state(),record)
  if not sample then return end
  -- The mechanical press and the growth autoclave share a blower and
  -- valve train. Only the vessel circulates liquid. The pickup follows
  -- a completed batch, so losing power cannot cause phantom deliveries.
  local count=e.products_finished
  if is_vessel and not record.reason and e.status==defines.entity_status.working then
    if not record.pump or game.tick>=record.pump+60 then
      e.surface.play_sound{path="vitrea-works-Pump",position=e.position}
      record.pump=game.tick
    end
  else
    record.pump=nil
    if not is_vessel and record.count and count>record.count and
       (not record.pick or game.tick>=record.pick+40) then
      e.surface.play_sound{path="vitrea-works-Pick",position=e.position}
      record.pick=game.tick
    end
  end
  record.count=count
end
net.bind_receiver(poll_machine)

-- A settings paste can change or stop the work stroke after our tick.
-- Refresh the artwork immediately using the already selected light path.
local function pasted(event)
  local e=event.destination or event.entity
  if not (e and e.valid and e.name==SHOP) then return end
  local s=state()
  local record=s and s.shops[e.unit_number]
  if record and record.entity==e then sample_work(s,record) end
end
M.events[V.on_entity_settings_pasted]=pasted
M.events[V.on_blueprint_settings_pasted]=pasted

function M.active_optics(machine)
  local r=state() and state().shops[machine.unit_number]
  return r and r.parts or {}
end

function M.tick(event)
  local s=state()
  -- Same-version saves can bypass on_configuration_changed. Re-select
  -- from the saved routes once, retaining the old bonus until set_bonus
  -- replaces just its contribution, including any previous pair average.
  if s.spectral_version~=spectral_version then
    -- Include pre-existing presses and their construction orders. Force
    -- the normal graph rebuild once for new sockets and splitter sleeves.
    for _,surface in pairs(game.surfaces) do
      for _,e in ipairs(surface.find_entities_filtered{name=PRESS}) do
        if not s.shops[e.unit_number] then add(e) end
        if e.to_be_deconstructed() then planner.remember(e,true) end
      end
      for _,ghost in ipairs(surface.find_entities_filtered{type="entity-ghost",ghost_name=PRESS}) do
        planner.remember(ghost,true)
      end
    end
    s.bridge_version=nil
    for _,r in pairs(s.shops) do
      if r.entity.valid and r.entity.name==SHOP then
        r.spectral_key,r.precision,r.recipe_name=nil,nil,nil
        r.reef,r.inputs,r.fault,r.score=nil,nil,nil,nil
        r.changed,r.reason=true,"unverified"
      end
    end
    s.spectral_upgrade,s.spectral_pending=nil,nil
    s.spectral_version=spectral_version
    s.refresh=true
  end
  if not s.iris_frames then iris.upgrade(s) end
  if s.irises then iris.advance(s) end
  -- Refresh each alarm once per second, between production checks. Changes
  -- to the optical path itself still update the signals immediately.
  if event.tick%10==5 then
    for _,c in pairs(s.alerts[event.tick%60]) do
      if c.entity.valid then notify(c,combat.alert(c.entity)) end
    end
  end
  -- A fast Glassworks can finish a batch between scanner samples. Reuse
  -- cached rays only while the network stays intact.
  -- A rotation can already have rebuilt the map in its event handler.
  local sample=event.tick%10==0
  local refresh=sample or s.refresh or s.bridge_version~=bridge_version or s.settings_key~=settings_key
  if not refresh then
    for _,map in pairs(s.maps) do
      if next(map.dirty) or next(map.changed) or map.serial~=map.delivered then
        refresh=true
        break
      end
    end
  end
  if refresh then
    s.refresh=nil
    for id,c in pairs(s.sources) do
      if c.entity.valid then poll_source(c)
      else disconnect(c);s.sources[id]=nil end
    end
    for id,r in pairs(s.reactors) do
      if not r.entity.valid then s.reactors[id]=nil
      else
        local dir=cardinal(r.entity)
        if r.direction~=dir then M.reindex(r.entity) r.direction=dir end
        r.hits,r.incoming={},0
      end
    end
    resolve(s)
    for _,map in pairs(s.maps) do map.delivered=map.serial end
    for _,c in pairs(s.sources) do
      if c.linked then receive(c,s.shops,s.reactors) end
    end
  end
  for id,r in pairs(s.shops) do
    if r.entity.valid then poll_machine(r,refresh,sample)
    else s.shops[id]=nil end
  end
end

function M.init()
  local old=state()
  if old then
    for _,r in pairs(old.shops) do set_bonus(r,0) end
    for _,c in pairs(old.sources) do clear_collector_art(c) remove_graphics(c) end
    for _,map in pairs(old.maps or {}) do net.clear(map) end
  end
  local alerts={}
  for i=5,55,10 do alerts[i]={} end
  storage.vitrea_optics={sources={},shops={},reactors={},maps={},alerts=alerts,next_alert=5,
    spectral_version=spectral_version,refresh=true,
    settings_key=settings_key,bridge_version=bridge_version}
  for _,surface in pairs(game.surfaces) do
    -- A normal-quality scanner can belong to a collector of any quality.
    -- Only dispose of helpers that no collector actually claimed.
    local used={}
    for _,e in ipairs(surface.find_entities_filtered{name=net.names}) do
      local load=add(e)
      if load then used[load.unit_number]=true end
    end
    for _,e in ipairs(surface.find_entities_filtered{name=LOAD}) do
      if not used[e.unit_number] then e.destroy() end
    end
  end
  if old then iris.restore(old,state()) end
end

for _,id in ipairs{V.on_built_entity,V.on_robot_built_entity,V.on_space_platform_built_entity,
                   V.script_raised_built,V.script_raised_revive} do
  M.events[id]=function(event)
    local e=event.entity
    if e and e.valid and event.player_index and not event.tags then net.snap(e) end
    add(e)
  end
end
for _,id in ipairs{V.on_player_mined_entity,V.on_robot_mined_entity,V.on_space_platform_mined_entity,
                   V.script_raised_destroy,V.on_entity_died} do
  M.events[id]=function(event) remove(event.entity) end
end
function M.reindex(e)
  local map=state().maps[e.surface.index]
  if map and net.member[e.name] then net.queue(map,e,false) end
end
-- Deconstruction suspends a collector even while the entity still exists.
-- Process the change before the next crafting or reactor update.
local function collector_order(event)
  local e=event.entity
  if e and e.valid and e.name==COL and state() then M.reindex(e) end
end
M.events[V.on_marked_for_deconstruction]=collector_order
M.events[V.on_cancelled_deconstruction]=collector_order
local function rotate(event)
  local e=event.entity
  if not e or not e.valid then return end
  local s=state()
  local map=s.maps[e.surface.index]
  if not map then return end
  net.queue(map,e,false)
  if net.member[e.name] then
    local c=s.sources[e.unit_number]
    if c then poll_source(c) end
    resolve(s)
    converter.oriented(e)
  end
end
M.events[V.on_player_rotated_entity]=rotate
M.events[V.on_player_flipped_entity]=rotate
M.events[V.on_entity_cloned]=function(event)
  local e,src=event.destination,event.source
  if (e.name==SHOP or e.name==BOILER or e.name==PRESS) and src.name==e.name then
    -- A clone may carry the source's local effects, but its own optical
    -- connections must qualify independently at the new location.
    local prior=state().shops[src.unit_number]
    if prior and prior.bonus~=0 and e.local_effect.speed==src.local_effect.speed then
      set_bonus({entity=e,bonus=prior.bonus},0)
    end
  end
  add(e)
end
M.events[V.script_raised_teleported]=function(event)
  local e=event.entity
  if e and e.valid then
    local prior=state().maps[event.old_surface_index]
    if prior then
      local old,p=event.old_position,e.position
      net.area(prior,e.bounding_box,old.x-p.x,old.y-p.y)
      if e.unit_number then net.forget(prior,e.unit_number) end
    end
    planner.obstacle_changed(event.old_surface_index)
    remove(e)
    add(e)
  end
end
M.events[V.on_object_destroyed]=function(event)
  local s=state()
  local index=s and net.destroyed(s,event)
  if index then planner.obstacle_changed(index) end
end
M.events[V.on_pre_chunk_deleted]=function(event)
  local map=state() and state().maps[event.surface_index]
  if map then net.trim(map,event.positions) end
  planner.obstacle_changed(event.surface_index)
end
M.events[V.on_forces_merging]=function(event)
  -- The spatial index includes neighbours of either force. Their cached
  -- connections must be rebuilt once ownership has changed.
  for _,map in pairs(state().maps) do
    for _,row in pairs(map.units or {}) do
      if row.part and row.e.valid and row.e.force==event.source then map.dirty[row.part]=true end
    end
  end
end
local function changed_tiles(event)
  local map=state().maps[event.surface_index]
  local watched=map and next(map.watch)
  if not watched and not planner.has_plans(event.surface_index) then return end
  local changed=false
  for _,tile in ipairs(event.tiles) do
    if not tile.old_tile or tile.old_tile.name=="vt-glass-crest" or
       game.surfaces[event.surface_index].get_tile(tile.position).name=="vt-glass-crest" then
      changed=true
      if not watched then break end
      net.tile(map,tile.position.x,tile.position.y)
    end
  end
  if changed then planner.obstacle_changed(event.surface_index) end
end
for _,id in ipairs{V.on_player_built_tile,V.on_robot_built_tile,V.on_player_mined_tile,
                   V.on_robot_mined_tile,V.script_raised_set_tiles} do
  M.events[id]=changed_tiles
end

combat.bind_optics(M)
return M
