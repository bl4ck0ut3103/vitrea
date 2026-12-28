-- The save loader drops incomplete research if the new prerequisites
-- are not already complete before Lua migrations. Six retired, invisible
-- lab records let it deserialize work in both mining branches. They have
-- no effects, no trigger and cannot be selected by the player.
local function remember(id)
  local source = id == "crystal-excavator" and "photothermal-compression" or id
  local t = table.deepcopy(data.raw.technology["vitrea-" .. source])
  t.name = "vitrea-legacy-" .. id
  t.localised_name = {"technology-name.vitrea-" .. source}
  t.enabled, t.hidden, t.hidden_in_factoriopedia = false, true, true
  t.effects, t.prerequisites = {}, nil
  if id == "crystal-excavator" then t.unit.count = 500 end
  data:extend{t}
end
for _, id in ipairs{"crystal-excavator", "crystal-lance-magazine", "seismic-insulation",
                    "resonance-suppression", "fissure-dynamo", "spectrum-reactor"} do
  remember(id)
end
