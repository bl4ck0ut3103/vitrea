-- A splitter has two diagonal mirror planes. Its native combinator keeps
-- N/S versus E/W when a blueprint is reflected, but a diagonal switches
-- planes on exactly one reflection. Correct the ghost before bot delivery.
local M={events={}}
local optics,paint=require("scripts.optics.optics"),require("scripts.paint")
local V=defines.events
local flipped={}
local diagonal={["vitrea-beam-splitter"]=true,["vitrea-mirror"]=true}
local function reflect(e)
  if not (e and e.valid) then return end
  local name=e.type=="entity-ghost" and e.ghost_name or e.name
  -- Native combinators reflect a cardinal vector. A prism instead reflects
  -- around a diagonal. The extra quarter turn switches the diagonal.
  -- H maps d to 4-d and V maps d to 12-d. Either operation is self-inverse.
  if diagonal[name] then e.direction=(e.direction+4)%16 end
end
-- Registered before optics and paint, so all listeners see the final pose.
M.events[V.on_player_flipped_entity]=function(ev) reflect(ev.entity) end

M.events[V.on_pre_build]=function(ev)
  local id=ev.player_index
  flipped[id]=nil
  if ev.flip_horizontal~=ev.flip_vertical then
    -- Covers a held item or ghost as well as a blueprint in a book.
    flipped[id]=ev.tick
  end
end

local function adjust(ev)
  if not ev.player_index or flipped[ev.player_index]~=ev.tick then return end
  reflect(ev.entity)
end

M.events[V.on_built_entity]=adjust
M.events[V.on_blueprint_settings_pasted]=function(ev)
  adjust(ev)
  -- A superforce paste may turn a device without a separate rotation event.
  if paint.sync(ev.entity,true) then optics.events[V.on_player_rotated_entity](ev) end
end
function M.tick(ev)
  -- LuaEntity.rotate() without a player does not raise an event. Active
  -- devices already have their own direction checks. Only inspect the
  -- passive optical fixtures here, never the guides or solar panels.
  if ev.tick%10~=0 then return end
  for _,row in pairs(storage.vitrea_paint.passive) do
    local e=row.entity
    if e.valid and row.direction~=e.direction then
      paint.sync(e,false)
      optics.reindex(e)
    end
  end
end
M.events[V.on_player_removed]=function(ev) flipped[ev.player_index]=nil end
return M
