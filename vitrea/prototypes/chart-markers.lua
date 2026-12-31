-- Icon sheets contain five levels from 128 to 8 px, left to right.
-- Keep the full transparent frame so all wavelengths share the same centre.
local function marker(key)
  data:extend{{type="sprite",name="vitrea-chart-"..key,
    filename="__vitrea__/graphics/chart/"..key..".png",
    size=128,flags={"icon"},mipmap_count=5}}
end

for _,kind in ipairs{"prismatic","sulfur","carbonic"} do marker(kind) end
for nm=400,700,50 do
  marker("fissure-"..nm)
  data:extend{{type="sprite",name="vitrea-chart-label-"..nm,
    filename="__vitrea__/graphics/chart/label-"..nm..".png",
    width=160,height=56,flags={"icon"},mipmap_count=4}}
end
