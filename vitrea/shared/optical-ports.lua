-- Centre of each optical surface in projected tiles from the entity origin.
-- Order follows cardinal() in optics.lua. Both recipe inserts use the same
-- housing. The transverse coordinate is exactly on the adjoining tile axis.
local ports={
  receiver={[0]={0,-2.9375},{2.375,0},{0,1.125},{-2.375,0}}
}

-- Transform a horizontal strip about its centre. Both contacts and the
-- strip use the same projected points, including on diagonal shots.
function ports.ray(a,b,hue)
  local dx,dy=b.x-a.x,b.y-a.y
  return {animation="vitrea-optical-ray-"..hue,
    target={(a.x+b.x)*.5,(a.y+b.y)*.5},sprite_width=math.sqrt(dx*dx+dy*dy),
    orientation=math.atan2(dy,dx)/(2*math.pi)%1,
    render_layer="light-effect",animation_speed=hue=="prism" and .85 or .3}
end
return ports
