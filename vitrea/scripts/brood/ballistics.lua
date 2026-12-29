-- Each active round is a finite ray with a moving head. Native piercing_damage
-- consumes a health budget and cannot express a fixed number of surviving
-- targets. Sweep just this tick's segment so fast rounds never tunnel and a
-- moving enemy can enter or leave the line after the gun fires.
local M={events={}}
local brood_kinds=require("scripts.brood.brood").kinds
local shotgun=require("graphics.shotgun-turret.animation")
local shells=require("scripts.brood.shotgun")
local damage={
  ["vitrea-round-sabot"]={10,5},
  ["vitrea-round-lance"]={14,8,4,2},
  ["vitrea-pellet-sabot"]={12,6,pellet=true},
  ["vitrea-pellet-lance"]={14,8,4,2,pellet=true}
}
local pi2=2*math.pi
local min,max,abs=math.min,math.max,math.abs
local function launchers(e)
  local q=e.quality
  if e.type=="character" then
    local i=e.selected_gun_index
    local stack=i and e.get_inventory(defines.inventory.character_guns)[i]
    if stack and stack.valid_for_read then return stack.prototype,stack.quality end
  elseif e.type=="car" or e.type=="spider-vehicle" then
    local i=e.selected_gun_index
    local guns=e.prototype.indexed_guns
    if i and guns then return guns[i],q end
  else
    return e.prototype,q
  end
end
local weapon_stats={}
local function weapon(e,pellet)
  local launcher,quality=launchers(e)
  if not launcher then return end
  local name=launcher.name
  local stats=weapon_stats[name]
  if not stats then
    local p=launcher.attack_parameters
    if not p then return end
    -- This turret's stock pellets launch harmlessly. Both their replacements
    -- and the two scripted shells use the full, unmodified weapon strength.
    stats={reach=p.range,damage=name==shells.turret and 1 or p.damage_modifier or 1}
    weapon_stats[name]=stats
  end
  local multiplier=1+e.force.get_ammo_damage_modifier(pellet and "shotgun-shell" or "bullet")
  if e.type=="ammo-turret" then
    multiplier=multiplier*(1+e.force.get_turret_attack_modifier(name))
  end
  return stats.reach*quality.range_multiplier,stats.damage*multiplier
end

function M.init()
  storage.vitrea_rounds=storage.vitrea_rounds or {}
end

-- Alpha and emissive RGB are premultiplied. This never changes the damage.
local function opacity(distance_left)
  local t=min(1,max(0,distance_left*.5))
  return t*t*(3-2*t)
end
local function position(b,d,scale)
  if b.path then
    local path=b.path
    local step=(d-b.muzzle)*path.scale-.375*(scale or 1)
    return {path.x+path.dx*step,path.y+path.dy*step}
  end
  -- The pellet uses the same tip at half the scale of a magazine tracer.
  d=d-(damage[b.kind].pellet and .375 or .75)
  return {b.x+b.dx*d,b.y+b.dy*d-b.height}
end

-- Express the shooter in the box's unrotated coordinate system.
local function box_origin(b,box)
  local x,y=b.x,b.y
  if not box.orientation or box.orientation==0 then return x,y,1,0 end
  local a,z=box.left_top,box.right_bottom
  local mx,my=(a.x+z.x)*.5,(a.y+z.y)*.5
  local h=pi2*box.orientation
  local c,s=math.cos(h),math.sin(h)
  return mx+c*(x-mx)+s*(y-my),my-s*(x-mx)+c*(y-my),c,s
end

-- A turret can acquire just the corner of a box. Keep the centre line
-- when it reaches the target and aim at the closest point otherwise.
local function aim_edge(b,box)
  local a,z=box.left_top,box.right_bottom
  local x,y,c,s=box_origin(b,box)
  local ex=x+(c*b.dx+s*b.dy)*b.range
  local ey=y+(c*b.dy-s*b.dx)*b.range
  if ex>=a.x and ex<=z.x and ey>=a.y and ey<=z.y then return true end
  local dx,dy=max(a.x,min(z.x,x))-x,max(a.y,min(z.y,y))-y
  local d=math.sqrt(dx*dx+dy*dy)
  if d>0 and d<=b.range then
    b.dx,b.dy=(c*dx-s*dy)/d,(s*dx+c*dy)/d
    return true
  end
end

