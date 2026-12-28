-- The atlas contains only detached grains and the cutting plume. Trim
-- displacements use precisely the same 64-px/tile projection as the heads.
for _,size in ipairs{"large","medium","small"} do
  local sprites={}
  for i,frame in ipairs(require("graphics.crown-mill.powder-"..size)) do
    local name,x,y,w,h,dx,dy=table.unpack(frame)
    sprites[i]={type="sprite",name="vitrea-cut-dust-"..name,
      filename="__vitrea-graphics-2__/graphics/crown-mill/powder-"..size..".png",
      x=x,y=y,width=w,height=h,scale=.5,shift={dx/128,dy/128}}
  end
  data:extend(sprites)
end
