-- A planet keeps its own generator in the save. Only migrate the defaults
-- that Vitrea installed, without touching generated chunks or existing ore.
local planet=require("scripts.world.planet")
local M={}
local retired={["iron-ore"]="iron",["copper-ore"]="copper",["crude-oil"]="oil"}
local function migrate_ores(map)
  local entities=map.autoplace_settings and map.autoplace_settings.entity
  local exp=map.property_expression_names
  if not (entities and entities.settings and exp) then return false end
  local changed=false
  for name,code in pairs(retired) do
    local entry=entities.settings[name]
    local key="entity:"..name..":"
    -- Even a vanilla ore can now belong to another mod. Require both
    -- original Vitrea expressions and the unmodified entity settings.
    if entry and entry.frequency==1 and entry.size==1 and entry.richness==1
      and exp[key.."probability"]=="vt_"..code.."_mask"
      and exp[key.."richness"]=="vt_"..code.."_yield" then
      entities.settings[name]=nil
      exp[key.."probability"],exp[key.."richness"]=nil,nil
      local control="vitrea_"..code
      if map.autoplace_controls and not prototypes.autoplace_control[control] then
        map.autoplace_controls[control]=nil
      end
      changed=true
    end
  end
  if changed then entities.treat_missing_as_default=false end
  return changed
end
function M.init(previous)
  if not previous or helpers.compare_versions(previous,"0.5.0")>=0 then return end
  local s=planet.surface()
  if not s then return end
  local map=s.map_gen_settings
  local changed=helpers.compare_versions(previous,"0.3.1")<0 and migrate_ores(map)
  -- 0.4.0 emitted the neutral cliff block shown below. Only upgrade this
  -- exact default. A disabled slider or a foreign cliff setup is intentional.
  -- Existing chunks stay untouched and retain all their buildings.
  local c=map.cliff_settings
  local exp=map.property_expression_names or {}
  local neutral=not c or ((not c.name or c.name=="" or c.name=="cliff")
    and (not c.control or c.control=="") and c.cliff_elevation_0==10
    and c.cliff_elevation_interval==40 and c.cliff_smoothing==1 and c.richness==1)
  if neutral and not exp.cliff_elevation and not exp.cliffiness then
    local defaults=s.planet.prototype.map_gen_settings
    local replacement=defaults and defaults.cliff_settings
    local expressions=defaults and defaults.property_expression_names
    if replacement and replacement.name=="vitrea-crystal-cliff" and expressions
      and expressions.cliff_elevation and expressions.cliffiness then
      map.cliff_settings=replacement
      exp.cliff_elevation=expressions.cliff_elevation
      exp.cliffiness=expressions.cliffiness
      map.property_expression_names=exp
      changed=true
    end
  end
  if changed then s.map_gen_settings=map end
end
return M
