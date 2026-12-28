-- As with oil wells, show compatible targets while holding the drill.
-- The mining radius still accepts only the central tile, at every quality.
for _,kind in ipairs{"prismatic","sulfur","carbonic"} do
  data.raw.resource["vitrea-"..kind.."-crystal"].highlight=true
end

-- This collector uses a tile rule instead of a resource category. Use the
-- native marker for buildable positions on such tiles, like offshore pumps.
local collector=data.raw["constant-combinator"]["vitrea-light-collector"]
-- Refer to the core sheet directly. An overhaul may reskin the offshore pump.
local marker={
  filename="__core__/graphics/cursor-boxes-32x32.png",priority="extra-high-no-scale",
  width=64,height=64,scale=.5,x=3*64
}
-- Keep the central tile legible and show the 3x3 footprint around the glow.
local layers={marker}
for _,i in ipairs{-1,1} do for _,j in ipairs{-1,1} do
  local corner=table.deepcopy(marker)
  corner.width,corner.height=32,32
  corner.x,corner.y=marker.x+(i+1)*16,(j+1)*16
  corner.shift={i*1.25,j*1.25}
  layers[#layers+1]=corner
end end
collector.placeable_position_visualization={layers=layers}