local function shotgun_launch(b,previous)
  local turret=b.source
  -- The engine can select a target with just one corner inside range.
  -- In that case reserve the first pellet of the volley for its reachable
  -- face. Freeze the ray here, so a moving unit can still dodge the shot.
  if not previous or previous.head>0 or previous.source~=turret or previous.kind~=b.kind then
    local target=turret.shooting_target
    if target and target.valid then
      local p=target.position
      local x,y=p.x-b.x,p.y-b.y
      local distance=math.sqrt(x*x+y*y)
      if distance>b.range then
        local dx,dy=b.dx,b.dy
        b.dx,b.dy=x/distance,y/distance
        if not aim_edge(b,target.bounding_box) then b.dx,b.dy=dx,dy end
      end
    end
  end

  -- Match the projected rotation of the rendered barrel. Each tracer starts
  -- at that muzzle and ends on its own ray. Collision still sweeps all the
  -- way from the turret centre, including enemies touching the barrel.
  local yaw=turret.orientation*pi2
  local angle=math.atan2(math.sin(yaw),math.sqrt(2)*math.cos(yaw))
  local n=#shotgun.muzzle
  local offset=shotgun.muzzle[math.floor(angle*n/pi2+.5)%n+1][2]
  b.height=shotgun.muzzle_height
  local x,y=offset[1],offset[2]+b.height
  local start=math.sqrt(x*x+y*y)
  if start>=b.range then return end
  b.muzzle=start
  local dx,dy=b.dx*b.range-x,b.dy*b.range-y
  local length=math.sqrt(dx*dx+dy*dy)
  b.path={x=b.x+x,y=b.y+offset[2],dx=dx/length,dy=dy/length,scale=length/(b.range-start)}
end

-- First contact along this segment, including rotated collision boxes.
local function contact(b,box,finish)
  local a,z=box.left_top,box.right_bottom
  local x,y,c,s=box_origin(b,box)
  local dx,dy=c*b.dx+s*b.dy,c*b.dy-s*b.dx
  -- The two divisions at an exact pellet graze can disagree by an ulp.
  -- Tolerate roundoff in the overlap test only, never extend the ray.
  local pellet=damage[b.kind].pellet
  local epsilon=pellet and 1e-10 or 0
  local parallel=pellet and 1e-12 or 1e-8
  local start,limit=b.head,finish
  if abs(dx)<parallel then
    if x<a.x-epsilon or x>z.x+epsilon then return end
  else
    local t1,t2=(a.x-x)/dx,(z.x-x)/dx
    start=max(start,min(t1,t2))
    finish=min(finish,max(t1,t2))
    if start>finish+epsilon then return end
  end
  if abs(dy)<parallel then
    if y<a.y-epsilon or y>z.y+epsilon then return end
  else
    local t1,t2=(a.y-y)/dy,(z.y-y)/dy
    start=max(start,min(t1,t2))
    finish=min(finish,max(t1,t2))
  end
  if start<=finish+epsilon then return min(start,limit) end
end

