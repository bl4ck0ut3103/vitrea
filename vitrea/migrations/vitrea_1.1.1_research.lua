-- Restore completed work and progress percentages from both migration maps.
-- A prerequisite can already be complete on these saves even though the
-- player hasn't mined a crystal. Hold only the remaining Vitrea research.
for _, force in pairs(game.forces) do
  local tech = force.technologies
  local queue, progress = force.research_queue, force.research_progress
  local archive, pending, keep, completed = {}, {}, {}, false
  local extracted = tech["vitrea-prismatic-extraction"].researched
  local waiting = not extracted
  for name, old in pairs(tech) do
    local id = name:match("^vitrea%-archive%-(.+)$")
    if id then archive[name] = tech["vitrea-" .. id:gsub("%-prior$", ""):gsub("%-pre%-wafer$", "")] end
  end
  for _, step in ipairs(queue) do
    local target = archive[step.name]
    if target and target.name == "vitrea-optical-science-pack" and not tech["holmium-processing"].researched then
      waiting = true
    end
    if target and waiting then pending[#pending+1] = target.name
    else keep[#keep+1] = target or step end
  end
  -- Remove archived projects before resetting the old entries. Preserve
  -- unrelated research, including its currently active progress.
  if #pending > 0 then force.research_queue = keep end
  for name, target in pairs(archive) do
    local old = tech[name]
    if old.level > target.level then target.level = old.level end
    if old.researched then target.researched = true end
    if target.researched then completed = true end
    local paid = old == queue[1] and progress or old.saved_progress
    if paid > 0 and not target.researched then target.saved_progress = paid end
    old.saved_progress = 0
    old.researched = false
    old.enabled = false
  end
  if #pending == 0 and extracted then
    -- Assign only after restoring prerequisites and progress.
    force.research_queue = keep
  elseif #pending > 0 then
    storage.vitrea_mining_queue = storage.vitrea_mining_queue or {}
    storage.vitrea_mining_queue[force.index] = pending
  end
  if completed and not extracted then
    -- Earlier test builds may already be holding the other research branches.
    storage.vitrea_extraction_hold = storage.vitrea_extraction_hold or {}
    local held = storage.vitrea_extraction_hold[force.index] or {}
    for _, target in pairs(archive) do
      if not target.researched and target.enabled then
        held[#held+1] = target.name
        target.enabled = false
      end
    end
    storage.vitrea_extraction_hold[force.index] = held
  end
end
