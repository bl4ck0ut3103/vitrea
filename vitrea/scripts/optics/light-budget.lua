-- Centre-to-centre budget for one leg since the last powered restoration.
-- dist is always physical length. cost is a sum of integral fibre points,
-- including the first and last sockets. Exponentiate only the whole sum.
local bands=require("scripts.world.fissures").bands
local grades=require("shared.fibre-grades")
local unit=grades.unit
local B={}
function B.power(band,cost,bends,split)
  return (1-band.loss)^(cost/unit)*.95^bends*(split==true and .45 or 1)
end
function B.measure(nm,dist,bends,split,cost,step)
  local band=bands[nm]
  if not band then return nil end
  bends=bends or 0
  step=step or unit
  cost=cost or dist*step
  local maximum=band.range*unit
  local cap=maximum
  -- The exact inequality used by the receiver decides the last legal tile.
  -- Binary search avoids log rounding right at the 30% boundary.
  if B.power(band,cap,bends,split)<.30 then
    local lo,hi=0,cap
    while lo<hi do
      local m=math.ceil((lo+hi)/2)
      if B.power(band,m,bends,split)>=.30 then lo=m else hi=m-1 end
    end
    cap=lo
  end
  -- The remaining physical length depends on the next guide material.
  -- Existing segments never change cost when trying a different extension.
  local power=B.power(band,cost,bends,split)
  local left=math.floor((cap-cost)/step)
  return {nm=nm,dist=dist,bends=bends,bonus=band.bonus,power=power,
    cost=cost,step=step,purity=grades.purity(step),range=math.max(0,dist+math.floor((maximum-cost)/step)),
    split=split==true,loss=band.loss,limit=math.max(0,dist+left),left=math.max(0,left),
    weak=power<.30,beyond=cost>maximum,usable=power>=.30 and cost<=maximum}
end
return B
