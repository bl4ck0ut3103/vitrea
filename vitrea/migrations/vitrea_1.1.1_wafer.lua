-- Applied after the 1.1.1 research archive has restored completed projects.
-- Limit the change to these recipes so other per-force settings survive.
for _, force in pairs(game.forces) do
  local tech, recipes = force.technologies, force.recipes
  if tech["vitrea-prismatic-extraction"].researched then
    recipes["vitrea-crystal-wafer"].enabled = true
  end
  if tech["vitrea-solar-kiln"].researched then
    recipes["vitrea-thermal-storage-core"].enabled = true
    -- Older saves could unlock the matrix via the kiln alone.
    if not tech["vitrea-photothermal-compression"].researched then
      recipes["vitrea-thermal-matrix"].enabled = true
    end
  end
end
