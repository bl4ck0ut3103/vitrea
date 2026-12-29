-- Map extents are the full width and height in tiles. The two smaller
-- layouts live in the same reflected axes as the original starting basin.
local M={}
M.small=192
M.tiny=96
M.layouts={
  {a={40,-50},b={64,-90}, water={-94,58,18}, reef={85,-36},
   prism={85,-6,9},coal={-65,15,14},stone={49,56,14}},
  {a={12,-12},b={36,-40}, water={-29,29,12}, reef={21,21},
   prism={-31,-14,6.5},coal={-31,-35,9},stone={-12,-28,9}},
  {a={9,-9},b={25,-23}, water={-18,18,7}, reef={12,12},
   prism={-20,-11,4.5},coal={-20,-24,5.7},stone={-8,-21,5.7}}
}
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
  if dx==24 or dx==16 then return {x=u,y=y} end
  return {x=x,y=v}
end
function M.guide_count(a,b)
  local g=M.glassworks_site(a,b)
  -- The collector and Glassworks together occupy four steps along the run.
  return math.abs((a.x or a[1])-g.x)+math.abs((a.y or a[2])-g.y)-4
end
function M.wavelength(surface,x,y)
  if math.max(math.abs(x),math.abs(y))>40 then return end
  local layout=M.layout(surface.map_gen_settings)
  if layout==M.layouts[1] then return end
  local function at(p)
    local u,v=math.abs(p[1]),math.abs(p[2])
    return math.abs(x)==u and math.abs(y)==v or math.abs(y)==u and math.abs(x)==v
  end
  if at(layout.a) then return 550 end
  if at(layout.b) then return 600 end
end
return M
