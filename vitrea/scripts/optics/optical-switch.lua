local M={events={}}
local S=require("scripts.optics.switch-ports")
local index=require("scripts.optics.guide-index")
local paint=require("scripts.paint")
local wires=require("scripts.optics.optical-control")
local F=require("scripts.world.fissures")
local bend_percent=math.floor(require("shared.config.optics").bend_loss*100+.5)
local V=defines.events
local gui_name="vitrea_optical_switch"
local diode=defines.entity_status_diode
local dx,dy={[0]=0,1,0,-1},{[0]=-1,0,1,0}
local function devices() return storage.vitrea_switches end
local function map(r)
  return storage.vitrea_optics and storage.vitrea_optics.maps[r.surface]
end
local function clean(r)
  for _,o in pairs(r.art) do if o.valid then o.destroy() end end
  r.art={}
end
local function status(r)
  if not r.selected then return "idle" end
  if not r.incoming then return "waiting" end
  return r.forwarding and "active" or "blocked"
end
local function draw(r)
  local e=r.entity
  if r.pose==r.shown_pose and r.selected==r.shown_route and r.incoming==r.shown_nm
      and r.forwarding==r.shown_forwarding and r.manual==r.shown_manual then return end
  r.shown_pose,r.shown_route,r.shown_nm=r.pose,r.selected,r.incoming
  r.shown_forwarding,r.shown_manual=r.forwarding,r.manual
  clean(r)
  local selected=r.selected
  local ports=S.ports(e)
  local band=selected and r.forwarding and F.bands[r.incoming]
  local chosen=band and band.hue or {.98,.73,.32,1}
  if band then
    r.art.lamp=rendering.draw_sprite{sprite=S.name.."-"..selected.."-"..r.pose,
      surface=e.surface,target={entity=e,offset={0,1/64}},render_layer="object",
      tint=band.hue}
  end
  for _,arm in ipairs{"a","b"} do
    local pos=ports[arm]
    local lit=arm==selected
    r.art[arm]=rendering.draw_text{text=string.upper(arm),alignment="center",vertical_alignment="middle",
      target={pos.x+dx[pos.dir],pos.y+dy[pos.dir]},
      surface=e.surface,forces={e.force},only_in_alt_mode=true,scale=.81,
      color=lit and chosen or {.9,.9,.93}}
  end
  local reason=status(r)
  e.custom_status={diode=not selected and diode.red or band and diode.green or diode.yellow,
    label={"vitrea-switch."..reason,string.upper(selected or r.manual),r.incoming or 0}}
  return true
end
local function detach(r)
  clean(r)
  local net=map(r)
  if net then index.forget(net,r.id) end
  devices()[r.id]=nil
end
local function select_output(r)
  local e=r.entity
  local powered=e.energy>=1000 and not e.to_be_deconstructed()
  local selection=powered and (r.command or r.manual) or nil
  if r.selected~=selection then
    r.selected=selection
    r.incoming,r.forwarding=nil,false
    local net=map(r)
    if net then index.power(net,r.id) end
  end
  draw(r)
end
local function sync(r)
  local e=r.entity
  local pose=S.pose(e)
  -- Existing saves retain the previous raised terminals as render objects.
  -- Rebuild just the affected networks once, even on a same-version reload.
  if r.pose~=pose or not r.flush then
    r.pose,r.flush,r.shown_pose=pose,true,nil
    r.incoming,r.forwarding=nil,false
    paint.sync(e,false)
    local net=map(r)
    if net then index.queue(net,e,false) end
  end
  select_output(r)
end
local function add(e,previous)
  if not (e and e.valid and e.name==S.name) then return end
  local id=e.unit_number
  if devices()[id] then clean(devices()[id]) end
  local row={id=id,entity=e,surface=e.surface.index,manual=S.manual(e),art={},pose=S.pose(e),flush=true,forwarding=false}
  -- Keep the accepted S route and any pending first sample across a rebuild.
  -- Construction and cloning start with the manual setting as before.
  if previous and previous.entity==e then
    row.command,row.sample=previous.command,previous.sample
  end
  devices()[id]=row
  e.operable=true
  select_output(row)
end
function M.select(e,manual)
  if not (e and e.valid and e.name==S.name and (manual=="a" or manual=="b")) then return false end
  local row=devices()[e.unit_number]
  if not row then return false end
  local b=e.get_or_create_control_behavior()
  b.circuit_read_recipe_finished=false
  b.circuit_recipe_finished_signal={type="virtual",name=manual=="b" and "signal-B" or "signal-A",quality="normal"}
  -- Save the button choice immediately. Commit it with the guides on the
  -- next optical tick so the old path never blinks off before rerouting.
  row.manual=manual
  return true
end
local function close(p)
  storage.vitrea_switch_windows[p.index]=nil
  local w=p.gui.screen[gui_name]
  if w then w.destroy() end
end
local function accessible(p,r)
  return r and r.entity.valid and r.entity.force==p.force and r.entity.surface==p.surface
end
local function update(p,r)
  local g=p.gui.screen[gui_name]
  if not (g and g==p.opened and accessible(p,r)) then close(p) return end
  local main=g.main
  main.pick.vt_switch_a.toggled=r.manual=="a"
  main.pick.vt_switch_b.toggled=r.manual=="b"
  main.drive.caption={r.command and "vitrea-switch.wire" or "vitrea-switch.hand",string.upper(r.command or r.manual)}
  main.drive.style.font_color=r.command and {.52,.92,1} or {.95,.82,.59}
  main.status.caption={"vitrea-switch."..status(r),string.upper(r.selected or r.manual),r.incoming or 0}
  main.status.style.font_color=not r.selected and {1,.42,.3} or r.forwarding and {.65,1,.62} or {.98,.8,.39}
