-- The planner and the live machine must pick the same socket, even when
-- their collector lists have different orders. Directions are world-space
-- bearings of the incoming ray, named "direction" on planner rows.
local threshold=require("shared.spectral").threshold
local P={}
local function better(ray,chosen)
  local bonus,current=ray.bonus or 0,chosen.bonus or 0
  if bonus~=current then return bonus>current end
  if ray.power~=chosen.power then return ray.power>chosen.power end
  local a,b=ray.dir or ray.direction or 0,chosen.dir or chosen.direction or 0
  if a~=b then return a<b end
  return (ray.id or 0)<(chosen.id or 0)
end

function P.select(rays)
  if not rays or #rays==0 then return nil,"single-missing" end
  local chosen
  for _,ray in ipairs(rays) do
    if (ray.power or 0)>=threshold and (not chosen or better(ray,chosen)) then
      chosen=ray
    end
  end
  if not chosen then return nil,"weak" end
  return chosen.parts or {},nil,chosen.bonus or 0,chosen
end
return P
