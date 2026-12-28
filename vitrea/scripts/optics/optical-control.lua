-- Wire readings are sampled only on the ten-tick optical clock. Two
-- matching samples suppress narrow pulses and simultaneous wire rebuilds.
local red,green=defines.wire_connector_id.circuit_red,defines.wire_connector_id.circuit_green
local function virtual(letter) return {type="virtual",name="signal-"..letter,quality="normal"} end
local select_signal,nm_signal,stop_signal=virtual("S"),virtual("N"),virtual("X")
local bands=require("scripts.world.fissures").bands
local function accept(row,value)
  if value~=row.sample then
    row.sample=value
    return false
  end
  if value==(row.command or false) then return false end
  row.command=value
  return true
end
local M={}
function M.route(row)
  local v=row.entity.get_signal(select_signal,red,green)
  return accept(row,v>0 and "b" or v<0 and "a" or false)
end
function M.wavelength(row)
  local e=row.entity
  local value=e.get_signal(nm_signal,red,green)
  local off=e.get_signal(stop_signal,red,green)>0
  local trigger=off and "stop" or (bands[value] and value or false)
  if not accept(row,trigger) then return false end
  row.disabled=trigger=="stop"
  row.nm=type(trigger)=="number" and trigger or row.manual
  return true
end
return M
