-- A private read-only overlay for the optical solver. Ghosts and the
-- optional ruler live here, never in the placement or production indexes.
local P={}
local F=require("scripts.world.fissures")
local grades=require("shared.fibre-grades")
local grid=require("scripts.optics.light-grid")
local max_span=require("scripts.optics.light-budget").max_span
local G,B,C="vitrea-light-guide","vitrea-light-bridge","vitrea-light-collector"
local A,X="vitrea-amplifying-splitter","vitrea-wavelength-converter"
local W,R,H="vitrea-glassworks","vitrea-spectrum-reactor","vitrea-light-boiler"
local V="vitrea-optical-switch"
local route,switch,contains
local key,move,direction,steps=grid.key,grid.shift,grid.direction,grid.steps
local function kind(e) return grades.kind(grades.name(e)) end
P.key,P.move,P.kind=key,move,kind
function P.bind(n,s,has) route,switch,contains=n,s,has end
function P.active_mask(leg) return route.active_mask(leg) end

-- A splitter's purity sets its outlet strength, never the material of
-- the next guide. Only guides and bridge towers override the ruler grade.
function P.line_grade(name)
  local row=grades.by_name[name]
  if row and row.splitter~=name then return row end
end

local function target(e)
  if e.name~="entity-ghost" then
    local device=storage.vitrea_converters[e.unit_number]
    return device and device.nm or 550
  end
  -- Read the ghost's copied combinator slot without creating a section.
  local control=e.get_control_behavior()
  local section=control and control.sections_count>0 and control.get_section(1)
  local v=section and section.get_slot(1)
  return v and v.value and v.value.name=="signal-W" and F.bands[v.min] and v.min or 550
end
P.target=target
local function power(e,band,strength,count)
  local real=e.name~="entity-ghost" and storage.vitrea_converters[e.unit_number]
  -- Preserve the live power state. The readout prices the projected load
  -- from the traced outlet count without touching the actual buffer.
  return {powered=not real or real.powered,disabled=real and real.disabled,
    nm=kind(e)==A and band.nm or target(e),strength=strength,output_count=count}
end
local function selected(e)
  if e.name=="entity-ghost" then return switch.manual(e) end
  return switch.selected(e)
end
local function ports(e) return switch.ports(e) end
local function setting(e)
  if kind(e)==V then return selected(e) or "off" end
  if e.name=="entity-ghost" then return target(e) end
  local m=storage.vitrea_converters and storage.vitrea_converters[e.unit_number]
  if not m then return "absent" end
  if m.disabled then return "disabled" end
  -- The output setting determines estimated demand even without power.
  return m.powered and m.nm or -(m.nm or 550)
end
function P.changed(devices)
  local changed=false
  for id,r in pairs(devices) do
    if not r.entity.valid then devices[id]=nil changed=true
    else
      local value=setting(r.entity)
      if value~=r.value then r.value=value changed=true end
    end
  end
  return changed
end

-- Only projected cells, their neighbours and affected bridge ends require
-- private nodes. Untouched cells can be read from the current real map.
local function cells(t,e,replace)
  local k,p,d=kind(e),e.position,direction(e)
  local function add(q,side,input)
    local i=key(q)
    if (replace or not t.real[i]) and not t.extra[i] then
      t.extra[i]={kind=k,e=e,dir=side or d,port=side~=nil,input=input}
    end
  end
  if k==C then
    add(move(p,d,1),d)
    t.sources[e.unit_number]={entity=e,band=F.at(e),direction=d,id=e.unit_number,linked=true}
  elseif k==W then
    for r=0,3 do add(move(p,r,2),r,true) end
  elseif k==R or k==H or k=="vitrea-diamond-press" then
    for i=1,3,2 do
      local r=(d+i)%4
      add(move(p,r,k==R and 3 or 2),r,true)
    end
  elseif k==A then
    for r=0,3 do add(move(p,r,1),r) end
  elseif k==X then
    local back=(d+2)%4
    add(move(p,back,2),back,true)
    add(move(p,d,2),d,false)
  elseif k==V and switch then
    local points=ports(e)
    add(points.input,points.input.dir,true)
    add(points.a,points.a.dir,false)
    add(points.b,points.b.dir,false)
  else add(p) end
