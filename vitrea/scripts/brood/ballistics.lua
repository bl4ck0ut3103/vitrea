-- Each active round is a finite ray with a moving head. Native piercing_damage
-- consumes a health budget and cannot express a fixed number of surviving
-- targets. Sweep just this tick's segment so fast rounds never tunnel and a
-- moving enemy can enter or leave the line after the gun fires.
local M={events={}}
local damage={
  ["vitrea-round-sabot"]={10,5},
  ["vitrea-round-lance"]={14,8,4,2}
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
local function weapon(e)
  local launcher,quality=launchers(e)
  if not launcher then return end
  local name=launcher.name
  local stats=weapon_stats[name]
  if not stats then
    local p=launcher.attack_parameters
    if not p then return end
    stats={reach=p.range,damage=p.damage_modifier or 1}
    weapon_stats[name]=stats
  end
  local multiplier=1+e.force.get_ammo_damage_modifier("bullet")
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
local function position(b,d)
  -- Sprite tip lies 48 px north of its centre, at 64 px per tile.
  return {b.x+b.dx*(d-.75),b.y+b.dy*(d-.75)-b.height}
end
M.events[defines.events.on_script_trigger_effect]=function(ev)
  local kind=ev.effect_id
  if not damage[kind] then return end
  local e=ev.cause_entity or ev.source_entity
  if not (e and e.valid) then return end
  local target=ev.target_entity
  local p=e.position
  local q=target and target.valid and target.position or ev.target_position
  if not q then return end
  local dx,dy=q.x-p.x,q.y-p.y
  local distance=math.sqrt(dx*dx+dy*dy)
  if distance<.001 then return end
  local reach,power=weapon(e)
  if not reach or reach<=0 then return end
  local quality=prototypes.quality[ev.quality or "normal"]
  -- The turret barrel is one tile above its footprint in the oblique view.
  -- Raise only the artwork. Hit testing stays on the straight ground ray.
  local b={kind=kind,source=e,force=e.force,surface=e.surface,
    height=e.name=="gun-turret" and 1.04 or .72,
    x=p.x,y=p.y,dx=dx/distance,dy=dy/distance,range=reach,
    power=power*quality.default_multiplier,head=0,count=0,hit={}}
  local muzzle=ev.source_position
  b.muzzle=muzzle and max(0,(muzzle.x-p.x)*b.dx+(muzzle.y-p.y)*b.dy) or 0
  b.tracer=rendering.draw_sprite{sprite=kind,surface=b.surface,
    target=position(b,b.muzzle),orientation=(math.atan2(dy,dx)/pi2+.25)%1,
    render_layer="projectile"}
  local rounds=storage.vitrea_rounds
  rounds[#rounds+1]=b
end

-- Slab intersection with the actual collision box, including rotated vehicles.
-- Centre-to-centre weapon range also excludes an enemy whose front edge alone
-- hangs over the end of the shot.
local function contact(b,e,finish)
  local p=e.position
  local cx,cy=p.x-b.x,p.y-b.y
  if cx*cx+cy*cy>b.range*b.range+.000001 then return end
  local box=e.bounding_box
  local a,z=box.left_top,box.right_bottom
  local x,y,dx,dy=b.x,b.y,b.dx,b.dy
  if box.orientation and box.orientation~=0 then
    local h=pi2*box.orientation
    local c,s=math.cos(h),math.sin(h)
    local mx,my=(a.x+z.x)*.5,(a.y+z.y)*.5
    x,y=mx+c*(x-mx)+s*(y-my),my-s*(x-mx)+c*(y-my)
    dx,dy=c*dx+s*dy,c*dy-s*dx
  end
  local start=b.head
  if abs(dx)<1e-8 then
    if x<a.x or x>z.x then return end
  else
    local t1,t2=(a.x-x)/dx,(z.x-x)/dx
    start=max(start,min(t1,t2))
    finish=min(finish,max(t1,t2))
    if start>finish then return end
  end
  if abs(dy)<1e-8 then
    if y<a.y or y>z.y then return end
  else
    local t1,t2=(a.y-y)/dy,(z.y-y)/dy
    start=max(start,min(t1,t2))
    finish=min(finish,max(t1,t2))
  end
  if start<=finish then return start end
end
local function before(a,b)
  if a.t==b.t then return a.id<b.id end
  return a.t<b.t
end

local function sweep(b,finish)
  local x1,y1=b.x+b.dx*b.head,b.y+b.dy*b.head
  local x2,y2=b.x+b.dx*finish,b.y+b.dy*finish
  local hits
  -- Pad the broad phase by two fixed-point units for an exactly axial shot.
  -- contact() uses the unpadded ray, so nearby units take no splash.
  local candidates=b.surface.find_entities_filtered{
    area={{min(x1,x2)-.008,min(y1,y2)-.008},{max(x1,x2)+.008,max(y1,y2)+.008}},
    force=b.force,invert=true}
  for _,e in ipairs(candidates) do
    local id=e.unit_number
    if id and not b.hit[id] and e.destructible and e.health and e.health>0 and
      e.type~="entity-ghost" and b.force.is_enemy(e.force) then
      local t=contact(b,e,finish)
      if t then
        hits=hits or {}
        hits[#hits+1]={entity=e,t=t,id=id}
      end
    end
  end
  if not hits then return end
  if #hits>1 then table.sort(hits,before) end
  for _,hit in ipairs(hits) do
    local e=hit.entity
    if e.valid and e.health>0 and b.force.is_enemy(e.force) then
      b.hit[hit.id]=true
      b.count=b.count+1
      local amount=damage[b.kind][b.count]*b.power
      local brood=e.prototype.trigger_target_mask["vitrea-brood"]
      local source=b.source.valid and b.source or nil
      local cause=source and source.surface==b.surface and source or nil
      e.damage(brood and amount*2 or amount,b.force,brood and "vitrea-bullet" or "physical",cause,source)
      rendering.draw_animation{animation=b.kind.."-impact",surface=b.surface,
        target={b.x+b.dx*hit.t,b.y+b.dy*hit.t-b.height},time_to_live=10,render_layer="explosion"}
      if b.count==#damage[b.kind] then return true end
    end
  end
end
local function advance(b)
  if not b.surface.valid or not b.force.valid then return end
  local left=b.range-b.head
  -- Four samples over the fading tip. Work starts at the weapon centre, even
  -- for a unit already touching the muzzle when the round leaves the barrel.
  local finish=left<=2 and min(b.head+.5,b.range) or min(max(b.muzzle,b.head+1.25),b.range-2)
  if sweep(b,finish) or finish>=b.range then return end
  b.head=finish
  if b.tracer.valid then
    b.tracer.target=position(b,finish)
    if b.range-finish<2 then
      local a=opacity(b.range-finish)
      b.tracer.color={a,a,a,a}
    end
  end
  return true
end
function M.tick()
  local rounds=storage.vitrea_rounds
  if not rounds or not rounds[1] then return end
  -- Stable compaction keeps simultaneous kills deterministic and avoids a
  -- quadratic stream of table.remove operations during swarm attacks.
  local write=1
  for i=1,#rounds do
    local b=rounds[i]
    if advance(b) then
      rounds[write]=b
      write=write+1
    elseif b.tracer.valid then b.tracer.destroy() end
  end
  for i=#rounds,write,-1 do rounds[i]=nil end
end
return M
