-- The native drill targets a private hopper. A single tile of matching
-- belt extends under the machine. Only this first tile is ever scripted.
local M={}
local drill,hopper="vitrea-crystal-excavator","vitrea-excavator-buffer"
local cv="vitrea-excavator-"
local destinations={"transport-belt","underground-belt","splitter","loader","loader-1x1",
                    "linked-belt","container","logistic-container","infinity-container"}
local destination_type={}
for _,name in ipairs(destinations) do destination_type[name]=true end
local offset={[0]={0,-1},[4]={1,0},[8]={0,1},[12]={-1,0}}
local function tile(e,n)
  local d,p=offset[e.direction],e.position
  return {x=p.x+d[1]*n,y=p.y+d[2]*n}
end
local function put(entity,stack,inventory)
  local count=inventory and inventory.valid and inventory.insert(stack) or 0
  if count<stack.count then
    entity.surface.spill_item_stack{position=entity.position,allow_belts=false,drop_full_stack=true,
      stack={name=stack.name,quality=stack.quality,count=stack.count-count}}
  end
end
local function recover(b,recipient)
  for i=1,2 do
    local line=b.get_transport_line(i)
    for _,stack in ipairs(line.get_contents()) do put(b,stack,recipient) end
    line.clear()
  end
  b.destroy()
end
local function disconnect(r)
  if r.belt and r.belt.valid then recover(r.belt,r.inventory) end
  r.belt,r.target,r.dest,r.lanes,r.interval,r.next_feed=nil,nil,nil,nil,nil,nil
end
function M.remove(r,recipient)
  if r.belt and r.belt.valid then recover(r.belt,recipient) end
  if r.buffer and r.buffer.valid then
    for _,stack in ipairs(r.inventory.get_contents()) do put(r.buffer,stack,recipient) end
    r.buffer.destroy()
  end
