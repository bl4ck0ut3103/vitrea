-- Each of the twelve vents has a two-second plume at one pose per tick.
-- All three reaches share its pixels. The nozzle follows the corresponding
-- rig's spindle at 64 px/tile, with separate offsets for every tick.
for _,size in ipairs{"large","medium","small"} do
  local sprites={}
  for i,frame in ipairs(require("graphics.crown-mill.powder-"..size)) do
    local name,page,x,y,w,h,dx,dy=table.unpack(frame)
    sprites[i]={type="sprite",name="vitrea-cut-dust-"..name,
      filename="__vitrea-graphics-2__/graphics/crown-mill/powder-"..page..".png",
      x=x,y=y,width=w,height=h,scale=.5,shift={dx/128,dy/128}}
  end
  data:extend(sprites)
end
