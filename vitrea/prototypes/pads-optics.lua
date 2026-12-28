-- Mount the original, directional optomechanics on stationary levelling
-- shoes. The castings are world-aligned. Only the optics and ports turn.
local foundations = {
  {"light-collector", "collector", 256},
  {"amplifying-splitter", "amplifier", 256},
  {"wavelength-converter", "converter", 384}
}
local root = "__vitrea__/graphics/optical-foundations/"
for _,spec in ipairs(foundations) do
  local prototype = data.raw["constant-combinator"]["vitrea-" .. spec[1]]
  local size = spec[3]
  for _,side in ipairs{"north","east","south","west"} do
    local layers = prototype.sprites[side].layers
    local graphic = root .. spec[2]
    table.insert(layers, 1, {
      filename=graphic .. ".png", width=size, height=size, scale=.5
    })
    table.insert(layers, {
      filename=graphic .. "-shadow.png", width=size, height=size,
      scale=.5, draw_as_shadow=true
    })
  end
end