end
function M.helper(e)
  return e.name==hopper or e.type=="transport-belt" and e.name:sub(1,#cv)==cv
end
function M.copy(from,to)
  if from and from.inventory and from.inventory.valid then
    for _,stack in ipairs(from.inventory.get_contents()) do put(to.buffer,stack,to.inventory) end
  end
end
local function create(e,name,p)
  local h=e.surface.create_entity{name=name,position=p,direction=e.direction,
    force=e.force,create_build_effect_smoke=false}
  h.destructible=false
  h.operable=false
  h.rotatable=false
  return h
end
function M.init(r,old)
  local e=r.machine
  r.lane=old and old.lane or 1
  if old and old.buffer and old.buffer.valid then
    r.buffer,r.belt=old.buffer,old.belt
    if r.buffer.surface~=e.surface or r.buffer.position.x~=e.position.x or r.buffer.position.y~=e.position.y then
      disconnect(old)
      r.buffer.teleport(e.position,e.surface)
    end
    r.buffer.force=e.force
  else
    r.buffer=create(e,hopper,e.position)
  end
  r.inventory=r.buffer.get_inventory(defines.inventory.chest)
  e.drop_target=r.buffer
end
local function equivalent(target)
  local speed=target.prototype.belt_speed
  for _,prefix in ipairs{"","fast-","express-","turbo-"} do
    local name=cv..prefix.."transport-belt"
    local prototype=prototypes.entity[name]
    if prototype and prototype.belt_speed>=speed then return name end
  end
  return cv.."turbo-transport-belt"
end
local function connect(r)
  local e=r.machine
  local target=e.surface.find_entities_filtered{position=tile(e,4),type=destinations,force=e.force,limit=1}[1]
  if target and target.type:find("container") and target.get_inventory(defines.inventory.chest) then
    if r.belt then disconnect(r) end
    r.dest=target.get_inventory(defines.inventory.chest)
  elseif target and target.direction~=(e.direction+8)%16 then
    local name=equivalent(target)
    if r.belt and (not r.belt.valid or r.belt.direction~=e.direction or r.belt.name~=name) then disconnect(r) end
    local b=r.belt or create(e,name,tile(e,3))
    r.belt=b
    if b.belt_neighbours.outputs[1]~=target then disconnect(r) return end
    r.lanes={b.get_transport_line(1),b.get_transport_line(2)}
    r.interval=math.max(1,math.floor(.25/b.prototype.belt_speed))
  else
    disconnect(r)
    return
  end
  r.target,r.bearing=target,target.direction
end
function M.orient(r)
  if r.out_direction and r.out_direction~=r.machine.direction then disconnect(r) end
  r.out_direction=r.machine.direction
  r.machine.drop_target=r.buffer
  connect(r)
end
-- Build, rotate and remove the extension in the same event as its destination.
-- Limit the query to nearby rigs and allow either tile of a splitter.
function M.changed(e,removing)
  local rigs=storage.vitrea_excavators
  if not (rigs and next(rigs) and destination_type[e.type]) or M.helper(e) then return end
  local box=e.bounding_box
  local lo,hi=box.left_top,box.right_bottom
  for _,machine in ipairs(e.surface.find_entities_filtered{
      name=drill,force=e.force,area={{lo.x-4,lo.y-4},{hi.x+4,hi.y+4}}}) do
    local port=tile(machine,4)
    if port.x>=lo.x and port.x<=hi.x and port.y>=lo.y and port.y<=hi.y then
      local r=rigs[script.register_on_object_destroyed(machine)]
      if r and r.buffer and r.buffer.valid then
        if removing then
          if r.target==e then disconnect(r) end
        else
          if r.target and r.target~=e then disconnect(r) end
          M.orient(r)
        end
      end
    end
  end
end
-- Complete stacks are selected by (item, quality) across all slots. A
-- short remainder is never merged with another quality or forced out.
local function feed(r,tick)
  local height=1+r.machine.force.belt_stack_size_bonus
  local items
  for _=1,2 do
    local lane=r.lane
    if not r.lanes[lane].can_insert_at_back() then
      lane=3-lane
      if not r.lanes[lane].can_insert_at_back() then return end
    end
    items=items or r.inventory.get_contents()
    local choice
    for i=1,#items do
      local index=((r.cursor or 0)+i-1)%#items+1
      if items[index].count>=height then choice=items[index] r.cursor=index break end
    end
    if not choice then return end
    local stack={name=choice.name,quality=choice.quality,count=height}
    if not r.lanes[lane].insert_at_back(stack,height) then return end
    r.inventory.remove(stack)
    choice.count=choice.count-height
    r.lane=3-lane
    if r.interval>1 and not r.lanes[r.lane].can_insert_at_back() then
      r.next_feed=tick+r.interval
      return
    end
  end
end
function M.tick(r,tick,id)
  if not r.buffer.valid then M.init(r) end
  local t=r.target
  if t and (not t.valid or t.direction~=r.bearing or (r.belt and not r.belt.valid)) then
    disconnect(r)
    connect(r)
  elseif not t and (tick+id)%12==0 then connect(r) end
  if not r.target or r.inventory.is_empty() then return end
  if r.dest then
    -- Preserve the pre-0.5 chest layouts, independent of belt research.
    for _,stack in ipairs(r.inventory.get_contents()) do
      local n=r.dest.insert(stack)
      if n>0 then stack.count=n r.inventory.remove(stack) end
    end
  elseif tick>=(r.next_feed or 0) then feed(r,tick) end
end

local panel="vitrea_excavator_buffer"
local forecast=require("scripts.mining.mill-forecast")
local labels={"stock","live","bit","reserve","autonomy","depletion"}
local function display_time(seconds)
  local d=math.floor(seconds/86400)
  return (d>0 and d.."d " or "")..string.format("%02d:%02d:%02d",
    math.floor(seconds/3600)%24,math.floor(seconds/60)%60,seconds%60)
end
local function pretty(amount)
  local value=tostring(amount)
  return (value:reverse():gsub("(%d%d%d)","%1 "):reverse():gsub("^ ",""))
end
local function lookup(e)
  if e and type(e)~="number" and e.valid and e.object_name=="LuaEntity" and e.name==drill then
    return storage.vitrea_excavators[script.register_on_object_destroyed(e)]
  end
end
local function draw(p,r)
  local window=p.gui.relative[panel]
  local inv=r.inventory
  for i,button in ipairs(window.grid.children) do
    local stack=inv[i]
    if stack.valid_for_read then
      button.sprite="item/"..stack.name
      button.quality=stack.quality
      button.number=stack.count
      button.tooltip={"vitrea-buffer.take",stack.prototype.localised_name,stack.quality.localised_name,stack.count}
      button.enabled=true
    else
      button.sprite=nil
      button.number=nil
      button.quality=nil
      button.tooltip=nil
      button.enabled=false
    end
  end
  window.info.caption={"vitrea-buffer.mode",1+r.machine.force.belt_stack_size_bonus}
  local reading=forecast.read(r)
  window.rate.caption={"vitrea-buffer.rate",string.format("%.2f",reading.rated)}
  window.bonus.caption={"vitrea-buffer.bonus",string.format("%.1f",reading.productivity)}
  local t=window.telemetry
  t.stock.caption={"vitrea-forecast.stock-value",pretty(reading.stock),string.format("%.1f",reading.drain)}
  t.live.caption={"vitrea-forecast.live-value",string.format("%.2f",reading.rate),string.format("%.2f",reading.mean)}
  t.live.style.font_color=reading.active==1 and {r=.64,g=.91,b=.58} or {r=1,g=.76,b=.42}
  t.bit.caption=reading.bit_grade and {"vitrea-forecast.bit-value",reading.bit_grade.localised_name,reading.condition}
    or {"vitrea-forecast.empty"}
  t.reserve.caption=reading.reserve_grade and {"vitrea-forecast.reserve-value",reading.reserve_grade.localised_name,reading.reserve}
    or {"vitrea-forecast.none"}
  t.autonomy.caption=display_time(reading.autonomy)
  t.depletion.caption=reading.stock>0 and display_time(reading.depletion) or {"vitrea-forecast.depleted"}
end
local function close(p)
  local frame=p.gui.relative[panel]
  if frame then frame.destroy() end
  storage.vitrea_excavator_viewers[p.index]=nil
end
local function open(p,r)
  close(p)
  local frame=p.gui.relative.add{type="frame",name=panel,direction="vertical",
    caption={"vitrea-buffer.title"},anchor={gui=defines.relative_gui_type.mining_drill_gui,
      position=defines.relative_gui_position.right,name=drill}}
  local grid=frame.add{type="table",name="grid",column_count=8,style="slot_table"}
  for i=1,48 do grid.add{type="sprite-button",style="slot_button",tags={vitrea_hopper_slot=i}} end
  frame.add{type="label",name="info"}
  frame.add{type="label",name="rate",tooltip={"vitrea-buffer.rate-help"}}
  frame.add{type="label",name="bonus",tooltip={"vitrea-buffer.rate-help"}}
  frame.add{type="line"}
  local t=frame.add{type="table",column_count=2,name="telemetry"}
  t.style.horizontal_spacing=12
  t.style.vertical_spacing=0
  for _,name in ipairs(labels) do
    local help={"vitrea-forecast."..name.."-help"}
    t.add{type="label",caption={"vitrea-forecast."..name},tooltip=help,style="semibold_label"}
    t.add{type="label",name=name,tooltip=help}
  end
  storage.vitrea_excavator_viewers[p.index]=true
  draw(p,r)
end
function M.opened(ev)
  local r=lookup(ev.entity)
  if r then open(game.get_player(ev.player_index),r) end
end
function M.closed(ev)
  if storage.vitrea_excavator_viewers[ev.player_index] then close(game.get_player(ev.player_index)) end
end
function M.clicked(ev)
  if not (ev.element and ev.element.valid) then return end
  local index=ev.element.tags.vitrea_hopper_slot
  if not index then return end
  local p=game.get_player(ev.player_index)
  local r=lookup(p.opened)
  if not r or p.force~=r.machine.force or not p.can_reach_entity(r.machine) or p.controller_type==defines.controllers.remote then return end
  local stack=r.inventory[index]
  if not stack.valid_for_read or ev.element.sprite~="item/"..stack.name or ev.element.quality~=stack.quality then return end
  local count=ev.button==defines.mouse_button_type.right and math.ceil(stack.count/2) or stack.count
  local got=p.insert{name=stack.name,quality=stack.quality,count=count}
  if got>0 then stack.count=stack.count-got end
  draw(p,r)
end
function M.refresh(tick)
  if tick%12~=0 then return end
  for index in pairs(storage.vitrea_excavator_viewers) do
    local p=game.get_player(index)
    if not p then storage.vitrea_excavator_viewers[index]=nil
    else
      local r=lookup(p.opened)
      if r and p.gui.relative[panel] then draw(p,r) else close(p) end
    end
  end
end
function M.reopen()
  storage.vitrea_excavator_viewers={}
  for _,p in pairs(game.players) do
    local r=lookup(p.opened)
    if r then open(p,r) else close(p) end
  end
end
return M
