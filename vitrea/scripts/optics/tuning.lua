local refresh_ticks=require("shared.config.interface").panel
-- Native Factorio screen. Each player owns one window. Only their chosen
-- output is written back. All optical and electrical measurements are read-only.
local M={events={}}
local converter=require("scripts.optics.converter")
local F=require("scripts.world.fissures")
local S=require("shared.spectral")
local optical_labels=require("shared.optical-labels")
local pump=require("scripts.optics.converter-power")
local nms=require("shared.config.wavelengths").nms
local fibre=require("shared.fibre-grades")
local V=defines.events
local name="vitrea_tuning"
local function close(p)
  local gui=p.gui.screen[name]
  storage.vitrea_windows[p.index]=nil
  if gui then gui.destroy() end
end
local function cell(row,id,title)
  row.add{type="label",caption={"vitrea-tuning."..title}}
  local spacer=row.add{type="empty-widget"}
  spacer.style.horizontally_stretchable=true
  local value=row.add{type="label",name=id,caption=""}
  value.style.font="default-bold"
  return value
end
local function line(parent,id,title)
  local row=parent.add{type="flow",direction="horizontal",name="vt_"..id}
  row.style.horizontally_stretchable=true
  return cell(row,"readout",title or id)
end
-- Lift dark channels only on the charcoal UI panel. The actual light
-- keeps its saturated colour in guides and fracture sprites.
local function ink(band)
  local rgb=band.hue
  return {.36+.64*rgb[1],.36+.64*rgb[2],.36+.64*rgb[3]}
end
local function percent(n) return string.format("%.1f",100*n) end
local compass={[0]="north","east","south","west"}
local function output(row,live,direction)
  if direction then row.children[1].caption={"vitrea-tuning."..compass[direction]} end
  row.readout.caption=live and "100%" or "0%"
  row.readout.style.font_color=live and {.48,1,.56} or {1,.62,.35}
end
-- Keep the rows in compass order even when the incoming beam changes
-- sides. Empty and blocked ports do not emit a zero-strength beam.
local outlets={"vt_gain","vt_secondary","vt_tertiary"}
local function amplifier(main,m,active,inlet)
  local count=m.output_count or 0
  local mask=active and m.output_mask or 0
  local shown=0
  inlet.readout.caption=m.input and m.input_side and {"vitrea-planner.side-"..m.input_side} or "—"
  main.vt_factor.visible=count>0
  if count>0 then main.vt_factor.readout.caption=string.format("%d%%",pump.factor(count)*100) end
  for side=0,3 do
    if bit32.btest(mask,2^side) then
      shown=shown+1
      local row=main[outlets[shown]]
      row.visible=true
      output(row,true,side)
    end
  end
  for i=shown+1,3 do main[outlets[i]].visible=false end
  if not m.input then return false,{"vitrea-tuning.amp-standby"} end
  if count==0 then return false,{"vitrea-tuning.input-only"} end
  return shown>0,{"vitrea-tuning.amp-count",shown}
end
-- The active view can be remote while the character stays on another planet.
local function accessible(p,m)
  return m and m.entity.valid and m.entity.force==p.force and m.entity.surface==p.surface
