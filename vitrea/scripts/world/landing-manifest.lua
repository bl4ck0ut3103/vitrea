-- No persistent inventory mirror. The only active records are open windows.
local budget=require("scripts.world.manifest-budget")
local lessons=require("scripts.optics.optical-lessons")
local M={events={},audit=budget.audit}
local V=defines.events
local id="vitrea_landing_window"
local shortcut="vitrea-landing-manifest"
local sources={"auto","local","carbon","sulfur","acid"}
local amber,teal,muted={1,.72,.36},{.58,.96,.78},{.78,.81,.85}
local function loc(key,...) return {"vitrea-manifest."..key,...} end
local function active() return storage.vitrea_manifests end
local function platforms(p)
  local list={}
  for k,o in pairs(p.force.platforms) do
    if o.valid and o.scheduled_for_deletion==0 and o.hub and o.hub.valid then list[#list+1]=k end
  end
  table.sort(list)
  return list
end
local function choice(p)
  local s=p.surface.platform
  local h=p.opened
  if h and h.valid and h.object_name=="LuaEntity" and h.type=="space-platform-hub" then s=h.surface.platform end
  if s and s.valid and s.force==p.force then return s end
end
local function top(parent)
  local f=parent.add{type="flow",direction="horizontal"}
  f.style.vertical_align="center"
  return f
end
local function push(flow)
  local spacer=flow.add{type="empty-widget"}
  spacer.style.horizontally_stretchable=true
end
local function button(box,key,action,value,selected)
  local spec={type="button",caption=loc(key),tags={vitrea_manifest=action,value=value}}
  if selected then spec.style="confirm_button" end
  local b=box.add(spec)
  b.style.minimal_width=40
  return b
end
local function label(box,caption,w,c,bold)
  local item=box.add{type="label",caption=caption}
  if w then
    item.style.maximal_width=w
    item.style.single_line=false
  end
  if c then item.style.font_color=c end
  if bold then item.style.font="default-bold" end
  return item
end
local function select(box,name,items,index,w)
  local item=box.add{type="drop-down",name=name,items=items,selected_index=index,tags={vitrea_manifest=name}}
  item.style.width=w
  return item
end
local function scroll(box,w)
  local body=box.add{type="scroll-pane",name="body",direction="vertical",
    horizontal_scroll_policy="never",vertical_scroll_policy="auto"}
  body.style.width=w
  body.style.vertically_stretchable=true
  return body
end
local function technology(body,r,w)
  if #r.locks>0 then
    for _,tech in ipairs(r.locks) do label(body,loc("unlock",tech),w,amber,true) end
  end
  if r.stage==1 then return end
  local cost,optional={},{}
  for i,name in ipairs(budget.packs) do
    cost[i]=r.study[name] or 0
    optional[i]=r.extra[name] or 0
  end
  label(body,loc("packs",table.unpack(cost)),w,teal,true)
  label(body,loc("military-cost",table.unpack(optional)),w,muted)
  if #r.pending>0 then
    local text={""}
    for _,t in ipairs(r.pending) do
      if #text<19 and (not t.military or r.military) then
        text[#text+1]="[technology="..t.name.."] "
        text[#text+1]=t.trigger and loc("trigger") or t.units.."    "
      end
    end
    if #text>1 then label(body,text,w) end
  end
end
local function list(body,state,r,w)
  local tablebox=body.add{type="table",column_count=4,name="quantities",draw_horizontal_lines=true}
  tablebox.style.horizontal_spacing=8
  local name_width=math.max(w-220,102)
  local function line(a,b,c,d,tint,header)
    local text=label(tablebox,a,name_width,tint,header)
    text.style.width=name_width
    for i,n in ipairs{b,c,d} do
      local item=label(tablebox,n,nil,i==3 and tint or muted,header or i==3)
      item.style.width=56
      item.style.horizontal_align="right"
    end
  end
  line(loc("material"),loc("loaded"),loc("need"),loc("short"),nil,true)
  for _,missing in ipairs{true,false} do
    for _,n in ipairs(r.rows) do
      if (r.short[n]>0)==missing and (missing or not state.missing) then
        line({"","[item="..n.."]  ",prototypes.item[n].localised_name},
          r.stock[n],r.need[n],r.short[n],missing and amber or teal)
      end
    end
  end
  if state.missing and r.shortages==0 then label(body,loc("stocked"),w,teal) end
end
local function signature(names,r)
  return helpers.table_to_json({names,r.port or false,r.need,r.short,r.stock,r.pending,r.locks,r.source,
    r.draw,r.optics_glass,r.trigger,r.guides,r.spare_guides})
end
local function manifest(p,state,box,w)
  local options=platforms(p)
  local names,index={},1
  for i,k in ipairs(options) do
    local ship=p.force.platforms[k]
    names[i]=ship.name.."   #"..k
    if k==state.selected then index=i end
  end
  if not options[index] then
    state.selected=nil
    state.last=""
    label(box,loc("no-platform"),w-14,amber,true)
    label(box,loc("advice"),w-14,muted)
    return
  end
  state.options=options
  state.selected=options[index]
  local ship=p.force.platforms[state.selected]
  local a=math.floor((w-10)/2)
  local first=top(box)
  select(first,"ship",names,index,a)
  local phases={}
  for i=1,5 do phases[i]=loc("stage"..i) end
  select(first,"stage",phases,state.stage,a)
  local second=top(box)
  local origins={}
  for i,k in ipairs(sources) do origins[i]=loc("method-"..k) end
  local source=select(second,"source",origins,state.source,a)
  source.enabled=state.stage>=3
  local military=second.add{type="checkbox",name="military",state=state.military,
    caption=loc("military"),tags={vitrea_manifest="military"}}
  military.enabled=state.stage>=2
  local r=M.audit(ship,state.stage,sources[state.source],state.military)
  local summary=top(box)
  label(summary,r.route and loc("route",r.port) or loc("bad-port"),nil,r.route and teal or amber,true)
  push(summary)
  summary.add{type="checkbox",name="missing",state=state.missing,
    caption=loc("missing"),tags={vitrea_manifest="missing"}}
  local body=scroll(box,w)
  local width=w-36
  label(body,r.ready and loc("prepared") or loc("shortages",r.shortages,r.requirements),width,
    r.ready and teal or amber,true)
  technology(body,r,width)
  if state.stage>=2 then
    label(body,r.trigger and loc("glass",r.optics_glass,r.optics_actual) or loc("unlocked",r.optics_glass),width)
    label(body,loc("guide-count",r.guides),width)
    if r.draw>0 then label(body,loc("draw-fibre",r.draw),width) end
    if r.rolls>0 then label(body,loc("fibre",r.rolls,2*r.rolls,r.rolls*5),width) end
    if r.spare_guides>0 then label(body,loc("guide-reserve",r.spare_guides),width,muted) end
  end
  if state.stage>=3 then label(body,loc("via-"..r.source),width) end
  if state.stage>=5 then label(body,loc("home"),width) end
  list(body,state,r,width)
  label(body,loc("advice"),width,muted)
  state.last=signature(names,r)
end
local function paint(p,state)
  local frame=p.gui.screen[id]
  if not frame then return end
  local tabs=frame.vt_tabs
  tabs.clear()
  button(tabs,"cargo","mode","cargo",state.mode=="cargo")
  button(tabs,"lessons","mode","lessons",state.mode=="lessons")
  local area=frame.main
  area.clear()
  local w=state.width-52
  if state.mode=="cargo" then manifest(p,state,area,w)
  else
    local body=scroll(area,w)
    lessons.draw(p,state,body,w-36,{loc=loc,top=top,button=button,label=label,select=select})
  end
end
function M.close(p)
  if not (p and p.valid) then return end
  active()[p.index]=nil
  local frame=p.gui.screen[id]
  if frame then frame.destroy() end
end
function M.open(p,ship,mode)
  local preferred=ship or choice(p)
  local old=active()[p.index]
  M.close(p)
  local state=old or {stage=5,source=1,military=false,missing=false}
  state.mode=mode or "cargo"
  if preferred and preferred.valid and preferred.force==p.force then state.selected=preferred.index end
  if state.selected and not p.force.platforms[state.selected] then state.selected=nil end
  state.width=math.max(420,math.min(660,math.floor(p.display_resolution.width/p.display_scale)-32))
  local height=math.max(300,math.min(660,math.floor(p.display_resolution.height/p.display_scale)-38))
  local frame=p.gui.screen.add{type="frame",name=id,direction="vertical"}
  frame.style.width=state.width
  frame.style.height=height
  local bar=top(frame)
  bar.drag_target=frame
  bar.add{type="label",style="frame_title",caption=loc("title")}.ignored_by_interaction=true
  local handle=bar.add{type="empty-widget",style="draggable_space_header"}
  handle.style.horizontally_stretchable=true
  handle.style.height=24
  handle.drag_target=frame
  bar.add{type="sprite-button",name="vitrea_manifest_close",style="frame_action_button",
    sprite="utility/close",tags={vitrea_manifest="close"}}
  frame.add{type="flow",name="vt_tabs",direction="horizontal"}
  local main=frame.add{type="frame",name="main",style="inside_shallow_frame",direction="vertical"}
  main.style.horizontally_stretchable=true
  main.style.vertically_stretchable=true
  main.style.padding=8
  active()[p.index]=state
  paint(p,state)
  frame.force_auto_center()
  p.opened=frame
end
local function interact(ev)
  local e=ev.element
  if not (e and e.valid) then return end
  local tag=e.tags
  local a=tag.vitrea_manifest
  if not a then return end
  local p=game.get_player(ev.player_index)
  local state=active()[p.index]
  if not (p and state) then return end
  if a=="close" then M.close(p) return
  elseif a=="mode" then state.mode=tag.value
  elseif a=="stage" or a=="source" then state[a]=e.selected_index
  elseif a=="ship" then state.selected=state.options[e.selected_index]
  elseif a=="military" or a=="missing" then state[a]=e.state
  elseif not lessons.act(p,state,a,tag.value,e) then return end
  if e.valid then paint(p,state) end
end
-- Namespace action tags, and consume only clicks on buttons. Selectors also
-- generate mouse clicks when opening their native popup.
M.events[V.on_gui_click]=function(ev)
  local e=ev.element
  if e and e.valid and (e.type=="button" or e.type=="sprite-button") then interact(ev) end
end
M.events[V.on_gui_checked_state_changed]=interact
M.events[V.on_gui_selection_state_changed]=interact
M.events[V.on_gui_closed]=function(ev)
  if ev.element and ev.element.valid and ev.element.name==id then M.close(game.get_player(ev.player_index)) end
end
M.events[V.on_lua_shortcut]=function(ev)
  if ev.prototype_name~=shortcut then return end
  local p=game.get_player(ev.player_index)
  if active()[p.index] then M.close(p) else M.open(p) end
end
for _,event in ipairs{V.on_player_changed_force,V.on_player_left_game,V.on_player_removed} do
  M.events[event]=function(ev)
    local p=game.get_player(ev.player_index)
    if p then M.close(p) else active()[ev.player_index]=nil end
  end
end
for _,event in ipairs{V.on_player_display_resolution_changed,V.on_player_display_scale_changed} do
  M.events[event]=function(ev)
    local state=active()[ev.player_index]
    if state then M.open(game.get_player(ev.player_index),nil,state.mode) end
  end
end
function M.tick(ev)
  if ev.tick%60~=0 or not next(active()) then return end
  for k,state in pairs(active()) do
    local p=game.get_player(k)
    if not p or not p.gui.screen[id] then active()[k]=nil
    elseif state.mode=="cargo" then
      local names={}
      for i,n in ipairs(platforms(p)) do names[i]=p.force.platforms[n].name.."   #"..n end
      local r=M.audit(state.selected and p.force.platforms[state.selected],state.stage,sources[state.source],state.military)
      local sig=r and signature(names,r) or
        (#names>0 and "new" or "")
      if sig~=state.last then paint(p,state) end
    end
  end
end
function M.init()
  storage.vitrea_manifests={}
  for _,p in pairs(game.players) do
    if p.gui.screen[id] then M.close(p) end
  end
end
commands.add_command("vitrea-manifest",loc("command"),function(cmd)
  if cmd.player_index then M.open(game.get_player(cmd.player_index)) end
end)
commands.add_command("vitrea-lessons",loc("lessons-command"),function(cmd)
  if cmd.player_index then M.open(game.get_player(cmd.player_index),nil,"lessons") end
end)
return M
