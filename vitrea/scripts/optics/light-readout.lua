local R={}
local P=require("scripts.optics.light-projection")
local B=require("scripts.optics.light-budget")
local grades=require("shared.fibre-grades")
local receiver=require("scripts.optics.fibre-pair")
local S=require("shared.spectral")
local pump=require("scripts.optics.converter-power")
local F=require("scripts.world.fissures")
local G,A,X="vitrea-light-guide","vitrea-amplifying-splitter","vitrea-wavelength-converter"
local H,W="vitrea-light-boiler","vitrea-glassworks"
local V="vitrea-optical-switch"
local function percent(power)
  if power<S.threshold then return pump.weak_percent(power) end
  return string.format("%.2f",power*100)
end
R.percent=percent
-- Unconnected transmitters inherit the first guide's material. Changing
-- the cursor never changes what a completed segment has already spent.
function R.extension(r,grade)
  if not grade or grade.cost==r.step then return r end
  local cost=r.pending and r.dist*grade.cost or r.cost
  return B.measure(r.nm,r.dist,r.bends,r.split,cost,grade.cost)
end
local function demand(k,nm,output,strength,level)
  if k==A then return pump.amplifier(strength,level) end
  return pump.demand(nm,output,strength,level)
end
function R.efficiency(row,force)
  local level=pump.level(force)
  if level==row.level then return end
  local function at(stage,k)
    if stage then
      return {mw=demand(k,stage.input,stage.output,stage.strength,level),dist=stage.dist,
        input=stage.input,output=stage.output,strength=stage.strength}
    end
  end
  row.level=level
  row.converter=at(row.converter,X)
  row.amplifier=at(row.amplifier,A)
end
-- Leave room for the centre of the appliance, including a compulsory
-- guide after an output, a bridge or a turn inside a switch.
function R.next_device(r,k,output,grade)
  if (k==X and r.converter) or (k==A and r.amplifier) then return end
  local offset=(k==A and 2 or 3)+(r.flexible and 0 or 1)
  -- The receiver's socket uses the last installed guide. An open output
  -- without a guide must first receive one in the chosen material.
  local b=r.flexible and r or R.extension(r,grade)
  if r.dist+offset>b.range then return end
  local strength=B.power(F.bands[r.nm],b.cost+offset*b.step,r.bends,r.split)
  return demand(k,r.nm,output or 550,strength,r.level),strength
