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
local function path(s,f,r,goal,horizontal,grade,existing)
  local p,dir=r.p,r.direction
  local new,steps={guide=grade.guide},{}
  local cost=R.extension(r,grade).cost
  local function line(d,n)
    if n==0 then return end
    for i=1,n do
      local step=P.move(p,d,1)
      if #steps==0 and d==(dir+2)%4 then return {at=step,reason="obstacle"} end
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
-- Folding back beside the input creates a junction on the *old* line.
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
local function evaluate(s,f,ghosts,start,goal,horizontal,collect,grade,existing)
  local cells,steps,fail=path(s,f,start,goal,horizontal,grade,existing)
  local row=start
  if #cells>0 then
    local closest,reached
    local plans=collect(s,f,ghosts,cells)
    for _,candidate in ipairs(plans) do
      if candidate.id==start.id then
        -- Virtual guides are numbered -1, -2, ... . A nearby sibling of
        -- the same splitter must not take over a measurement on this leg.
        local hit=R.contains(candidate,-#cells) and 2 or R.contains(candidate,-1) and 1 or 0
        local distance=sq(candidate.p,hit==0 and cells[1] or goal)
        if not reached or hit>reached or (hit==reached and distance<closest) then
          reached,closest,row=hit,distance,candidate
        end
      end
    end
    if row.reason and row.reason~="open" then
      local side=row.reason=="junction" and reached==0 and contact(start,cells,existing)
      fail={at=side or row.mark,reason=row.reason}
    elseif not fail and reached~=2 then fail={at=row.mark,reason="blocked"} end
  end
  -- The solver can stop before the physical obstacle, for instance at a
  -- newly created T junction. Trim both the drawing and the bill of materials.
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
  result.score=fail and (travel-1e6) or row.power
  return result
end
function U.plan(s,f,rows,ghosts,position,collect,held,start)
  local goal={x=math.floor(position.x)+.5,y=math.floor(position.y)+.5}
  if start and start.reason=="open" then rows={start} end
  local nearest,best
  local stops={}
  local existing=guide_at(s,f,ghosts)
  local candidates={}
  for _,r in ipairs(rows) do
    if r.reason=="open" and r.source.valid then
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
