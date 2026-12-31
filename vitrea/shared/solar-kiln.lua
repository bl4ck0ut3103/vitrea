-- The native interface and its runtime controller share one heat store.
local kiln=require("shared.config.power").kiln
local K={rated_mw=kiln.rated_mw,nauvis_input_mw=kiln.nauvis_input_mw,storage_gj=kiln.storage_gj}

local function peak_input(surface)
  local sun=math.max(0,surface.get_property("solar-power")/100)
  local planet=surface.planet
  if planet and planet.name=="nauvis" then sun=math.min(sun,1) end
  return K.nauvis_input_mw*sun
end

local function daylight(s)
  if s.always_day then return 1 end
  local t=s.daytime
  if t>=s.evening and t<=s.morning then return 0 end
  if t>s.dusk and t<s.evening then return (s.evening-t)/(s.evening-s.dusk) end
  if t>s.morning and t<s.dawn then return (t-s.morning)/(s.dawn-s.morning) end
  return 1
end

function K.input(surface,scale)
  -- Apply quality once to the whole collection curve, including twilight.
  local light=math.min(1,math.max(0,surface.solar_power_multiplier)*daylight(surface))
  return peak_input(surface)*scale*light
end

return K
