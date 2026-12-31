local R={}
local P=require("scripts.optics.light-projection")
local B=require("scripts.optics.light-budget")
local grades=require("shared.fibre-grades")
local receiver=require("scripts.optics.fibre-pair")
local inputs=require("scripts.power.spectrum-inputs")
local S=require("shared.spectral")
local pump=require("scripts.optics.converter-power")
local F=require("scripts.world.fissures")
local G,A,X="vitrea-light-guide","vitrea-amplifying-splitter","vitrea-wavelength-converter"
local H,W="vitrea-light-boiler","vitrea-glassworks"
local PRESS="vitrea-diamond-press"
local reactor="vitrea-spectrum-reactor"
local V="vitrea-optical-switch"
function R.percent(power) return S.signal_percent(power,2) end
-- Unconnected transmitters inherit the first guide's material. Changing
-- the cursor never changes what a completed segment has already spent.
function R.extension(r,grade)
  if not grade or grade.cost==r.step then return r end
  local cost=r.pending and r.dist*grade.cost or r.cost
  return B.measure(r.nm,r.dist,r.bends,r.split_share or r.split,cost,grade.cost)
end
local function demand(k,nm,output,strength,level,count)
  if k==A then return pump.amplifier(strength,level,count) end
  return pump.demand(nm,output,strength,level)
end
local function price(stage,level,count)
  local copy={}
  for k,v in pairs(stage) do copy[k]=v end
  copy.output_count=count
  copy.mw=demand(stage.kind,stage.input,stage.output,stage.strength,level,count)
  return copy
end
function R.efficiency(row,force)
  local level=pump.level(force)
  if level==row.level then return end
  row.level=level
  if row.converter then row.converter=price(row.converter,level) end
  if row.amplifier then row.amplifier=price(row.amplifier,level,row.amplifier.output_count) end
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
  local strength=B.power(F.bands[r.nm],b.cost+offset*b.step,r.bends,r.split_share or r.split)
  return demand(k,r.nm,output or 550,strength,r.level,1),strength
end
-- Keep the measured segments, not the optical solver's temporary nodes,
-- owner tables, network, or virtual cursor entities.
function R.outlet(p,d) return P.key(p)..":"..d end
-- A pinned guide starts just after the proposed split. The first new
-- tile still has to be paid for, just as on a physical splitter.
function R.guide_start(fork,input,side)
  local share=(input.split_share or 1)*fork.split_share
  local r=B.measure(input.nm,input.dist,input.bends,share,input.cost,input.step)
  r.id,r.source,r.level=input.id,input.source,input.level
  r.budget,r.span,r.span_cost=input.budget,input.span,input.span_cost
  r.converter,r.amplifier=input.converter,input.amplifier
  r.reason,r.plan,r.vacant="open",true,true
  r.p,r.direction,r.mark=fork.mark,side,P.move(fork.mark,side,1)
  r.branch=R.outlet(fork.mark,side)
  return r
