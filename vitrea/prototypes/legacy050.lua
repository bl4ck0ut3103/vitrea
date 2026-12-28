-- Save loader only. Keeping the original ingredients lets Factorio deserialize
-- every slot before the one-time Lua migration puts back the new recipes.
local function legacy(id,parts)
  local r=table.deepcopy(data.raw.recipe["vitrea-"..id])
  r.name="vitrea-legacy-"..id
  r.enabled=false
  r.hidden=true
  r.hide_from_player_crafting=true
  r.hidden_in_factoriopedia=true
  r.allow_as_intermediate=false
  r.allow_decomposition=false
  r.auto_recycle=false
  r.localised_name={"item-name.vitrea-"..id}
  r.ingredients={}
  for i,p in ipairs(parts) do
    r.ingredients[i]={type="item",name=p[1],amount=p[2]}
  end
  if id=="industrial-diamond" then r.categories={"metallurgy"} end
  data:extend{r}
end
legacy("industrial-diamond",{{"carbon",4},{"iron-plate",1}})
legacy("diamond-drill-bit",{{"vitrea-industrial-diamond",2},{"steel-plate",2},{"tungsten-carbide",1}})
legacy("solar-kiln",{{"vitrea-thermal-matrix",40},{"vitrea-concentrator-solar-panel",24},
  {"steel-plate",200},{"copper-plate",200},{"electric-engine-unit",40},{"processing-unit",30}})
legacy("fissure-dynamo",{{"vitrea-induction-coil",12},{"copper-plate",300},{"steel-plate",250},
  {"supercapacitor",80},{"vitrea-prism-core",60},{"processing-unit",50},{"tungsten-plate",80}})
legacy("spectrum-reactor",{{"vitrea-induction-coil",24},{"vitrea-thermal-matrix",60},{"vitrea-prism-core",200},
  {"supercapacitor",160},{"tungsten-plate",250},{"steel-plate",400},{"processing-unit",100},{"vitrea-light-collector",2}})
