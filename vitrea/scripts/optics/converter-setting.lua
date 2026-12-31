-- The converter stores its manual wavelength in a disabled, ungrouped
-- section. A blueprint can also carry unrelated sections from older ghosts.
-- Look up the setting without mutating either a ghost or a shared group.
local bands=require("shared.config.wavelengths").bands
return function(control)
  if not control then return end
  local legacy,empty
  for i=1,control.sections_count do
    local s=control.get_section(i)
    if s and s.is_manual and s.group=="" then
      local v=s.get_slot(1)
      if v and v.value and v.value.name=="signal-W" and bands[v.min] then
        if not s.active and s.filters_count==1 then return v.min,s end
        -- Older blueprints read slot one even if other signals shared it.
        -- Keep the value but leave those filters alone when tuning again.
        if i==1 then legacy=v.min end
      elseif i==1 and s.filters_count==0 then empty=s end
    end
  end
  return legacy,empty
end
