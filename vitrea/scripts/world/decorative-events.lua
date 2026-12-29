-- Landing and landscape keep their own event slots and clearance masks.
local planet=require("scripts.world.planet")
local E=defines.events
return function(events,clear)
  local function built(event)
    local e=event.destination or event.entity
    if not (e and e.valid and planet.is_vitrea(e.surface)) then return end
    if e.type=="entity-ghost" or e.type=="tile-ghost" or e.type=="character" or
       e.type=="unit" or e.type=="resource" then return end
    local b=e.bounding_box
    clear(e.surface,b.left_top.x,b.left_top.y,b.right_bottom.x,b.right_bottom.y)
  end
  for _,id in ipairs{E.on_built_entity,E.on_robot_built_entity,E.on_entity_cloned,
                     E.script_raised_built,E.script_raised_revive} do events[id]=built end
  local function paved(event)
    local s=game.surfaces[event.surface_index]
    if not planet.is_vitrea(s) then return end
    for _,t in ipairs(event.tiles) do
      local p=t.position
      clear(s,p.x,p.y,p.x+1,p.y+1)
    end
  end
  for _,id in ipairs{E.on_player_built_tile,E.on_robot_built_tile,E.script_raised_set_tiles} do
    events[id]=paved
  end
end
