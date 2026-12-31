-- Keep physically separate optical networks independent. Edges include all
-- ports and every possible span so a blocked bridge and a crossing always
-- share the same invalidation region. Only the routing code carries light.
local route=require("scripts.optics.light-network")
local readout=require("scripts.optics.light-readout")
local switch=require("scripts.optics.switch-ports")
local grades=require("shared.fibre-grades")
local grid=require("scripts.optics.light-grid")
local max_span=require("scripts.optics.light-budget").max_span
local I={names=route.names,member=route.member,snap=route.snap}
local check_receiver
function I.bind_receiver(check) check_receiver=check end
local stride,step=grid.stride,grid.steps
local neighbors={0,-1,stride,1,-stride}
local function cells(e)
  local k=grid.key(e.position)
  local name=grades.kind(e.name)
  if name==switch.name then
    local q=switch.ports(e)
    return {grid.key(q.input),grid.key(q.a),grid.key(q.b)}
  elseif name=="vitrea-spectrum-reactor" or name=="vitrea-light-boiler" or name=="vitrea-diamond-press" then
    local offset=step[(grid.direction(e)+1)%4]*(name=="vitrea-spectrum-reactor" and 3 or 2)
    return {k-offset,k+offset}
  elseif name=="vitrea-amplifying-splitter" then
    return {k-1,k+stride,k+1,k-stride}
  elseif name=="vitrea-wavelength-converter" then
    local offset=step[grid.direction(e)]*2
    return {k-offset,k+offset}
  elseif name=="vitrea-glassworks" then
    return {k-2,k+2*stride,k+2,k-2*stride}
  elseif name=="vitrea-light-collector" or name=="vitrea-light-bridge" then
    local offset=step[grid.direction(e)]
    if name=="vitrea-light-collector" then return {k+offset} end
    local keys={k}
    for i=1,max_span do keys[i+1]=k+i*offset end
    return keys
  end
  return {k}
end

function I.new()
  return {parts={},units={},at={},nodes={},watch={},changed={},dirty={},solve={},serial=0}
end

function I.clear(map)
  if map.art then route.clear(map) end -- pre-index saves
  for _,part in pairs(map.parts or {}) do route.clear(part) end
end