end
local function update(p,m)
  local gui=p.gui.screen[name]
  if not (gui and gui==p.opened and accessible(p,m)) then close(p) return end
  local b=F.bands[m.nm]
  local main=gui.main
  local removing=m.amplifier and m.entity.to_be_deconstructed()
  local active=not removing and m.input and m.powered
  local count=m.amplifier and (m.output_count or 0) or nil
  local weak=not removing and not m.disabled and count~=0 and m.strength and m.strength<S.threshold
  local input=m.input
  local signal=m.strength or 0
  local lvl=pump.level(m.entity.force)
  main.vt_input.readout.caption=input and {"vitrea-tuning.strength",input,S.signal_percent(signal,1)} or "—"
  main.vt_input.readout.style.font_color=input and ink(F.bands[input]) or {.78,.78,.78}
  main.vt_loss.readout.caption=input and percent(1-signal).."%" or "—"
  local known=not m.amplifier or m.input
  main.vt_output.readout.caption=known and m.nm.." nm" or "—"
  main.vt_output.readout.style.font_color=ink(b)
  if not m.amplifier then
    if main.vitrea_nm.slider_value~=m.manual then main.vitrea_nm.slider_value=m.manual end
    main.vt_control.readout.caption={m.disabled and "vitrea-switch.stop" or
      m.command and "vitrea-switch.circuit" or "vitrea-switch.manual",m.manual}
    main.vt_control.readout.tooltip={"vitrea-switch.tuning-help"}
  end
  local condition={"vitrea-tuning."..(active and "active" or "standby")}
  if m.amplifier then
    -- A same-version save may restore the old two-output window without
    -- firing on_configuration_changed. Retire that window on first access.
    local inlet=main.vt_inlet
    if not inlet then close(p) return end
    active,condition=amplifier(main,m,active,inlet)
    if removing then main.vt_factor.visible=false end
  else
    output(main.vt_gain,active)
  end
  if known then
    local usable,cap=optical_labels.ranges(b.nm)
    main.vt_reach.readout.caption={"vitrea-tuning.distance",cap,usable}
  else
    main.vt_reach.readout.caption="—"
  end
  main.vt_speed.readout.caption=known and F.signed(b.bonus).."%" or "—"
  main.vt_speed.readout.style.font_color=not known and {.78,.78,.78} or
    (b.bonus>0 and {.48,1,.56} or b.bonus<0 and {1,.55,.37} or {1,1,1})
  main.vt_decay.readout.caption=known and string.format("%.2f%%",b.loss*100) or "—"
  main.vt_load.readout.caption=string.format("%.1f MW",m.mw or pump.standby_mw)
  main.vt_reduction.readout.caption={"vitrea-tuning.saving-value",percent(pump.saving(lvl))}
  main.warning.visible=weak or false
  if weak then
    main.warning.caption={"vitrea-tuning.weak",pump.weak_percent(signal),
      string.format("%.2f",pump.surcharge(signal,count)/1000),S.percent}
    main.vt_input.readout.caption={"vitrea-tuning.strength",input,pump.weak_percent(signal)}
  end
  main.condition.caption=removing and {"vitrea-power.paused"} or
    m.disabled and {"vitrea-switch.converter-off"} or
    not m.powered and {"vitrea-tuning.shortage",string.format("%.1f",m.mw or pump.standby_mw)}
    or condition
  main.condition.style.font_color=not removing and not m.powered and {1,.46,.32}
    or active and {.52,.95,.48} or {.96,.77,.38}
