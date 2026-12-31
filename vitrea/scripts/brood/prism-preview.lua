-- Personal range graphics. The engine moves and snaps the build-cursor
-- target. No cursor-position requests, polling or world entities are needed.
local M={}
local seconds=require("shared.config.combat").seconds
local gun="vitrea-prism-turret"
local V=defines.events
local function aim(p)
  local item=p.cursor_stack
  if item and item.valid_for_read then
    if item.name==gun then return item.quality end
    return
  end
  local ghost=p.cursor_ghost
  if ghost and ghost.name.name==gun then return ghost.quality end
end
local function selected(p)
  local e=p.selected
  if e and e.valid and (e.name==gun or (e.type=="entity-ghost" and e.ghost_name==gun)) then return e end
end
local function remove(index)
  local rows=storage.vitrea_prism_views
  local row=rows and rows[index]
  if not row then return end
  for _,o in ipairs(row.parts) do if o.valid then o.destroy() end end
  rows[index]=nil
end
function M.show(s,player,quality,e,radius,duration)
  local range=prototypes.entity[gun].turret_range*quality.range_multiplier
  local mode=e and "game" or "build-cursor"
  local users=player and {player} or nil
  local row={range=range,radius=radius,duration=duration,entity=e,parts={}}
  -- The small circle is an example impact ahead of the turret. It must
  -- never imply there is a permanent area stun around the building.
  local function at(distance)
    if not e then return {type="build-cursor",offset={0,-distance}} end
    local angle=e.direction*math.pi/8
    return {entity=e,offset={distance*math.sin(angle),-distance*math.cos(angle)}}
  end
  local function add(o) row.parts[#row.parts+1]=o end
  local function ring(where,r,color,width)
    add(rendering.draw_circle{surface=s,players=users,target=where,render_mode=mode,
      radius=r,width=width,color=color,filled=not width,draw_on_ground=false})
  end
  ring(at(0),range,{.08,.75,.93,.95},2.75)
  local impact=at(radius+2)
  ring(impact,radius,{.075,.055,.012,.09})
  ring(impact,radius,{1,.72,.23,.95},1.7)
  ring(impact,.11,{1,.78,.26,1})
  local value=tostring(math.floor(range*10+.5)*.1)
  local title=at(radius+2)
  -- The engine rotates build-cursor offsets in both axes. Preserve a
  -- vertical gap above or below the centre dot for every cardinal turn.
  if not e then title.offset[1]=.55 end
  title.offset[2]=title.offset[2]-.55
  add(rendering.draw_text{surface=s,players=users,target=title,render_mode=mode,
    text={"vitrea-prism-preview.label",value,radius,seconds(duration)},
    font="default-bold",scale=.85,color={1,.95,.8,1},alignment="center",vertical_alignment="middle"})
  return row
end
local function refresh(p,settings)
  local q=aim(p)
  local e=not q and selected(p) or nil
  local index=p.index
  remove(index)
  if not q and not e then return end
  local rows=storage.vitrea_prism_views or {}
  storage.vitrea_prism_views=rows
  rows[index]=M.show(p.surface,p,q or e.quality,e,settings(e and e.force or p.force))
end
function M.init(settings)
  for index in pairs(storage.vitrea_prism_views or {}) do remove(index) end
  storage.vitrea_prism_views={}
  for _,p in pairs(game.connected_players) do refresh(p,settings) end
end
function M.register(events,settings)
  local function update(ev)
    local p=game.get_player(ev.player_index)
    if p then refresh(p,settings) end
  end
  for _,id in ipairs{V.on_player_cursor_stack_changed,V.on_player_changed_surface,V.on_player_changed_force,
    V.on_player_controller_changed,V.on_player_joined_game,V.on_player_respawned} do events[id]=update end
  events[V.on_selected_entity_changed]=function(ev)
    local row=storage.vitrea_prism_views and storage.vitrea_prism_views[ev.player_index]
    if row and not row.entity then return end
    local p=game.get_player(ev.player_index)
    if p and (row or selected(p)) then refresh(p,settings) end
  end
  for _,id in ipairs{V.on_player_left_game,V.on_pre_player_removed,V.on_player_died} do
    events[id]=function(ev) remove(ev.player_index) end
  end
  local function research(ev)
    if ev.research and not ev.research.name:find("vitrea%-prism%-turret%-blind") then return end
    for _,p in pairs(game.connected_players) do
      if storage.vitrea_prism_views and storage.vitrea_prism_views[p.index] then refresh(p,settings) end
    end
  end
  events[V.on_research_finished],events[V.on_research_reversed],events[V.on_forces_merged]=research,research,research
end
return M
