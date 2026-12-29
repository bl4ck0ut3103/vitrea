-- The solver publishes immutable terminal measurements on topology changes.
-- Ghost routing is demand-driven and shared by viewers on the same force.
-- Cursor contents, rulers, selected paths and GUI objects are player-local.
local M={events={}}
local V=defines.events
local P=require("scripts.optics.light-projection")
local R=require("scripts.optics.light-readout")
local view=require("scripts.optics.light-view")
local ruler=require("scripts.optics.light-ruler")
local grades=require("shared.fibre-grades")
local network
function M.bind(N,switch)
  network=N
  P.bind(N,switch)
end
local function state() return storage.vitrea_light_planner end
local function scene(surface)
  local maps=state().maps
  local t=maps[surface.index]
  if not t then
    t={ghosts={},revision=0,by_force={},memo={},devices={},hidden={}}
    maps[surface.index]=t
  end
  return t
end
local function dirty(t)
  t.revision=t.revision+1
  if next(t.by_force) then t.by_force={} end
end
-- Ghost-only spans have no entry in the live network's tile index.
function M.has_plans(index)
  local t=state() and state().maps[index]
  return t and next(t.ghosts)~=nil
end
function M.obstacle_changed(index)
  if M.has_plans(index) then dirty(state().maps[index]) end
end

function M.update(c,root)
  c.plans=R.collect(c,root,false)
  c.plan_version=(c.plan_version or 0)+1
  for _,r in ipairs(c.plans) do
    if r.label then
      r.label.text=R.label(r)
      r.label.alignment=R.alignment(r)
      r.label.vertical_alignment="bottom"
      r.label.target={r.mark.x,r.mark.y-.60}
      if r.reason=="open" and not r.weak then r.label.color=R.hue(r.nm) end
    end
  end
  if state() then dirty(scene(c.entity.surface)) end
end

local function same_stage(a,b)
  return a==b or (a and b and a.strength==b.strength and a.output==b.output and a.input==b.input)
