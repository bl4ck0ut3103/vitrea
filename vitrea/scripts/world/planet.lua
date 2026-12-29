-- A scenario can already own a surface named "vitrea" when the mod is added.
-- A surface property or name alone does not link that surface to the planet.
local M={}
function M.is_vitrea(surface)
  local owner=surface and surface.valid and surface.planet
  return owner and owner.name=="vitrea"
end
function M.surface()
  local planet=game.planets.vitrea
  local surface=planet and planet.surface
  if M.is_vitrea(surface) then return surface end
end
return M
