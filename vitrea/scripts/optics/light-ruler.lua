-- Shift+L measures the two shortest orthogonal routes from the closest open
-- output. A ruler has no collision layer and never creates an entity or ghost.
local P=require("scripts.optics.light-projection")
local R=require("scripts.optics.light-readout")
local U={}
local grades=require("shared.fibre-grades")
local function sq(p,q) return (p.x-q.x)^2+(p.y-q.y)^2 end
-- The ruler can fill a gap in an existing run. A placed or ordered guide
-- consumes its own distance budget, but never costs another item.
local function guide_at(s,f,ghosts)
  local map=storage.vitrea_optics.maps[s.index]
  local planned,removed={},{}
  for _,e in pairs(ghosts) do
    if e.valid and e.surface==s and e.force==f then
      if grades.by_name[e.name] and e.to_be_deconstructed() then
        removed[P.key(e.position)]=true
      elseif P.kind(e)=="vitrea-light-guide" then
        local target=e.name~="entity-ghost" and e.get_upgrade_target()
        local grade=grades.by_name[target and target.name or grades.name(e)]
        planned[P.key(e.position)]={grade=grade,id=e.unit_number}
      end
    end
  end
  return function(p)
    local k=P.key(p)
    if planned[k] then return planned[k].grade,false,planned[k].id end
    if removed[k] then return nil,true end
    local n=map and map.nodes[k]
    if n and n.kind=="vitrea-light-guide" and n.e.valid and n.e.force==f then
      return grades.by_name[n.e.name],false,n.e.unit_number
    end
  end
end
local function can_build(s,f,p,grade,old,removed)
  return s.is_chunk_generated({math.floor(p.x/32),math.floor(p.y/32)})
    and (old or removed or s.can_place_entity{name=grade.guide,force=f,position=p})
    and not P.blocked(s,p)
end
-- Unconnected sockets are possible starting points, not already-lit
-- guides. A wall on the first tile must not steal a nearby measurement.
function U.available(s,f,r,held,existing)
  if not r.vacant then return true end
  local grade=P.line_grade(held) or grades.by_purity[r.purity] or grades.list[1]
  local old,removed
  if existing then old,removed=existing(r.mark) end
  return can_build(s,f,r.mark,grade,old,removed)
