-- The active lens, paint and casing share the same four-frame strip.
-- Only the shadow has a separate projection and frame width.
local geometry={
  converter={size=448,up=.9375,shadow_width=704,shadow_height=384,shift=2.5},
  amplifier={size=224,up=0,shadow_width=256,shadow_height=224,shift=.25,
    paths={"active","left","right","input"}}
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
    local mask=face("mask",d,1/64)
    mask.type,mask.name,mask.flags="sprite","vitrea-"..key.."-mask-"..d,{"mask"}
    data:extend{mask}
    for row,path_name in ipairs(g.paths or {"active"}) do
      local light=face("active",d,1/64)
      light.type,light.name="sprite","vitrea-"..key.."-"..path_name.."-"..d
      light.y,light.draw_as_glow=(row-1)*g.size,true
      if key=="amplifier" then light.flags={"mask"} else light.blend_mode="additive" end
      data:extend{light}
    end
  end
end
