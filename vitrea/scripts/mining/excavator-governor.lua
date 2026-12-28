-- Limit extraction itself, not the belt. Each native finish rolls quality
-- and produces 20 products. At most one finish in any five ticks permits
-- precisely twelve batches in any rolling second, regardless of inventory.
local M={}
local S=defines.entity_status
-- The native gauges are protected against same-tick equipment changes.
-- On prismatic formations a *real* speed in excess of that safety limit
-- can still matter. Read the quality-adjusted module values and Space Age
-- beacon transmission, including its diminishing returns. Fast formations
-- already reach the feed limit at 3x speed without any productivity.
local function effective_speed(e,m)
  local speed=1+e.speed_bonus
  if speed<6 or m.ticks<=15 then return speed end
  local field=e.surface.global_effect
  local local_effect=e.local_effect
  local total=1+(field and field.speed or 0)+(local_effect and local_effect.speed or 0)
  local modules=e.get_module_inventory()
  for i=1,#modules do
    local stack=modules[i]
    if stack.valid_for_read then total=total+(stack.prototype.get_module_effects(stack.quality).speed or 0) end
  end
  if e.beacons_count>0 then
    local all=e.get_beacons()
    for _,b in pairs(all) do
      local proto=b.prototype
      local profile=proto.profile
      local modifier=profile and profile[math.min(#all,#profile)] or 1
      local transmission=proto.distribution_effectivity+b.quality.level*proto.distribution_effectivity_bonus_per_quality_level
      total=total+(b.effects.speed or 0)*modifier*transmission
    end
  end
  return math.max(speed,total)
end
-- The native preview cannot see the separately metered force bonus. Expose
-- the effective running capacity and combined productivity in the hopper.
function M.rating(r)
  if not (r.governor and r.ore and r.ore.valid) then return 0,0 end
  local e,m=r.machine,r.governor
  local prod=e.productivity_bonus+e.force.mining_drill_productivity_bonus
  return math.min(240,1200*effective_speed(e,m)*(1+prod)/m.ticks),prod
end
local function display(e,m)
  -- Hold back enough of *both* gauges that even a beacon or module change
  -- between on_tick and the native drill update cannot trigger a finish.
  e.mining_progress=math.min(m.primary,m.base_safe)*m.period
  e.bonus_mining_progress=math.min(m.bonus,m.bonus_safe)*m.period
end
function M.attach(r,old)
  if not r.ore then return end
  local e=r.machine
  local time=r.ore.prototype.mineable_properties.mining_time
  local ticks=time*60/.4
  local m=old and old.governor
  if not m or old.ore~=r.ore then
    -- Leave a whole tick of rounding tolerance for Factorio's completion
    -- check. A margin smaller than 0.0001 work can still award a batch.
    m={period=time,ticks=ticks,base_safe=1-7/ticks,bonus_safe=1-13/ticks,
       primary=e.mining_progress/time,bonus=e.bonus_mining_progress/time,
       next_tick=game.tick+5}
    display(e,m)
  end
  r.governor=m
end
function M.advance(r,tick)
  local m=r.governor
  if not m then return end
  local e=r.machine
  -- Work was only requested on the previous tick. Confirm it actually ran
  -- before crediting its progress. A missing bit, power cut, circuit stop
  -- or full hopper may have prevented the native step.
  if m.request then
    local work=e.mining_progress
    if work~=m.request then
      m.primary,m.bonus=m.work,m.extra
      if m.finish then
        m.next_tick=tick+4
        m.primed=true
        m.produced=(m.produced or 0)+20
      end
    end
    m.request=nil
  end
  -- The last primary finish consumes the ore before this confirmation.
  if not (r.ore and r.ore.valid) then return end
  if e.status~=S.working or e.disabled_by_script then
    if e.status==S.waiting_for_space_in_destination then m.next_tick=tick+5 end
    display(e,m)
    return
  end
  -- Apply all productivity as a ratio, including unbounded force research.
  -- At saturation higher productivity saves ore instead of adding output.
  local prod=e.productivity_bonus+e.force.mining_drill_productivity_bonus
  local speed=effective_speed(e,m)
  local delta=math.min(speed/m.ticks,.2/(1+prod))
  local primary,bonus=m.primary+delta,m.bonus+delta*prod
  local ready=tick>=m.next_tick
  -- At saturation either gauge can have a fraction just short of a full
  -- cycle. Reserve one batch of combined work on first spin-up so that
  -- research at e.g. +10,000% never introduces a sixth tick between drops.
  if not m.primed and prod>0 and speed*(1+prod)>=m.ticks*.2 then
    ready=ready and primary+bonus>=2-1e-9
  end
  local extra=ready and bonus>=1-1e-9
  local normal=ready and not extra and primary>=1-1e-9
  m.work=normal and math.max(0,primary-1) or primary
  m.extra=extra and math.max(0,bonus-1) or bonus
  m.finish=extra or normal
  display(e,m)
  if normal then e.mining_progress=m.period end
  if extra then e.bonus_mining_progress=m.period end
  m.request=e.mining_progress
end
return M
