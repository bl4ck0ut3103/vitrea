-- Shifts start at the neighbouring pipe centre, not at the centre of the
-- machine. The cap and its supporting collar form a single Blender pass.
local path="__vitrea__/graphics/industry/"
return function(box,glass,boiler)
  local shoulders,covers={},{}
  -- The rear latches clear the tops of the three different housings.
  -- With a real pipe in place the rear sleeve stops at the pipe itself.
  local rear=glass and -.89 or boiler and -.02 or -.34
  local back_cap=glass and -1.05 or boiler and -.17 or -.52
  local mount={
    north={0,rear,0,back_cap},
    -- Centre the sleeve and its closed counterpart on the pipe shaft.
    east={-.49,.002,-.405,.012},
    south={0,-.54,0,-.472},
    west={.49,.002,.405,.012}
  }
  for dir,p in pairs(mount) do
    local function view(closed)
      local layers={}
      local function add(name,size,x,y,scale,shadow)
        layers[#layers+1]={filename=path..name..".png",size=size,scale=scale,shift={x,y},
          draw_as_shadow=shadow,tint=shadow and {r=0,g=0,b=0,a=.65} or nil}
      end
      if glass and dir=="south" then add("coolant",96,0,-1.23,.5) end
      if glass and dir=="north" then add("sleeve-north",144,0,-.36,.569) end
      local x,y=closed and p[3] or p[1],closed and p[4] or p[2]
      local name=(closed and "cap-" or "sleeve-")..dir
      local scale=closed and .59 or .569
      if dir~="north" then add(name,144,x+.16,y+.10,scale,true) end
      add(name,144,x,y,scale)
      return {layers=layers}
    end
    shoulders[dir],covers[dir]=view(false),view(true)
  end
  -- With a solid recipe Factorio disables the fluid box and pipe_picture.
  -- Each blind flange therefore includes its own complete mounting.
  box.pipe_picture=shoulders
  box.pipe_covers=covers
  box.always_draw_covers=true
  box.draw_only_when_connected=true
  box.secondary_draw_orders={north=-1,south=glass and -1 or 1,east=glass and -1 or 1,west=glass and -1 or 1}
  return box
end
