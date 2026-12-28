-- Product at inventory scale. Put the source in the upper left to leave
-- the bottom corners free for quality and stack counts. Keep layered art.
local function layers(object)
  if object.icons then return table.deepcopy(object.icons) end
  return {{icon=object.icon,icon_size=object.icon_size or 64}}
end
return function(product,source)
  local icons=layers(assert(data.raw.item[product],product))
  local badge=layers(type(source)=="table" and source or assert(data.raw.item[source],source))
  local fraction=15/32
  for i,layer in ipairs(badge) do
    local offset=layer.shift or {}
    layer.scale=(layer.scale or 32/(layer.icon_size or 64))*fraction
    layer.shift={-8+(offset.x or offset[1] or 0)*fraction,-8+(offset.y or offset[2] or 0)*fraction}
    layer.floating=true
    if i==1 then layer.draw_background=true end
    icons[#icons+1]=layer
  end
  return icons
end
