-- Data and control stages must agree on worst-case load and buffer size.
local threshold=require("shared.spectral").threshold
local optical=require("shared.config.power").optical
local nms=require("shared.config.wavelengths").nms
local base=optical.standby_mw
local P={hold_ticks=optical.hold_ticks,standby_mw=base,recharge_factor=optical.recharge_factor}
-- A converter, or an estimate for one future outlet, has no fan-out.
-- Each additional physical output adds half of the single-output demand.
function P.factor(count)
  if not count then return 1 end
  if count<=0 then return 0 end
  return 1+(math.min(count,3)-1)*optical.extra_outlet
end
function P.surcharge(s,count)
  if not s or s>=threshold then return 0 end
  local span=optical.surcharge_max_mw-optical.surcharge_min_mw
  return (optical.surcharge_min_mw+span*(1-(s/threshold)^optical.surcharge_exponent))*P.factor(count)
end
function P.saving(level)
  return optical.maximum_saving*(1-optical.remaining_per_level^level)
end
local function researched(raw,level)
  local cap=optical.maximum_saving
  return base+(raw-base)*(1-cap+cap*optical.remaining_per_level^(level or 0))
end
-- Exponential pumping cost is a balance curve, not a photon energy law.
function P.demand(input,output,strength,level)
  if not input then return base end
  local raw=base*2^(math.max(0,input-output)/optical.doubling_nm)/math.max(threshold,strength or 1)
  return researched(raw,level)+P.surcharge(strength)
end
function P.amplifier(strength,level,count)
  if not strength or count==0 then return base end
  local raw=optical.amplifier_mw/math.max(threshold,strength)
  return (researched(raw,level)+P.surcharge(strength))*P.factor(count)
end
-- Peak load is approached at zero input strength, with no research.
-- Keep the existing recharge limits unless the signal floor would let
-- consumption exceed them. Reserve some headroom for recharging.
local function capacity(peak_mw,flow_gw)
  local limit=math.max(flow_gw,math.ceil(peak_mw*(1+optical.minimum_headroom)/1000))
  return {buffer_mj=math.ceil(peak_mw*P.hold_ticks/60),flow_gw=limit}
end
P.converter_limits=capacity(P.demand(nms[#nms],nms[1],0,0),optical.converter_flow_gw)
P.amplifier_limits=capacity(P.amplifier(0,0,3),optical.amplifier_flow_gw)
return P
