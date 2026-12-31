-- One read-only panel per viewer. Values come from the same observation
-- that was put onto both circuit wires, including the storm boundaries.
local M={events={}}
local V=defines.events
local SENSOR="vitrea-seismic-sensor"
local field=require("shared.config.resonance")
local NAME,CLOSE="vitrea_seismograph","vitrea_seismograph_close"
local purple,amber,green,grey={.82,.64,1},{1,.76,.35},{.57,.96,.72},{.8,.82,.87}
local function loc(key,...) return {"vitrea-seismic."..key,...} end
local function close(p)
  if not p then return end
  storage.vitrea_meters[p.index]=nil
  local gui=p.gui.screen[NAME]
  if gui then gui.destroy() end
end
local function gauge(main,key,colour)
  local row=main.add{type="flow",direction="horizontal",name=key}
  row.style.horizontally_stretchable=true
  row.add{type="label",caption=loc(key)}
  row.add{type="empty-widget"}.style.horizontally_stretchable=true
  local value=row.add{type="label",name="readout"}
  value.style.font="default-bold"
  value.style.font_color=colour
end
local function caption(main,key,value)
  local text=main.add{type="label",name=key,caption=value or loc(key)}
  text.style.single_line=false
  text.style.width=408
  text.style.font="default-small"
  text.style.font_color=grey
  return text
end
local function refresh(gui,r)
  local m,v=gui.main,r.values
  m.ground.readout.caption=string.format("%.3f",v[3]/1000)
  m.light.readout.caption=string.format("%.1f",r.light)
  local active=v[4]>0
  local seconds=v[5]+v[6]
  m.weather.caption=loc(active and "active" or "waiting",string.format("%d:%02d",math.floor(seconds/60),seconds%60))
  m.weather.style.font_color=(active or seconds<=60) and amber or green
  m.duration.value=active and seconds/field.storm.duration_seconds or 1-seconds/field.storm.calm_seconds
  m.duration.style.color=active and amber or purple
  for i,n in ipairs(v) do m.signals["v"..i].caption=tostring(n) end
end
local function open(p,e)
  if not p then return end
  local id=e.unit_number
  local r=storage.vitrea_seismic.slots[id%60][id]
  if not (r and r.values and e.force==p.force) then p.opened=nil return end
  close(p)
  local gui=p.gui.screen.add{type="frame",name=NAME,direction="vertical"}
  local top=gui.add{type="flow",direction="horizontal"}
  top.style.horizontally_stretchable=true
  top.style.vertical_align="center"
  top.drag_target=gui
  top.add{type="sprite",sprite="item/"..SENSOR}.style.size=28
  top.add{type="label",style="frame_title",caption={"entity-name."..SENSOR}}.ignored_by_interaction=true
  local drag=top.add{type="empty-widget",style="draggable_space_header"}
  drag.style.horizontally_stretchable=true
  drag.style.height=24
  drag.drag_target=gui
  top.add{type="sprite-button",name=CLOSE,sprite="utility/close",style="frame_action_button",tooltip=loc("close")}
  local main=gui.add{type="frame",name="main",direction="vertical",style="inside_shallow_frame"}
  main.style.padding=14
  gauge(main,"ground",purple)
  gauge(main,"light",amber)
  caption(main,"area")
  main.add{type="line"}
  main.add{type="label",name="weather"}.style.font="default-bold"
  local bar=main.add{type="progressbar",name="duration",value=0}
  bar.style.horizontally_stretchable=true
  bar.style.height=10
  bar.style.bar_width=8
  caption(main,"impact",field.storm_text("vitrea-seismic.impact"))
  main.add{type="line"}
  main.add{type="label",caption=loc("output")}.style.font="default-bold"
  local grid=main.add{type="table",name="signals",column_count=4}
  grid.style.horizontal_spacing=8
  grid.style.vertical_spacing=5
  for i,k in ipairs{"R","L","V","S","T","H"} do
    local text=grid.add{type="label",caption=loc(k)}
    text.style.width=126
    local value=grid.add{type="label",name="v"..i}
    value.style.width=66
    value.style.horizontal_align="right"
    value.style.font="default-bold"
  end
  p.opened=gui
  storage.vitrea_meters[p.index]=id
  gui.force_auto_center()
  refresh(gui,r)
end
function M.init()
  storage.vitrea_meters={}
  for _,p in pairs(game.players) do close(p) end
end
M.events[V.on_gui_opened]=function(ev)
  local e=ev.entity
  if e and e.valid and e.name==SENSOR then open(game.get_player(ev.player_index),e) end
end
M.events[V.on_gui_closed]=function(ev)
  if ev.element and ev.element.valid and ev.element.name==NAME then close(game.get_player(ev.player_index)) end
end
M.events[V.on_gui_click]=function(ev)
  if ev.element.valid and ev.element.name==CLOSE then close(game.get_player(ev.player_index)) end
end
M.events[V.on_player_removed]=function(ev) storage.vitrea_meters[ev.player_index]=nil end
M.events[V.on_player_left_game]=function(ev) close(game.get_player(ev.player_index)) end
function M.tick(ev)
  -- Refresh each display on its own sensor's sampling slot. Still close
  -- stale panels promptly if the building or viewer disappears in between.
  local slot,check=ev.tick%60,ev.tick%10==0
  for i,id in pairs(storage.vitrea_meters) do
    local sampled=id%60==slot
    if sampled or check then
      local p=game.get_player(i)
      local r=storage.vitrea_seismic.slots[id%60][id]
      local gui=p and p.gui.screen[NAME]
      if not p then storage.vitrea_meters[i]=nil
      elseif not (gui and p.opened==gui and r and r.entity.valid and p.force==r.entity.force
        and p.surface==r.entity.surface) then close(p)
      elseif sampled then refresh(gui,r) end
    end
  end
end
return M
