-- Four cardinal orientations, optionally mirrored around the forward axis.
-- Coordinates are inside the 2x2 casting. The first guide is one step beyond.
local S={name="vitrea-optical-switch"}
function S.pose(e)
  return math.floor((e.direction+2)/4)%4+(e.mirroring and 4 or 0)
end
function S.ports(e)
  local p=e.position
  local direction=S.pose(e)%4
  local function at(x,y,d)
    if e.mirroring then x,d=-x,-d end
    for _=1,direction do x,y=-y,x end
    return {x=p.x+x,y=p.y+y,dir=(d+direction)%4}
  end
  return {input=at(-.5,.5,2),a=at(-.5,-.5,0),b=at(.5,-.5,1)}
end
-- The unused native recipe-completion selector is blueprintable. There
-- are no craftable recipes or output signals in this optical instrument.
function S.manual(e)
  local cb=e.get_control_behavior()
  local s=cb and cb.circuit_recipe_finished_signal
  return s and s.name=="signal-B" and "b" or "a"
end
function S.selected(e)
  local row=storage.vitrea_switches and storage.vitrea_switches[e.unit_number]
  return row and row.selected or nil
end
return S