end
-- The solver runs after the switch poll. Refresh any open readout with
-- the final path in the same tick, including changes to just the wavelength.
function S.draw(r)
  if not draw(r) then return end
  for i,id in pairs(storage.vitrea_switch_windows) do
    if id==r.id then
      local p=game.get_player(i)
      if p then update(p,r) end
    end
  end
end
function M.open(p,e)
  local r=devices()[e.unit_number]
  if not accessible(p,r) then p.opened=nil return end
  close(p)
  local g=p.gui.screen.add{type="frame",name=gui_name,direction="vertical"}
  g.style.width=398
  local top=g.add{type="flow",direction="horizontal"}
  top.style.horizontally_stretchable=true
  top.drag_target=g
  top.add{type="label",caption={"entity-name."..S.name},style="frame_title"}.ignored_by_interaction=true
  local spacer=top.add{type="empty-widget",style="draggable_space_header"}
  spacer.drag_target=g
  spacer.style.horizontally_stretchable=true
  spacer.style.height=24
  top.add{type="sprite-button",name="vt_switch_close",sprite="utility/close",style="frame_action_button"}
  local main=g.add{type="frame",name="main",direction="vertical",style="inside_shallow_frame"}
  main.style.horizontally_stretchable=true
  main.style.padding=14
  main.add{type="label",name="status",caption=""}.style.font="default-bold"
  main.add{type="label",name="drive",caption=""}
  main.add{type="line"}
  main.add{type="label",caption={"vitrea-switch.fallback"}}
  local pick=main.add{type="flow",direction="horizontal",name="pick"}
  for _,arm in ipairs{"a","b"} do
    pick.add{type="button",name="vt_switch_"..arm,caption={"vitrea-switch."..arm},
      tooltip={"vitrea-switch."..arm.."-tip",bend_percent}}.style.width=166
  end
  local help=main.add{type="label",caption={"vitrea-switch.hint"}}
  help.style.width=335
  help.style.single_line=false
  help.style.font="default-small"
  help.style.font_color={.77,.77,.77}
  storage.vitrea_switch_windows[p.index]=r.id
  p.opened=g
  g.force_auto_center()
  update(p,r)
end
function M.init()
  local old=devices() or {}
  for _,r in pairs(old) do clean(r) end
  storage.vitrea_switches={}
  storage.vitrea_switch_windows={}
  for _,p in pairs(game.players) do close(p) end
  for _,s in pairs(game.surfaces) do
    for _,e in ipairs(s.find_entities_filtered{name=S.name}) do add(e,old[e.unit_number]) end
  end
end
function M.tick(ev)
  if ev.tick%10~=0 then return end
  for _,r in pairs(devices()) do
    if r.entity.valid then
      wires.route(r)
      sync(r)
    else detach(r) end
  end
  for i,id in pairs(storage.vitrea_switch_windows) do
    local p=game.get_player(i)
    if p then update(p,devices()[id]) end
  end
end
for _,id in ipairs{V.on_built_entity,V.on_robot_built_entity,V.on_space_platform_built_entity,
                   V.script_raised_built,V.script_raised_revive,V.on_entity_cloned} do
  M.events[id]=function(ev) add(ev.destination or ev.entity) end
end
for _,id in ipairs{V.on_player_mined_entity,V.on_robot_mined_entity,V.on_space_platform_mined_entity,
                   V.script_raised_destroy,V.on_entity_died,V.script_raised_teleported} do
  M.events[id]=function(ev)
    local e=ev.entity
    if e and e.valid and e.name==S.name then
      local r=devices()[e.unit_number]
      if r then detach(r) end
      if ev.name==V.script_raised_teleported then add(e) end
    end
  end
end
for _,id in ipairs{V.on_player_rotated_entity,V.on_player_flipped_entity,
                   V.on_entity_settings_pasted,V.on_blueprint_settings_pasted} do
  M.events[id]=function(ev)
    local e=ev.destination or ev.entity
    if not (e and e.valid and e.name==S.name) then return end
    local r=devices()[e.unit_number]
    if not r then return end
    if ev.source and ev.source.valid and ev.source.name==S.name then M.select(e,S.manual(ev.source))
    else r.manual=S.manual(e) end
    if ev.name==V.on_player_rotated_entity or ev.name==V.on_player_flipped_entity then sync(r) end
  end
end
M.events[V.on_gui_opened]=function(ev)
  local e=ev.entity
  if e and e.valid and e.name==S.name then M.open(game.get_player(ev.player_index),e) end
end
M.events[V.on_gui_closed]=function(ev)
  if ev.element and ev.element.valid and ev.element.name==gui_name then close(game.get_player(ev.player_index)) end
end
M.events[V.on_gui_click]=function(ev)
  if not (ev.element and ev.element.valid) then return end
  local name=ev.element.name
  if name=="vt_switch_close" then close(game.get_player(ev.player_index)) return end
  local manual=name:match("^vt_switch_([ab])$")
  if not manual then return end
  local r=devices()[storage.vitrea_switch_windows[ev.player_index]]
  local p=game.get_player(ev.player_index)
  if not accessible(p,r) then close(p) return end
  local g=p.gui.screen[gui_name]
  if not g or g~=p.opened or ev.element~=g.main.pick[name] then return end
  M.select(r.entity,manual)
  update(p,r)
end
M.events[V.on_player_changed_surface]=function(ev)
  local id=storage.vitrea_switch_windows[ev.player_index]
  if id then update(game.get_player(ev.player_index),devices()[id]) end
end
M.events[V.on_player_removed]=function(ev) storage.vitrea_switch_windows[ev.player_index]=nil end
return M
