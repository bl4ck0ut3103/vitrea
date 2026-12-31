-- Power generation. All energy in these records is in joules. The kiln
-- stores actual electrical output, and a crystal wears only under load.
local inputs=require("scripts.power.spectrum-inputs")
local solar=require("shared.solar-kiln")
local S=require("shared.spectral")
local power=require("shared.config.power")
local quality=require("shared.config.quality")
local nms=require("shared.config.wavelengths").nms
local spectral_span=nms[#nms]-nms[1]
local core_capacity=solar.storage_gj*1e9
local P={events={}}
local storms=require("scripts.world.storm-cycle")
local V=defines.events
local K,D,R="vitrea-solar-kiln","vitrea-fissure-dynamo","vitrea-spectrum-reactor"
local CELL,GEN="vitrea-resonance-crystal","vitrea-spectrum-output"
local paint,bands=require("scripts.paint"),require("scripts.world.fissures").bands
local diode=defines.entity_status_diode
local names={[K]=true,[D]=true,[R]=true}
local function destroy(o) if o and o.valid then o.destroy() end end
local function marker(r,state,mw)
  local delivered=r.e.name~=K
  local reading=delivered and r.flow or mw
  local number=reading>0 and reading<.05 and "<0.1" or math.floor(reading*10+.5)/10
  if state~=r.state or r.number~=number then
    r.number,r.state=number,state
    local ready=state=="ready" or state=="storm" or state=="day" or state=="night"
      or state=="discharging" or state=="charging"
    local waiting=state=="standby" or state=="paused" or state=="paused-heat" or state=="paused-drain"
    r.e.custom_status={diode=ready and diode.green or waiting and diode.yellow or diode.red,
      label={delivered and "vitrea-power.delivered" or "vitrea-power.status",{"vitrea-power."..state,S.percent},number}}
  end
  r.mw=mw
end
local function animate(r,key,start_frame)
  if not start_frame and r.pose==key and (not key or (r.loop and r.loop.valid)) then return end
  destroy(r.loop)
  r.loop=nil
  r.pose=key
  if not key then return end
  local e=r.e
  r.loop=rendering.draw_animation{animation="vitrea-power-"..key,target={entity=e,offset={0,3/64}},
    surface=e.surface,render_layer="object",animation_frame=start_frame or 0}
end
local function clear(r)
  destroy(r.loop) destroy(r.left) destroy(r.right)
  r.loop,r.pose,r.left,r.right,r.lnm,r.rnm=nil,nil,nil,nil,nil,nil
end
local function remove(r)
  clear(r)
  if r.gen then destroy(r.gen) r.gen=nil end
end
-- The alternator holds one tick's offer. Only the part the grid took
-- wears the cell, at the gain that applied when the offer was made.
-- Update the outstanding balance too: mining, rotation and a normal tick
-- can all settle the very same offer.
local function settle(r)
  local offered=r.offered or 0
  if offered<=0 then return end
  local g=r.gen
  local left=g and g.valid and g.energy or 0
  local used=offered-left
  if used>0 then
    -- Removing a crystal from the magazine is reversible until the first
    -- grid draw. A partly spent cell from an older save is already in use.
    if r.used==false and r.crystal then
      r.e.force.get_item_production_statistics(r.e.surface).on_flow({name=CELL,quality=r.crystal},-1)
    end
    r.used=true
    r.remaining=math.max(0,r.remaining-used/(r.gain or 1))
    r.rate=(r.rate or 0)+used
    r.offered=left
  end
end
local function stop(r)
  settle(r)
  if r.gen and r.gen.valid then
    r.gen.output_flow_limit=0
    r.gen.energy=0
  end
  r.offered,r.limit_rate,r.potential,r.flow,r.rate=0,0,0,0,0
  r.checked=nil
  animate(r,nil)
end
local function output(r)
  local e=r.e
  local gen=r.gen
  local attached=gen and gen.valid and gen.surface==e.surface and
    gen.position.x==e.position.x and gen.position.y==e.position.y
  if attached and r.base_mw then
    if gen.force~=e.force then gen.force=e.force end
    return gen
  end
  stop(r)
  r.base_mw=inputs.rated_mw(e.quality.level)
  r.limit=r.base_mw
  if not attached then
    destroy(gen)
    gen=e.surface.find_entity(GEN,e.position) or e.surface.create_entity{
      name=GEN,position=e.position,force=e.force,create_build_effect_smoke=false}
    if not gen then return end
  end
  gen.destructible=false
  gen.operable=false
  gen.force=e.force
  -- One tick of peak generation. Only this tick's offer can enter the grid.
  gen.electric_interface_mode=defines.electric_interface_mode.secondary_output
  gen.electric_buffer_size=r.base_mw*inputs.storm_gain*1e6/60
  gen.power_production=0
  gen.power_usage=0
  gen.input_flow_limit=0
  gen.energy=0
  gen.output_flow_limit=0
  r.gen,r.offered=gen,0
  return gen
end
local function kiln_needs_setup(r)
  return not r.scale or r.limit~=solar.rated_mw*r.scale or r.capacity~=core_capacity*r.scale
end
local function kiln(r)
  local e=r.e
  -- Old ghosts could carry editable interface settings into construction.
  -- Also repair existing kilns once when loading a same-version test save.
  if kiln_needs_setup(r) then
    r.scale=quality.machine_factor(e.quality.level)
    r.capacity=core_capacity*r.scale
    r.limit=solar.rated_mw*r.scale
    local stored=math.min(e.energy,r.capacity)
    -- Set the dispatch mode before the flow limits. The core charges
    -- exclusively from its collector, never from the electrical grid.
    local mode=defines.electric_interface_mode.primary_output
    if e.electric_interface_mode~=mode then e.electric_interface_mode=mode end
    e.power_usage=0
    e.input_flow_limit=0
    e.output_flow_limit=r.limit*1e6/60
    e.electric_buffer_size=r.capacity
    e.energy=stored
    r.heat=stored
    r.solar=nil
  end
  local paused=e.to_be_deconstructed()
  local raw=paused and 0 or solar.input(e.surface,r.scale)
  if raw~=r.solar then
    e.power_production=raw*1e6/60
    r.solar=raw
    -- Deconstruction can switch collection after this tick's panel sample
    -- but before the next grid transfer.
    if r.delivery and r.delivery.tick==game.tick then r.delivery.input=e.power_production end
  end
  local heat=e.energy
  local delta=heat-(r.heat or heat)
  r.heat=heat
  local available=math.min(r.limit,raw+heat*60/1e6)
  local state
  if paused then
    state=heat<=0 and "paused" or delta<0 and "paused-drain" or "paused-heat"
  elseif available<.0001 then state="cold"
  elseif delta>0 then state="charging"
  elseif delta<0 then state="discharging"
  else state=raw>0 and "day" or "night" end
  marker(r,state,available)
  animate(r,available>.001 and "heat" or nil)
  r.fill=math.min(1,heat/r.capacity)
end
local function orient(r)
  if r.dir==r.e.direction then return end
  r.dir=r.e.direction
  paint.sync(r.e,false)
  destroy(r.left) destroy(r.right)
  r.left,r.right,r.lnm,r.rnm=nil,nil,nil,nil
end
local function cellmotion(r,now,first,last)
  r.start=now
  r.first,r.lastframe=first,last
  r.e.surface.play_sound{path="vitrea-works-Engage",position=r.e.position}
end
local function dynamo(r,tick)
  local e=r.e
  local b=e.burner
  local fuel=b.currently_burning
  local charge=b.remaining_burning_fuel
  local prev=r.last or 0
  local q=fuel and fuel.quality
  local changed=fuel and (not r.loaded or charge>prev+.1)
  local spent=math.max(0,prev-charge)
  if changed then
    local energy=fuel.name.fuel_value
    spent=math.max(0,prev+energy-charge)
    r.capacity=energy*quality.wear_factor(q.level)
    r.crystal=q.name
    cellmotion(r,tick,r.loaded and 0 or 12,23)
  elseif not fuel and r.loaded then
    cellmotion(r,tick,0,11)
    r.crystal=nil
  end
  -- The native gauge clamps to one item. Apply the same progressive
  -- quality credit as the drill bit, including the final wear reserve.
  local nominal=fuel and fuel.name.fuel_value or power.dynamo.cell_gj*1e9
  if fuel and q.level>0 then
    local before=changed and nominal or prev
    local used=math.max(0,before-charge)
    local credit=quality.wear_credit(used,before,nominal,q.level)
    if credit>0 then
      b.remaining_burning_fuel=charge+credit
      charge=b.remaining_burning_fuel
    end
  end
  r.loaded=fuel~=nil
  r.last=charge
  local available=q and quality.remaining_charge(charge,nominal,q.level) or charge
  r.fill=fuel and math.min(1,available/(r.capacity or nominal)) or 0
  if spent>.01 then r.last_use=tick end
  r.rate=(r.rate or 0)+spent
  if tick%10==0 then
    r.flow=math.min(r.limit,r.rate*6/1e6)
    r.rate=0
    orient(r)
  end
  local paused=e.to_be_deconstructed()
  local active=not paused and fuel and r.last_use and r.last_use+6>=tick
  if r.start then
    -- Saved endpoints count four-tick poses. The new sheet plays one
    -- frame per tick. The latch still clicks at tick 68, or 20 on insertion.
    local frame=r.first*4+(tick-r.start)
    if frame>=(r.lastframe+1)*4 then r.start=nil
    else
      -- Old saves carried a paused drawing and its last manual frame.
      if tick==r.start or r.frame or not (r.loop and r.loop.valid) then
        animate(r,"exchange",frame)
        r.frame=nil
      end
      if frame==68 then e.surface.play_sound{path="vitrea-works-Pick",position=e.position} end
    end
  end
  if not r.start then animate(r,active and "run" or fuel and "loaded" or nil) end
  if changed or tick%10==0 or paused~=(r.state=="paused") then
    if paused or not fuel then r.rate,r.flow=0,0 end
    marker(r,paused and "paused" or not fuel and "empty" or r.flow>0 and "ready" or "standby",
      not paused and fuel and r.limit or 0)
  end
end
local function colour(r,side,hit)
  local nm=hit and hit.nm
  local k=side=="left" and "lnm" or "rnm"
  if r[k]==nm then return end
  destroy(r[side])
  r[side],r[k]=nil,nm
  if nm then
    r[side]=rendering.draw_sprite{sprite=R.."-"..side.."-"..math.floor(r.dir/4),
      surface=r.e.surface,target={entity=r.e,offset={0,2/64}},render_layer="object",tint=bands[nm].hue}
  end
end
local function read_inputs(r,hits)
  local e=r.e
  orient(r)
  local a,b=inputs.pair(r.dir,hits)
  colour(r,"left",a) colour(r,"right",b)
  r.a,r.b=a,b
  local fault=inputs.fault(e.surface,a,b)
  if fault then return 0,fault end
  local weakest=math.min(a.power,b.power)
  local gain=math.min(1,weakest/inputs.full_gain(e.quality.level))
  -- The 400–700 nm pair spans the full spectrum at every quality.
  local span=math.abs(a.nm-b.nm)/spectral_span
  return r.base_mw*(1+2*span)/3*gain
end
local function filter(inv)
  local f=inv.get_filter(1)
  if not f or f.name~=CELL then
    inv.set_filter(1,{name=CELL,quality="normal",comparator="≥"})
  end
end
local function refill(r)
  local slot=r.e.get_inventory(defines.inventory.chest)[1]
  if not slot.valid_for_read or slot.name~=CELL then return false end
  local q=slot.quality
  r.crystal=q.name
  r.capacity=power.reactor.cell_gj*1e9*quality.wear_factor(q.level)
  slot.count=slot.count-1
  r.remaining=r.capacity
  r.used=false
  r.e.surface.play_sound{path="vitrea-works-Engage",position=r.e.position}
  return true
end
local function spectrum(r,tick)
  local e=r.e
  settle(r)
  local g=r.gen
  if not r.base_mw or tick%60==0 or not (g and g.valid) then g=output(r) end
  if not g then return end
  -- Optics delivers a fresh hit list before this tick on topology changes.
  -- Direction also matters between scans, e.g. a script turning the entity.
  local network=storage.vitrea_optics.reactors[e.unit_number]
  local hits=network and network.hits
  if not r.checked or hits~=r.hits or e.direction~=r.dir then
    filter(e.get_inventory(defines.inventory.chest))
    r.potential,r.reason=read_inputs(r,hits)
    r.checked,r.hits=true,hits
  end
  if tick%10==0 then
    r.flow=(r.rate or 0)*6/1e6
    r.rate=0
  end
  r.gain=storms.active(e.surface,tick) and inputs.storm_gain or 1
  r.limit=r.base_mw*r.gain
  local reason=e.to_be_deconstructed() and "paused" or r.reason
  local supply=reason and 0 or r.potential*r.gain
  if r.remaining<.01 then
    r.remaining,r.crystal=0,nil
    if supply>0 then refill(r) end
  end
  local rate=math.min(supply*1e6/60,r.remaining*r.gain)
  if rate~=r.limit_rate then g.output_flow_limit=rate r.limit_rate=rate end
  if rate~=r.offered then g.energy=rate end
  r.offered=rate
  r.fill=r.capacity and r.remaining/r.capacity or 0
  if rate==0 then r.flow,r.rate=0,0 end
  local state=reason or (rate<=0 and "empty" or r.flow<=0 and "standby" or r.gain>1 and "storm" or "ready")
  if tick%10==0 or r.state~=state or rate*60/1e6~=r.mw then
    marker(r,state,rate*60/1e6)
    animate(r,r.flow>0 and "pulse" or nil)
  end
end
local function attach(e)
  if not (e and e.valid and names[e.name]) then return end
  local s=storage.vitrea_plants
  local r=s[e.unit_number] or {e=e,dir=e.direction,fill=0,mw=0,flow=0}
  s[e.unit_number]=r
  if e.name==K then
    r.scale=nil
    kiln(r)
  elseif e.name==D then
    r.limit=e.prototype.get_max_power_output(e.quality)*60/1e6
    if not r.state then
      -- Fast replacement preserves the native burner. Treat its charge as
      -- the starting reading, never as the wear of a newly inserted cell.
      local fuel=e.burner.currently_burning
      if fuel then
        r.loaded,r.last=true,e.burner.remaining_burning_fuel
        r.crystal=fuel.quality.name
        r.capacity=fuel.name.fuel_value*quality.wear_factor(fuel.quality.level)
      end
      marker(r,fuel and "standby" or "empty",fuel and r.limit or 0)
    end
  else
    r.base_mw=nil
    r.remaining=r.remaining or 0
    filter(e.get_inventory(defines.inventory.chest))
    output(r)
    marker(r,"missing",0)
  end
end
local function host_at(g)
  -- The hidden alternator is always normal quality, even for an upgraded host.
  return g.surface.find_entities_filtered{name=R,position=g.position,limit=1}[1]
end
function P.init()
  local s=storage.vitrea_plants or {}
  storage.vitrea_plants=s
  for id,r in pairs(s) do
    if not r.e.valid then remove(r) s[id]=nil
    else clear(r) end
  end
  for _,surface in pairs(game.surfaces) do
    for _,g in ipairs(surface.find_entities_filtered{name=GEN}) do
      if not host_at(g) then g.destroy() end
    end
    for _,e in ipairs(surface.find_entities_filtered{name={K,D,R}}) do attach(e) end
  end
end
-- One robot mines and builds synchronously in the same tick. The engine
-- transfers spare cells and native fuel. Only the script state needs to
-- cross the two events, never an ordinary demolition or a later rebuild.
local upgrades
local function upgrading(ev,r)
  local e=r.e
  if ev.name~=V.on_robot_mined_entity or not e.to_be_upgraded() then return false end
  local target,q=e.get_upgrade_target()
  if not (target and target.name==e.name and q and q.name~=e.quality.name) then return false end
  upgrades=upgrades or {}
  upgrades[ev.robot.unit_number]={tick=ev.tick,name=e.name,quality=q.name,force=e.force,
    surface=e.surface,pos=e.position,crystal=r.crystal,capacity=r.capacity,
    remaining=r.remaining,used=r.used,last=r.last}
  return true
end
local function added(ev)
  local e=ev.entity
  attach(e)
  if not upgrades or ev.name~=V.on_robot_built_entity then return end
  local id=ev.robot.unit_number
  local old=upgrades[id]
  if not old then return end
  upgrades[id]=nil
  if not (e and e.valid and ev.tick==old.tick and e.name==old.name and e.quality.name==old.quality
      and e.force==old.force and e.surface==old.surface
      and e.position.x==old.pos.x and e.position.y==old.pos.y) then return end
  local r=storage.vitrea_plants[e.unit_number]
  if e.name==R then
    r.remaining,r.capacity,r.crystal,r.used=old.remaining,old.capacity,old.crystal,old.used
    r.fill=r.capacity and r.remaining/r.capacity or 0
  elseif r.loaded and r.crystal==old.crystal and old.last then
    -- Account for the last tick of native wear before the robot arrived.
    r.last=old.last
  end
end
for _,id in ipairs{V.on_built_entity,V.on_robot_built_entity,V.on_space_platform_built_entity,
    V.script_raised_built,V.script_raised_revive,V.script_raised_teleported} do P.events[id]=added end
local function removed(ev)
  local e=ev.entity
  if not (e and e.valid and names[e.name]) then return end
  local s=storage.vitrea_plants
  local r=s[e.unit_number]
  if not r then return end
  if e.name==D then
    upgrading(ev,r)
  elseif e.name==R and (ev.name==V.on_player_mined_entity or ev.name==V.on_robot_mined_entity) then
    -- The magazine is mined by the engine. Only the single cell that has
    -- already left the magazine can be returned here. Never round up wear.
    settle(r)
    if not upgrading(ev,r) and r.crystal and not r.used and r.remaining==r.capacity then
      local cell={name=CELL,count=1,quality=r.crystal}
      if ev.buffer.insert(cell)==0 then
        e.surface.spill_item_stack{position=e.position,stack=cell,enable_looted=true,force=ev.robot and e.force}
      end
    end
  end
  remove(r)
  s[e.unit_number]=nil
end
for _,id in ipairs{V.on_player_mined_entity,V.on_robot_mined_entity,V.on_space_platform_mined_entity,
    V.script_raised_destroy,V.on_entity_died} do P.events[id]=removed end
P.events[V.on_entity_cloned]=function(ev)
  local e=ev.destination
  if e.name==GEN then
    local host=host_at(e)
    local rec=host and storage.vitrea_plants[host.unit_number]
    if not rec or rec.gen~=e then e.destroy() end
  elseif names[e.name] then
    attach(e)
    local old=storage.vitrea_plants[ev.source.unit_number]
    if not old then return end
    local r=storage.vitrea_plants[e.unit_number]
    if e.name==D then r.last,r.loaded=old.last,old.loaded end
    if e.name==R then settle(old) r.used=old.used end
    if e.name~=K then r.remaining,r.capacity,r.crystal=old.remaining,old.capacity,old.crystal end
  end
end
local function changed(ev)
  local e=ev.entity
  if not (e and e.valid and names[e.name]) then return end
  local r=storage.vitrea_plants[e.unit_number]
  if not r then return end
  if e.name==K then kiln(r)
  elseif e.to_be_deconstructed() then
    if e.name==R then stop(r) end
    r.flow,r.rate=0,0
    marker(r,"paused",0)
  elseif e.name==R and e.direction~=r.dir then
    -- A rotation can follow this tick's offer but precede grid dispatch.
    -- Disarm it immediately. Only the next verified pair can issue a new one.
    stop(r)
    orient(r)
    r.a,r.b=nil,nil
    marker(r,"missing",0)
  end
end
P.events[V.on_player_rotated_entity]=changed
P.events[V.on_player_flipped_entity]=changed
P.events[V.on_marked_for_deconstruction]=changed
P.events[V.on_cancelled_deconstruction]=changed
function P.tick(ev)
  upgrades=nil
  local tick=ev.tick
  local refresh=tick%10==0
  for id,r in pairs(storage.vitrea_plants) do
    if not r.e.valid then remove(r) storage.vitrea_plants[id]=nil
    elseif r.e.name==D then dynamo(r,tick)
    elseif r.e.name==R then spectrum(r,tick)
    elseif refresh or kiln_needs_setup(r) then orient(r) kiln(r) end
  end
end
return P