end
function R.collect(c,root,plan)
  local rows={}
  local level=pump.level(c.entity.force)
  local function measure(s,span,span_cost,converter,amplifier)
    local row=B.measure(s.band.nm,s.dist,s.bends,s.split,s.cost,s.step)
    row.pending,row.span_cost=s.pending,span_cost
    row.effective,row.budget=row.cost/grades.unit,s.band.range*grades.unit
    row.id,row.level,row.direction=c.id,level,s.direction
    row.converter,row.amplifier=converter,amplifier
    row.span,row.plan=span,plan
    row.source,row.p,row.mark=c.entity,s.p,s.p
    return row
  end
  local function visit(s,span,span_cost,path,converter,amplifier,branch)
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
      if fault=="obstruction" then info.stop_kind,info.stop_name=n.stop_kind,n.stop_name end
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
      local stage={kind=kind,input=s.band.nm,output=output,strength=s.power,
        mw=demand(kind,s.band.nm,output,s.power,level,s.output_count),dist=s.dist}
      if kind==A then
        stage.input_side,stage.output_count=s.input_side,s.output_count
        stage.output_mask=reason and 0 or P.active_mask(s)
      end
      if kind==X then converter=stage else amplifier=stage end
    end
    if s.children and not reason then
      -- Keep the reading before the fork or powered stage. The downstream
      -- terminals may have a different wavelength and a fresh distance budget.
      if s.splitter or kind==A or kind==X then
        local input=measure(s,span,span_cost,converter,amplifier)
        input.at_input=true
        input.power=s.power or B.power(s.band,s.cost,s.bends,s.split)
        if s.splitter then
          local grade=grades.by_purity[s.split_purity]
          input.kind=s.guide_fork and grade.guide or grade.splitter
        else input.kind=kind end
        input.machine=machine
        if s.mate then input.mark=P.move(s.p,s.direction,1) end
        segment.input=input
      end
      if s.splitter then
        segment.fork={id=c.id,splitter=s.splitter,guide_fork=s.guide_fork,mark=s.p,plan=plan,nm=s.band.nm,
          split_share=s.split_share,split_purity=s.split_purity,
          input_side=s.input_side,output_count=s.output_count,output_mask=P.active_mask(s),
          power=segment.input.power,outputs=s.outputs}
      end
      if kind==A or kind==X then span,span_cost=0,0 end
      for _,child in ipairs(s.children) do
        -- A fork can belong to just one route. Its position and exit side
        -- stay stable when another branch is attached in a different order.
        local origin=kind==A and machine.position or s.p
        local outlet=#s.children>1 and R.outlet(origin,child.entry) or branch
        local estimate=amplifier
        if kind==A and child.vacant then
          -- Only the ruler may price a future branch. Never let this
          -- estimate change the actual load displayed at the inlet.
          estimate=price(amplifier,level,amplifier.output_count+1)
        end
        visit(child,span,span_cost,segment,converter,estimate,outlet)
      end
      return
    end
    local row=measure(s,span,span_cost,converter,amplifier)
    if s.splitter and not s.guide_fork then ids[#ids+1]=s.splitter end
    row.branch=branch
    row.vacant=s.vacant
    row.path,row.machine,row.kind=segment,machine,kind
    row.reason=reason
    row.blocked_span=s.bridge and s.bridge.gap
    local tile=s.tiles[#s.tiles]
    row.flexible=tile and tile.kind==G and P.key(tile.e.position)==P.key(row.p) or false
    row.short_exit=reason=="open" and row.flexible and #s.tiles==1 and branch~=""
    if reason=="open" then
      if not row.flexible then row.mark=P.move(s.p,s.direction,1) end
    elseif reason=="obstruction" and s.obstruction then
      row.mark=s.obstruction
      row.stop_kind,row.stop_name,row.stop_far=s.bridge.stop_kind,s.bridge.stop_name,s.bridge.stop_far
      if row.stop_far then row.far_view=segment.bridges[s.bridge.e.unit_number] end
    elseif reason=="bridge-range" then
      row.mark=segment.bridges[s.bridge.e.unit_number].mark
    elseif machine and s.mate and reason~="range" and (kind==X or kind==A or kind==V or reason=="weak") then
      row.mark=P.move(s.p,s.direction,1)
    end
    rows[#rows+1]=row
  end
  visit(root,0,0,nil,nil,nil,"")
  return rows
end
local function reading(row,input)
  if not input or input.level==row.level then return input end
  -- The terminal copy can include a hypothetical branch. Reprice the
  -- actual inlet separately to avoid billing that outlet before it exists.
  local r={}
  for k,v in pairs(input) do r[k]=v end
  r.level=row.level
  if r.converter then r.converter=price(r.converter,row.level) end
  if r.amplifier then r.amplifier=price(r.amplifier,row.level,r.amplifier.output_count) end
  return r
end
function R.contains(row,id)
  -- Walk back from the terminal. The nearest downstream measurement
  -- carries through passive switches, which have no independent budget.
  local seg,input=row.path
  while seg do
    input=seg.input or input
    if seg.fork and seg.fork.splitter==id then return true,seg.fork,seg.input end
    if seg.bridges and seg.bridges[id] then return true,seg.bridges[id] end
    for _,v in ipairs(seg.ids) do if v==id then return true,reading(row,input) end end
    seg=seg.parent
  end
  if row.id==id then return true,reading(row,input) end
  return false
end
function R.live(e)
  local optics=storage.vitrea_optics
  local record=optics.shops[e.unit_number] or (optics.reactors and optics.reactors[e.unit_number])
  return record and record.hits or {},record and record.weak_hits,record and record.active_hit
end
function R.blank(e)
  local live,weak=R.live(e)
  local kind=P.kind(e)
  return {blank=true,kind=kind,machine=e,plan=e.name=="entity-ghost" or #live>0 or weak~=nil,
    live_count=#live,input_count=0,sockets={},fault=kind==reactor and inputs.fault(e.surface) or "single-missing"}
end
-- Evaluate the complete projection once per receiver. Retain the measured
-- signal at each port, including weak arrivals, without retaining paths or
-- creating cycles between cached rows. Only the solver selects active rays.
function R.receivers(rows)
  local receivers={}
  for _,row in ipairs(rows) do
    if (row.kind==W or row.kind==PRESS or row.kind==H or row.kind==reactor) and row.machine.valid then
      local id=row.machine.unit_number
      local group=receivers[id] or {rows={},rays={},count=0}
      receivers[id]=group
      group.rows[#group.rows+1]=row
      -- A weak natural beam reaches a reactor port but prevents generation.
      -- Other machines can only use signals at or above the threshold.
      if not row.reason then group.count=group.count+1 end
      if not row.reason or ((row.kind==W or row.kind==PRESS) and row.reason=="weak") then
        group.rays[#group.rays+1]=row
      end
      if row.plan then group.plan=true end
      if row.reason=="direct" then group.indirect=true end
    end
  end
  for _,group in pairs(receivers) do
    local first=group.rows[1]
    local hits,_,current=R.live(first.machine)
    local live=#hits
    local fault,best,active
    if first.kind==reactor then
      local a,b=inputs.pair(first.machine.direction,group.rays)
      fault=inputs.fault(first.machine.surface,a,b)
      if fault=="missing" and group.indirect then fault="direct" end
    else
      _,fault,best,active=receiver.select(group.rays)
    end
    -- Boilers break exact ties by arrival order. A projection can enumerate
    -- the collectors in a different order, so preserve the actual port.
    if first.kind==H and current and active and #group.rays>1 then
      for _,r in ipairs(group.rays) do
        if r.id==current.id and r.direction==current.dir and r.bonus==best and r.power==active.power then
          active=r
          break
        end
      end
    end
    local sockets={}
    for _,r in ipairs(group.rows) do
      r.live_count,r.input_count=live,group.count
      r.receiver_plan=group.plan or live~=group.count
      r.speed,r.used=best,r==active
      if first.kind~=H then
        r.fault,r.sockets=fault,sockets
        if first.kind==reactor or not r.reason or r.reason=="weak" then
          sockets[r.direction]={nm=r.nm,power=r.power,used=r.used,id=r.id,reason=r.reason}
        end
      end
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
  if r.kind==W or r.kind==PRESS or r.kind==H or r.kind==reactor or r.at_input then
    if r.direction==1 then return "right" end
    if r.direction==3 then return "left" end
  end
  return "center"
end
function R.problem(r)
  if r.reason=="bridge-range" then return B.span_error(r.nm,r.blocked_span or r.gap) end
  if r.reason=="obstruction" and r.stop_kind then
    local text={"vitrea-planner.bridge-"..r.stop_kind,math.floor(r.mark.x),math.floor(r.mark.y)}
    local proto=r.stop_name and prototypes.entity[r.stop_name]
    if r.stop_name then text[4]=proto and proto.localised_name or r.stop_name end
    return text
  end
  if r.reason=="weak" then return {"vitrea-optics.weak",S.percent} end
  return {"vitrea-optics."..r.reason}
end
return R
