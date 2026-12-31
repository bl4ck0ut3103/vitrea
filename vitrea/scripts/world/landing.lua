-- The safe layout rotates and mirrors with the planet seed. Read the actual
-- two vents from the generated terrain and give the player clickable GPS links.
local planet=require("scripts.world.planet")
local fissures=require("scripts.world.fissures")
local manifest=require("scripts.world.landing-manifest")
local start=require("shared.compact-start")
local S=require("shared.spectral")
local mining=require("shared.config.mining")
local vents_config=require("shared.config.worldgen").start
local M={events={}}
local function site(p)
  return "[gps="..math.floor(p.x)..","..math.floor(p.y)..",vitrea]"
end
local function nearest(s,name)
  local best,dist
  for _,e in ipairs(s.find_entities_filtered{name=name,position={0,0},radius=140}) do
    local p=e.position
    local d=p.x*p.x+p.y*p.y
    if not dist or d<dist then best,dist=p,d end
  end
  return best
end
local hand={"vitrea-sulfur-shard-1","vitrea-sulfur-shard-2","vitrea-sulfur-shard-3"}
local function guide(player)
  local surface=planet.surface()
  if not surface or player.physical_surface~=surface then
    player.print({"vitrea-guide.preflight"})
    return
  end
  player.print({"vitrea-guide.land",S.percent})
  local sulfur=nearest(surface,hand)
  if sulfur then player.print({"vitrea-guide.sulfur",site(sulfur)}) end
  local carbon=nearest(surface,"vitrea-carbonic-crystal")
  local prism=nearest(surface,"vitrea-prismatic-crystal")
  if carbon and prism then player.print({"vitrea-guide.targets",site(carbon),site(prism),mining.power_mw})
  elseif carbon then player.print({"vitrea-guide.carbon",site(carbon),mining.batch,mining.power_mw})
  elseif prism then player.print({"vitrea-guide.excavator",site(prism),mining.power_mw}) end
  local vents=surface.find_entities_filtered{area={{-100,-100},{100,100}},name="vitrea-light-fissure"}
  if #vents~=2 then return end
  local function distance(e)
    local p=e.position
    return math.abs(p.x)+math.abs(p.y)
  end
  if distance(vents[1])>distance(vents[2]) then vents[1],vents[2]=vents[2],vents[1] end
  local function wavelength(e,fallback)
    local saved=fissures.get(e)
    local p=e.position
    return saved and saved.nm or start.wavelength(surface,math.floor(p.x),math.floor(p.y)) or fallback
  end
  local a,b=vents[1].position,vents[2].position
  local g=start.glassworks_site(a,b)
  local function face(p)
    local dir=p.x==g.x and (p.y>g.y and "north" or "south") or (p.x>g.x and "west" or "east")
    return {"vitrea-guide."..dir}
  end
  player.print({"vitrea-guide.align",site(a),face(a),site(b),face(b),site(g),start.guide_count(a,b),S.percent,
    wavelength(vents[1],vents_config.primary),wavelength(vents[2],vents_config.secondary)})
end
local function arrival(event)
  local player=game.get_player(event.player_index)
  if not player or not planet.is_vitrea(player.physical_surface) then return end
  if storage.vitrea_landings[player.index] then return end
  player.physical_surface.request_to_generate_chunks({0,0},4)
  storage.vitrea_landings[player.index]=game.tick+120
end
function M.init()
  storage.vitrea_landings=storage.vitrea_landings or {}
  manifest.init()
end
function M.tick(ev)
  if ev.tick%60~=0 then return end
  manifest.tick(ev)
  for i,tick in pairs(storage.vitrea_landings) do
    if tick>0 and tick<=ev.tick then
      local player=game.get_player(i)
      if player and planet.is_vitrea(player.physical_surface) then
        guide(player)
        storage.vitrea_landings[i]=0
      else storage.vitrea_landings[i]=nil end
    end
  end
end
-- Keep belts and other low structures legible even
-- where the default decorative removal probability would leave a spire.
local small={"vitrea-crystal-cluster","vitrea-crystal-scree","vitrea-crystal-shards"}
local function clear(surface,x,y,right,bottom)
  surface.destroy_decoratives{name="vitrea-crystal-spire",
    area={{x-1.6,y-1.0},{right+1.6,bottom+2.9}}}
  surface.destroy_decoratives{name=small,area={{x-.68,y-.45},{right+.68,bottom+.96}}}
end
local E=defines.events
require("scripts.world.decorative-events")(M.events,clear)
M.events[E.on_research_finished]=function(ev)
  if ev.research.name=="planet-discovery-vitrea" then
    ev.research.force.print({"vitrea-guide.preflight"})
  end
end
M.events[defines.events.on_player_changed_surface]=arrival
M.events[defines.events.on_player_changed_physical_surface or defines.events.on_player_changed_surface]=arrival
M.events[defines.events.on_player_removed]=function(ev) storage.vitrea_landings[ev.player_index]=nil end
commands.add_command("vitrea-guide",{"vitrea-guide.help"},function(cmd)
  if cmd.player_index then guide(game.get_player(cmd.player_index)) end
end)
for event,fn in pairs(manifest.events) do
  local previous=M.events[event]
  if previous then M.events[event]=function(ev) previous(ev) fn(ev) end
  else M.events[event]=fn end
end
return M
