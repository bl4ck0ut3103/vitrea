-- Newly generated coal seams only. The starter crosses several chunks,
-- so nominate a single site in its own local axes. Distant outcrops form
-- inside a single chunk by construction (see prototypes/coal.lua).
local sizes=require("scripts.mining.crystal_sizes")
local start=require("shared.compact-start")
local ore="vitrea-carbonic-crystal"
local drill="vitrea-crystal-excavator"

local function replace(s,tile,rng,show,variant,grade)
  local p=tile.position
  grade=grade or sizes.pick(rng)
  local amount=rng(grade.low,grade.high)*sizes.reserve(ore)
  local previous=tile.amount
  tile.destroy()
  local e=s.create_entity{name=ore,position=p,amount=amount,force="neutral"}
  if e and s.can_place_entity{name=drill,position=p,force="player",
      build_check_type=defines.build_check_type.manual} then
    s.destroy_decoratives{area={{p.x-3.5,p.y-3.5},{p.x+3.5,p.y+3.5}}}
    show(e,variant)
    return true
  end
  if e then e.destroy() end
  s.create_entity{name="coal",position=p,amount=previous,force="neutral"}
  return false
end

-- Keep only the main connected vein if water, a cliff, or another ore
-- has cut isolated crumbs off a freshly generated coal pocket.
local function seam(s,area,bx,by)
  local at={}
  for _,e in ipairs(s.find_entities_filtered{name="coal",area=area}) do
    local x,y=math.floor(e.position.x)-bx,math.floor(e.position.y)-by
    if x>=0 and x<32 and y>=0 and y<32 then at[64*y+x]=e end
  end
  local best={}
  local function flood(index)
    local sites={index}
    local next_site=1
    at[index]=nil
    while next_site<=#sites do
      local a=sites[next_site]
      for _,j in ipairs{a-1,a+1,a-64,a+64} do
        if at[j] then sites[#sites+1]=j at[j]=nil end
      end
      next_site=next_site+1
    end
    if #sites>#best then sites,best=best,sites end
    for _,a in ipairs(sites) do
      s.find_entity("coal",{bx+a%64+.5,by+math.floor(a/64)+.5}).destroy()
    end
  end
  for index=0,2015 do if at[index] then flood(index) end end
  return best
end

return function(s,bx,by,area,map,orient,blocked,seed,show,outer)
  local rng=game.create_random_generator((seed+73531)%4294967296)
  local v=rng(1,10)
  if not outer then
    local layout=start.layout(map)
    local x,y
    if layout==start.layouts[1] then x,y=orient(map,-70,15)
    elseif layout==start.layouts[2] then x,y=orient(map,-27,-37)
    else x,y=orient(map,-20,-24) end
    if x<bx or x>=bx+32 or y<by or y>=by+32 then return end
    local coal=s.find_entity("coal",{x+.5,y+.5})
    if coal then return replace(s,coal,rng,show,v,sizes.starter) end
    return
  end
  local cells=seam(s,area,bx,by)
  local count=#cells
  if count==0 then return end
  local first
  local want_two=count>=100 and rng(1,2)==2
  local origin=rng(1,count)
  local candidates={}
  for _,a in ipairs(cells) do
    candidates[a]=true
  end
  for i=0,count-1 do
    local a=cells[(origin+i-1)%count+1]
    local x,y=bx+a%64,by+math.floor(a/64)
    local edge=not (candidates[a-1] and candidates[a+1] and candidates[a-64] and candidates[a+64])
    if not edge and (not first or math.max(math.abs(x-first.x),math.abs(y-first.y))>=9)
        and s.count_tiles_filtered{area={{x-3,y-3},{x+4,y+4}},name=blocked,limit=1}==0 then
      local tile=s.find_entity("coal",{x+.5,y+.5})
      if tile and replace(s,tile,rng,show,v) then
        if first or not want_two then return true end
        first={x=x,y=y}
        v=(v+2)%10+1
      end
    end
  end
  if first then return true end
  -- With no room for even one supported outcrop this was a clipped
  -- edge, not a usable field. Never touch coal from an older save.
  for _,a in ipairs(cells) do
    s.find_entity("coal",{bx+a%64+.5,by+math.floor(a/64)+.5}).destroy()
  end
end
