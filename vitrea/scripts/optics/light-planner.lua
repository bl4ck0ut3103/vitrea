local refresh_ticks=require("shared.config.interface").planner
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
  P.bind(N,switch,R.contains)
end
local function state() return storage.vitrea_light_planner end
local function scene(surface)
  local maps=state().maps
  local t=maps[surface.index]
  if not t then
    t={ghosts={},bridges={},revision=0,by_force={},memo={},devices={}}
    maps[surface.index]=t
  end
  t.bridges=t.bridges or {}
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
-- An active ruler can cross empty land with no optical entities or
-- ghosts. Invalidate only the affected players, not the solver's cache.
local function obstacle(index,e)
  for _,v in pairs(state().views) do
    if v.goal and v.surface.valid and v.surface.index==index then
      local r,b=v.bounds,e and e.bounding_box
      if not r or not b or (b.left_top.x<=r.x2 and b.right_bottom.x>=r.x1
        and b.left_top.y<=r.y2 and b.right_bottom.y>=r.y1) then v.rev=nil end
    end
  end
end
function M.obstacle_changed(index,e)
  local t=state() and state().maps[index]
  if not t then return end
  if next(t.ghosts) and (not e or not t.bridges or next(t.bridges) or P.over_span(e)) then dirty(t) end
  obstacle(index,e)
end

function M.update(c,root)
  c.plans=R.collect(c,root,false)
  c.plan_version=(c.plan_version or 0)+1
  if state() then dirty(scene(c.entity.surface)) end
end

local function same_stage(a,b)
  return a==b or (a and b and a.strength==b.strength and a.output==b.output and a.input==b.input
    and a.input_side==b.input_side and a.output_count==b.output_count and a.output_mask==b.output_mask)
