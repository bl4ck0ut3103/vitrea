-- The reactor and its preview accept the same pair of natural beams.
local planet=require("scripts.world.planet")
local threshold=require("shared.spectral").threshold
local M={storm_gain=1.25}

function M.rated_mw(level)
  return 1200*(1+.3*level)
end

function M.full_gain(level)
  return math.max(threshold,.8-.03*level)
end

function M.pair(direction,hits)
  local a,b
  local left=(math.floor(direction/4)+1)%4
  for _,hit in ipairs(hits or {}) do
    -- Eastbound light enters the west socket. The planner stores the
    -- direction of travel as "direction", the live solver as "dir".
    local dir=hit.dir or hit.direction
    if dir==left then a=hit elseif dir==(left+2)%4 then b=hit end
  end
  return a,b
end

function M.fault(surface,a,b)
  if not planet.is_vitrea(surface) then return "planet" end
  if not a or not b or a.id==b.id then return "missing" end
  if a.nm==b.nm then return "same" end
  if math.min(a.power,b.power)<threshold then return "weak" end
end
return M
