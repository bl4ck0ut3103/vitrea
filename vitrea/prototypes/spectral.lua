-- Limit the changes to Vitrea's own recipes. A shared furnace or assembler
-- recipe needs light only when it is actually run in the Glassworks.
local S=require("shared.spectral")
local minimum=tostring(math.floor(S.threshold*100+.5))
local function description(recipe)
  local fields=table.deepcopy(recipe.custom_tooltip_fields or {})
  recipe.custom_tooltip_fields=fields
  -- Combined recipe/item pages show custom fields above the ingredients.
  fields[#fields+1]={order=1,name={"vitrea-spectral.light"},value={"vitrea-spectral.any",minimum},
    show_in_tooltip=true,show_in_factoriopedia=true}
  local light={"vitrea-spectral.recipe"}
  local page=recipe.factoriopedia_description
  recipe.factoriopedia_description=page and {"",page,"\n",light} or light
end
for name,r in pairs(data.raw.recipe) do
  if name:sub(1,7)=="vitrea-" and not r.hidden then
    for _,category in ipairs(r.categories or {}) do
      if category=="vitrea-glassworking" then description(r) break end
    end
  end
end
