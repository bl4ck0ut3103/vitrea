-- Every Glassworks recipe uses the same receiver threshold.
local S={threshold=.30}
function S.requirement()
  return {"vitrea-spectral.single"}
end
function S.status(reason)
  return {"vitrea-spectral.fault",{"vitrea-optics."..reason},S.requirement()}
end
return S
