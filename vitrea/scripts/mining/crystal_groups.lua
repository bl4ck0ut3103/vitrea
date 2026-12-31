-- One connected pocket per marked chunk. Natural candidates come from
-- reef noise. A private RNG keeps discovery order out of the layout.
local sizes=require("scripts.mining.crystal_sizes")
local config=require("shared.config.worldgen").crystals
local start=require("shared.compact-start")
local carbonic=require("scripts.mining.carbonic")
local sulfur="vitrea-sulfur-crystal"
local ore,marker="vitrea-prismatic-crystal","vitrea-crystal-spire"
local drill="vitrea-crystal-excavator"
local blocked={"water","out-of-map","vt-light-fissure","vt-light-halo","vt-brood-reef","vt-brood-nest","vt-brood-heart"}

local function orient(map,u,v)
  if math.floor(map.seed/2)%2==1 then u=-u end
  if math.floor(map.seed/4)%2==1 then v=-v end
  if map.seed%2==1 then return v,u end
  return u,v
end

local function clear_route(s,x,y)
  local props=s.calculate_tile_properties({"vt_optics","vt_starter_optics"},{{x+.5,y+.5}})
  return props.vt_optics[1]>5 and props.vt_starter_optics[1]==0
end

local function free(s,x,y,home)
  if not home and x*x+y*y<=44*44 then return false end
  local box={{x-3,y-3},{x+4,y+4}}
  -- Respect ores, ghosts, rails and any factory already in an older save.
  if s.count_entities_filtered{area=box,limit=1}>0 then return false end
  -- A carbonic root may sit at the edge of a seam in the same chunk.
  -- Keep enough space to mount both excavators and feed their belts.
  if s.count_entities_filtered{area={{x-8,y-8},{x+9,y+9}},name="vitrea-carbonic-crystal",limit=1}>0 then return false end
  if s.count_tiles_filtered{area=box,name=blocked,limit=1}>0 then return false end
  return clear_route(s,x,y)
end

-- Only the lowest rank among nine chunks may host a wild pocket.
-- Checking coordinates alone keeps the gap independent of exploration order.
local function rank(seed,x,y)
  local rng=game.create_random_generator((seed*65537+x*83492791+y*49979687+9719)%4294967296)
  rng()
  return rng()
end

local function isolated(seed,bx,by)
  local here=rank(seed,bx,by)
  for y=by-32,by+32,32 do
    for x=bx-32,bx+32,32 do
      if (x~=bx or y~=by) and rank(seed,x,y)<=here then return false end
    end
  end
  return true
end

-- Leave room for the drill and the rotated starter at ±36.
local function inside(value,base)
  return value>=base+(base==-32 and 9 or 6)
    and value<=base+(base==0 and 23 or 25)
end

local function adjacent(points,x,y)
  local near=false
  for _,p in ipairs(points) do
    local d=math.max(math.abs(x-p.x),math.abs(y-p.y))
    if d<9 then return false end
    if d<=12 then near=true end
  end
  return near
end

