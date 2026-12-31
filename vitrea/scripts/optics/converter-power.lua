local P={}
-- Restoration below the receiver threshold uses a separate high-loss
-- preamplifier. Its 10–40 GW surcharge is independent of research.
-- A rounded 30.00% would hide which side of the threshold a weak signal is on.
function P.weak_percent(s)
  return string.format("%.2f",math.min(29.99,100*s))
end
-- A converter, or an estimate for one future outlet, has no fan-out.
-- Each additional physical output adds half of the single-output demand.
function P.factor(count)
  if not count then return 1 end
  if count<=0 then return 0 end
  return (1+math.min(count,3))*.5
end
function P.surcharge(s,count)
  if not s or s>=.30 then return 0 end
  return (10000+30000*(1-(s/.30)^6))*P.factor(count)
end
-- Exponential pumping cost is a balance curve, not a photon energy law.
function P.demand(input,output,strength,level)
  if not input then return 100 end
  local raw=100*2^(math.max(0,input-output)/50)/math.max(.30,strength or 1)
  return 100+(raw-100)*(.6+.4*.85^(level or 0))+P.surcharge(strength)
end
function P.amplifier(strength,level,count)
  if not strength or count==0 then return 100 end
  local base=100+(1000/math.max(.30,strength)-100)*(.6+.4*.85^(level or 0))
  return (base+P.surcharge(strength))*P.factor(count)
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
  local mw=m.amplifier and P.amplifier(m.strength,level,m.output_count) or P.demand(input,m.nm,m.strength,level)
  local rate=mw*1000000/60
  if m.mw~=mw then
    -- Keep the same 18-tick hold-up period at all loads. A higher
    -- capacity never creates energy when switching wavelengths.
    local energy=load.energy
    load.electric_buffer_size=rate*18
    -- At three outlets and near-zero signal the amplifier needs 86.67 GW.
    load.input_flow_limit=math.min(rate*2,m.amplifier and 110e9/60 or 75e9/60)
    load.power_usage=rate
    load.energy=math.min(energy,rate*18)
    m.mw=mw
  end
  m.powered=load.energy+.0001>=rate and not removing
end
return P