end
-- Moving a loss from one splitter to the next can leave every terminal
-- unchanged. Compare each shared path once, including its local readouts.
local function same_forks(a,b,seen)
  while a~=b do
    if not a or not b then return false end
    if seen[a]==b then return true end
    local x,y=a.fork,b.fork
    if x~=y and (not x or not y or x.splitter~=y.splitter or x.guide_fork~=y.guide_fork
      or x.split_purity~=y.split_purity or x.split_share~=y.split_share
      or x.power~=y.power or x.nm~=y.nm or P.key(x.mark)~=P.key(y.mark)
      or x.input_side~=y.input_side or x.output_count~=y.output_count
      or x.output_mask~=y.output_mask) then return false end
    seen[a]=b
    a,b=a.parent,b.parent
  end
  return true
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
    covered=P.trace(surface,force,ghosts,cells,function(c,root,_,saved,forced)
      local planned=saved or R.collect(c,root,true)
      local same=not forced and c.plans and #c.plans==#planned
      if same then
        local seen={}
        for i,r in ipairs(planned) do
          local old=c.plans[i]
          if (cells and R.contains(r,-1)) or old.machine~=r.machine or old.direction~=r.direction or old.reason~=r.reason
            or old.power~=r.power or old.step~=r.step or old.split_share~=r.split_share
            or old.branch~=r.branch or old.vacant~=r.vacant
            or old.blocked_span~=r.blocked_span
            or (r.reason=="obstruction" and (P.key(old.mark)~=P.key(r.mark)
              or old.stop_kind~=r.stop_kind or old.stop_name~=r.stop_name or old.stop_far~=r.stop_far))
            or old.cost~=r.cost or old.span_cost~=r.span_cost or not same_stage(old.converter,r.converter)
            or not same_stage(old.amplifier,r.amplifier)
            or old.dist~=r.dist or old.nm~=r.nm or P.key(old.p)~=P.key(r.p)
            or not same_forks(old.path,r.path,seen) then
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
    if not covered[id] and c.surface==surface.index and c.linked and c.entity.valid
      and c.entity.force==force and not c.entity.to_be_deconstructed() then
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
  -- Alt and cursor events can precede on_object_destroyed in the same
  -- tick. Never hand a dead source or receiver to the ruler or the UI.
  if cached then
    for _,r in ipairs(cached.rows) do
      if not r.source.valid or r.machine and not r.machine.valid then
        t.memo[force.index]={}
        cached=nil
        break
      end
    end
  end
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
function M.measure(surface,force,position,held,start)
  local rows=M.query(surface,force)
  return ruler.plan(surface,force,rows,scene(surface).ghosts,position,collect,held,start)
end

local function blueprint(bp)
  if bp.is_blueprint_setup() then
    local member
    for _,e in ipairs(bp.get_blueprint_entities() or {}) do
      if P.line_grade(e.name) then return e.name end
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
-- Cached ruler anchors used to share one branch ID across two exits.
-- Clear only player-local views when the optical index changes format.
function M.reset_windows()
  local t=state()
  if t then for index in pairs(t.views) do clear(index) end end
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
local function release(v)
  v.goal,v.anchor,v.bounds,v.stops=nil,nil,nil,nil
end
-- Keep a chosen branch through cursor changes and partial construction.
-- The source position also survives a construction robot reviving its ghost.
local function anchor(r)
  return {source=P.key(r.source.position),tile=P.key(r.mark),branch=r.branch}
end
local function anchored(rows,a)
  for _,r in ipairs(rows) do
    if r.reason=="open" and r.source.valid and P.key(r.source.position)==a.source
      and r.branch==a.branch then return r end
  end
end
local function origins(p,v,rows,point)
  return ruler.branches(p.surface,p.force,rows,scene(p.surface).ghosts,point,collect,v.held)
end
local function measurement(p,v,rows,choices)
  if v.goal and v.anchor and v.anchor.at then
    local done=ruler.completed(p.surface,p.force,rows,scene(p.surface).ghosts,v.goal,collect,v.anchor)
    if done then v.stops=nil return done end
  end
  local start=v.anchor and anchored(rows,v.anchor)
  if not start and v.anchor and v.anchor.guide then
    choices=choices or origins(p,v,rows,v.anchor.guide)
    if choices then
      if not v.goal then
        local pin=choices[1]
        pin.mark=pin.p
        return nil,pin
      end
      start={choices=choices}
    end
  end
  if v.anchor and not start then release(v) return end
  if not v.goal then
    if start then v.anchor=anchor(start) end
    return nil,start
  end
  local plan=M.measure(p.surface,p.force,v.goal,v.held,start)
  if not plan then
    p.create_local_flying_text{text={"vitrea-planner.none"},position=v.goal}
    release(v)
    return
  end
  v.anchor=anchor(plan.start)
  v.anchor.at=plan.start.mark
  if plan.existing or (start and start.choices and plan.start.vacant) then
    v.anchor.guide=plan.start.p
    v.anchor.tile=P.key(plan.start.p)
    if plan.existing then v.anchor.at=plan.start.p end
  end
  local a,b=plan.start.mark,plan.goal
  v.bounds={x1=math.min(a.x,b.x)-1,y1=math.min(a.y,b.y)-1,
    x2=math.max(a.x,b.x)+1,y2=math.max(a.y,b.y)+1}
  v.stops=nil
  -- Cancelling a wall ghost can also reopen the shorter of two routes.
  for _,at in pairs(plan.stops) do
    for _,e in pairs(p.surface.find_entities_filtered{position=at,type="entity-ghost"}) do
      v.stops=v.stops or {}
      v.stops[script.register_on_object_destroyed(e)]=true
    end
  end
  return plan
end
local function refresh(p,immediate,choices)
  local index=p.index
  local v=state().views[index]
  if v and (v.surface~=p.surface or v.force~=p.force) then clear(index) v=nil end
  local selected=p.selected
  if not (selected and selected.valid and selected.force==p.force and network.member[P.kind(selected)]) then
    selected=nil
  end
  local t=state().maps[p.surface.index] or (selected and scene(p.surface))
  if not t then
    if v then clear(index) end
    return
  end
  v=v or observe(p)
  local alt=p.game_view_settings.show_entity_info
  local pos=p.position
  if v.at and (math.abs(pos.x-v.at.x)>24 or math.abs(pos.y-v.at.y)>24) then v.at=nil end
  local delta=v.held and 2 or 8
  local moved=not v.pos or math.abs(pos.x-v.pos.x)>=delta or math.abs(pos.y-v.pos.y)>=delta
  if not immediate and v.alt==alt and v.selected==selected and v.rev==t.revision
     and (not moved or not (v.held or alt)) then return end
  v.rev,v.alt,v.selected,v.pos=t.revision,alt,selected,pos
  if not (v.held or v.goal or v.anchor or alt) then
    if v.art then view.clear(p,v) end
    return
  end
  local rows,covered=M.query(p.surface,p.force)
  local plan,pinned=measurement(p,v,rows,choices)
  view.draw(p,v,rows,plan,selected,pinned,covered)
end
M.refresh=refresh

local function remember(e,only_new)
  local t=scene(e.surface)
  local id=script.register_on_object_destroyed(e)
  local old=state().registry[id]
  if only_new and old==t and t.ghosts[id]==e then return end
  if old and old~=t and old.ghosts[id] then
    old.ghosts[id],old.bridges[id]=nil,nil
    dirty(old)
  end
  t.ghosts[id]=e
  t.bridges[id]=P.kind(e)=="vitrea-light-bridge" or nil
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
    M.obstacle_changed(e.surface.index,e)
  end
end
for _,id in ipairs{V.on_built_entity,V.on_robot_built_entity,V.on_space_platform_built_entity,
  V.script_raised_built,V.script_raised_revive,V.script_raised_teleported,V.on_entity_cloned,
  V.on_player_rotated_entity,V.on_player_flipped_entity,V.on_entity_settings_pasted,
  V.on_player_mined_entity,V.on_robot_mined_entity,V.on_space_platform_mined_entity,
  V.script_raised_destroy,V.on_entity_died,V.on_post_entity_died} do M.events[id]=changed end
local function forget(id)
  local t=state().registry[id]
  if t then
    t.ghosts[id],state().registry[id]=nil,nil
    if t.bridges then t.bridges[id]=nil end
    if not next(t.ghosts) then t.memo,t.devices={},{} end
    dirty(t)
  end
end
M.events[V.on_object_destroyed]=function(ev)
  forget(ev.registration_number)
  for _,v in pairs(state().views) do
    if v.stops and v.stops[ev.registration_number] then v.rev=nil end
  end
end
M.events[V.on_marked_for_deconstruction]=function(ev)
  local e=ev.entity
  if e and e.valid and e.name~="entity-ghost" and (network.member[e.name] or P.over_span(e)) then remember(e)
  else changed(ev) end
end
M.events[V.on_cancelled_deconstruction]=function(ev)
  local e=ev.entity
  if e and e.valid and e.name~="entity-ghost" and (network.member[e.name] or P.over_span(e))
    and not e.to_be_upgraded() then forget(script.register_on_object_destroyed(e)) end
  changed(ev)
end
for _,id in ipairs{V.on_player_built_tile,V.on_robot_built_tile,V.on_player_mined_tile,
  V.on_robot_mined_tile,V.script_raised_set_tiles} do
  M.events[id]=function(ev) if ev.surface_index then obstacle(ev.surface_index) end end
end
-- Keep an upgrade order alongside ghosts until the robot replaces the
-- real entity or the player cancels it. Quality alone has no optical cost.
M.events[V.on_marked_for_upgrade]=function(ev)
  local e=ev.entity
  if e and e.valid and grades.by_name[e.name] then
    if e.to_be_deconstructed() or ev.target and ev.target.name~=e.name then remember(e)
    else forget(script.register_on_object_destroyed(e)) end
  end
end
M.events[V.on_cancelled_upgrade]=function(ev)
  local e=ev.entity
  if e and e.valid and grades.by_name[e.name] and not e.to_be_deconstructed() then
    forget(script.register_on_object_destroyed(e))
  end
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
    if v.held~=item and not (P.line_grade(v.held) and P.line_grade(item)) then
      v.at=nil
      if v.held or not P.line_grade(item) then release(v) end
    end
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
  v.held=holding(p)
  local tile=P.key(ev.cursor_position)
  local choices
  if v.goal or v.anchor and v.anchor.tile==tile then release(v)
  elseif v.anchor then v.goal=ev.cursor_position
  else
    local rows=M.query(p.surface,p.force)
    for _,r in ipairs(rows) do
      if r.reason=="open" and r.source.valid and P.key(r.mark)==tile
         and ruler.available(p.surface,p.force,r,v.held) then v.anchor=anchor(r) break end
    end
    if not v.anchor then
      choices=origins(p,v,rows,ev.cursor_position)
      if choices then v.anchor={guide=choices[1].p,tile=tile}
      else v.goal=ev.cursor_position end
    end
  end
  refresh(p,true,choices)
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
  M.reset_windows()
  storage.vitrea_light_planner={views={},maps={},registry={},local_labels=true}
  for _,surface in pairs(game.surfaces) do
    for _,e in ipairs(surface.find_entities_filtered{type="entity-ghost",ghost_name=network.names}) do
      remember(e)
    end
    for _,e in ipairs(surface.find_entities_filtered{to_be_upgraded=true,name=network.names}) do
      if grades.by_name[e.name] then remember(e) end
    end
    for _,e in ipairs(surface.find_entities_filtered{to_be_deconstructed=true,name=network.names}) do
      remember(e)
    end
  end
end
function M.tick(ev)
  if not state() then return end
  if not state().local_labels then M.init() end
  if ev.tick%refresh_ticks~=0 then return end
  for _,p in pairs(game.connected_players) do
    controls(state().maps[p.surface.index],ev.tick)
    refresh(p,false)
  end
end
return M