end
-- Only an explicit pin on a through guide can divert a working line.
-- Probe the empty neighbours in the same private graph as a blueprint.
-- This also removes a former corner's bend loss when it becomes a tee.
function U.branches(s,f,rows,ghosts,position,collect,held)
  local p={x=math.floor(position.x)+.5,y=math.floor(position.y)+.5}
  local existing=guide_at(s,f,ghosts)
  local material,_,id=existing(p)
  if not id then return end
  local source
  for _,row in ipairs(rows) do
    if row.source.valid and R.contains(row,id) then source=row.id break end
  end
  if not source then return end
  local grade=P.line_grade(held) or material
  local choices={}
  for side=0,3 do
    local q=P.move(p,side,1)
    local old,removed=existing(q)
    if not old and can_build(s,f,q,grade,nil,removed) then
      local probe=collect(s,f,ghosts,{q,guide=grade.guide})
      for _,row in ipairs(probe) do
        if row.id==source and R.contains(row,-1) then
          local _,fork,input=R.contains(row,id)
          if fork and fork.guide_fork and bit32.btest(fork.output_mask,2^side) then
            choices[#choices+1]=R.guide_start(fork,input,side)
            break
          end
        end
      end
    end
  end
  if choices[1] then return choices end
end
local function path(s,f,r,goal,horizontal,grade,existing)
  local p,dir=r.p,r.direction
  local new,steps={guide=grade.guide},{}
  local cost=R.extension(r,grade).cost
  local function line(d,n)
    if n==0 then return end
    if d==(dir+2)%4 and (#steps==0 or #steps==1 and not r.flexible) then
      return {at=steps[1] and steps[1].at or P.move(p,d,1),reason="obstacle"}
    end
    for i=1,n do
      local step=P.move(p,d,1)
      local old,removed=existing(step)
      cost=cost+(old or grade).cost
      if cost>r.budget then return {at=step,reason="range"} end
      if not can_build(s,f,step,grade,old,removed) then
        return {at=step,reason="obstacle"}
      end
      if not old then new[#new+1]=step end
      steps[#steps+1]={at=step,dir=d,count=#new}
      p=step
    end
  end
  local fail
  if not r.flexible and sq(p,goal)==0 then return new,steps,{at=goal,reason="obstacle"} end
  if not r.flexible then fail=line(dir,1) end
  local function x() return line(goal.x<p.x and 3 or 1,math.abs(goal.x-p.x)) end
  local function y() return line(goal.y<p.y and 0 or 2,math.abs(goal.y-p.y)) end
  if not fail then
    if horizontal then fail=x() or y() else fail=y() or x() end
  end
  return new,steps,fail
end
-- Folding back beside the input can create a loop on the existing line.
-- Mark the first new guide that would connect there, not the old guide.
local function contact(start,cells,existing)
  for _,p in ipairs(cells) do
    for d=0,3 do
      local q=P.move(p,d,1)
      local _,_,id=existing(q)
      if id and sq(start.p,q)>0 and R.contains(start,id) then return p end
    end
  end
end
-- First trace the whole route so real conflicts and an actual junction at
-- the destination remain visible. A gap can also lead into a longer line.
-- In that case stop a private trace at the chosen guide, before the next
-- bend, appliance or wavelength change. No live node is edited.
local function at_goal(s,f,ghosts,collect,row,id,goal,cells)
  local hit,part=R.contains(row,id)
  if not hit then return end
  if part and part.guide_fork and sq(part.mark,goal)==0 then return part end
  if row.reason=="crossing" or row.reason=="loop" then return end
  if row.flexible and row.reason=="open" and sq(row.p,goal)==0 then return row end
  cells=cells or {}
  cells.finish=goal
  for _,r in ipairs(collect(s,f,ghosts,cells)) do
    if r.id==row.id and r.flexible and r.reason=="open" and sq(r.p,goal)==0 then return r end
  end
end
-- Construction can move the open end past the marker or close the line
-- entirely. Keep the measurement only if both guides still share a path
-- from the chosen collector. Ghost revival can change either unit number.
function U.completed(s,f,rows,ghosts,position,collect,anchor)
  local goal={x=math.floor(position.x)+.5,y=math.floor(position.y)+.5}
  local existing=guide_at(s,f,ghosts)
  local grade,_,target=existing(goal)
  if not target then return end
  local _,_,origin=existing(anchor.at)
  if not origin then return end
  for _,r in ipairs(rows) do
    if r.source.valid and P.key(r.source.position)==anchor.source and R.contains(r,origin) then
      local endpoint=at_goal(s,f,ghosts,collect,r,target,goal)
      if endpoint then
        return {start={p=anchor.at},row=endpoint,lines={},goal=goal,count=0,purity=grade.purity}
      end
    end
  end
end
local function evaluate(s,f,ghosts,start,goal,horizontal,collect,grade,existing)
  local cells,steps,fail=path(s,f,start,goal,horizontal,grade,existing)
  local row=start
  if #cells>0 then
    local closest,reached
    local plans=collect(s,f,ghosts,cells)
    local _,_,target=existing(goal)
    for _,candidate in ipairs(plans) do
      if candidate.id==start.id then
        -- Virtual guides are numbered -1, -2, ... . A nearby sibling of
        -- the same splitter must not take over a measurement on this leg.
        local first=R.contains(candidate,-1)
        local last=R.contains(candidate,-#cells)
        local endpoint=not fail and first and last and
          at_goal(s,f,ghosts,collect,candidate,target or -#cells,goal,cells)
        if endpoint then
          reached,row=2,endpoint
          break
        end
        local hit=first and (last and 2 or 1) or 0
        local distance=sq(candidate.p,hit==0 and cells[1] or goal)
        if not reached or hit>reached or (hit==reached and distance<closest) then
          reached,closest,row=hit,distance,candidate
        end
      end
    end
    if row.reason and row.reason~="open" then
      local side=(row.reason=="crossing" or row.reason=="loop") and reached==0 and contact(start,cells,existing)
      fail={at=side or row.mark,reason=row.reason}
    elseif not fail and reached~=2 then fail={at=row.mark,reason="blocked"} end
  end
  -- The solver can stop before the physical obstacle, for instance at a
  -- newly created loop. Trim both the drawing and the bill of materials.
  local lines,dir,point,count,travel={},nil,start.p,0,0
  for i,step in ipairs(steps) do
    if fail and sq(step.at,fail.at)==0 then break end
    if step.dir~=dir then lines[#lines+1]={point} end
    lines[#lines][2]=step.at
    dir,point,count,travel=step.dir,step.at,step.count,i
  end
  local result={start=start,row=row,lines=lines,block=fail and fail.at,block_reason=fail and fail.reason,
    goal=goal,count=count,purity=grade.purity}
  -- Prefer completed paths, then usable strength. When neither can reach
  -- the target, show the obstruction on the longer clear approach.
  result.score=fail and (travel-1e6) or row.power*(row.guide_fork and row.split_share or 1)
  return result
end
-- Prefer a continuation of the actual run to an invented side branch.
-- Match both ends to the same optical path, including bends and ghosts.
local function continuation(rows,pin,goal,existing)
  local _,_,id=existing(pin.p)
  local grade,_,target=existing(goal)
  local extension
  for _,r in ipairs(rows) do
    if r.id==pin.id and R.contains(r,id) then
      if target and R.contains(r,target) then return r,grade end
      if r.flexible and r.reason=="open" and (r.p.x==goal.x or r.p.y==goal.y)
        and sq(P.move(r.p,r.direction,1),goal)<sq(r.p,goal) then extension=r end
    end
  end
  return extension
end
function U.plan(s,f,rows,ghosts,position,collect,held,start)
  local goal={x=math.floor(position.x)+.5,y=math.floor(position.y)+.5}
  local nearest,best
  local stops={}
  local existing=guide_at(s,f,ghosts)
  local choices=start and start.choices
  if choices then
    local pin=choices[1]
    local run,grade=continuation(rows,pin,goal,existing)
    if grade then
      local _,_,target=existing(goal)
      local r=at_goal(s,f,ghosts,collect,run,target,goal)
      if r then
        return {start=pin,row=r,lines={},stops={},goal=goal,count=0,purity=grade.purity,
          score=r.power,existing=true}
      end
      return
    end
    if run then choices=nil start=run end
  end
  if start then rows=choices or {start} end
  local candidates={}
  for _,r in ipairs(rows) do
    if r.reason=="open" and r.source.valid and (not choices or sq(r.mark,goal)<sq(r.p,goal)) then
      local distance=sq(r.mark,goal)
      if (not nearest or distance<=nearest) and (start or U.available(s,f,r,held,existing)) then
        if distance~=nearest then candidates={} end
        candidates[#candidates+1]=r
        nearest=distance
      end
    end
  end
  if not nearest then return nil end
  for _,r in ipairs(candidates) do
    local grade=P.line_grade(held) or grades.by_purity[r.purity] or grades.list[1]
    local function try(horizontal)
      local plan=evaluate(s,f,ghosts,r,goal,horizontal,collect,grade,existing)
      if plan.block_reason=="obstacle" then stops[P.key(plan.block)]=plan.block end
      if not best or plan.score>best.score then best=plan end
    end
    try(r.direction%2==1)
    -- At a rigid socket the first step is compulsory. Compare the two
    -- possible corners from there, not from inside the building.
    if r.mark.x~=goal.x and r.mark.y~=goal.y then try(r.direction%2==0) end
  end
  if best then best.stops=stops end
  return best
end
return U
