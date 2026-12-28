-- Only older saves load these records. Changing a lab technology directly
-- into a craft trigger would discard its current queue and suspended work.
local mining = "crystal-excavator"
local compression = "vitrea-photothermal-compression"
local branches = {mining, "crystal-lance-magazine", "seismic-insulation",
                  "resonance-suppression", "fissure-dynamo", "spectrum-reactor"}
for _,force in pairs(game.forces) do
  local tech = force.technologies
  local queue, transfer, active, replace = force.research_queue, {}, force.research_progress, false
  for _,id in ipairs(branches) do
    transfer["vitrea-legacy-" .. id] = tech[id == mining and compression or "vitrea-" .. id]
  end
  for _,step in ipairs(queue) do
    if transfer[step.name] then replace = true end
  end
  if replace then force.research_queue = {} end

  -- These recipes belonged to Glassworks itself until 0.5.1.
  if tech["vitrea-glassworks"].researched then
    tech["vitrea-optical-processing"].researched = true
  end
  for _,id in ipairs(branches) do
    local old = tech["vitrea-legacy-" .. id]
    local current = transfer[old.name]
    local progress = old == queue[1] and active or old.saved_progress
    if id == "resonance-suppression" and old.level > current.level then current.level = old.level end
    if old.researched then
      current.researched = true
      if id == mining then tech["vitrea-crystal-excavator"].researched = true end
    elseif progress > 0 then
      -- Credit absolute work, so 375 of 500 packs become 375 of 400.
      -- Only a previously completed excavator bypasses the new bit trigger.
      progress = progress * old.research_unit_count / current.research_unit_count
      if progress >= 1 then current.researched = true
      else current.saved_progress = progress end
    end
    old.saved_progress = 0
    old.enabled = false
  end
  if replace then
    local restored = {}
    for _,step in ipairs(queue) do
      local new = transfer[step.name] or step
      if not new.researched then restored[#restored+1] = new end
    end
    force.research_queue = restored
    -- In 0.5.0 a player could queue Lance (or another mining branch)
    -- behind the 500-pack Excavator. The new crafting trigger temporarily
    -- makes that entry invalid. Save only explicitly queued follow-ups
    -- which the engine actually dropped, in their original order.
    if not tech["vitrea-crystal-excavator"].researched then
      local accepted, pending, behind = {}, {}, false
      for _,t in ipairs(force.research_queue) do accepted[t.name] = (accepted[t.name] or 0) + 1 end
      for _,step in ipairs(queue) do
        local t = transfer[step.name]
        if t and t.name == compression then
          behind = true
        elseif behind and t and not t.researched then
          if (accepted[t.name] or 0) > 0 then accepted[t.name] = accepted[t.name] - 1
          else pending[#pending+1] = t.name end
        end
      end
      if #pending > 0 then
        storage.vitrea_mining_queue = storage.vitrea_mining_queue or {}
        storage.vitrea_mining_queue[force.index] = pending
      end
    end
  end
end
