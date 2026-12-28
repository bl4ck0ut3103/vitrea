local P={}
-- Restoration below the receiver threshold uses a separate high-loss
-- preamplifier. Its 10–40 GW surcharge is independent of research.
-- A rounded 30.00% would hide which side of the threshold a weak signal is on.
function P.weak_percent(s)
  return string.format("%.2f",math.min(29.99,100*s))
end
function P.surcharge(s)
  if not s or s>=.30 then return 0 end
  return 10000+30000*(1-(s/.30)^6)
end
-- Exponential pumping cost is a balance curve, not a photon energy law.
function P.demand(input,output,strength,level)
  if not input then return 100 end
  local raw=100*2^(math.max(0,input-output)/50)/math.max(.30,strength or 1)
  return 100+(raw-100)*(.6+.4*.85^(level or 0))+P.surcharge(strength)
end
function P.amplifier(strength,level)
  if not strength then return 100 end
  return 100+(1000/math.max(.30,strength)-100)*(.6+.4*.85^(level or 0))+P.surcharge(strength)
end
function P.level(force)
  local t=force.technologies["vitrea-converter-efficiency"]
  return t and math.max(0,t.level-(t.researched and 0 or 1)) or 0
end
function P.set(m,input,strength)
  m.input,m.strength=input,input and strength or nil
  local load=m.load
  if not (load and load.valid) then m.powered=false return end
  if m.disabled then
    -- Release even the 100 MW standby draw. Drain stored pumping energy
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
  if m.amplifier then m.nm=input or m.nm end
  local mw=m.amplifier and P.amplifier(m.strength,level) or P.demand(input,m.nm,m.strength,level)
  local rate=mw*1000000/60
  if m.mw~=mw then
    -- Keep the same 18-tick hold-up period at all loads. A higher
    -- capacity never creates energy when switching wavelengths.
    local energy=load.energy
    load.electric_buffer_size=rate*18
    load.input_flow_limit=math.min(rate*2,m.amplifier and 55e9/60 or 75e9/60)
    load.power_usage=rate
    load.energy=math.min(energy,rate*18)
    m.mw=mw
  end
  m.powered=load.energy+.0001>=rate and not m.entity.to_be_deconstructed()
end
return P