end
-- Keep the measured segments, not the optical solver's temporary nodes,
-- owner tables, network, or virtual cursor entities.
function R.collect(c,root,plan)
  local rows={}
  local level=pump.level(c.entity.force)
  local function visit(s,span,span_cost,path,converter,amplifier)
    local reason=s.conflict and "crossing" or s.reason
    local machine=s.machine or (s.hit and s.hit.machine)
    local kind=machine and P.kind(machine)
    local segment={parent=path,ids={}}
    local ids=segment.ids
    local function bridge(n,fault)
      -- Keep the local band even when a converter further down the route
      -- changes the final measurement. Both towers select the same hop.
      local info={bridge=true,nm=s.band.nm,gap=n.gap,plan=plan,reason=fault,
        mark=n.stop or n.e.position}
      if fault=="bridge-range" then info.mark=P.move(n.e.position,n.dir,B.span[info.nm]+1) end
      segment.bridges=segment.bridges or {}
      segment.bridges[n.e.unit_number]=info
      if n.mate then segment.bridges[n.mate.unit_number]=info end
    end
    if s.bridge then bridge(s.bridge,reason) end
    for _,tile in ipairs(s.tiles) do
      ids[#ids+1]=tile.e.unit_number
      if tile.gap then
        span=span+tile.gap
        span_cost=span_cost+tile.gap*math.max(grades.step(grades.name(tile.e)),grades.step(grades.name(tile.mate)))
        bridge(tile,s.conflict and "crossing" or nil)
      end
    end
    if machine then ids[#ids+1]=machine.unit_number end
    if (kind==A or kind==X) and s.power and (not reason or reason=="unpowered") then
      local output=kind==X and P.target(machine) or s.band.nm
      local stage={input=s.band.nm,output=output,strength=s.power,
        mw=demand(kind,s.band.nm,output,s.power,level),dist=s.dist}
      if kind==X then converter=stage else amplifier=stage end
    end
    if s.children and not reason then
      -- Both children share this measurement at the fork. The terminal
      -- rows may already include extra guides, bends or a powered stage.
      if s.splitter then
        segment.fork={splitter=s.splitter,mark=s.p,plan=plan,nm=s.band.nm,
          power=B.power(s.band,s.cost,s.bends,false)}
      end
      if kind==A or kind==X then span,span_cost=0,0 end
      for _,child in ipairs(s.children) do visit(child,span,span_cost,segment,converter,amplifier) end
      return
    end
    local row=B.measure(s.band.nm,s.dist,s.bends,s.split,s.cost,s.step)
    row.pending,row.span_cost=s.pending,span_cost
    row.effective,row.budget=row.cost/grades.unit,s.band.range*grades.unit
    row.path,row.id,row.level=segment,c.id,level
    row.converter,row.amplifier=converter,amplifier
    row.machine,row.kind,row.direction=machine,kind,s.direction
    row.span,row.plan,row.reason=span,plan,reason
    row.blocked_span=s.bridge and s.bridge.gap
    row.source,row.p,row.label=c.entity,s.p,s.label
    local tile=s.tiles[#s.tiles]
    row.flexible=tile and tile.kind==G and P.key(tile.e.position)==P.key(row.p) or false
    row.mark=s.p
    if reason=="open" then
      if not row.flexible then row.mark=P.move(s.p,s.direction,1) end
    elseif reason=="obstruction" and s.obstruction then
      row.mark=s.obstruction
    elseif reason=="bridge-range" then
      row.mark=segment.bridges[s.bridge.e.unit_number].mark
    elseif machine and s.mate and reason~="range" and (kind==X or kind==A or kind==V or reason=="weak") then
      row.mark=P.move(s.p,s.direction,1)
    end
    rows[#rows+1]=row
  end
  visit(root,0,0)
  return rows
end
function R.contains(row,id)
  if row.id==id then return true end
  local seg=row.path
  while seg do
    if seg.fork and seg.fork.splitter==id then return true,seg.fork end
    if seg.bridges and seg.bridges[id] then return true,seg.bridges[id] end
    for _,v in ipairs(seg.ids) do if v==id then return true end end
    seg=seg.parent
  end
  return false
end
function R.live(e)
  local record=storage.vitrea_optics.shops[e.unit_number]
  return record and record.hits or {},record and record.weak_hits,record and record.active_hit
end
function R.blank(e)
  local live,weak=R.live(e)
  return {blank=true,kind=W,machine=e,plan=e.name=="entity-ghost" or #live>0 or weak~=nil,
    live_count=#live,input_count=0,sockets={},fault="single-missing"}
end
-- Evaluate the complete projection once per receiver. Retain the measured
-- signal at each port, including weak arrivals, without retaining paths or
-- creating cycles between cached rows. Only the solver selects active rays.
function R.receivers(rows)
  local receivers={}
  for _,row in ipairs(rows) do
    if (row.kind==W or row.kind==H) and row.machine.valid then
      local id=row.machine.unit_number
      local group=receivers[id] or {rows={},rays={},count=0}
      receivers[id]=group
      group.rows[#group.rows+1]=row
      -- Weak paths explain a failure but do not count as live inputs.
      if not row.reason then group.count=group.count+1 end
      if not row.reason or (row.kind==W and row.reason=="weak") then
        group.rays[#group.rays+1]=row
      end
      if row.plan then group.plan=true end
    end
  end
  for _,group in pairs(receivers) do
    local first=group.rows[1]
    if first.kind==W then
      local live=#R.live(first.machine)
      local _,fault,best,active=receiver.select(group.rays)
      local sockets={}
      for _,r in ipairs(group.rows) do
        r.live_count,r.input_count=live,group.count
        r.receiver_plan=group.plan or live~=group.count
        r.speed,r.fault,r.used=best,fault,r==active
        r.sockets=sockets
        if not r.reason or r.reason=="weak" then
          sockets[r.direction]={nm=r.nm,power=r.power,used=r.used}
        end
      end
    else
      local best
      for _,r in ipairs(group.rays) do best=math.max(best or -100,r.bonus) end
      for _,r in ipairs(group.rays) do r.speed=best end
    end
  end
end
function R.hue(nm)
  local c=F.bands[nm].hue
  return {.36+.64*c[1],.36+.64*c[2],.36+.64*c[3]}
end
-- Opposing inputs on the same row must read outwards, not through the
-- centre of the appliance. The focused panel carries the complete budget.
function R.alignment(r)
  if r.kind==W or r.kind==H then
    if r.direction==1 then return "right" end
    if r.direction==3 then return "left" end
  end
  return "center"
end
function R.problem(r)
  if r.reason=="bridge-range" then return B.span_error(r.nm,r.blocked_span or r.gap) end
  return {"vitrea-optics."..r.reason}
end
function R.label(r)
  if (r.kind==W or r.kind==H) and not r.reason then
    return {"vitrea-planner.terminal",r.nm,r.dist,percent(r.power)}
  end
  local values={"vitrea-planner.values",r.nm,r.dist,r.cost,percent(r.power),F.signed(r.bonus),r.budget}
  if r.reason=="open" then
    return {"vitrea-planner.open",values,r.left,r.purity}
  elseif r.reason then
    return {"vitrea-planner.error",R.problem(r),values}
  else return values end
end
return R
