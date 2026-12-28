-- Shift+L measures the two shortest orthogonal routes from the closest open
-- output. A ruler has no collision layer and never creates an entity or ghost.
local P=require("scripts.optics.light-projection")
local R=require("scripts.optics.light-readout")
local U={}
local grades=require("shared.fibre-grades")
local function sq(p,q) return (p.x-q.x)^2+(p.y-q.y)^2 end
local function closest(rows,p)
  local best,dist
  for _,r in ipairs(rows) do
    if r.reason=="open" then
      local d=sq(r.mark,p)
      if not best or d<dist then best,dist=r,d end
    end
  end
  return best
end
local function path(s,f,r,goal,horizontal,grade)
  local p,dir=r.p,r.direction
  local new,lines={guide=grade.guide},{}
  local budget=R.extension(r,grade)
  local function line(d,n)
    if n==0 then return end
    local q=p
    for i=1,n do
      local step=P.move(p,d,1)
      if #new>budget.range-r.dist or not s.is_chunk_generated({math.floor(step.x/32),math.floor(step.y/32)})
        or not s.can_place_entity{name=grade.guide,force=f,position=step} or P.blocked(s,step) then
        if q~=p then lines[#lines+1]={q,p} end
        return step
      end
      new[#new+1]=step
      p=step
    end
    lines[#lines+1]={q,p}
  end
  local fail
  if not r.flexible then fail=line(dir,1) end
  local function x() return line(goal.x<p.x and 3 or 1,math.abs(goal.x-p.x)) end
  local function y() return line(goal.y<p.y and 0 or 2,math.abs(goal.y-p.y)) end
  if not fail then
    if horizontal then fail=x() or y() else fail=y() or x() end
  end
  return new,lines,fail
end
local function evaluate(s,f,ghosts,start,goal,horizontal,collect,grade)
  local cells,lines,block=path(s,f,start,goal,horizontal,grade)
  local row=start
  if #cells>0 then
    local closest
    local plans=collect(s,f,ghosts,cells)
    for _,candidate in ipairs(plans) do
      if candidate.id==start.id then
        local distance=sq(candidate.p,goal)
        if R.contains(candidate,-1) then distance=distance-1e9 end
        if not closest or distance<closest then closest,row=distance,candidate end
      end
    end
  end
  if row.reason and row.reason~="open" then block=row.mark
  elseif not block and sq(row.p,goal)>0 and not row.machine then block=row.mark end
  local result={row=row,lines=lines,block=block,goal=goal,count=#cells,purity=grade.purity}
  -- Prefer completed paths, then usable strength. When neither can reach
  -- the target, show the obstruction on the longer clear approach.
  result.score=block and (#cells-1e6) or row.power
  return result
end
function U.plan(s,f,rows,ghosts,position,collect,held)
  local goal={x=math.floor(position.x)+.5,y=math.floor(position.y)+.5}
  local start=closest(rows,goal)
  if not start then return nil end
  local grade=grades.by_name[held] or grades.by_purity[start.purity] or grades.list[1]
  local a=evaluate(s,f,ghosts,start,goal,start.direction%2==1,collect,grade)
  if start.p.x~=goal.x and start.p.y~=goal.y then
    local b=evaluate(s,f,ghosts,start,goal,start.direction%2==0,collect,grade)
    if b.score>a.score then return b end
  end
  return a
end
return U
