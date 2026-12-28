-- Size is a property of the original formation. All sizes yield one item type.
local small ={key="small", scale=.65, low= 250000, high= 500000}
local medium={key="medium",scale=.82, low= 750000, high=1500000}
local large ={key="large", scale=1,   low=2000000, high=4000000}
local M={starter={large,small,medium},
  ores={["vitrea-prismatic-crystal"]="prismatic",["vitrea-sulfur-crystal"]="sulfur",
        ["vitrea-carbonic-crystal"]="carbonic"}}
function M.reserve(name)
  -- The fast veins yield 2–32 million items. Even the smallest
  -- supplies a continuously running base machine for nearly 7 hours.
  return name=="vitrea-prismatic-crystal" and 1 or 8
end
function M.pick(random)
  local roll=random(1,100)
  if roll<=50 then return small end
  if roll<=85 then return medium end
  return large
end
function M.from_initial(n,name)
  if name then n=n/M.reserve(name) end
  if n>=large.low or n<small.low then return large end -- Pre-group spires keep their original art.
  if n>=medium.low then return medium end
  return small
end
return M
