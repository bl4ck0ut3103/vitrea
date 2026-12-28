-- Research uses its own large illustrations. Keep inventory and recipe
-- sprites independent, so the detailed models stay legible in the tree.
local art={
  ["planet-discovery-vitrea"]="discovery",
  ["vitrea-glassworks"]="glassworks",
  ["vitrea-optical-processing"]="optical-processing",
  ["vitrea-photothermal-compression"]="photothermal-compression",
  ["vitrea-crystal-excavator"]="crystal-excavator",
  ["vitrea-optical-science-pack"]="optical-science",
  ["vitrea-precision-dispensing"]="precision",
  ["vitrea-industrial-metrology"]="metrology",
  ["vitrea-beam-splitting"]="beam-splitting",
  ["vitrea-concentrator-solar-panel"]="concentrator",
  ["vitrea-prism-turret"]="prism-turret",
  ["vitrea-laser-turret-multi-targeting-1"]="targets-2",
  ["vitrea-laser-turret-multi-targeting-2"]="targets-3",
  ["vitrea-laser-turret-efficiency"]="efficiency",
  ["vitrea-prism-turret-blind-radius-1"]="radius-1",
  ["vitrea-prism-turret-blind-radius-2"]="radius-2",
  ["vitrea-prism-turret-shooting-speed-1"]="speed-1",
  ["vitrea-prism-turret-shooting-speed-2"]="speed-2",
  ["vitrea-prism-turret-blind-duration-1"]="duration-1",
  ["vitrea-prism-turret-blind-duration-2"]="duration-2"
}
return function(t)
  local key=assert(art[t.name],t.name)
  t.icon="__vitrea__/graphics/technology/"..key..".png"
  t.icon_size=512
  for _,effect in ipairs(t.effects) do
    if effect.type=="nothing" then
      effect.icon,effect.icon_size=t.icon,t.icon_size
    end
  end
  return t
end
