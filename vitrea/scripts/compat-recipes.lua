-- A blueprint or saved ghost may still mention one of the retired recipes.
-- Wait for its actual assembling machine to exist. Replacing the ghost would
-- discard circuit settings, orientation, module requests and blueprint links.
local M={events={}}
local V=defines.events
local prefix="vitrea-legacy-"
local function return_items(e,items,id)
  local input=e.get_inventory(defines.inventory.crafter_input)
  local output=e.get_inventory(defines.inventory.crafter_output)
  for _,stack in ipairs(items) do
    local inv=stack.name==id and output or input
    if inv and inv.valid then
      stack.count=stack.count-inv.insert(stack)
    end
    if stack.count>0 then
      e.surface.spill_item_stack{position=e.position,stack=stack,force=e.force,
        allow_belts=false,max_radius=8,use_start_position_on_failure=true,drop_full_stack=true}
    end
  end
end

local function convert(e)
  local recipe,quality=e.get_recipe()
  if not recipe or recipe.name:sub(1,#prefix)~=prefix then return end
  local id="vitrea-"..recipe.name:sub(#prefix+1)
  -- A Foundry cannot run the new steam process.
  local next_id=id
  if id=="vitrea-industrial-diamond" then next_id=nil end
  local direction=e.direction
  local items=e.set_recipe(next_id,quality)
  if e.direction~=direction then e.direction=direction end
  return_items(e,items,id)
end
function M.init()
  local old=storage.vitrea_legacy050
  local fibre=storage.vitrea_legacy110
  if not (old or fibre) then return end
  storage.vitrea_legacy050=nil
  storage.vitrea_legacy110=nil
  for _,force in pairs(game.forces) do
    if old then
      for _,id in ipairs{"industrial-diamond","diamond-drill-bit","solar-kiln","fissure-dynamo","spectrum-reactor"} do
        force.recipes[prefix..id].enabled=false
      end
    end
    if fibre then
      force.recipes[prefix.."light-guide"].enabled=false
      local tech=force.technologies["vitrea-optical-processing"]
      if tech and tech.researched then
        force.recipes["vitrea-glass-fibre"].enabled=true
        force.recipes["vitrea-light-guide"].enabled=true
      end
    end
  end
  for _,surface in pairs(game.surfaces) do
    for _,e in ipairs(surface.find_entities_filtered{type="assembling-machine"}) do convert(e) end
  end
end
local function built(ev)
  local e=ev.destination or ev.entity
  if e and e.valid and e.type=="assembling-machine" then convert(e) end
end
for _,id in ipairs{V.on_built_entity,V.on_robot_built_entity,V.script_raised_built,V.script_raised_revive,
    V.on_entity_cloned,V.on_entity_settings_pasted,V.on_player_rotated_entity,V.on_player_flipped_entity} do
  M.events[id]=built
end

-- A migrated queue can cross the new craft trigger only once the player
-- finishes a drill bit. Appending requests normal lab work with the same
-- prerequisites and costs. Cancelling research also cancels this intent.
local function take_queue(index)
  local queues=storage.vitrea_mining_queue
  if not queues then return end
  local pending=queues[index]
  queues[index]=nil
  if not next(queues) then storage.vitrea_mining_queue=nil end
  return pending
end
M.events[V.on_research_finished]=function(ev)
  if not storage.vitrea_mining_queue or ev.research.name~="vitrea-crystal-excavator" then return end
  local force=ev.research.force
  local pending=take_queue(force.index)
  if pending and force.research_enabled then
    for _,id in ipairs(pending) do force.add_research(id) end
  end
end
M.events[V.on_research_cancelled]=function(ev) take_queue(ev.force.index) end
M.events[V.on_force_reset]=function(ev) take_queue(ev.force.index) end
M.events[V.on_forces_merged]=function(ev) take_queue(ev.source_index) end
return M
