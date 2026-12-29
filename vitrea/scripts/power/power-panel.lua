-- Read-only plant telemetry. The kiln replaces the generic electric-interface
-- editor. Crystal machines retain their native inventory and normal hotkeys.
local M={events={}}
local V=defines.events
local K,D,R="vitrea-solar-kiln","vitrea-fissure-dynamo","vitrea-spectrum-reactor"
local NAME,CLOSE="vitrea_plant_dashboard","vitrea_plant_dashboard_close"
local bands=require("scripts.world.fissures").bands
local sides={"north","east","south","west"}
local green,amber,red,gray,blue={.44,.94,.53},{1,.73,.32},{1,.48,.32},{.82,.82,.82},{.48,.8,1}
local function loc(key,...) return {"vitrea-dashboard."..key,...} end
local function fraction(n) return math.min(1,math.max(0,n or 0)) end
local function mw(n)
  if n and n>0 and n<.05 then return "<0.1 MW" end
  return string.format("%.1f MW",n or 0)
end
local function percent(n) return string.format("%.1f%%",100*fraction(n)) end
local function close(p)
  if not p then return end
  storage.vitrea_dashboards[p.index]=nil
  local gui=p.gui.screen[NAME]
  if gui then gui.destroy() end
end

local function row(main,key,caption,bar)
  local line=main.add{type="flow",direction="horizontal",name=key}
  line.style.horizontally_stretchable=true
  line.add{type="label",name="heading",caption=loc(caption)}
  local gap=line.add{type="empty-widget"}
  gap.style.horizontally_stretchable=true
  local val=line.add{type="label",name="readout",caption=""}
  val.style.font="default-bold"
  if bar then
    local meter=main.add{type="progressbar",name=key.."_bar",value=0}
    meter.style.horizontally_stretchable=true
    meter.style.height=12
    meter.style.bar_width=8
    meter.style.bottom_margin=4
  end
end
local function value(line,text,color)
  line.readout.caption=text
  line.readout.style.font_color=color or gray
end
local function metric(main,key,text,amount,color)
  value(main[key],text,color)
  local bar=main[key.."_bar"]
  bar.value=fraction(amount)
  bar.style.color=color
end
local function link(main,key,side,hit)
  main[key].heading.caption=loc(sides[1+side%4])
  if not (hit and bands[hit.nm]) then
    metric(main,key,loc("offline"),0,gray)
    return
  end
  local rgb=bands[hit.nm].hue
  local hue={.27+.73*rgb[1],.27+.73*rgb[2],.27+.73*rgb[3]}
  local strength=hit.power
  local pct=percent(strength)
  if strength<.3 and strength>=.2995 then pct="<30%" end
  metric(main,key,loc("signal",hit.nm,hit.length,pct),strength,hue)
  if strength<.30 then main[key].readout.style.font_color=red end
end
local function refresh(gui,r)
  local main,e=gui.main,r.e
  local limit=math.max(.001,r.limit or 0)
  main.condition.caption={"vitrea-power."..r.state}
  local waiting=r.state=="standby" or r.state=="paused" or r.state=="paused-heat" or r.state=="paused-drain"
  main.condition.style.font_color=waiting and amber or (r.mw>0 and green or red)
  value(main.vt_machine,e.quality.localised_name,e.quality.name=="normal" and gray or e.quality.color)
  value(main.vt_rating,mw(r.limit))
  metric(main,"vt_available",mw(r.mw),r.mw/limit,green)
  if e.name==K then
    value(main.vt_solar,mw(r.solar),amber)
  else
    metric(main,"vt_flow",mw(r.flow),(r.flow or 0)/limit,blue)
    local q=r.crystal and prototypes.quality[r.crystal]
    value(main.vt_crystal,q and q.localised_name or loc("none"),q and q.name~="normal" and q.color or gray)
  end
  local fill=fraction(r.fill)
  local capacity=(r.capacity or 0)/1e9
  local stored=capacity*fill
  metric(main,"vt_store",percent(fill),fill,e.name==K and amber or {.76,.64,1})
  value(main.vt_reserve,capacity>0 and (e.name==K or r.crystal) and
      string.format("%.1f / %.1f GJ",stored,capacity) or "—")
  if e.name==R then
    local dir=math.floor(r.dir/4)
    link(main,"vt_a",dir+3,r.a)
    link(main,"vt_b",dir+1,r.b)
    value(main.vt_gain,percent(.8-.03*e.quality.level),amber)
  end
end

local function position(p,gui,kiln,reactor)
  local scale=p.display_scale
  local size=p.display_resolution
  if kiln then gui.force_auto_center() return end
  -- The side panel is draggable and independently dismissible. Keep the
  -- centre clear for the player's backpack and the machine's native slot.
  local gap=math.max(0,(size.height/scale-(reactor and 535 or 395))/2)
  gui.location={x=math.floor(8*scale),y=math.floor(gap*scale)}
end
local function accessible(p,r)
  return r and r.e.valid and r.e.force==p.force and r.e.surface==p.surface
