local S=require("shared.spectral")
local power=require("shared.optical-power")
local P={factor=power.factor,demand=power.demand,amplifier=power.amplifier,surcharge=power.surcharge,
  saving=power.saving,standby_mw=power.standby_mw}
function P.weak_percent(s)
  return S.signal_percent(s,2)
end
function P.level(force)
  local t=force.technologies["vitrea-converter-efficiency"]
  return t and math.max(0,t.level-(t.researched and 0 or 1)) or 0
end
function P.set(m,input,strength,count)
  m.input,m.strength=input,input and strength or nil
  if m.amplifier then
    -- Older saves had a single fixed load and no physical outlet count.
    -- Restore the interface limits once even if the new demand matches.
    if m.output_count==nil then m.mw=nil end
    m.output_count=input and (count or 1) or 0
    if input then m.nm=input
    else m.input_side,m.outlets,m.output_mask=nil,nil,0 end
  end
  local load=m.load
  if not (load and load.valid) then m.powered=false return end
  local removing=m.entity.to_be_deconstructed()
  if m.disabled or (m.amplifier and removing) then
    -- Release even the standby draw. Drain stored pumping energy
    -- once, so a cycling signal cannot power optics from a stale buffer.
    if m.mw~=0 then
      load.power_usage=0
      load.electric_buffer_size=1
      load.input_flow_limit=0
      load.energy=0
      m.mw=0
    end
    m.powered=false
    return
  end
  local level=P.level(m.entity.force)
  local mw=m.amplifier and P.amplifier(m.strength,level,m.output_count) or P.demand(input,m.nm,m.strength,level)
  local rate=mw*1000000/60
  if m.mw~=mw then
    -- Keep the same hold-up period at all loads. A higher
    -- capacity never creates energy when switching wavelengths.
    local energy=load.energy
    local capacity=rate*power.hold_ticks
    load.electric_buffer_size=capacity
    local limits=m.amplifier and power.amplifier_limits or power.converter_limits
    load.input_flow_limit=math.min(rate*power.recharge_factor,limits.flow_gw*1e9/60)
    load.power_usage=rate
    load.energy=math.min(energy,capacity)
    m.mw=mw
  end
  m.powered=load.energy+.0001>=rate and not removing
end
return P
