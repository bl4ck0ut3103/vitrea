-- Camera looking down at 45 degrees. The projected bearing used by the
-- tracer is also used for the muzzle artwork on the first frame of recoil.
local root="__vitrea__/graphics/shotgun-turret/"
local M={muzzle={},muzzle_height=1}
for k=0,63 do
  local a=k*math.pi/32
  M.muzzle[k+1]={k/64,{1.12*math.sin(a),-1.12*math.cos(a)/math.sqrt(2)-M.muzzle_height}}
end

local function strips(name,count,width,height)
  local pages={}
  for n=1,count do
    pages[n]={filename=root..name.."-"..n..".png",width_in_frames=width,height_in_frames=height}
  end
  return pages
end

local function carriage(active)
  local steel={width=156,height=144,scale=.5,shift={0,-61/64},
    frame_count=active and 28 or 1,direction_count=64,apply_projection=true}
  local shadow={width=105,height=61,scale=1,shift={89/64,11/64},draw_as_shadow=true,
    frame_count=active and 28 or 1,direction_count=64,apply_projection=true}
  if active then
    -- Factorio reads all bearings of a stripe before the next 14 ticks.
    -- Each pair of consecutive files spans the same sixteen bearings.
    steel.stripes=strips("turret",8,14,16)
    steel.line_length=14
    shadow.stripes=strips("shadow",8,28,8)
    shadow.line_length=28
  else
    steel.filename,steel.line_length=root.."ready.png",8
    shadow.filename,shadow.line_length=root.."ready-shadow.png",8
  end
  return {layers={steel,shadow}}
end
M.idle=carriage(false)
M.fold=carriage(false)
M.fire=carriage(true)

-- The muzzle burst dies out well before the return stroke. Frame six
-- is transparent, so all 28 ticks share one native animation clock.
local flash={}
for i=1,28 do flash[i]=math.min(i,6) end
M.flare={layers={{
  stripes=strips("flash",2,6,32),width=144,height=128,line_length=6,
  frame_count=6,frame_sequence=flash,direction_count=64,apply_projection=true,
  scale=1,shift={0,-.75},blend_mode="additive",draw_as_glow=true
}}}

-- The mask covers only fixed surfaces visible throughout the whole stroke.
-- The owner-colour renderer positions its target one source pixel lower.
M.paint={layers={{
  filename=root.."paint.png",width=120,height=104,flags={"mask"},
  line_length=8,frame_count=1,direction_count=64,apply_projection=true,
  scale=.5,shift={0,-60/64}
}}}
return M
