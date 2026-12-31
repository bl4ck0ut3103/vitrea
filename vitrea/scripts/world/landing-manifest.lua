local refresh_ticks=require("shared.config.interface").manifest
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
local function list(body,state,r,w)
  local tablebox=body.add{type="table",column_count=r.hub and 2 or 1,name="materials",draw_horizontal_lines=true}
  tablebox.style.horizontal_spacing=8
  local width=r.hub and w-124 or w
  local shown=false
  local function row(caption,present)
    label(tablebox,caption,width).style.width=width
    if r.hub then label(tablebox,loc(present and "loaded" or "absent"),104,present and teal or amber,true) end
    shown=true
  end
  for _,present in ipairs{false,true} do
    if not (present and state.missing) then
      for _,name in ipairs(r.rows) do
        local magazines=name=="piercing-rounds-magazine" and r.sabot_ready~=nil
        if r.aboard[name]==present then
          local caption=prototypes.item[name].localised_name
          if magazines then caption=loc("sabot-defence",caption) end
          row({"","[item="..name.."]  ",caption},present)
        end
        if magazines and r.sabot_ready==present then
          row({"","[item="..name.."]  ",loc("sabot-ingredient",prototypes.item[name].localised_name)},present)
        end
      end
    end
  end
  if not shown then label(body,loc("stocked"),w,teal) end
end
local function signature(names,r)
  return helpers.table_to_json({names,r})
end
local function manifest(p,state,box,w)
  local options=platforms(p)
  local names,index={},1
  for i,k in ipairs(options) do
    local ship=p.force.platforms[k]
    names[i]=ship.name.."   #"..k
    if k==state.selected then index=i end
  end
  state.options=options
  state.selected=options[index]
  local ship=state.selected and p.force.platforms[state.selected]
  local a=math.floor((w-10)/2)
  local first=top(box)
  if ship then select(first,"ship",names,index,a) end
  local phases={}
  for i=1,5 do phases[i]=loc("stage"..i) end
  select(first,"stage",phases,state.stage,ship and a or w)
  local second=top(box)
  local origins={}
  for i,k in ipairs(sources) do origins[i]=loc("method-"..k) end
  local source=select(second,"source",origins,state.source,a)
  source.enabled=state.stage>=3
  local military=second.add{type="checkbox",name="military",state=state.stage>=3 and state.military,
    caption=loc("military"),tags={vitrea_manifest="military"}}
  military.enabled=state.stage>=3
  local r=M.audit(ship,state.stage,sources[state.source],state.military,p.force)
  if ship then
    local summary=top(box)
    label(summary,r.route and loc("route",r.port) or loc("bad-port"),w-140,r.route and teal or amber,true)
    push(summary)
    summary.add{type="checkbox",name="missing",state=state.missing,
      caption=loc("missing"),tags={vitrea_manifest="missing"}}
  end
  local body=scroll(box,w)
  local width=w-36
  label(body,loc("scarcity"),width,amber,true)
  label(body,loc("local"),width)
  for _,tech in ipairs(r.locks) do label(body,loc("unlock",tech),width,amber,true) end
  if r.needs_holmium then label(body,loc("holmium"),width,amber,true) end
  if #r.recommended>0 then
    label(body,loc("recommended"),width,teal,true)
    for _,entry in ipairs(r.recommended) do
      label(body,{"","[technology="..entry.tech.."]  ",p.force.technologies[entry.tech].localised_name,
        "  →  [item="..entry.item.."]  ",prototypes.item[entry.item].localised_name},width)
    end
  end
  if state.stage>=3 then label(body,loc("via-"..r.source),width) end
  if state.stage>=4 then label(body,loc("wafers"),width) end
  if state.stage>=5 then label(body,loc("home"),width) end
  label(body,loc("material"),width,teal,true)
  label(body,loc(ship and "advice" or "no-platform"),width,muted)
  list(body,state,r,width)
  if next(r.packs) then
    local text={"",loc("packs"),"  [item=lab] "}
    for name in pairs(r.packs) do text[#text+1]="[item="..name.."] " end
    label(body,text,width,muted)
  end
  if r.first_cut then label(body,loc("first-cut"),width,teal) end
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
  if ev.tick%refresh_ticks~=0 or not next(active()) then return end
  for k,state in pairs(active()) do
    local p=game.get_player(k)
    if not p or not p.gui.screen[id] then active()[k]=nil
    elseif state.mode=="cargo" then
      local names={}
      for i,n in ipairs(platforms(p)) do names[i]=p.force.platforms[n].name.."   #"..n end
      local r=M.audit(state.selected and p.force.platforms[state.selected],state.stage,sources[state.source],state.military,p.force)
      local sig=r and signature(names,r) or "new"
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
