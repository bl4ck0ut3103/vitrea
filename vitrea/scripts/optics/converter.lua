-- One converter amplifies a live, accepted signal. Its own output remains
-- in the same graph so an amplifier can never impersonate a second source.
local F=require("scripts.world.fissures")
local net=require("scripts.optics.guide-index")
local P=require("scripts.optics.converter-power")
local paint=require("scripts.paint")
local control=require("scripts.optics.optical-control")
local M={events={},demand=P.demand}
local V=defines.events
local device,load="vitrea-wavelength-converter","vitrea-converter-load"
local amp,driver="vitrea-amplifying-splitter","vitrea-amplifier-load"
local function state() return storage.vitrea_converters end
local function graph(m) return storage.vitrea_optics.maps[m.surface] end
local function off(m)
  if m.pulse and m.pulse.valid then m.pulse.destroy() end
  if m.hot and m.hot.valid then m.hot.destroy() end
  m.pulse,m.hot=nil,nil
end
local function detach(m)
  off(m)
  if m.load and m.load.valid then m.load.destroy() end
  local map=graph(m)
  if map then net.forget(map,m.id) end
  state()[m.id]=nil
end
local function display(m)
  local e=m.entity
  local live=m.powered and m.input or nil
  if m.shown_strength==m.strength and m.shown==live and m.shown_nm==m.nm and m.shown_dir==e.direction
      and m.shown_power==m.powered and m.shown_load==m.mw then return end
  m.shown_strength,m.shown_load=m.strength,m.mw
  m.shown,m.shown_nm,m.shown_dir,m.shown_power=live,m.nm,e.direction,m.powered
  off(m)
  local diode=defines.entity_status_diode
  if live then
    local hue=F.bands[m.nm].hue
    local dir=math.floor((e.direction+2)/4)%4
    local prefix=m.amplifier and "vitrea-amplifier-" or "vitrea-converter-"
    m.hot=rendering.draw_sprite{sprite=prefix.."active-"..dir,surface=e.surface,
      target={entity=e,offset={0,.015625}},render_layer="object",tint=hue}
    m.pulse=rendering.draw_animation{animation=prefix.."pulse",surface=e.surface,
      target={entity=e,offset={0,.015625}},render_layer="object",tint=hue}
  end
  if m.disabled then
    e.custom_status={diode=diode.yellow,label={"vitrea-switch.converter-off"}}
  elseif m.strength and m.strength<.30 then
    e.custom_status={diode=m.powered and diode.yellow or diode.red,
      label={"vitrea-tuning.weak-status",P.weak_percent(m.strength),math.ceil(m.mw)}}
  elseif m.amplifier then
    local status=not m.powered and "power" or live and "active" or "ready"
    e.custom_status={diode=not m.powered and diode.red or live and diode.green or diode.yellow,
      label={"vitrea-amplifier."..status,m.input or 0,math.ceil(m.mw or 100),string.format("%.1f",(m.strength or 0)*100)}}
  elseif live then
    e.custom_status={diode=diode.green,label={"vitrea-converter.active",live,m.nm,math.ceil(m.mw or 100)}}
  else
    e.custom_status={diode=m.powered and diode.yellow or diode.red,
      label={m.powered and "vitrea-converter.ready" or "vitrea-converter.power",m.nm,math.ceil(m.mw or 100)}}
  end
end
-- Keep the manual setting in its legacy blueprint slot. Never emit it on
-- either of the input wires, even after a blueprint or settings paste.
local function section(e)
  local cb=e.get_or_create_control_behavior()
  cb.enabled=false
  local s=cb.get_section(1) or cb.add_section()
  if s and s.is_manual and s.group=="" then s.active=false return s end
end
local function read(e)
  local s=section(e)
  local v=s and s.get_slot(1)
  if v and v.value and v.value.name=="signal-W" and F.bands[v.min] then return v.min end
  return 550
end
function M.tune(e,nm)
  local m=state()[e.unit_number]
  if not (m and not m.amplifier and F.bands[nm]) then return end
  local s=section(e)
  if s then s.set_slot(1,{value={type="virtual",name="signal-W",quality="normal"},min=nm}) end
  m.manual=nm
  if type(m.command)=="number" then return end
  m.nm=nm
  P.set(m,m.input,m.strength)
  local map=graph(m)
  if map then net.power(map,m.id) end
  display(m)
end
local function connect(m)
  local e=m.entity
  local kind=m.amplifier and driver or load
  local helper=e.surface.find_entity(kind,e.position) or e.surface.create_entity{
    name=kind,position=e.position,force=e.force,create_build_effect_smoke=false}
  if helper then helper.destructible=false helper.operable=false helper.force=e.force end
  m.load=helper
  m.mw=nil
  P.set(m,m.input,m.strength)
end
local function add(e)
  if not (e and e.valid and (e.name==device or e.name==amp)) then return end
  local id=e.unit_number
  if state()[id] then off(state()[id]) end
  local m={entity=e,id=id,surface=e.surface.index,amplifier=e.name==amp,nm=e.name==device and read(e) or 550,powered=false,dir=e.direction}
  m.manual=m.nm
  state()[id]=m
  e.operable=true
  connect(m)
  display(m)
end
function M.init()
  for _,m in pairs(storage.vitrea_converters or {}) do off(m) end
  storage.vitrea_converters={}
  for _,s in pairs(game.surfaces) do
    for _,e in ipairs(s.find_entities_filtered{name={device,amp}}) do add(e) end
    for _,e in ipairs(s.find_entities_filtered{name={load,driver}}) do
      if not s.find_entity(e.name==driver and amp or device,e.position) then e.destroy() end
    end
  end
end
-- Called after the ports have been solved in their new orientation. This
-- removes the old directional glow within the rotation event itself.
function M.oriented(e)
  local m=state()[e.unit_number]
  if m then
    m.dir=e.direction
    display(m)
  end
end
function M.tick(ev)
  if ev.tick%10~=0 then return end
  for _,m in pairs(state()) do
    local e=m.entity
    if not e.valid then detach(m)
    else
      if not (m.load and m.load.valid) then connect(m) end
      local before=m.powered
      local change=not m.amplifier and control.wavelength(m)
      P.set(m,m.input,m.strength)
      local map=graph(m)
      if m.dir~=e.direction then
        m.dir=e.direction
        paint.sync(e,false)
        P.set(m,nil)
        if map then net.queue(map,e,false) end
      end
      if change or before~=m.powered then
        if map then net.power(map,m.id) end
      end
      display(m)
    end
  end
end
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
  M.tune(e,m.manual==700 and 400 or m.manual+50)
  p.create_local_flying_text{text={"vitrea-converter.tuned",m.manual,math.ceil(m.mw or 100)},position=e.position,
    color=F.bands[m.manual].hue}
end
return M
