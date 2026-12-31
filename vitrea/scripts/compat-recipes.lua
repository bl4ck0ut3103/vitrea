-- A blueprint or saved ghost may still mention one of the retired recipes.
-- Wait for its actual assembling machine to exist. Replacing the ghost would
-- discard circuit settings, orientation, module requests and blueprint links.
local M={events={}}
local V=defines.events
local prefix="vitrea-legacy-"
local retired={"industrial-diamond","diamond-drill-bit","solar-kiln","fissure-dynamo","spectrum-reactor"}
local replacements={[prefix.."light-guide"]="vitrea-light-guide"}
for _,id in ipairs(retired) do replacements[prefix..id]="vitrea-"..id end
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
  local id=recipe and replacements[recipe.name]
  if not id then return end
  -- A Foundry cannot run the new steam process.
  local next_id=id
  if id=="vitrea-industrial-diamond" then next_id=nil end
  local direction=e.direction
  local items=e.set_recipe(next_id,quality)
  if e.direction~=direction then e.direction=direction end
  return_items(e,items,id)
end

-- Restore only effects first introduced after this save. Mod changes must
-- not reset recipe flags a scenario set after researching the technology.
local function unlock(force,technology,recipes)
  local tech=force.technologies["vitrea-"..technology]
  if not (tech and tech.researched) then return end
  for _,effect in pairs(tech.prototype.effects or {}) do
    if effect.type=="unlock-recipe" then
      for _,id in ipairs(recipes) do
        if effect.recipe=="vitrea-"..id then force.recipes[effect.recipe].enabled=true end
      end
    end
  end
end
function M.init(previous)
  local old=storage.vitrea_legacy050
  local fibre=storage.vitrea_legacy110
  if not (old or fibre) then return end
  storage.vitrea_legacy050=nil
  storage.vitrea_legacy110=nil
  if not previous then return end
  for _,force in pairs(game.forces) do
    if old then
      for _,id in ipairs(retired) do
        force.recipes[prefix..id].enabled=false
      end
      if helpers.compare_versions(previous,"0.2.11")<0 then
        unlock(force,"optical-processing",{"light-bridge"})
      end
      unlock(force,"photothermal-compression",{"light-boiler","diamond-press","photothermal-steam",
        "cut-diamond"})
      -- Thermal matrix already belonged to the kiln from 0.3.8 onwards.
      local kiln=force.technologies["vitrea-solar-kiln"]
      if not (kiln and kiln.researched) then
        unlock(force,"photothermal-compression",{"thermal-matrix"})
      end
      unlock(force,"solar-kiln",{"solar-receiver"})
      unlock(force,"fissure-dynamo",{"capacitor-bank"})
      unlock(force,"spectrum-reactor",{"resonance-chamber"})
    end
    if fibre then
      force.recipes[prefix.."light-guide"].enabled=false
      unlock(force,"optical-processing",{"glass-fibre","light-guide"})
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

-- Resume saved lab work as its new triggers become available. Cancelling
-- research also cancels the request to resume the old queue.
local function clear_queue(index)
  local queues=storage.vitrea_mining_queue
  if not queues then return end
  queues[index]=nil
  if not next(queues) then storage.vitrea_mining_queue=nil end
end
local function release(index,force)
  local holds=storage.vitrea_extraction_hold
  if not (holds and holds[index]) then return end
  if force then
    for _,id in ipairs(holds[index]) do
      if force.technologies[id] then force.technologies[id].enabled=true end
    end
  end
  holds[index]=nil
  if not next(holds) then storage.vitrea_extraction_hold=nil end
end
local function resume(force,pending)
  local tech=force.technologies
  if not force.research_enabled or not tech["vitrea-prismatic-extraction"].researched then return end
  -- Consume only the accepted prefix. The tail stays in migration order
  -- while Holmium processing or a temporary scenario lock is outstanding.
  while pending[1] do
    local id=pending[1]
    local project=tech[id]
    if project and not project.researched then
      if id=="vitrea-optical-science-pack" and not tech["holmium-processing"].researched then return end
      if not project.enabled or not force.add_research(id) then return end
    end
    table.remove(pending,1)
  end
  clear_queue(force.index)
end
M.events[V.on_research_finished]=function(ev)
  local name=ev.research.name
  if name~="vitrea-prismatic-extraction" and name~="holmium-processing" then return end
  local force=ev.research.force
  if not force.technologies["vitrea-prismatic-extraction"].researched then return end
  release(force.index,force)
  local queues=storage.vitrea_mining_queue
  if queues and queues[force.index] then resume(force,queues[force.index]) end
end
function M.tick(ev)
  -- Changing research_enabled raises no research event. Only saves that
  -- still have deferred work need to retry after both triggers have fired.
  if ev.tick%60~=0 then return end
  local queues=storage.vitrea_mining_queue
  if not queues then return end
  for index,pending in pairs(queues) do
    local force=game.forces[index]
    if force then resume(force,pending) else clear_queue(index) end
  end
end
M.events[V.on_research_cancelled]=function(ev) clear_queue(ev.force.index) end
M.events[V.on_force_reset]=function(ev) clear_queue(ev.force.index) release(ev.force.index) end
M.events[V.on_forces_merged]=function(ev) clear_queue(ev.source_index) release(ev.source_index) end
return M
