-- Restore the 1.0 recipe filters while the game deserializes existing inputs.
-- The compatibility hook returns any surplus with original item qualities.
local r=table.deepcopy(data.raw.recipe["vitrea-light-guide"])
r.name="vitrea-legacy-light-guide"
r.categories={"crafting"}
r.ingredients={{type="item",name="vitrea-glass",amount=1},{type="item",name="iron-plate",amount=2}}
r.enabled=false
r.hidden=true
r.hidden_in_factoriopedia=true
r.hide_from_player_crafting=true
r.allow_as_intermediate=false
r.allow_decomposition=false
r.auto_recycle=false
r.localised_name={"item-name.vitrea-light-guide"}
data:extend{r}