end

local function connects(n,d,force)
  if not n or not n.e.valid or n.e.force~=force then return false end
  if n.port then return n.dir==(d+2)%4 end
  return n.kind~=B or n.dir==d
end
-- The edge of a building may overlap a real beam far from its optical
-- ports. Only watch deconstruction orders where the span index is touched.
local function over_span(map,e,mark)
  if not map or not next(map.watch) then return false end
  local box=e.bounding_box
  for x=math.floor(box.left_top.x),math.floor(box.right_bottom.x) do
    for y=math.floor(box.left_top.y),math.floor(box.right_bottom.y) do
      local i=x*grid.stride+y
      if map.watch[i] then
        if not mark then return true end
        mark(i)
      end
    end
  end
  return false
end
function P.over_span(e)
  local s=storage.vitrea_optics
  return s and over_span(s.maps[e.surface.index],e)
end
local function adjust(t,ghosts)
  local neighbours,bridges={},{}
  local parts={}
  local function at(i) return t.extra[i] or t.real[i] end
  local function tower(i)
    local n=at(i)
    if n and n.kind==B then bridges[i]=n end
  end
  local function mark(i)
    local n=at(i)
    if n and n.e.valid and n.e.force==t.force then
      if n.kind==G then neighbours[i]=n
      elseif n.kind==B then bridges[i]=n end
      local u=t.map and t.map.units[n.e.unit_number]
      if u and u.part then parts[u.part]=true end
    end
    local watch=t.map and t.map.watch[i]
    if watch then
      parts[watch]=true
      -- The footprint index covers both towers even when a real obstacle
      -- already breaks the span. A closer ghost may move the first stop.
      for id in pairs(t.map.at[i] or {}) do
        local e=t.map.units[id].e
        if e.valid and grades.kind(e.name)==B and e.force==t.force then
          tower(key(e.position))
        end
      end
    end
  end
  if t.map and next(t.map.watch) then
    for _,e in pairs(ghosts or {}) do
      if e.valid and not grades.by_name[grades.name(e)] and
         e.force==t.force and e.surface==t.surface then
        over_span(t.map,e,mark)
      end
    end
  end
  local function touch(i,node)
    mark(i)
    for d=0,3 do mark(i+steps[d]) end
    if node.kind==B then
      -- mark() uses the span index to find both ends of a crossing.
      for step=1,max_span+1 do mark(i+step*steps[node.dir]) end
    end
  end
  for i,node in pairs(t.extra) do touch(i,node) end
  for i,node in pairs(t.removed) do
    local u=t.map.units[node.e.unit_number]
    if u and u.part then
      parts[u.part]=true
      if t.extra[i] and t.extra[i].e.name=="entity-ghost" then
        local ids=t.replaced[u.part] or {}
        ids[node.e.unit_number]=true
        t.replaced[u.part]=ids
      end
    end
    touch(i,node)
  end
  for i,n in pairs(neighbours) do
    local q={kind=G,e=n.e,ways={},busy=n.busy}
    for d=0,3 do
      local dest=at(i+steps[d])
      if connects(dest,d,t.force) then
        q.ways[#q.ways+1]=d
        if dest.port then q.docks=true end
      end
    end
    t.extra[i]=q
  end
  -- Blocking one span in a plan can free another far from the edited
  -- tile. Re-evaluate the crossing pairs in the affected real components
  -- together, without carrying a stale crossing into the overlay.
  if next(bridges) and t.map then
    for id in pairs(parts) do
      local part=t.map.parts[id]
      for _,n in ipairs(part and part.bridges or {}) do
        if n.reason=="crossing" and n.e.valid and n.e.force==t.force then
          tower(key(n.e.position))
        end
      end
    end
  end
  -- Both directions between the same pair own one elevated span.
  local air={}
  for i,n in pairs(bridges) do
    local q={kind=B,e=n.e,dir=n.dir}
    local delta=steps[n.dir]
    route.pair(q,t.real,t.extra)
    if q.gap and q.gap<=max_span then
      for j=1,q.gap-1 do
        local k=i+j*delta
        local over=air[k]
        if over and over.e~=q.mate then
          q.reason,over.reason="crossing","crossing"
        else air[k]=q end
      end
    end
    t.extra[i]=q
  end
  for i in pairs(bridges) do
    local q=t.extra[i]
    if q.gap then
      local other=t.extra[i+q.gap*steps[q.dir]]
      if other and other.reason then q.reason=other.reason end
    end
  end
  return parts
end

function P.blocked(surface,p)
  return grid.blocked(surface,p,true)
end

-- Neighbouring ghosts and physical components form one prediction region.
-- Reuse an untouched region as a whole, including shared beam ownership.
-- Component IDs are positive. Ghost IDs use a separate negative namespace.
local function regions(t)
  local parent,keys,signatures={}, {}, {}
  local function root(i)
    if not i then return end
    local p=parent[i]
    while p and p~=i do
      parent[i]=parent[p] or p
      i=p
      p=parent[i]
    end
    return i
  end
  local function join(i,j)
    if not (i and j) then return end
    i,j=root(i),root(j)
    if i~=j then parent[math.max(i,j)]=math.min(i,j) end
  end
  local function unit(e)
    if e.name=="entity-ghost" then return -e.unit_number end
    local v=t.map and t.map.units[e.unit_number]
    return v and v.part
  end
  for i,node in pairs(t.extra) do keys[i]=unit(node.e) end
  local function at(i)
    if keys[i] then return keys[i] end
    local n=t.real[i]
    if n and n.e.valid then return unit(n.e) end
  end
  for i,n in pairs(t.extra) do
    local id=keys[i]
    for d=0,3 do join(id,at(i+steps[d])) end
    if t.map then join(id,t.map.watch[i]) end
    if n.kind==B then
      for j=1,max_span+1 do join(id,at(i+j*steps[n.dir])) end
    end
  end
  local function add(id,token)
    if not id then return end
    local k=root(id)
    local tokens=signatures[k] or {}
    tokens[#tokens+1]=token
    signatures[k]=tokens
  end
  for i,node in pairs(t.removed) do add(unit(node.e),"d"..i) end
  for i,n in pairs(t.extra) do
    local mark=n.reason or n.gap or ""
    if n.stop then mark=mark.."/"..key(n.stop) end
    if n.kind==V then mark=selected(n.e) or "off"
    elseif n.kind==X then mark=target(n.e) end
    -- Include splitter upgrades even though they never change tile cost.
    local grade=grades.by_name[grades.name(n.e)]
    add(keys[i],i.."/"..(keys[i] or 0).."/"..(n.dir or 0).."/"..mark.."/"..(grade and grade.purity or 0))
  end
  local groups={}
  for id,c in pairs(t.sources) do
    local k=unit(c.entity)
    add(k,"s"..id.."/"..(c.plan_version or 0))
    groups[id]=root(k)
  end
  for k,list in pairs(signatures) do
    table.sort(list)
    signatures[k]=table.concat(list,",")
  end
  return groups,signatures
end
-- A replacement may carry exactly the old signal, but hovering over the
-- ghost still needs its own path identifiers, not the live ones.
local function replaced(t,c)
  local u=t.map and t.map.units[c.id]
  local ids=u and t.replaced[u.part]
  if ids then
    for _,r in ipairs(c.plans or {}) do
      for id in pairs(ids) do if contains(r,id) then return true end end
    end
  end
end
-- The same walk, fork ownership and switch logic as the real solver.
-- All power calls here return detached values and never write a machine.
function P.trace(surface,force,ghosts,ruler,emit,memo,devices)
  local s=storage.vitrea_optics
  local map=s.maps[surface.index]
  local t={surface=surface,force=force,map=map,real=map and map.nodes or {},extra={},removed={},replaced={},sources={}}
  -- Shadow the ports before adding any replacement ghosts, independent
  -- of event order. A tower's footprint includes the span but owns only
  -- its end node, so never clear unrelated guides under a removed tower.
  if map then
    for _,e in pairs(ghosts or {}) do
      if e.valid and route.member[e.name] and e.surface==surface and e.force==force and e.to_be_deconstructed() then
        local unit=map.units[e.unit_number]
        for _,i in ipairs(unit and unit.keys or {}) do
          local node=map.nodes[i]
          if node and node.e==e then
            if t.real==map.nodes then t.real=setmetatable({},{__index=map.nodes}) end
            t.removed[i],t.real[i]=node,false
          end
        end
      end
    end
  end
  for _,e in pairs(ghosts or {}) do
    if e.valid and e.surface==surface and e.force==force then
      if e.name=="entity-ghost" then
        if route.member[e.ghost_name] then cells(t,e) end
      elseif grades.by_name[e.name] and not t.removed[key(e.position)] then
        -- Upgrade orders change only the private node's grade. Retain the
        -- installed entity's identity so the selected path is still found.
        local target=e.get_upgrade_target()
        if target and target.name~=e.name and grades.by_name[target.name] and grades.kind(target.name)==kind(e) then
          cells(t,{name=target.name,unit_number=e.unit_number,surface=surface,force=force,valid=true,
            position=e.position,direction=e.direction},true)
        end
      end
    end
  end
  for i,p in ipairs(ruler or {}) do
    cells(t,{name=ruler.guide or G,unit_number=-i,surface=surface,force=force,valid=true,position=p,direction=0})
  end
  -- Measure up to a guide already present in the selected run. Touch its
  -- component even if the ruler adds no tiles, then stop on the private
  -- node made by adjust(). Never truncate a live or cached route.
  local finish=ruler and ruler.finish and key(ruler.finish)
  if finish and not t.extra[finish] then
    local node=t.real[finish]
    if node and node.kind==G then t.extra[finish]={kind=G,e=node.e,busy=node.busy} end
  end
  local affected=adjust(t,ghosts)
  if finish and t.extra[finish] and t.extra[finish].kind==G then t.extra[finish].ways={} end
  for id,c in pairs(s.sources) do
    if c.surface==surface.index and c.linked and c.entity.valid and c.entity.force==force then
      local unit=map and map.units[id]
      if unit and affected[unit.part] and not c.entity.to_be_deconstructed() then t.sources[id]=c end
    end
  end
  local owners,paths,reuse={},{},{}
  local function watch(e)
    if devices and (e.name~="entity-ghost" or kind(e)~=A) then
      devices[e.unit_number]={entity=e,value=setting(e)}
    end
  end
  local preview={
    power=function(e,band,strength,count) watch(e) return power(e,band,strength,count) end,
    switch=function(e) watch(e) return selected(e) end,
    ports=ports
  }
  local groups,signatures
  if memo then groups,signatures=regions(t) end
  local net={nodes=setmetatable(t.extra,{__index=t.real})}
  local pending={}
  for id,c in pairs(t.sources) do
    local old=memo and memo[id]
    if old and groups[id] and old.stamp==signatures[groups[id]] then reuse[id]=old.rows
    else paths[id]=route.trace(net,c,owners,preview,pending) end
  end
  -- Settle competing inputs before any projected amplifier emits light.
  route.energize(pending)
  if memo then for id in pairs(memo) do if not t.sources[id] then memo[id]=nil end end end
  for id,c in pairs(t.sources) do
    local rows=emit(c,paths[id],net.nodes,reuse[id],replaced(t,c))
    if memo and groups[id] then memo[id]={stamp=signatures[groups[id]],rows=rows} end
  end
  return t.sources
end
return P
