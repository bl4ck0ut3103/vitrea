-- Factorio validates the old research queue before Lua migrations. Moving
-- only its first entry loses the progress on every dependent lab branch.
-- Keep the scope fixed to the IDs in the 1.1.1 migration maps.
local branches = {
  "advanced-photovoltaics", "amplifying-splitter", "beam-splitting",
  "concentrator-solar-panel", "converter-efficiency", "crystal-lance-magazine",
  "crystal-lance-shells", "crystal-reinforcement", "fissure-dynamo", "industrial-metrology",
  "laser-turret-efficiency", "laser-turret-multi-targeting-1",
  "laser-turret-multi-targeting-2", "optical-reconnaissance", "optical-science-pack",
  "optical-switch", "photonic-circuitry", "precision-dispensing", "precision-fibre-optics",
  "prism-turret", "prism-turret-blind-duration-1", "prism-turret-blind-duration-2",
  "prism-turret-blind-radius-1", "prism-turret-blind-radius-2",
  "prism-turret-shooting-speed-1", "prism-turret-shooting-speed-2", "pulse-energy-storage",
  "quartz-sabot-magazine", "quartz-sabot-shells", "resonance-beacon", "resonance-suppression",
  "seismic-insulation", "seismic-sensor", "shotgun-turret", "solar-kiln", "spectrum-reactor",
  "ultra-low-loss-fibre-optics", "vacuum-fining", "wavelength-converter"
}
local records = {}
for _, id in ipairs(branches) do
  local tech = data.raw.technology["vitrea-" .. id]
  local unit = table.deepcopy(tech.unit)
  local level = id:match("^prism%-turret%-.+%-([12])$")
  -- The loader discards partial progress above the new cost. Read it at
  -- the old price first. Earlier test saves already contain the original
  -- empty archives, so the new holmium gate needs fresh destination IDs.
  if level then unit.count = 1000 * tonumber(level) end
  records[#records+1] = {
    type = "technology", name = "vitrea-archive-" .. id .. (level and "-prior" or "-pre-wafer"),
    localised_name = {"technology-name." .. tech.name},
    icon = "__vitrea__/icons/prismatic-crystal.png", icon_size = 64,
    enabled = false, hidden = true, hidden_in_factoriopedia = true,
    unit = unit, max_level = tech.max_level, effects = {}
  }
  if level then
    -- Test builds that already applied the discount use current costs.
    -- These upgrades also depend on a technology moved by the wafer map.
    local discounted = table.deepcopy(records[#records])
    discounted.name = "vitrea-archive-" .. id .. "-pre-wafer"
    discounted.unit = table.deepcopy(tech.unit)
    records[#records+1] = discounted
  end
end
data:extend(records)
