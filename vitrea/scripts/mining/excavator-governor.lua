-- Limit extraction at the native finish, before a batch reaches the belt.
local config=require("shared.config.mining")
local M={}
local S=defines.entity_status
local batch,gap=config.batch,config.finish_gap
local native_speed=1+config.max_speed_bonus
local native_bonus=native_speed*config.max_productivity_bonus
-- The native gauges are protected against same-tick equipment changes.
-- Beyond the native 6x safety limit, include the actual quality-adjusted
-- module and beacon effects for all three deposits.
local function effective_speed(e,speed)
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
      -- Unpowered beacons still count towards the transmission profile,
      -- but their installed modules do not transmit any speed.
      if b.status==S.working then
        local proto=b.prototype
        local profile=proto.profile
        local modifier=profile and profile[math.min(#all,#profile)] or 1
        local transmission=proto.distribution_effectivity+b.quality.level*proto.distribution_effectivity_bonus_per_quality_level
        total=total+(b.effects.speed or 0)*modifier*transmission
      end
    end
  end
  return math.max(speed,total)
end
-- Combined batches per tick. The two gauges and the display must use the
-- same ceiling, even when research alone already saturates the machine.
local function rate(e,m)
  local prod=e.productivity_bonus+e.force.mining_drill_productivity_bonus
  local speed=1+e.speed_bonus
  if speed>=native_speed and speed*(1+prod)<m.ticks/gap then speed=effective_speed(e,speed) end
  return math.min(speed*(1+prod)/m.ticks,1/gap),prod
end
-- The native preview cannot see the separately metered force bonus. Expose
-- the effective running capacity and combined productivity in the hopper.
function M.rating(r)
  if not (r.governor and r.ore and r.ore.valid) then return 0,0 end
  local per_tick,prod=rate(r.machine,r.governor)
  return 60*batch*per_tick,prod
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
  -- Refresh the old cycle length on upgrade, retaining both fractions,
  -- any in-flight batch and its cooldown.
  local previous=old and old.ore==r.ore and old.governor
  local m=previous or {next_tick=game.tick+gap}
  m.period=r.ore.prototype.mineable_properties.mining_time
  m.ticks=math.floor(m.period*60/config.mining_speed+.5)
  -- Allow one tick of rounding tolerance beyond the native maxima.
  m.base_safe,m.bonus_safe=1-(native_speed+1)/m.ticks,1-(native_bonus+1)/m.ticks
  if not previous then
    -- Teleports preserve native gauges in seconds. A partially cut prismatic
    -- crystal must not turn into several faster sulfur or carbon batches.
    local period=math.max(m.period,old and old.governor and old.governor.period or 0)
    m.primary=math.min(1,e.mining_progress/period)
    m.bonus=math.min(1,e.bonus_mining_progress/period)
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
        -- The native finish was one tick ago. Both gauges share this gate.
        m.next_tick=tick-1+gap
        m.produced=(m.produced or 0)+batch
      end
    end
    m.request=nil
  end
  -- The last primary finish consumes the ore before this confirmation.
  if not (r.ore and r.ore.valid) then return end
  if e.status~=S.working or e.disabled_by_script then
    if e.status==S.waiting_for_space_in_destination then m.next_tick=tick+gap end
    display(e,m)
    return
  end
  -- Apply all productivity as a ratio, including unbounded force research.
  -- At saturation higher productivity saves ore instead of adding output.
  local per_tick,prod=rate(e,m)
  local delta=per_tick/(1+prod)
  local primary,bonus=m.primary+delta,m.bonus+delta*prod
  local ready=tick>=m.next_tick
  -- At saturation both gauges can be just below one. Keep one combined
  -- batch in reserve even after interruptions to sustain five-tick spacing.
  if prod>0 and per_tick==1/gap then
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
