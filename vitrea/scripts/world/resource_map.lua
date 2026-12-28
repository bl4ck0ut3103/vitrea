-- Upgraded planets retain their own map generator. Remove obsolete entries
-- there without clearing a surface, an explored chunk or a single deposit.
local M={}
local allowed={coal=true,stone=true,["vitrea-prismatic-sand"]=true,["vitrea-prismatic-crystal"]=true,
  ["vitrea-sulfur-crystal"]=true,["vitrea-carbonic-crystal"]=true}
function M.init()
  local s=game.surfaces.vitrea
  if not s or not s.planet or s.planet.name~="vitrea" then return end
  local map=s.map_gen_settings
  local entities=map.autoplace_settings and map.autoplace_settings.entity
  if not entities then return end
  local changed=entities.treat_missing_as_default~=false
  entities.treat_missing_as_default=false
  for name in pairs(entities.settings or {}) do
    local proto=prototypes.entity[name]
    if proto and proto.type=="resource" and not allowed[name] then
      entities.settings[name]=nil
      changed=true
    end
  end
  for key in pairs(map.property_expression_names or {}) do
    local name=key:match("^entity:([^:]+):")
    local proto=name and prototypes.entity[name]
    if proto and proto.type=="resource" and not allowed[name] then
      map.property_expression_names[key]=nil
      changed=true
    end
  end
  for _,key in ipairs{"vitrea_iron","vitrea_copper","vitrea_oil"} do
    if map.autoplace_controls and map.autoplace_controls[key] then
      map.autoplace_controls[key]=nil
      changed=true
    end
  end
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
    local replacement=defaults.cliff_settings
    if replacement and replacement.name=="vitrea-crystal-cliff" then
      map.cliff_settings=replacement
      exp.cliff_elevation=defaults.property_expression_names.cliff_elevation
      exp.cliffiness=defaults.property_expression_names.cliffiness
      map.property_expression_names=exp
      changed=true
    end
  end
  if changed then s.map_gen_settings=map end
end
return M