M.events[defines.events.on_script_trigger_effect]=function(ev)
  local kind=ev.effect_id
  if kind=="vitrea-shotgun-fired" then return shells.fired(ev,weapon) end
  if kind=="vitrea-shotgun-ready" then return shells.ready(ev) end
  if not damage[kind] then return end
  local e=ev.cause_entity or ev.source_entity
  if not (e and e.valid) then return end
  local pellet=damage[kind].pellet
  local target=ev.target_entity
  local p=e.position
  local q=ev.target_position
  if target and target.valid and (not pellet or not q) then q=target.position end
  if not q then return end
  local dx,dy=q.x-p.x,q.y-p.y
  local distance=math.sqrt(dx*dx+dy*dy)
  if distance<.001 then return end
  local reach,power=weapon(e,pellet)
  if not reach or reach<=0 then return end
  local quality=prototypes.quality[ev.quality or "normal"]
  -- The turret barrel is one tile above its footprint in the oblique view.
  -- Raise only the artwork. Hit testing stays on the straight ground ray.
  local b={kind=kind,source=e,force=e.force,surface=e.surface,
    height=e.name=="gun-turret" and 1.04 or .72,
    x=p.x,y=p.y,dx=dx/distance,dy=dy/distance,range=reach,
    power=power*quality.default_multiplier,head=0,count=0}
  -- Pellet aim points already include the native shotgun spread.
  if not pellet and distance>reach and target and target.valid then
    if e.type=="character" or e.type=="car" or e.type=="spider-vehicle" then
      -- Factorio can authorise a mobile gun beyond its centre-based range.
      -- Freeze the aim and entry distance at launch. Only that target can
      -- be hit past nominal range, and it can still move out of the way.
      local entry=contact(b,target.bounding_box,distance)
      if entry and entry>reach and target.unit_number then
        b.stop,b.aim_id=entry,target.unit_number
      end
    else
      aim_edge(b,target.bounding_box)
    end
  end
  local muzzle=ev.source_position
  b.muzzle=muzzle and max(0,(muzzle.x-p.x)*b.dx+(muzzle.y-p.y)*b.dy) or 0
  local rounds=storage.vitrea_rounds
  if pellet and e.name==shells.turret and e.type=="ammo-turret" then
    shotgun_launch(b,rounds[#rounds])
  end
  local direction=b.path or b
  b.tracer=rendering.draw_sprite{sprite=kind,surface=b.surface,
    target=position(b,b.muzzle),orientation=(math.atan2(direction.dy,direction.dx)/pi2+.25)%1,
    tint=b.path and {0,0,0,0} or nil,
    render_layer="projectile"}
  rounds[#rounds+1]=b
end

local function before(a,b)
  if a.t==b.t then return a.id<b.id end
  return a.t<b.t
end

local function next_head(b)
  local stop=b.stop or b.range
  -- Four samples over the fading tip. Work starts at the weapon centre, even
  -- for a unit already touching the muzzle when the round leaves the barrel.
  if stop-b.head<=2 then return min(b.head+.5,stop) end
  local speed=damage[b.kind].pellet and 1.2 or 1.25
  return min(max(b.muzzle,b.head+speed),stop-2)
end

-- A shell's native area trigger launches its pellets together. Query the
-- narrow strip they sweep once this tick, then intersect each ray separately.
local function scan(rounds,i)
  local b=rounds[i]
  local last=i
  local x1,y1,x2,y2=math.huge,math.huge,-math.huge,-math.huge
  repeat
    local r=rounds[last]
    local finish=next_head(r)
    local x,y=r.x+r.dx*r.head,r.y+r.dy*r.head
    local u,v=r.x+r.dx*finish,r.y+r.dy*finish
    x1,y1,x2,y2=min(x1,x,u),min(y1,y,v),max(x2,x,u),max(y2,y,v)
    local n=rounds[last+1]
    if not damage[b.kind].pellet or not n or n.kind~=b.kind or n.source~=b.source or
       n.surface~=b.surface or n.force~=b.force or n.head~=b.head then break end
    last=last+1
  until false
  -- Pad the broad phase by two fixed-point units for an exactly axial shot.
  -- contact() uses the unpadded ray, so nearby units take no splash.
  local found=b.surface.find_entities_filtered{
    area={{x1-.008,y1-.008},{x2+.008,y2+.008}},force=b.force,invert=true}
  local candidates
  for _,e in ipairs(found) do
    local id=e.unit_number
    if id and e.destructible and e.health and e.health>0 and
      e.type~="entity-ghost" and b.force.is_enemy(e.force) then
      candidates=candidates or {}
      candidates[#candidates+1]={entity=e,id=id,box=e.bounding_box}
    end
  end
  return last,candidates
end

local function sweep(b,finish,candidates)
  local hits
  for _,entry in ipairs(candidates) do
    if not b.hit or not b.hit[entry.id] then
      local t=contact(b,entry.box,finish)
      if t and (t<=b.range or entry.id==b.aim_id) then
        hits=hits or {}
        hits[#hits+1]={entity=entry.entity,t=t,id=entry.id}
      end
    end
  end
  if not hits then return end
  if #hits>1 then table.sort(hits,before) end
  for _,hit in ipairs(hits) do
    local e=hit.entity
    -- Earlier pellets in this volley may already have killed the target.
    if e.valid and e.destructible and e.health>0 and e.surface==b.surface and b.force.is_enemy(e.force) then
      b.hit=b.hit or {}
      b.hit[hit.id]=true
      b.count=b.count+1
      local amount=damage[b.kind][b.count]*b.power
      local brood
      if damage[b.kind].pellet then
        -- Keep a third-party clone's physical armour even if it copied a mask.
        brood=brood_kinds[e.name]
      else
        local mask=e.prototype.trigger_target_mask
        brood=mask["vitrea-brood"] or mask["vitrea-swarmhost"]
        if brood then amount=amount*2 end
      end
      local source=b.source.valid and b.source or nil
      local cause=source and source.surface==b.surface and source or nil
      e.damage(amount,b.force,brood and "vitrea-bullet" or "physical",cause,source)
      rendering.draw_animation{animation=b.kind.."-impact",surface=b.surface,
        target={b.x+b.dx*hit.t,b.y+b.dy*hit.t-b.height},time_to_live=10,render_layer="explosion"}
      if b.count==#damage[b.kind] then return true end
    end
  end
end
local function advance(b,candidates)
  local stop=b.stop or b.range
  local finish=next_head(b)
  if (candidates and sweep(b,finish,candidates)) or finish>=stop then return end
  if b.tracer.valid then
    -- Reveal only the part of the tail that has actually left the barrel.
    -- The leading point stays fixed as the sprite grows to its full length.
    local scale
    if b.path and b.head<2 then
      scale=min(1,max(.001,(finish-b.muzzle)*b.path.scale/.8125))
      b.tracer.y_scale=scale
      if b.head==0 then b.tracer.color={1,1,1,1} end
    end
    b.tracer.target=position(b,finish,scale)
    if stop-finish<2 then
      local a=opacity(stop-finish)
      b.tracer.color={a,a,a,a}
    end
  end
  b.head=finish
  return true
end
function M.tick(ev)
  if storage.vitrea_shells then shells.tick(ev.tick) end
  local rounds=storage.vitrea_rounds
  if not rounds or not rounds[1] then return end
  -- Stable compaction keeps simultaneous kills deterministic and avoids a
  -- quadratic stream of table.remove operations during swarm attacks.
  local write,last,candidates=1,0
  for i=1,#rounds do
    local b=rounds[i]
    local valid=b.surface.valid and b.force.valid
    if valid and i>last then last,candidates=scan(rounds,i) end
    if valid and advance(b,candidates) then
      rounds[write]=b
      write=write+1
    elseif b.tracer.valid then b.tracer.destroy() end
  end
  for i=#rounds,write,-1 do rounds[i]=nil end
end
return M
