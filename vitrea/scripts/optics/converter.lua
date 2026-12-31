-- One converter amplifies a live, accepted signal. Its own output remains
-- in the same graph so an amplifier can never impersonate a second source.
local F=require("scripts.world.fissures")
local net=require("scripts.optics.guide-index")
local P=require("scripts.optics.converter-power")
local nms=require("shared.config.wavelengths").nms
local display=require("scripts.optics.converter-display")
local paint=require("scripts.paint")
local control=require("scripts.optics.optical-control")
local M={events={},demand=P.demand}
local V=defines.events
local device,load="vitrea-wavelength-converter","vitrea-converter-load"
local amp,driver="vitrea-amplifying-splitter","vitrea-amplifier-load"
local function state() return storage.vitrea_converters end
local function graph(m) return storage.vitrea_optics.maps[m.surface] end
local function detach(m)
  display.clear(m)
  if m.load and m.load.valid then m.load.destroy() end
  local map=graph(m)
  if map then net.forget(map,m.id) end
  state()[m.id]=nil
end
local setting=require("scripts.optics.converter-setting")
local function store(cb,s,nm)
  s=s or cb.add_section()
  if not s then return end
  s.active=false
  s.set_slot(1,{value={type="virtual",name="signal-W",quality="normal"},min=nm})
end
local function read(e,previous)
  local cb=e.get_or_create_control_behavior()
  cb.enabled=false
  local nm,s=setting(cb)
  if nm then return nm end
  -- Grouped converters from earlier saves could only remember a manual
  -- choice in runtime state. Give it a private slot for the next blueprint.
  if previous and previous.entity==e and previous.manual~=550 and F.bands[previous.manual] then
    store(cb,s,previous.manual)
    return previous.manual
  end
  return 550
end
function M.tune(e,nm)
  local m=state()[e.unit_number]
  if not (m and not m.amplifier and F.bands[nm]) then return end
  local cb=e.get_or_create_control_behavior()
  cb.enabled=false
  local _,s=setting(cb)
  store(cb,s,nm)
  m.manual=nm
  if type(m.command)=="number" then return end
  m.nm=nm
  P.set(m,m.input,m.strength)
  local map=graph(m)
  if map then net.power(map,m.id) end
  display.update(m)
end
local function connect(m)
  local e=m.entity
  local kind=m.amplifier and driver or load
  local helper=e.surface.find_entity(kind,e.position) or e.surface.create_entity{
    name=kind,position=e.position,force=e.force,create_build_effect_smoke=false}
  if helper then helper.destructible=false helper.operable=false helper.force=e.force end
  m.load=helper
  m.mw=nil
  P.set(m,m.input,m.strength,m.output_count)
end
local function add(e,previous)
  if not (e and e.valid and (e.name==device or e.name==amp)) then return end
  local id=e.unit_number
  if state()[id] then display.clear(state()[id]) end
  local m={entity=e,id=id,surface=e.surface.index,amplifier=e.name==amp,nm=e.name==device and read(e,previous) or 550,powered=false,dir=e.direction}
  m.manual=m.nm
  -- Restore the operating point before connect resizes the power buffer.
  -- Transient standby would discard charge even on unrelated mod updates.
  if previous and previous.entity==e then
    m.input,m.strength=previous.input,previous.strength
    if m.amplifier then
      m.output_count=previous.output_count
    else
      -- A pending wire sample must not override the accepted N or X command.
      m.command,m.sample=previous.command,previous.sample
      m.disabled=m.command=="stop"
      if type(m.command)=="number" then m.nm=m.command end
    end
  end
  state()[id]=m
  e.operable=true
  connect(m)
  display.update(m)
  return m
end
function M.init()
  local old=storage.vitrea_converters or {}
  for _,m in pairs(old) do display.clear(m) end
  storage.vitrea_converters={}
  for _,s in pairs(game.surfaces) do
    -- Track actual assignments. A name-only lookup of the owner misses
    -- higher quality machines and would destroy their working interfaces.
    local used={}
    for _,e in ipairs(s.find_entities_filtered{name={device,amp}}) do
      local m=add(e,old[e.unit_number])
      if m.load then used[m.load.unit_number]=true end
    end
    for _,e in ipairs(s.find_entities_filtered{name={load,driver}}) do
      if not used[e.unit_number] then e.destroy() end
    end
  end
end
-- Called after the ports have been solved in their new orientation. This
-- removes the old directional glow within the rotation event itself.
function M.oriented(e)
  local m=state()[e.unit_number]
  if m then
    m.dir=e.direction
    display.update(m)
  end
end
function M.tick(ev)
  if ev.tick%10~=0 then return end
  for _,m in pairs(state()) do
    local e=m.entity
    if not e.valid then detach(m)
    else
      local before=m.powered
      if not (m.load and m.load.valid) then connect(m) end
      local change=not m.amplifier and control.wavelength(m)
      P.set(m,m.input,m.strength,m.output_count)
      local map=graph(m)
      if m.dir~=e.direction then
        m.dir=e.direction
        paint.sync(e,false)
        -- A four-port pump keeps its inlet and its stored charge on rotation.
        if not m.amplifier then P.set(m,nil) end
        if map then net.queue(map,e,false) end
      end
      if change or before~=m.powered then
        if map then net.power(map,m.id) end
      end
      display.update(m)
    end
  end
end
-- Stop drawing power as soon as the amplifier stops forwarding light.
-- Re-solve the affected component on the next tick, also on cancellation.
local function order(event)
  local e=event.entity
  if not (e and e.valid and e.name==amp) then return end
  local m=state()[e.unit_number]
  if m then
    P.set(m,m.input,m.strength,m.output_count)
    local map=graph(m)
    if map then net.power(map,m.id) storage.vitrea_optics.refresh=true end
  end
end
M.events[V.on_marked_for_deconstruction]=order
M.events[V.on_cancelled_deconstruction]=order
for _,id in ipairs{V.on_built_entity,V.on_robot_built_entity,V.on_space_platform_built_entity,
                   V.script_raised_built,V.script_raised_revive,V.on_entity_cloned} do
  M.events[id]=function(ev) add(ev.destination or ev.entity) end
end
local function remove(ev)
  local e=ev.entity
  if e and e.valid and (e.name==device or e.name==amp) then
    local m=state()[e.unit_number]
    if m then detach(m) end
  end
end
for _,id in ipairs{V.on_player_mined_entity,V.on_robot_mined_entity,V.on_space_platform_mined_entity,
                   V.on_entity_died,V.script_raised_destroy} do M.events[id]=remove end
M.events[V.script_raised_teleported]=function(ev) remove(ev) add(ev.entity) end
for _,id in ipairs{V.on_blueprint_settings_pasted,V.on_entity_settings_pasted} do
  M.events[id]=function(ev)
    local e=ev.destination or ev.entity
    if not (e and e.valid and e.name==device and state()[e.unit_number]) then return end
    local source=ev.source
    local manual=source and source.valid and source.name==device and read(source) or read(e)
    M.tune(e,manual)
  end
end
M.events["vitrea-tune-wavelength"]=function(ev)
  local p=game.get_player(ev.player_index)
  local e=p and p.selected
  if not(e and e.valid and e.name==device and e.force==p.force) then return end
  local m=state()[e.unit_number]
  if not m then return end
  for i,nm in ipairs(nms) do
    if nm==m.manual then M.tune(e,nms[i+1] or nms[1]) break end
  end
  p.create_local_flying_text{text={"vitrea-converter.tuned",m.manual,math.ceil(m.mw or P.standby_mw)},position=e.position,
    color=F.bands[m.manual].hue}
end
return M
