local sides={"north","east","south","west"}

-- This casing is symmetric. Keep the shadow in world space even when a
-- blueprint turns or flips. Only the illuminated channels follow the beam.
local function amplifier(device)
  local art="__vitrea__/graphics/amplifier/arc-"
  local ports={{0,-48},{48,0},{0,48},{-48,0}}
  for i,side in ipairs(sides) do
    device.sprites[side]={layers={
      {filename=art.."chassis.png",size=224,scale=.5},
      {filename=art.."shadow.png",width=288,height=224,scale=.5,shift={.5,0},draw_as_shadow=true}
    }}
    -- Retain the four existing paint IDs for saves with a rotated machine.
    -- All four reference the same image. Cancel the render sort offsets.
    local x,y=ports[i][1],ports[i][2]
    data:extend{
      {type="sprite",name="vitrea-amplifier-mask-"..(i-1),filename=art.."paint.png",
        size=224,scale=.5,shift={0,-1/64},flags={"mask"}},
      {type="sprite",name="vitrea-amplifier-channel-"..(i-1),filename=art..side..".png",
        width=x==0 and 24 or 96,height=y==0 and 24 or 96,scale=.5,
        shift={x/64,(y-2)/64},flags={"mask"},draw_as_glow=true}
    }
  end
end

return function(device,key)
  if key=="amplifier" then return amplifier(device) end
  -- The converter still has four distinct projections.
  local path="__vitrea__/graphics/roadmap/ports-converter/"
  local function face(layer,d,offset)
    return {filename=path..layer..".png",size=448,x=d*448,
      scale=.5,shift={0,-.9375-(offset or 0)}}
  end
  for i,side in ipairs(sides) do
    local d=i-1
    local shadow={filename=path.."shadow.png",width=704,height=384,
      x=704*d,scale=.5,shift={2.5,0},draw_as_shadow=true}
    device.sprites[side]={layers={face("body",d),shadow}}
    local mask=face("mask",d,1/64)
    mask.type,mask.name,mask.flags="sprite","vitrea-converter-mask-"..d,{"mask"}
    local light=face("active",d,1/64)
    light.type,light.name="sprite","vitrea-converter-active-"..d
    light.draw_as_glow,light.blend_mode=true,"additive"
    data:extend{mask,light}
  end
end