end
function M.open(p,e)
  local m=storage.vitrea_converters[e.unit_number]
  if not accessible(p,m) then p.opened=nil return end
  close(p)
  local gui=p.gui.screen.add{type="frame",name=name,direction="vertical"}
  gui.style.width=408
  local top=gui.add{type="flow",direction="horizontal"}
  top.style.horizontally_stretchable=true
  top.drag_target=gui
  top.add{type="label",style="frame_title",caption={"entity-name."..e.name}}.ignored_by_interaction=true
  local drag=top.add{type="empty-widget",style="draggable_space_header"}
  drag.style.horizontally_stretchable=true
  drag.style.height=24
  drag.drag_target=gui
  top.add{type="sprite-button",name="vitrea_tune_close",sprite="utility/close",style="frame_action_button"}
  local main=gui.add{type="frame",name="main",direction="vertical",style="inside_shallow_frame"}
  main.style.horizontally_stretchable=true
  main.style.padding=14
  main.add{type="label",name="condition"}.style.font="default-bold"
  local warn=main.add{type="label",name="warning"}
  warn.style.single_line=false
  warn.style.width=335
  warn.style.font="default-bold"
  warn.style.font_color={1,.61,.20}
  if m.amplifier then line(main,"inlet","amp-input") end
  line(main,"input")
  line(main,"loss")
  main.add{type="line"}
  line(main,"output")
  if not m.amplifier then
    line(main,"control")
    local slider=main.add{type="slider",name="vitrea_nm",minimum_value=nms[1],maximum_value=nms[#nms],
      value=m.manual,value_step=nms[2]-nms[1],discrete_values=true,discrete_slider=true,
      tooltip={"vitrea-switch.tuning-help"}}
    slider.style.horizontally_stretchable=true
    local labels=main.add{type="flow",direction="horizontal"}
    labels.style.horizontally_stretchable=true
    for i,nm in ipairs(nms) do
      if i>1 then labels.add{type="empty-widget"}.style.horizontally_stretchable=true end
      local l=labels.add{type="label",caption=tostring(nm)}
      l.style.font="default-bold"
      l.style.font_color=ink(F.bands[nm])
    end
  end
  line(main,"gain")
  if m.amplifier then
    line(main,"secondary","gain")
    line(main,"tertiary","gain")
  end
  local reach=line(main,"reach")
  reach.tooltip={"vitrea-tuning.reach-help",S.percent}
  main.vt_reach.children[1].tooltip=reach.tooltip
  line(main,"speed")
  line(main,"decay")
  main.add{type="line"}
  if m.amplifier then line(main,"factor","amp-factor") end
  line(main,"load")
  line(main,"reduction")
  local hint=main.add{type="label",caption={m.amplifier and "vitrea-tuning.pair" or "vitrea-switch.converter-hint"},
    tooltip=m.amplifier and optical_labels.amplifier_guide() or {"vitrea-switch.tuning-help"}}
  hint.style.single_line=false
  hint.style.font="default-small"
  hint.style.width=335
  hint.style.font_color={.77,.77,.77}
  storage.vitrea_windows[p.index]=e.unit_number
  p.opened=gui
  gui.force_auto_center()
  update(p,m)
end
function M.init()
  storage.vitrea_windows={}
  for _,p in pairs(game.players) do close(p) end
end
M.events[V.on_gui_opened]=function(ev)
  local e=ev.entity
  if not (e and e.valid) then return end
  if e.name=="entity-ghost" then
    -- Ghosts expose the underlying combinator or assembler instead of the
    -- device panel. Close only that native window, preserving all settings.
    local kind=fibre.kind(e.ghost_name)
    if kind=="vitrea-light-collector" or kind=="vitrea-light-bridge" or kind=="vitrea-beam-splitter"
        or kind=="vitrea-wavelength-converter" or kind=="vitrea-amplifying-splitter"
        or kind=="vitrea-optical-switch" or kind=="vitrea-seismic-sensor" then
      local p=game.get_player(ev.player_index)
      if p.opened==e then p.opened=nil end
    end
    return
  end
  if e.name=="vitrea-wavelength-converter" or e.name=="vitrea-amplifying-splitter" then
    M.open(game.get_player(ev.player_index),e)
  elseif e.name=="vitrea-light-collector" or fibre.kind(e.name)=="vitrea-light-bridge"
      or fibre.kind(e.name)=="vitrea-beam-splitter" or e.name=="vitrea-mirror" then
    -- Hide the internal constant combinator without blocking R / Shift+R.
    game.get_player(ev.player_index).opened=nil
  end
end
M.events[V.on_gui_closed]=function(ev)
  if ev.element and ev.element.valid and ev.element.name==name then close(game.get_player(ev.player_index)) end
end
M.events[V.on_gui_click]=function(ev)
  if ev.element.valid and ev.element.name=="vitrea_tune_close" then close(game.get_player(ev.player_index)) end
end
M.events[V.on_gui_value_changed]=function(ev)
  if not ev.element.valid or ev.element.name~="vitrea_nm" then return end
  local p=game.get_player(ev.player_index)
  local m=storage.vitrea_converters[storage.vitrea_windows[p.index]]
  if not accessible(p,m) then close(p) return end
  local gui=p.gui.screen[name]
  if not gui or gui~=p.opened or m.amplifier or ev.element~=gui.main.vitrea_nm then return end
  converter.tune(m.entity,math.floor(ev.element.slider_value+.5))
  update(p,m)
end
M.events[V.on_player_changed_surface]=function(ev)
  local id=storage.vitrea_windows[ev.player_index]
  if id then update(game.get_player(ev.player_index),storage.vitrea_converters[id]) end
end
M.events[V.on_player_removed]=function(ev) storage.vitrea_windows[ev.player_index]=nil end
function M.tick(ev)
  if ev.tick%refresh_ticks~=0 then return end
  for index,id in pairs(storage.vitrea_windows) do
    local p=game.get_player(index)
    if p then update(p,storage.vitrea_converters[id]) end
  end
end
return M
