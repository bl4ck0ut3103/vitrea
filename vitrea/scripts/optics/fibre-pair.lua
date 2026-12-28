-- Shared by actual Glassworks and by the read-only Light Planner. "id"
-- identifies the collector, including after any powered regeneration.
local P={precision="vitrea-ultra-low-loss-glass-fibre"}
local required={
  ["vitrea-crystal-growth"]=true, ["vitrea-resonant-growth"]=true,
  ["vitrea-resonance-crystal"]=true, ["vitrea-optical-preform"]=true,
  [P.precision]=true
}
function P.needs(recipe)
  return required[recipe]==true
end

-- A planner row carries direction; the solver uses dir. Try every pair
-- before rejecting a shop. An unrelated third input must not lock it out.
function P.select(rays,recipe)
  if not rays or #rays<2 then return nil,"missing" end
  local precision=recipe==P.precision
  local same,adjacent,weak
  local best,left,right
  for i=1,#rays-1 do
    local a=rays[i]
    for j=i+1,#rays do
      local b=rays[j]
      if a.id==b.id then
        same=true
      elseif ((a.dir or a.direction)-(b.dir or b.direction))%2==1 then
        adjacent=true
        if not precision or (a.nm==400 and b.nm==700) or (a.nm==700 and b.nm==400) then
          local threshold=precision and .80 or .30
          if (a.power or 0)<threshold or (b.power or 0)<threshold then
            weak=true
          else
            local score=precision and 0 or ((a.bonus or 0)+(b.bonus or 0))/2
            if not best or score>best then best,left,right=score,a,b end
          end
        end
      end
    end
  end
  if not best then
    if weak then return nil,precision and "fibre-weak" or "weak" end
    if adjacent then return nil,"fibre-spectrum" end
    return nil,same and "same" or "perpendicular"
  end
  local parts={}
  if left.parts then for _,m in ipairs(left.parts) do parts[#parts+1]=m end end
  if right.parts then for _,m in ipairs(right.parts) do parts[#parts+1]=m end end
  return parts,nil,best,left,right
end
return P
