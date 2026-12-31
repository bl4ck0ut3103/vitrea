-- Map extents are the full width and height in tiles. The two smaller
-- layouts live in the same reflected axes as the original starting basin.
local config=require("shared.config.worldgen").start
local M={small=config.small,tiny=config.tiny,layouts=config.layouts}
function M.layout(map)
  local n=math.min(map.width,map.height)
  return M.layouts[n<M.tiny and 3 or n<M.small and 2 or 1]
end
-- Keep the existing Glassworks site so the 600 nm vent stays available
-- for a spare line. Only the 550 nm run from a is needed to start.
function M.glassworks_site(a,b)
  local x,y=a.x or a[1],a.y or a[2]
  local u,v=b.x or b[1],b.y or b[2]
  local dx=math.abs(u-x)
  for _,layout in ipairs(M.layouts) do
    if dx==math.abs(layout.b[1]-layout.a[1]) then return {x=u,y=y} end
  end
  return {x=x,y=v}
end
function M.guide_count(a,b)
  local g=M.glassworks_site(a,b)
  -- The collector and Glassworks together occupy four steps along the run.
  return math.abs((a.x or a[1])-g.x)+math.abs((a.y or a[2])-g.y)-4
end
-- Fold all eight orientations back onto one pair. Maps from before the
-- second source moved retain their original red vent at the old location.
local main=M.layouts[1]
local compact_radius=math.abs(M.layouts[2].b[2])
function M.wavelength(surface,x,y)
  x,y=math.abs(x),math.abs(y)
  local function at(p)
    local u,v=math.abs(p[1]),math.abs(p[2])
    return x==u and y==v or y==u and x==v
  end
  if at(main.a) then return config.primary end
  if at(main.b) then return config.secondary end
  if at(config.legacy) then return config.legacy[3] end
  if math.max(x,y)>compact_radius then return end
  local layout=M.layout(surface.map_gen_settings)
  if at(layout.a) then return config.primary end
  if at(layout.b) then return config.secondary end
end
return M