local function plan(s,bx,by,markers,random,cfg,map,outer)
  local layout=start.layout(map)
  local group_size=cfg.size or 1
  local points={}
  local seen={}
  local home
  local kind=ore
  local function add(x,y,first)
    if not first and not (inside(x,bx) and inside(y,by) and adjacent(points,x,y)) then return end
    local key=(y-by)*32+x-bx
    if seen[key] then return end
    seen[key]=true
    if free(s,x,y,home) then points[#points+1]={x=x,y=y} end
  end
  local u,v=orient(map,layout.reef[1],layout.reef[2])
  for _,m in ipairs(markers) do
    local x,y=math.floor(m.position.x),math.floor(m.position.y)
    if x==u and y==v then home={x=x,y=y} break end
  end
  if home then
    -- Keep the original GPS site and rotate its neighbours into the chunk.
    local x,y=home.x,home.y
    local dx=x-bx<16 and 10 or -10
    local dy=y-by<16 and 10 or -10
    add(x,y,true)
    if #points==1 then add(x+dx,y+dy,true) end
  else
    if not outer then return end
    -- Reef noise controls frequency. One in three eligible pockets is sulfur.
    if random(1,config.sulfur_one_in)==1 then kind=sulfur end
    table.sort(markers,function(a,b)
      local p,q=a.position,b.position
      return p.y<q.y or (p.y==q.y and p.x<q.x)
    end)
    local first=random(1,#markers)
    for i=0,#markers-1 do
      local p=markers[(first+i-1)%#markers+1].position
      local x=math.max(bx+9,math.min(bx+22,math.floor(p.x)))
      local y=math.max(by+9,math.min(by+22,math.floor(p.y)))
      add(x,y,true)
      if #points==1 then break end
    end
  end
  if #points==0 then return end
  local limit=kind==sulfur and config.sulfur_max or config.prism_max
  local wanted=home and 2 or random(2,limit)
  if not home and group_size~=1 then
    local weight=math.max(1/6,math.min(6,group_size))
    local target=weight<1 and 2 or limit
    local bias=weight<1 and 1-weight or 1-1/weight
    wanted=math.floor(wanted+(target-wanted)*bias+.5)
  end
  -- Grow from accepted neighbours. Only cheap coordinate checks run for
  -- out-of-bounds or overlapping proposals. Do not retry impossible sites.
  for attempt=1,72 do
    if #points>=wanted then break end
    local p=points[random(1,#points)]
    local a,b=random(9,11)*(random(0,1)*2-1),random(-10,10)
    if random(0,1)==1 then a,b=b,a end
    add(p.x+a,p.y+b)
  end
  if #points<2 then return end
  for _,p in ipairs(points) do
    local size=home and sizes.starter or sizes.pick(random)
    p.amount=sizes.amount(random,size,kind,home)
    p.size=size
  end
  return points,kind
end

local function landing_sulfur(s,bx,by,map,rng)
  local pair=start.layout(map).sulfur
  local x,y=orient(map,pair[1][1],pair[1][2])
  if x<bx or x>=bx+32 or y<by or y>=by+32 then return end
  local u,v=orient(map,pair[2][1],pair[2][2])
  if free(s,x,y,true) and free(s,u,v,true) then
    local function site(x,y)
      local size=sizes.starter
      return {x=x,y=y,amount=sizes.amount(rng,size,sulfur,true),size=size}
    end
    return {site(x,y),site(u,v)}
  end
end

local function scatter(s,bx,by,points,rng)
  -- Six hand-minable fragments give 2*(50+90+130) = 540 sulfur,
  -- enough to bootstrap from coal even without productivity or imports.
  local shards={}
  local start_at=rng(0,783)
  for j=0,783 do
    local n=(start_at+j*269)%784
    local x,y=bx+2+n%28,by+2+math.floor(n/28)
    local nearest=100
    for _,q in ipairs(points) do
      nearest=math.min(nearest,math.max(math.abs(x-q.x),math.abs(y-q.y)))
    end
    if nearest>=5 and nearest<=8 and (math.abs(x)>18 or math.abs(y)>9) then
      local pos={x+.5,y+.5}
      local box={{x-1,y-1},{x+2,y+2}}
      local name="vitrea-sulfur-shard-"..(#shards%3+1)
      if s.count_entities_filtered{area=box,limit=1}==0 and
          s.count_entities_filtered{area={{x-4,y-4},{x+5,y+5}},name="vitrea-carbonic-crystal",limit=1}==0 and
          s.count_tiles_filtered{area=box,name=blocked,limit=1}==0 and
          s.can_place_entity{name=name,position=pos} and clear_route(s,x,y) then
        local e=s.create_entity{name=name,position=pos,force="neutral"}
        if e then shards[#shards+1]=e end
        if #shards==6 then break end
      end
    end
  end
  for _,e in ipairs(shards) do
    local p=e.position
    s.destroy_decoratives{area={{p.x-.9,p.y-.9},{p.x+.9,p.y+.9}}}
  end
end

return function(s,bx,by,show,legacy)
  local area={{bx,by},{bx+32,by+32}}
  local candidates=s.find_decoratives_filtered{name=marker,area=area}
  local home=not legacy and math.abs(bx)<=96 and math.abs(by)<=96
  local coal=not legacy and s.count_entities_filtered{area=area,name="coal",limit=1}>0
  if #candidates==0 and not (coal or home) then return end
  if #candidates>0 then s.destroy_decoratives{area=area,name=marker} end
  -- The whole pocket must clear the 160-tile landing zone.
  local outer=(bx+16)^2+(by+16)^2>180^2
  local map=s.map_gen_settings
  if outer and not isolated(map.seed,bx,by) then return end
  -- Keep a gap beside older, more densely populated chunks as well.
  local check=outer and {{bx-32,by-32},{bx+64,by+64}} or area
  if s.count_entities_filtered{name={ore,sulfur,"vitrea-carbonic-crystal"},area=check,limit=1}>0 then return end
  local seed=(map.seed+bx*73856093+by*19349663)%4294967296
  if coal and carbonic(s,bx,by,area,map,orient,blocked,seed,show,outer) then return end
  local rng=game.create_random_generator(seed)
  local cfg=map.autoplace_controls and map.autoplace_controls.vitrea_crystal_groups
  local points,kind
  if home then
    points=landing_sulfur(s,bx,by,map,rng)
    if points then kind=sulfur end
  end
  if not points and #candidates>0 then points,kind=plan(s,bx,by,candidates,rng,cfg or {},map,outer) end
  if not points then return end
  local placed={}
  for i,p in ipairs(points) do
    local position={p.x+.5,p.y+.5}
    local e=s.create_entity{name=kind,position=position,amount=p.amount,force="neutral"}
    if e then
      if s.can_place_entity{name=drill,position=position,force="player",build_check_type=defines.build_check_type.manual} then
        placed[#placed+1]=e
      else
        e.destroy()
      end
    end
    -- Roll back the entire pocket if any site fails native placement.
    if #placed<i then
      for _,other in ipairs(placed) do other.destroy() end
      return
    end
  end
  -- Keep the space between mineable spires free of lookalike clusters.
  -- Small ground fragments and shale outside the drill pads remain.
  local left,top,right,bottom=32,32,0,0
  local first=rng(1,10)
  for i,e in ipairs(placed) do
    local x,y=math.floor(e.position.x)-bx,math.floor(e.position.y)-by
    left,top=math.min(left,x),math.min(top,y)
    right,bottom=math.max(right,x),math.max(bottom,y)
    s.destroy_decoratives{area={{bx+x-3,by+y-3},{bx+x+4,by+y+4}}}
    show(e,(first+3*i)%10+1,points[i].size)
  end
  s.destroy_decoratives{name="vitrea-crystal-cluster",
    area={{bx+left-4,by+top-4},{bx+right+5,by+bottom+5}}}
  if kind==sulfur then
    scatter(s,bx,by,points,rng)
    local bed={}
    for i,e in ipairs(placed) do
      bed[i]={name="vitrea-sulfur-dust-"..((i+first)%3+1),position=e.position,amount=1}
    end
    s.create_decoratives{check_collision=false,decoratives=bed}
  end
end
