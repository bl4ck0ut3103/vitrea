-- Keep physically separate optical networks independent. Edges include all
-- ports and every possible span so a blocked bridge and a crossing always
-- share the same invalidation region. Only the routing code carries light.
local route=require("scripts.optics.light-network")
local switch=require("scripts.optics.switch-ports")
local grades=require("shared.fibre-grades")
local grid=require("scripts.optics.light-grid")
local max_span=require("scripts.optics.light-budget").max_span
local I={names=route.names,member=route.member,snap=route.snap}
local stride,step=grid.stride,grid.steps
local neighbors={0,-1,stride,1,-stride}
local function cells(e)
  local k=grid.key(e.position)
  local name=grades.kind(e.name)
  if name==switch.name then
    local q=switch.ports(e)
    return {grid.key(q.input),grid.key(q.a),grid.key(q.b)}
  elseif name=="vitrea-spectrum-reactor" or name=="vitrea-light-boiler" then
    local offset=step[(grid.direction(e)+1)%4]*(name=="vitrea-light-boiler" and 2 or 3)
    return {k-offset,k+offset}
  elseif name=="vitrea-amplifying-splitter" then
    local offset=step[grid.direction(e)]
    local sides=math.abs(offset)==1 and stride or 1
    return {k-offset,k-sides,k+sides}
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

function I.forget(map,id)
  local row=map.units[id]
  if not row then return end
  if row.part then map.dirty[row.part]=true end
  for _,k in ipairs(row.keys) do
    local occupants=map.at[k]
    occupants[id]=nil
    if not next(occupants) then map.at[k]=nil end
  end
  map.changed[id]=nil
  map.units[id]=nil
end

function I.tile(map,x,y)
  local part=map.watch[x*stride+y]
  if part then map.dirty[part]=true end
end

function I.queue(map,e,remove)
  -- The side of a machine facing away from its optical port can obstruct
  -- a span in a different network. Invalidate those spans on both build
  -- and removal without merging their signal graphs.
  if next(map.watch) and (not route.member[e.name] or e.name==switch.name or
      e.name=="vitrea-spectrum-reactor" or e.name=="vitrea-light-boiler" or e.name=="vitrea-light-collector" or e.name=="vitrea-glassworks" or e.name=="vitrea-wavelength-converter" or e.name=="vitrea-amplifying-splitter") then
    local b=e.bounding_box
    for x=math.floor(b.left_top.x),math.floor(b.right_bottom.x) do
      for y=math.floor(b.left_top.y),math.floor(b.right_bottom.y) do I.tile(map,x,y) end
    end
  end
  if route.member[e.name] then
    local id=e.unit_number
    I.forget(map,id)
    if remove then return end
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
  local row=map.units[id]
  if row and row.part then map.solve[row.part]=true end
end

-- Re-register the whole footprint once. A saved six-tile index would miss
-- construction, demolition and crossings on the far half of a red span.
function I.recheck_bridges(map)
  local towers={}
  for _,row in pairs(map.units) do
    if row.e.valid and grades.kind(row.e.name)=="vitrea-light-bridge" then
      towers[#towers+1]=row.e
    end
  end
  for _,e in ipairs(towers) do I.queue(map,e,false) end
  for _,idx in pairs(map.watch) do map.dirty[idx]=true end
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
      for k,node in pairs(part.nodes) do map.nodes[k]=node end
      for k in pairs(part.watch) do map.watch[k]=idx end
      map.parts[idx],map.solve[idx]=part,true
    end
  end
end

function I.resolve(map,sources,report)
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
