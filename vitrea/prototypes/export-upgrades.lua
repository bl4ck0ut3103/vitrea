-- Give other mods the first choice of upgrade path. A template's footprint
-- or replacement group may also have changed since we copied it in data.lua.
local function fallback(kind, base, upgrade)
  local source, target = data.raw[kind][base], data.raw[kind][upgrade]
  if not source or not target or source.next_upgrade or not source.minable then return end
  if not source.fast_replaceable_group or source.hidden or target.hidden then return end
  for _, flag in ipairs(source.flags or {}) do
    if flag == "not-upgradable" then return end
  end
  if source.fast_replaceable_group ~= target.fast_replaceable_group then return end
  if not table.compare(source.collision_box or {}, target.collision_box or {}) then return end
  if not table.compare(source.collision_mask or {}, target.collision_mask or {}) then return end
  if data.raw.item[upgrade] and data.raw.item[upgrade].place_result == upgrade then
    source.next_upgrade = upgrade
  end
end
fallback("solar-panel", "vitrea-concentrator-solar-panel", "vitrea-tandem-solar-panel")
fallback("radar", "radar", "vitrea-optical-radar")
fallback("accumulator", "accumulator", "vitrea-pulse-accumulator")
fallback("wall", "stone-wall", "vitrea-crystal-wall")
fallback("gate", "gate", "vitrea-crystal-gate")
