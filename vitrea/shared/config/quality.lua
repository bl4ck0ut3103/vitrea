-- Factorio quality levels are not ordinal: legendary uses level 5.
local Q={machine_per_level=.30,wear_per_level=.20,wear_reserve=.01}

function Q.factor(level,per_level)
  return 1+level*per_level
end
function Q.machine_factor(level)
  return Q.factor(level,Q.machine_per_level)
end
function Q.wear_factor(level)
  return Q.factor(level,Q.wear_per_level)
end

-- Pay the whole lifetime bonus before a native burner can discard its
-- last sliver of fuel. The forecast must account for the same reserve.
local span=(1-Q.wear_reserve)*(1/Q.wear_per_level)
function Q.wear_credit(used,before,nominal,level)
  if level==0 or used<=0 then return 0 end
  local eligible=before-Q.wear_reserve*nominal
  if eligible<=0 then return 0 end
  return math.min(used*level/(span+level),eligible*level/span)
end

-- A mill samples wear every few ticks. Its previous reading includes
-- the pending quality credit. Other burners update on every tick.
function Q.remaining_charge(charge,nominal,level,before)
  return charge+math.max(0,(before or charge)-nominal*Q.wear_reserve)*level/span
end
return Q
