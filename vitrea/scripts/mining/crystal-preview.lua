-- While aiming a Crown Mill, show the actual formation as a short
-- mineral core in the drill's open throat. Keep the tall sprite and
-- shadow for everyone else. Never touch resource selection or collision.
local planet=require("scripts.world.planet")
local M={}
local drill="vitrea-crystal-excavator"
local ores={"vitrea-prismatic-crystal","vitrea-carbonic-crystal","vitrea-sulfur-crystal"}
local function has_drill(bp)
  if bp.is_blueprint_setup() then
    for _,e in ipairs(bp.get_blueprint_entities() or {}) do
      if e.name==drill then return true end
    end
  end
  return false
end
local function aiming(p)
  local item=p.cursor_stack
  if item and item.valid_for_read then
    if item.name==drill then return true end
    while item.is_blueprint_book do
      local n=item.active_index
      local contents=item.get_inventory(defines.inventory.item_main)
      item=n and n>0 and contents and n<=#contents and contents[n]
      if not (item and item.valid_for_read) then return false end
    end
    return item.is_blueprint and has_drill(item)
  end
  local ghost=p.cursor_ghost
  if ghost then return ghost.name.name==drill end
  local record=p.cursor_record
  while record and record.type=="blueprint-book" do
    record=record.get_selected_record(p)
  end
  return record and record.type=="blueprint" and has_drill(record)
end

local function filter(r,views,id)
  if not (r and r.body and r.body.valid) then return end
  local normal,small={},{}
  for _,p in pairs(game.players) do
    local v=views[p.index]
    local list=v and v.near[id] and small or normal
    list[#list+1]=p
  end
  local restricted=#small>0
  for _,o in ipairs{r.body,r.shade,r.label,r.outline} do
    if o.valid then
      -- An empty player list means *everyone* to LuaRenderObject.
      o.visible=not restricted or #normal>0
      o.players=restricted and normal or {}
    end
  end
  if restricted then
    if not (r.compact and r.compact.valid) then
      local ore=r.body.target.entity
      local k=r.body.x_scale*.32
      r.compact=rendering.draw_sprite{sprite=r.body.sprite,target={entity=ore,offset={0,-.39}},
        surface=ore.surface,x_scale=k,y_scale=k,render_layer="ground-patch-higher",players=small}
    else r.compact.players=small end
  elseif r.compact then
    if r.compact.valid then r.compact.destroy() end
    r.compact=nil
  end
end
local function state() return storage.vitrea_deposits end
local function update(p,leaving)
  if not state() then return end
  local views=state().views or {}
  local old=views[p.index]
  local current
  if not leaving and planet.is_vitrea(p.surface) and aiming(p) then
    local point=p.position
    if old and old.surface==p.surface and math.abs(point.x-old.x)<12 and math.abs(point.y-old.y)<12 then return end
    -- Daybreak reflections are anchored to the tall tips. They live
    -- for 40 ticks and belong exclusively to their original observer.
    local facets=storage.vitrea_facets
    if facets and facets[p.index] then
      for _,fx in pairs(facets[p.index]) do if fx.valid then fx.destroy() end end
      facets[p.index]=nil
    end
    current={x=point.x,y=point.y,surface=p.surface,near={}}
    for _,e in pairs(p.surface.find_entities_filtered{position=point,radius=140,name=ores}) do
      current.near[script.register_on_object_destroyed(e)]=true
    end
  elseif not old then return end
  views[p.index]=current
  state().views=next(views) and views or nil
  if old then
    for id in pairs(old.near) do
      if not current or not current.near[id] then filter(state().rows[id],views,id) end
    end
  end
  if current then
    for id in pairs(current.near) do
      if not old or not old.near[id] then filter(state().rows[id],views,id) end
    end
  end
end
function M.show(e,r)
  local views=state().views
  if not views then return end
  local id=script.register_on_object_destroyed(e)
  local pos=e.position
  for _,v in pairs(views) do
    if v.surface==e.surface and (v.x-pos.x)^2+(v.y-pos.y)^2<=140^2 then v.near[id]=true end
  end
  filter(r,views,id)
end
function M.tick(ev)
  local views=state().views
  if views and ev.tick%6==0 then
    for index in pairs(views) do
      local p=game.get_player(index)
      local view=views[index]
      if p then
        local position=p.position
        if view.surface~=p.surface or math.abs(position.x-view.x)>=12 or math.abs(position.y-view.y)>=12 then
          update(p)
        end
      end
    end
  end
end
function M.restore()
  for _,p in pairs(game.players) do update(p,not p.connected) end
end
function M.register(events)
  local V=defines.events
  local function changed(ev) update(game.get_player(ev.player_index)) end
  local function leave(ev) update(game.get_player(ev.player_index),true) end
  events[V.on_player_cursor_stack_changed]=changed
  events[V.on_player_changed_surface]=changed
  events[V.on_player_controller_changed]=changed
  events[V.on_player_left_game]=leave
  events[V.on_pre_player_removed]=leave
  events[V.on_player_died]=leave
  local function roster()
    local views=state().views
    if views then
      for _,v in pairs(views) do
        for id in pairs(v.near) do filter(state().rows[id],views,id) end
      end
    end
  end
  events[V.on_player_joined_game]=function(ev)
    changed(ev)
    roster()
  end
  events[V.on_player_removed]=roster
end
return M
