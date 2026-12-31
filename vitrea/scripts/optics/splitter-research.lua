-- One native unlock per branch would mean OR. Keep the 50% recipe native
-- and check the whole upgrade chain only when research changes.
local grades=require("shared.fibre-grades").list
local relevant={}
for _,grade in ipairs(grades) do relevant[grade.splitter_research]=true end

local function sync(force)
  local ready=force.technologies[grades[1].splitter_research].researched
  for i=2,#grades do
    local grade=grades[i]
    ready=ready and force.technologies[grade.splitter_research].researched
    local recipe=force.recipes[grade.splitter]
    if recipe.enabled~=ready then recipe.enabled=ready end
  end
end

local function research(event)
  if relevant[event.research.name] then sync(event.research.force) end
end
local function reset(event) sync(event.force) end
local V=defines.events
return {
  init=function()
    for _,force in pairs(game.forces) do sync(force) end
  end,
  events={
    [V.on_research_finished]=research,
    [V.on_research_reversed]=research,
    [V.on_technology_effects_reset]=reset,
    [V.on_force_reset]=reset,
    [V.on_forces_merged]=function(event) sync(event.destination) end
  }
}
