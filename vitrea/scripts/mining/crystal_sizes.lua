-- Size is a property of the original formation. All sizes yield one item type.
local config=require("shared.config.worldgen").crystals
local small,medium,large=config.small,config.medium,config.large
local M={starter=small,
  ores={["vitrea-prismatic-crystal"]="prismatic",["vitrea-sulfur-crystal"]="sulfur",
        ["vitrea-carbonic-crystal"]="carbonic"}}
function M.reserve(name)
  -- Keep the historical unit conversion separate from new-map richness.
  return name=="vitrea-prismatic-crystal" and 1 or config.fast_reserve
end
function M.amount(random,size,name,starter)
  local amount=random(size.low,size.high)*M.reserve(name)
  if starter or config.richness==1 then return amount end
  return math.max(1,math.floor(amount*config.richness+.5))
end
function M.pick(random)
  local roll=random(1,100)
  if roll<=config.small_roll then return small end
  if roll<=config.medium_roll then return medium end
  return large
end
function M.from_initial(n,name,size)
  if size then return config[size] end
  if name then n=n/M.reserve(name) end
  if n>=large.low or n<small.low then return large end -- Pre-group spires keep their original art.
  if n>=medium.low then return medium end
  return small
end
return M
