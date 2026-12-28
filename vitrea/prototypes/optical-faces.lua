-- The active lens, paint and casing share the same four-frame strip.
-- Only the shadow has a separate projection and frame width.
local geometry={
  converter={size=448,up=.9375,shadow_width=704,shadow_height=384,shift=2.5},
  amplifier={size=288,up=.5625,shadow_width=448,shadow_height=256,shift=1.5}
}
return function(device,key)
  local g=geometry[key]
  local path="__vitrea__/graphics/roadmap/ports-"..key.."/"
  local function face(layer,d,offset)
    return {filename=path..layer..".png",width=g.size,height=g.size,x=d*g.size,
      scale=.5,shift={0,-g.up-(offset or 0)}}
  end
  for i,side in ipairs{"north","east","south","west"} do
    local d=i-1
    local shadow={filename=path.."shadow.png",width=g.shadow_width,height=g.shadow_height,
      x=g.shadow_width*d,scale=.5,shift={g.shift,0},draw_as_shadow=true}
    device.sprites[side]={layers={face("body",d),shadow}}
    local mask,active=face("mask",d,1/64),face("active",d,1/64)
    mask.type,mask.name,mask.flags="sprite","vitrea-"..key.."-mask-"..d,{"mask"}
    active.type,active.name="sprite","vitrea-"..key.."-active-"..d
    active.draw_as_glow,active.blend_mode=true,"additive"
    data:extend{mask,active}
  end
end
