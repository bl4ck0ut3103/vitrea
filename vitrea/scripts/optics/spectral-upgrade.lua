-- List interrupted Glassworks on demand. A spare input is sufficient
-- for every recipe, so old warnings about missing partners are obsolete.
local S=require("shared.spectral")
local limit=5

commands.add_command("vitrea-light-check",{"vitrea-spectral.help"},function(event)
  if not event.player_index then return end
  local player=game.get_player(event.player_index)
  local shops=storage.vitrea_optics.shops
  local ids={}
  for id,r in pairs(shops) do
    local e=r.entity
    if r.reason and e.valid and e.name=="vitrea-glassworks" and e.force==player.force and e.get_recipe() then
      ids[#ids+1]=id
    end
  end
  if #ids==0 then
    player.print({"vitrea-spectral.none"})
    return
  end
  table.sort(ids)
  local pages=math.ceil(#ids/limit)
  local page=math.max(1,math.min(pages,math.floor(tonumber(event.parameter) or 1)))
  player.print({"vitrea-spectral.page",#ids,page,pages})
  for n=(page-1)*limit+1,math.min(page*limit,#ids) do
    local e=shops[ids[n]].entity
    local p=e.position
    local gps="[gps="..p.x..","..p.y..","..e.surface.name.."]"
    player.print({"vitrea-spectral.link",e.get_recipe().name,gps,S.requirement()})
  end
end)
return {}
