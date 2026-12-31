-- The native combinator owns its wire connections and network propagation.
-- Its one private section is output only. Never edit a player's group.
local planet=require("scripts.world.planet")
local panel=require("scripts.world.seismic-panel")
local M={events=panel.events,storm=require("scripts.world.storm-cycle").storm}
local resonance=require("scripts.world.resonance")
local V,diode=defines.events,defines.entity_status_diode
local SENSOR,BEACON="vitrea-seismic-sensor","vitrea-resonance-beacon"
-- LuaLogisticSection copies these six descriptions. Set every count on
-- every call, so the scratch values never carry state across a reload.
local filters={}
for i,letter in ipairs{"R","L","V","S","T","H"} do
  filters[i]={value={type="virtual",name="signal-"..letter,quality="normal"}}
end
local floor=math.floor
local function number(v) return math.min(2147483647,floor(v+.5)) end
local function stop(r)
  if r.loop and r.loop.valid then r.loop.destroy() end
  if r.cast and r.cast.valid then r.cast.destroy() end
  r.loop,r.cast=nil,nil
end
local function drive(r)
  local e=r.entity
  if not resonance.running(e) then
    if r.loop or r.cast then stop(r) end
  elseif not (r.loop and r.loop.valid and r.cast and r.cast.valid) then
    -- A saved drive from before the shadow pass has only the body.
    -- Start the pair on the same tick, including after a power outage.
    stop(r)
    r.loop=rendering.draw_animation{animation="vitrea-resonance-stroke",surface=e.surface,
      target={entity=e,offset={0,1/128}},render_layer="object",animation_frame=0,animation_speed=1}
    r.cast=rendering.draw_animation{animation="vitrea-resonance-cast",surface=e.surface,
      target=e,render_layer="lower-object",animation_frame=0,animation_speed=1}
  end
end
local function output(e)
  local cb=e.get_or_create_control_behavior()
  -- A blueprint or clone can bring a stale section or a disabled switch.
  for i=cb.sections_count,1,-1 do cb.remove_section(i) end
  cb.enabled=true
  return cb.add_section()
end
local function sample(r,s,active,seconds)
  local e=r.entity
  local v,l=resonance.sample(s,e.position)
  local milli=number(1000*v)
  local colour=diode.green
  local label
  if r.sensor then
    local section=r.section
    if not (section and section.valid and section.group=="") then
      section=output(e)
      r.section=section
    end
    local values=r.values or {}
    values[1],values[2],values[3]=number(v),number(l),milli
    values[4],values[5],values[6]=active and 1 or 0,active and 0 or seconds,active and seconds or 0
    r.values,r.light=values,l
    for i,entry in ipairs(filters) do entry.min=values[i] end
    section.filters=filters
    local time=string.format("%d:%02d",floor(seconds/60),seconds%60)
    if active or seconds<=60 then colour=diode.yellow end
    label={active and "vitrea-seismic.storm" or "vitrea-seismic.calm",
      string.format("%.3f",v),string.format("%.1f",l),time}
  else
    local working=resonance.running(e)
    if working==r.running and milli==r.milli then return end
    r.running,r.milli=working,milli
    if not working then colour=diode.red end
    label={working and "vitrea-seismic.pounding" or "vitrea-seismic.idle",string.format("%.3f",v)}
  end
  e.custom_status={diode=colour,label=label}
end
local function add(e)
  if not (e and e.valid and (e.name==SENSOR or e.name==BEACON)) then return end
  local state=storage.vitrea_seismic
  local s,id=e.surface,e.unit_number
  local slot=state.slots[id%60]
  if state.drives[id] then stop(state.drives[id]) state.drives[id]=nil end
  if not planet.is_vitrea(s) then
    slot[id]=nil
    if e.name==SENSOR then output(e) end
    e.custom_status=nil
    return
  end
  local r={entity=e,sensor=e.name==SENSOR}
  e.operable=r.sensor
  e.rotatable=false -- Keep blueprints containing the station rotatable.
  if r.sensor then r.section=output(e)
  else state.drives[id]=r drive(r) end
  slot[id]=r
  sample(r,s,M.storm(s,game.tick))
end
local function placed(ev) add(ev.destination or ev.entity) end
for _,id in ipairs{V.on_built_entity,V.on_robot_built_entity,V.script_raised_built,
    V.script_raised_revive,V.script_raised_teleported,V.on_entity_cloned} do
  M.events[id]=placed
end
local function reset()
  local old=storage.vitrea_seismic
  if old and old.drives then
    for _,r in pairs(old.drives) do stop(r) end
  end
  local state={slots={},drives={}}
  storage.vitrea_seismic=state
  for i=0,59 do state.slots[i]={} end
end
function M.init()
  panel.init()
  reset()
  local s=planet.surface()
  if s then
    for _,e in ipairs(s.find_entities_filtered{name={SENSOR,BEACON}}) do add(e) end
  end
end
local function cleared(ev)
  local s=game.surfaces[ev.surface_index]
  if planet.is_vitrea(s) then reset() end
end
M.events[V.on_pre_surface_deleted]=cleared
M.events[V.on_surface_cleared]=cleared

local function update(slot,s,active,seconds)
  for id,r in pairs(slot) do
    if not r.entity.valid or r.entity.surface~=s then slot[id]=nil
    else sample(r,s,active,seconds) end
  end
end
function M.tick(ev)
  -- Only powered machinery needs a tick-accurate power transition.
  -- Factorio advances the animation itself between transitions.
  local state=storage.vitrea_seismic
  for id,r in pairs(state.drives) do
    if r.entity.valid then drive(r)
    else stop(r) state.drives[id]=nil end
  end
  -- Initialise immediately on placement, then sample exactly once per
  -- second even at the edges of a storm. A large array must not rewrite
  -- thousands of combinators in one frame when the weather changes.
  local slot=state.slots[ev.tick%60]
  if next(slot) then
    local s=planet.surface()
    if s then update(slot,s,M.storm(s,ev.tick)) end
  end
  -- A viewer must see the same observation as the tooltip on this tick.
  if next(storage.vitrea_meters) then panel.tick(ev) end
end
return M