end
function M.open(p,e,native_event)
  if not (p and e and e.valid) then return end
  local kiln,reactor=e.name==K,e.name==R
  local r=storage.vitrea_plants[e.unit_number]
  if not accessible(p,r) then
    if kiln then p.opened=nil end
    return
  end
  close(p)
  if not kiln and not native_event and p.opened~=e then
    -- Assigning LuaPlayer.opened synchronously raises on_gui_opened. The
    -- inner call builds the companion, so never create a second frame.
    p.opened=e
    if p.gui.screen[NAME] or p.opened~=e then return end
  end
  local gui=p.gui.screen.add{type="frame",name=NAME,direction="vertical"}
  local width=kiln and 375 or (p.display_resolution.width/p.display_scale<1500 and 312 or 344)
  gui.style.width=width
  local top=gui.add{type="flow",direction="horizontal"}
  top.style.horizontally_stretchable=true
  top.style.vertical_align="center"
  top.drag_target=gui
  local icon=top.add{type="sprite",sprite="item/"..e.name}
  icon.style.size=28
  top.add{type="label",style="frame_title",caption={"entity-name."..e.name}}.ignored_by_interaction=true
  local drag=top.add{type="empty-widget",style="draggable_space_header"}
  drag.style.horizontally_stretchable=true
  drag.style.height=24
  drag.drag_target=gui
  top.add{type="sprite-button",name=CLOSE,sprite="utility/close",style="frame_action_button",tooltip=loc("close")}
  local main=gui.add{type="frame",name="main",direction="vertical",style="inside_shallow_frame"}
  main.style.horizontally_stretchable=true
  main.style.padding=12
  local status=main.add{type="label",name="condition"}
  status.style.font="default-bold"
  status.style.single_line=false
  status.style.width=width-56
  row(main,"vt_machine","machine")
  row(main,"vt_rating","rating")
  row(main,"vt_available","available",true)
  if not kiln then row(main,"vt_flow","flow",true) end
  main.add{type="line"}
  if kiln then row(main,"vt_solar","solar")
  else row(main,"vt_crystal","crystal") end
  row(main,"vt_store",kiln and "heat" or "charge",true)
  row(main,"vt_reserve","reserve")
  if reactor then
    main.add{type="line"}
    row(main,"vt_a","west",true)
    row(main,"vt_b","east",true)
    row(main,"vt_gain","gain")
  end
  local hint=main.add{type="label",caption=loc(kiln and "kiln" or reactor and "reactor" or "dynamo")}
  hint.style.single_line=false
  hint.style.font="default-small"
  hint.style.width=width-56
  hint.style.font_color=gray
  if kiln then p.opened=gui end
  storage.vitrea_dashboards[p.index]=e.unit_number
  position(p,gui,kiln,reactor)
  refresh(gui,r)
end
function M.init()
  storage.vitrea_dashboards={}
  for _,p in pairs(game.players) do close(p) end
end
M.events[V.on_gui_opened]=function(ev)
  local e=ev.entity
  if e and e.valid and (e.name==K or e.name==D or e.name==R) then
    M.open(game.get_player(ev.player_index),e,true)
  end
end
M.events[V.on_gui_closed]=function(ev)
  local id=storage.vitrea_dashboards[ev.player_index]
  if id and ((ev.element and ev.element.valid and ev.element.name==NAME)
      or (ev.entity and ev.entity.valid and ev.entity.unit_number==id)) then
    close(game.get_player(ev.player_index))
  end
end
M.events[V.on_gui_click]=function(ev)
  if ev.element.valid and ev.element.name==CLOSE then close(game.get_player(ev.player_index)) end
end
local function resized(ev)
  local id=storage.vitrea_dashboards[ev.player_index]
  local r=id and storage.vitrea_plants[id]
  if r and r.e.valid then M.open(game.get_player(ev.player_index),r.e) end
end
M.events[V.on_player_display_resolution_changed]=resized
M.events[V.on_player_display_scale_changed]=resized
M.events[V.on_player_removed]=function(ev) storage.vitrea_dashboards[ev.player_index]=nil end
M.events[V.on_player_left_game]=function(ev) close(game.get_player(ev.player_index)) end
M.events[V.on_player_changed_surface]=function(ev)
  local id=storage.vitrea_dashboards[ev.player_index]
  if not id then return end
  local p=game.get_player(ev.player_index)
  if not accessible(p,storage.vitrea_plants[id]) then close(p) end
end
function M.tick(ev)
  if ev.tick%10~=0 then return end
  for index,id in pairs(storage.vitrea_dashboards) do
    local p=game.get_player(index)
    local r=storage.vitrea_plants[id]
    local gui=p and p.gui.screen[NAME]
    if not p then storage.vitrea_dashboards[index]=nil
    elseif not (gui and accessible(p,r)
        and p.opened==(r.e.name==K and gui or r.e)) then close(p)
    else refresh(gui,r) end
  end
end
return M
