-- Minimum usable signal, as a fraction. The UI and lessons use whole percent.
local S={threshold=require("shared.config.optics").threshold}
S.percent=math.floor(S.threshold*100+.5)

-- A weak beam must never look usable after rounding.
function S.signal_percent(strength,decimals)
  local value=100*strength
  if strength<S.threshold then value=math.min(value,S.percent-10^(-decimals)) end
  return string.format("%."..decimals.."f",value)
end
function S.requirement()
  return {"vitrea-spectral.single",S.percent}
end
function S.status(reason)
  return {"vitrea-spectral.fault",{"vitrea-optics."..reason,S.percent},S.requirement()}
end
return S
