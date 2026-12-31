-- Measured from the first exploration of this Vitrea, never server uptime.
-- The phase is derived, not advanced. Rebuilding registries, saving and
-- loading or watching from several forces cannot extend a storm.
local M={}
local storm=require("shared.config.resonance").storm
local period,duration,fade=storm.period_minutes*3600,storm.duration_seconds*60,storm.fade_seconds*60
local function phase(surface,tick)
  local f=storage.vitrea_resonance
  if not (surface and f and f.index==surface.index and f.storm_epoch) then return end
  return ((tick or game.tick)-f.storm_epoch)%period
end
function M.active(surface,tick)
  local age=phase(surface,tick)
  return age and age>=period-duration or false
end
function M.storm(surface,tick)
  local age=phase(surface,tick)
  if not age then return false,0,0,0 end
  local elapsed=age-(period-duration)
  if elapsed<0 then
    local wait=math.ceil(-elapsed/60)
    return false,wait,0,wait
  end
  return true,math.ceil((period-age)/60),
    math.min(1,(elapsed+1)/fade,(period-age)/fade),math.ceil((period-elapsed)/60)
end
return M