-- A removal can occur after our tick but before the engine advances a
-- batch. Use the actual, non-ghost paths until this component is rebuilt.
-- Collect them once even if a demolition order removes a whole line.
local function interrupt(part,id)
  local s=storage.vitrea_optics
  local paths=part.live_paths
  if not paths then
    paths={}
    part.live_paths=paths
    for member in pairs(part.members) do
      local c=s.sources[member]
      if c then
        for _,p in ipairs(c.plans or {}) do
          if (p.kind=="vitrea-glassworks" or p.kind=="vitrea-diamond-press") and not p.reason then
            paths[#paths+1]=p
          end
        end
      end
    end
  end
  for i=#paths,1,-1 do
    local p=paths[i]
    if readout.contains(p,id) then
      paths[i]=paths[#paths]
      paths[#paths]=nil
      local r=p.machine.valid and s.shops[p.machine.unit_number]
      if r then
        -- Remove only the lost port. A circuit can have changed recipes
        -- this tick, so qualify the spares against the live selection.
        for j,hit in ipairs(r.hits) do
          if hit.id==p.id and hit.dir==p.direction then
            table.remove(r.hits,j)
            r.changed=true
            -- Losing the fastest eligible input can change speed even
            -- when a spare keeps production running during this tick.
            check_receiver(r)
            break
          end
        end
      end
    end
  end
end

function I.forget(map,id)
  if not map.units then
    if map.members then map.members[id]=nil end
    return
  end
  local row=map.units[id]
  if not row then return end
  local part=row.part and map.parts[row.part]
  if part then
    interrupt(part,id)
    map.dirty[row.part]=true
  end
  for _,k in ipairs(row.keys) do
    local occupants=map.at[k]
    occupants[id]=nil
    if not next(occupants) then map.at[k]=nil end
  end
  map.changed[id]=nil
  map.units[id]=nil
end

function I.tile(map,x,y)
  local k=x*stride+y
  local idx=map.parts and map.watch[k]
  local part=idx and map.parts[idx]
  if not part then return end
  map.dirty[idx]=true
  -- A building can interrupt a running batch just like a removed tower.
  -- The footprint extends beyond the actual span. Test the occupied air
  -- tile with the same clearance rules as the solver, ignoring ghosts.
  for id in pairs(map.at[k] or {}) do
    local row=map.units[id]
    local n=row and row.part==idx and map.nodes[row.keys[1]]
    if n and n.kind=="vitrea-light-bridge" and n.coupled and not n.reason and n.e.valid then
      local distance=(k-row.keys[1])/step[n.dir]
      if distance>0 and distance<n.gap then
        if grid.span_blocked(n.e.surface,{x=x+.5,y=y+.5},map.nodes[k],false) then
          interrupt(part,id)
        end
        return
      end
    end
  end
end

function I.area(map,b,dx,dy)
  if not next(map.watch) then return end
  for x=math.floor(b.left_top.x+dx),math.floor(b.right_bottom.x+dx) do
    for y=math.floor(b.left_top.y+dy),math.floor(b.right_bottom.y+dy) do I.tile(map,x,y) end
  end
end

-- A chunk can also remove a glass crest or part of an obstruction without
-- raising an entity event. Only spans watching a deleted tile need a rescan.
function I.trim(map,positions)
  if not map.parts or not next(map.watch) then return end
  local chunks={}
  for _,p in ipairs(positions) do chunks[p.x*stride+p.y]=true end
  for key,idx in pairs(map.watch) do
    local x=math.floor((key+stride/2)/stride)
    local y=key-x*stride
    if chunks[math.floor(x/32)*stride+math.floor(y/32)] then map.dirty[idx]=true end
  end
end

-- The native registration is shared with the painter. The event carries
-- the unit number even after the LuaEntity itself becomes inaccessible.
local function track(e)
  local s=storage.vitrea_optics
  s.tracked=s.tracked or {}
  local reg=script.register_on_object_destroyed(e)
  s.tracked[reg]=e.surface.index
  return reg
end

function I.destroyed(s,ev)
  local reg=ev.registration_number
  local index=s.tracked and s.tracked[reg]
  if not index then return end
  s.tracked[reg]=nil
  local map=s.maps[index]
  if map then
    I.forget(map,ev.useful_id)
    local box=s.obstacles and s.obstacles[reg]
    if box then I.area(map,box,0,0) end
  end
  if s.obstacles then s.obstacles[reg]=nil end
  return index
end

function I.queue(map,e,remove)
  -- Earlier handlers may run before the first tick of an old map.
  if not map.units then return route.queue(map,e,remove) end
  -- The side of a machine facing away from its optical port can obstruct
  -- a span in a different network. Invalidate those spans on both build
  -- and removal without merging their signal graphs.
  if next(map.watch) and (not route.member[e.name] or e.name==switch.name or
      e.name=="vitrea-spectrum-reactor" or e.name=="vitrea-light-boiler" or e.name=="vitrea-diamond-press" or
      e.name=="vitrea-light-collector" or e.name=="vitrea-glassworks" or e.name=="vitrea-wavelength-converter" or e.name=="vitrea-amplifying-splitter") then
    I.area(map,e.bounding_box,0,0)
  end
  if route.member[e.name] then
    local id=e.unit_number
    I.forget(map,id)
    if remove then return end
    track(e)
    local row={e=e,keys=cells(e)}
    map.units[id]=row
    for _,k in ipairs(row.keys) do
      local occupants=map.at[k] or {}
      occupants[id]=true
      map.at[k]=occupants
    end
    map.changed[id]=true
  end
end

function I.power(map,id)
  local row=map.units and map.units[id]
  if row and row.part then map.solve[row.part]=true end
end

-- A script-only update does not call on_configuration_changed. Reindex
-- live members once, including old short bridge footprints and stale paths.
function I.reload(map)
  I.clear(map)
  local fresh=I.new()
  for _,e in pairs(map.members or {}) do
    if e.valid then I.queue(fresh,e,false) end
  end
  for _,row in pairs(map.units or {}) do
    if row.e.valid then I.queue(fresh,row.e,false) end
  end
  return fresh
end

local function adjacent(map,row,visit)
  for _,k in ipairs(row.keys) do
    for _,d in ipairs(neighbors) do
      local occupants=map.at[k+d]
      if occupants then
        for id in pairs(occupants) do visit(id,map.units[id]) end
      end
    end
  end
end

local function rebuild(map)
  -- Additions can merge formerly independent networks. Deletions can split
  -- a network into many islands, so walk the affected members again.
  local function invalidate(_,row)
    if row.part then map.dirty[row.part]=true end
  end
  for id in pairs(map.changed) do adjacent(map,map.units[id],invalidate) end
  local pool=map.changed
  for idx in pairs(map.dirty) do
    local part=map.parts[idx]
    route.clear(part)
    for k in pairs(part.nodes) do map.nodes[k]=nil end
    for k in pairs(part.watch) do map.watch[k]=nil end
    for id in pairs(part.members) do
      local row=map.units[id]
      if row then row.part=nil pool[id]=true end
    end
    map.parts[idx],map.solve[idx]=nil,nil
  end
  map.changed,map.dirty={},{}
  for id in pairs(pool) do
    local first=map.units[id]
    if first and not first.part then
      local part=route.new()
      map.serial=map.serial+1
      local idx=map.serial
      local pending={}
      local function push(other,row)
        if row.part or not row.e.valid then return end
        row.part=idx
        part.members[other]=row.e
        pending[#pending+1]=row
      end
      push(id,first)
      local head=1
      while head<=#pending do
        adjacent(map,pending[head],push)
        head=head+1
      end
      route.rebuild(part)
      for _,n in ipairs(part.bridges) do
        if n.blocker then
          local s=storage.vitrea_optics
          s.obstacles=s.obstacles or {}
          s.obstacles[track(n.blocker)]=n.blocker.bounding_box
          n.blocker=nil
        end
      end
      for k,node in pairs(part.nodes) do map.nodes[k]=node end
      for k in pairs(part.watch) do map.watch[k]=idx end
      map.parts[idx],map.solve[idx]=part,true
    end
  end
end

function I.resolve(map,sources,report)
  -- Power or rotation can require a solve before the delayed destruction
  -- event arrives. Never walk old nodes of a component missing a member.
  for idx in pairs(map.solve) do
    local part=map.parts[idx]
    if not map.dirty[idx] then
      for id,e in pairs(part.members) do
        if not e.valid then I.forget(map,id) end
      end
    end
  end
  if next(map.changed) or next(map.dirty) then rebuild(map) end
  if not next(map.solve) then return end
  for idx in pairs(map.solve) do
    local part=map.parts[idx]
    local live={}
    for id in pairs(part.members) do
      local c=sources[id]
      if c and c.linked and c.entity.valid then live[#live+1]=c end
    end
    route.solve(part,live)
    for _,c in ipairs(live) do report(c) end
  end
  map.solve={}
end

return I
