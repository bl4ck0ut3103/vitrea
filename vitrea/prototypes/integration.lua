-- Other prototypes may share the same list. Only detach it if we add an entry.
local M = {}
function M.append_once(prototype, field, entry, matches)
  if not prototype then return end
  local list = prototype[field] or {}
  for _, current in ipairs(list) do
    if current == entry or (matches and matches(current)) then return end
  end
  local copy = table.deepcopy(list)
  copy[#copy + 1] = entry
  prototype[field] = copy
end

-- Preserve layered icons, including any tints already set by an icon pack.
function M.badged_icons(source, tint, badge)
  local icons = source.icons and table.deepcopy(source.icons)
    or {{icon = source.icon, icon_size = source.icon_size or 64}}
  icons[1].tint = icons[1].tint or tint
  icons[#icons + 1] = badge
  return icons
end
return M