end
local function collect(surface,force,ghosts,cells,memo,devices)
  local all,covered={},{}
  local function push(r)
    -- A planned route may change which input the receiver chooses.
    local copy={}
    for k,v in pairs(r) do copy[k]=v end
    R.efficiency(copy,force)
    all[#all+1]=copy
  end
  if next(ghosts) or cells then
    local unchanged={}
    covered=P.trace(surface,force,ghosts,cells,function(c,root,_,saved)
      local planned=saved or R.collect(c,root,true)
      local same=c.plans and #c.plans==#planned
      if same then
        for i,r in ipairs(planned) do
          local old=c.plans[i]
          if old.machine~=r.machine or old.direction~=r.direction or old.reason~=r.reason
            or old.power~=r.power or old.step~=r.step
            or old.blocked_span~=r.blocked_span
            or (r.reason=="obstruction" and P.key(old.mark)~=P.key(r.mark))
            or old.cost~=r.cost or old.span_cost~=r.span_cost or not same_stage(old.converter,r.converter)
            or not same_stage(old.amplifier,r.amplifier)
            or old.dist~=r.dist or old.nm~=r.nm or P.key(old.p)~=P.key(r.p) then
            same=false break
          end
        end
      end
      if same then unchanged[#unchanged+1]=c.id
      else for _,r in ipairs(planned) do push(r) end end
      return planned
    end,memo,devices)
    for _,id in ipairs(unchanged) do covered[id]=nil end
  end
  for id,c in pairs(storage.vitrea_optics.sources) do
    if not covered[id] and c.surface==surface.index and c.linked and c.entity.valid and c.entity.force==force then
      for _,r in ipairs(c.plans or {}) do push(r) end
    end
  end
  R.receivers(all)
  return all,covered
end
local function controls(t,tick)
  -- Wired devices beyond a physical gap receive no solver callback.
  -- Watch those touched by visible ghost routes.
  if t and next(t.devices) and t.checked~=tick then
    t.checked=tick
    if P.changed(t.devices) then t.memo,t.devices={},{} dirty(t) end
  end
end
function M.query(surface,force)
  local t=scene(surface)
  controls(t,game.tick)
  local cached=t.by_force[force.index]
  if not cached then
    local memo=t.memo[force.index] or {}
    t.memo[force.index]=memo
    local rows,covered=collect(surface,force,t.ghosts,nil,memo,t.devices)
    cached={rows=rows,covered={}}
    for id in pairs(covered) do cached.covered[id]=true end
    t.by_force[force.index]=cached
  end
  return cached.rows,cached.covered
end
function M.measure(surface,force,position,held)
  local rows=M.query(surface,force)
  return ruler.plan(surface,force,rows,scene(surface).ghosts,position,collect,held)
end

local function blueprint(bp)
  if bp.is_blueprint_setup() then
    local member
    for _,e in ipairs(bp.get_blueprint_entities() or {}) do
      if grades.by_name[e.name] then return e.name end
      if network.member[e.name] then member=e.name end
    end
    return member
  end
end
local function holding(p)
  local item=p.cursor_stack
  if item and item.valid_for_read then
    if network.member[item.name] then return item.name end
    while item.is_blueprint_book do
      local n=item.active_index
      local book=item.get_inventory(defines.inventory.item_main)
      item=n and n>0 and book and n<=#book and book[n]
      if not (item and item.valid_for_read) then return end
    end
    if item.is_blueprint then return blueprint(item) end
    return
  end
  local ghost=p.cursor_ghost
  if ghost then
    local name=ghost.name.name
    if network.member[name] then return name end
    return
  end
  local record=p.cursor_record
  while record and record.type=="blueprint-book" do
    record=record.get_selected_record(p)
  end
  if record and record.type=="blueprint" then return blueprint(record) end
end
local function clear(index)
  local t=state()
  local v=t and t.views[index]
  if v then
    view.clear(game.get_player(index),v)
    t.views[index]=nil
  end
end
local function observe(p)
  local t=state()
  local v=t.views[p.index]
  if not v then
    v={surface=p.surface,force=p.force,held=holding(p)}
    t.views[p.index]=v
  end
  return v
end
local function refresh(p,immediate)
  local index=p.index
  local v=state().views[index]
  if v and (v.surface~=p.surface or v.force~=p.force) then clear(index) v=nil end
  local t=state().maps[p.surface.index]
  -- After a configuration change a surface without any collectors or
  -- ghosts has no planner scene yet. An isolated shop still needs a hint.
  if not t and p.selected and p.selected.valid and p.selected.name=="vitrea-glassworks"
    and p.selected.force==p.force then t=scene(p.surface) end
  if not t then
    if v then clear(index) end
    return
  end
  v=v or observe(p)
  local alt=p.game_view_settings.show_entity_info
  local selected=p.selected
  if not (selected and selected.valid and selected.force==p.force and network.member[P.kind(selected)]) then
    selected=nil
  end
  local pos=p.position
  if v.at and (math.abs(pos.x-v.at.x)>112 or math.abs(pos.y-v.at.y)>112) then v.at=nil end
  local moved=not v.pos or math.abs(pos.x-v.pos.x)>=8 or math.abs(pos.y-v.pos.y)>=8
  if not immediate and v.alt==alt and v.selected==selected and v.rev==t.revision
     and (not moved or not (v.held or next(t.ghosts))) then return end
  v.rev,v.alt,v.selected,v.pos=t.revision,alt,selected,pos
  local team=p.force.index
  if not (v.held or v.goal or (alt and (selected or next(t.ghosts) or t.hidden[team]))) then
    if v.art then view.clear(p,v) end
    return
  end
  local rows,covered=M.query(p.surface,p.force)
  if next(covered) or t.hidden[team] then
    -- One physical ALT caption must not obscure the corresponding planned
    -- caption. The original handles belong to this force, never to a cursor.
    for id,c in pairs(storage.vitrea_optics.sources) do
      if c.surface==p.surface.index and c.entity.valid and c.entity.force==p.force then
        for _,r in ipairs(c.plans or {}) do
          if r.label and r.label.valid then r.label.visible=not covered[id] end
        end
      end
    end
    t.hidden[team]=next(covered) and true or nil
  end
  local plan=v.goal and M.measure(p.surface,p.force,v.goal,v.held)
  if v.goal and not plan then
    p.create_local_flying_text{text={"vitrea-planner.none"},position=v.goal}
    v.goal=nil
  end
  view.draw(p,v,rows,plan,selected)
end
M.refresh=refresh

local function remember(e)
  local t=scene(e.surface)
  local id=script.register_on_object_destroyed(e)
  local old=state().registry[id]
  if old and old~=t and old.ghosts[id] then old.ghosts[id]=nil dirty(old) end
  t.ghosts[id]=e
  state().registry[id]=t
  dirty(t)
end
-- The live bridge scan also finds non-optical ghosts over its span.
-- Track only those obstructions, using the same cleanup as optical ghosts.
M.remember=remember
local function changed(ev)
  local e=ev.destination or ev.ghost or ev.entity
  if not (e and e.valid) then return end
  if network.member[P.kind(e)] then
    if e.name=="entity-ghost" then remember(e) else dirty(scene(e.surface)) end
    local v=ev.player_index and state().views[ev.player_index]
    if v and v.held then v.at=e.position end
  else
    M.obstacle_changed(e.surface.index)
  end
end
for _,id in ipairs{V.on_built_entity,V.on_robot_built_entity,V.on_space_platform_built_entity,
  V.script_raised_built,V.script_raised_revive,V.script_raised_teleported,V.on_entity_cloned,
  V.on_player_rotated_entity,V.on_player_flipped_entity,V.on_entity_settings_pasted,
  V.on_player_mined_entity,V.on_robot_mined_entity,V.on_space_platform_mined_entity,
  V.script_raised_destroy,V.on_entity_died,V.on_post_entity_died,V.on_marked_for_deconstruction,
  V.on_cancelled_deconstruction} do M.events[id]=changed end
local function forget(id)
  local t=state().registry[id]
  if t then
    t.ghosts[id],state().registry[id]=nil,nil
    if not next(t.ghosts) then t.memo,t.devices={},{} end
    dirty(t)
  end
end
M.events[V.on_object_destroyed]=function(ev) forget(ev.registration_number) end
-- Keep an upgrade order alongside ghosts until the robot replaces the
-- real entity or the player cancels it. Quality alone has no optical cost.
M.events[V.on_marked_for_upgrade]=function(ev)
  local e=ev.entity
  if e and e.valid and grades.by_name[e.name] then
    if ev.target and ev.target.name~=e.name then remember(e)
    else forget(script.register_on_object_destroyed(e)) end
  end
end
M.events[V.on_cancelled_upgrade]=function(ev)
  local e=ev.entity
  if e and e.valid and grades.by_name[e.name] then forget(script.register_on_object_destroyed(e)) end
end
M.events[V.on_pre_ghost_upgraded]=changed
local function leave(ev) clear(ev.player_index) end
for _,id in ipairs{V.on_player_changed_surface,V.on_player_changed_force,V.on_player_controller_changed,
  V.on_player_left_game,V.on_pre_player_removed,V.on_player_died,V.on_player_joined_game} do
  M.events[id]=leave
end
local function cursor(ev)
  local p=game.get_player(ev.player_index)
  if p and p.connected then
    local v=observe(p)
    local item=holding(p)
    if v.held~=item and not (grades.by_name[v.held] and grades.by_name[item]) then v.at,v.goal=nil,nil end
    v.held=item
    refresh(p,true)
  end
end
M.events[V.on_player_cursor_stack_changed]=cursor
local function changed_view(ev)
  local p=game.get_player(ev.player_index)
  if p and p.connected then refresh(p,true) end
end
for _,id in ipairs{V.on_player_toggled_alt_mode,V.on_player_display_scale_changed,
  V.on_player_display_resolution_changed} do M.events[id]=changed_view end
M.events["vitrea-plan-light"]=function(ev)
  local p=game.get_player(ev.player_index)
  if not (p and p.valid and ev.cursor_position) then return end
  local v=observe(p)
  scene(p.surface)
  if v.goal then v.goal=nil else v.goal=ev.cursor_position end
  refresh(p,true)
end
local function reset(ev)
  local t=state().maps[ev.surface_index]
  if not t then return end
  for id in pairs(t.ghosts) do state().registry[id]=nil end
  state().maps[ev.surface_index]=nil
  for i,v in pairs(state().views) do
    if not v.surface.valid or v.surface.index==ev.surface_index then clear(i) end
  end
end
M.events[V.on_pre_surface_deleted]=reset
M.events[V.on_pre_surface_cleared]=reset
function M.invalidate()
  for _,t in pairs(state().maps) do t.memo={} dirty(t) end
end
M.events[V.on_forces_merged]=M.invalidate
local function research(ev)
  if ev.research.name=="vitrea-converter-efficiency" then
    for _,t in pairs(state().maps) do dirty(t) end
  end
end
M.events[V.on_research_finished]=research
M.events[V.on_research_reversed]=research
-- Upgrading a pre-planner save can raise events synchronously from earlier
-- modules (e.g. a legacy recipe spills items marked for deconstruction).
-- init scans the resulting world, so no partial event state is needed.
for id,handler in pairs(M.events) do
  M.events[id]=function(ev)
    if state() then handler(ev) end
  end
end
function M.init()
  local old=state()
  if old then for index in pairs(old.views) do clear(index) end end
  storage.vitrea_light_planner={views={},maps={},registry={}}
  for _,surface in pairs(game.surfaces) do
    for _,e in ipairs(surface.find_entities_filtered{type="entity-ghost",ghost_name=network.names}) do
      remember(e)
    end
    for _,e in ipairs(surface.find_entities_filtered{to_be_upgraded=true,name=network.names}) do
      if grades.by_name[e.name] then remember(e) end
    end
  end
end
function M.tick(ev)
  if ev.tick%6~=0 or not state() then return end
  for _,p in pairs(game.connected_players) do
    controls(state().maps[p.surface.index],ev.tick)
    refresh(p,false)
  end
end
return M
