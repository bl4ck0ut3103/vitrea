-- A site's thermal emission is intrinsic. Rebuilding or rotating the
-- collector never changes its wavelength. Distances are centre to centre.
local planet=require("scripts.world.planet")
local chart=require("scripts.world.chart-markers")
local F={events={}}
local compact=require("shared.compact-start")
local optical_labels=require("shared.optical-labels")
local vent="vitrea-light-fissure"
F.bands=require("shared.config.wavelengths").bands
function F.signed(value)
  return value>0 and "+"..value or tostring(value)
end
local pairs_config=require("shared.config.worldgen").fissures
-- With default ranges a fresh pair can use two straight guides. The negative-p
-- collector spans a+b (up to 94 regular or 147 wide) to a Glassworks
-- at (b,0), beside the reef. The other spans h (at most 20 tiles).
-- Roll independently at each end, even if its partner is unexplored.
function F.natural(seed,x,y,p,is_compact,is_wide)
  local h=(seed*65537+73856093*x+19349663*y)%4294967296
  local roll=game.create_random_generator(h)(1,100)
  local pool=is_compact and pairs_config.compact or p>=0 and pairs_config.near
    or is_wide and pairs_config.wide or pairs_config.far
  for _,entry in ipairs(pool) do
    if roll<=entry[1] then return entry[2] end
  end
end
local fields={"vt_p","vt_compact","vt_wide","vt_cx","vt_cy"}
local function site(e,seed)
  local p=e.position
  local x,y=math.floor(p.x),math.floor(p.y)
  if not planet.is_vitrea(e.surface) then return F.bands[550] end
  local starter=compact.wavelength(e.surface,x,y)
  if starter then return F.bands[starter] end
  local f=e.surface.calculate_tile_properties(fields,{p})
  -- Reserve the first outpost along the starter's positive u axis.
  -- Its regular layout keeps the long arm within 94 tiles and the short
  -- one within 20, exactly blue's range with 75% fibre. The map generator
  -- still decides whether both sources fit inside the map.
  local outpost=pairs_config.outpost
  if f.vt_cx[1]==outpost.x and f.vt_cy[1]==outpost.y then
    return F.bands[f.vt_p[1]<0 and outpost.far or outpost.near]
  end
  local nm=F.natural(seed or e.surface.map_gen_settings.seed,x,y,f.vt_p[1],f.vt_compact[1]==1,f.vt_wide[1]==1)
  return F.bands[nm]
end
function F.at(collector)
  local e=collector.surface.find_entity(vent,collector.position)
  if e then
    local r=F.get(e)
    if r and F.bands[r.nm] then return F.bands[r.nm],e end
    return site(e),e
  end
  -- Keep the simulation fallback distinct from a real green source.
  return F.bands[550],false
end
function F.get(e)
  return storage.vitrea_fissures[script.register_on_object_destroyed(e)]
end
local function clear(r)
  if r.glow and r.glow.valid then r.glow.destroy() end
  if r.shimmer and r.shimmer.valid then r.shimmer.destroy() end
end
-- A separate seeded stream keeps the shape and glints independent of
-- both the wavelength roll and the order in which chunks were explored.
local function appearance(seed,p)
  local h=(seed*104729+math.floor(p.x)*15485863+math.floor(p.y)*32452843+982451653)%4294967296
  local rng=game.create_random_generator(h)
  return rng(1,7),rng(0,95),rng(267,320)/1000
end
local function show(e,previous)
  -- Terrain correction may replace a single fissure tile with shale
  -- near a chunk edge. The native source is still there. Restore only
  -- its natural centre, without touching paving or rerunning correction.
  local s,p=e.surface,e.position
  local ground=s.get_tile(p).name
  if ground~="vt-light-fissure" and ground:sub(1,3)=="vt-" then
    s.set_tiles({{name="vt-light-fissure",position=p}},false,"abort_on_collision",false,false)
  end
  local id=script.register_on_object_destroyed(e)
  local old=storage.vitrea_fissures[id]
  if old and old.glow and old.glow.valid and old.shimmer and old.shimmer.valid then return end
  -- Previously explored deposits keep their wavelength across upgrades,
  -- even without a collector or after removing and replacing one.
  local saved=old or previous and previous[id]
  if previous then previous[id]=nil end
  local seed=s.map_gen_settings.seed
  local b=saved and F.bands[saved.nm] or site(e,seed)
  local i,offset,speed=appearance(seed,p)
  e.destructible=false
  local usable,cap=optical_labels.ranges(b.nm)
  e.custom_status={diode=defines.entity_status_diode.green,label={"vitrea-optics.deposit",b.nm,F.signed(b.bonus),cap,usable}}
  -- Reuse the sprite from older saves, which have no glint handle yet.
  local sprite="vitrea-fault-"..b.key.."-"..i
  local glow=saved and saved.glow
  if glow and glow.valid then glow.sprite=sprite
  else glow=rendering.draw_sprite{sprite=sprite,surface=s,target=e,render_layer="ground-patch"} end
  local animation="vitrea-fault-glint-"..i
  local hue=b.hue
  local tint={.55+.45*hue[1],.55+.45*hue[2],.55+.45*hue[3],1}
  local shimmer=saved and saved.shimmer
  if shimmer and shimmer.valid then
    shimmer.animation=animation
    shimmer.animation_speed=speed
    shimmer.animation_offset=offset
    shimmer.color=tint
  else
    shimmer=rendering.draw_animation{animation=animation,surface=s,target=e,render_layer="ground-patch-higher",
      animation_offset=offset,animation_speed=speed,tint=tint}
  end
  storage.vitrea_fissures[id]={glow=glow,shimmer=shimmer,band=b.key,nm=b.nm}
  chart.track(e,id,b.nm)
end
function F.init()
  local previous=storage.vitrea_fissures or {}
  storage.vitrea_fissures={}
  local s=planet.surface()
  if s then for _,e in ipairs(s.find_entities_filtered{name=vent}) do show(e,previous) end end
  for _,r in pairs(previous) do clear(r) end
end
F.events[defines.events.on_chunk_generated]=function(ev)
  local s=ev.surface
  if not planet.is_vitrea(s) then return end
  local sites=s.find_entities_filtered{area=ev.area,name=vent}
  if #sites==0 then return end
  -- Factorio can cache terrain before entity placement in neighbouring
  -- chunks. A 0.4.0 frontier may retain the old bare source tile as well
  -- as the current one. Touch only this chunk and never remove a live vent.
  for _,tile in ipairs(s.find_tiles_filtered{area=ev.area,name="vt-light-fissure"}) do
    local p=tile.position
    if not s.find_entity(vent,{p.x+.5,p.y+.5}) then
      s.set_tiles({{name="vt-light-halo",position=p}},false,"abort_on_collision",false,false)
    end
  end
  for _,e in ipairs(sites) do show(e) end
end
-- Editors and scenarios can place a source on an already explored chunk.
local function placed(ev)
  local e=ev.destination or ev.entity
  if e and e.valid and e.name==vent and planet.is_vitrea(e.surface) then show(e) end
end
local events=defines.events
for _,event in ipairs{events.on_built_entity,events.on_robot_built_entity,events.on_entity_cloned,
    events.script_raised_built,events.script_raised_revive} do
  F.events[event]=placed
end
-- Only touch a specific, vacated source tile. A bare source tile can also
-- be intentional, for example in a simulation or beneath an existing build.
local function vacated(s,p)
  if game.simulation or not planet.is_vitrea(s) then return end
  if not s.is_chunk_generated({math.floor(p.x/32),math.floor(p.y/32)}) then return end
  if s.get_tile(p).name~="vt-light-fissure" then return end
  local x,y=math.floor(p.x),math.floor(p.y)
  -- A character, loose item or passing unit cannot reserve the site.
  for _,e in ipairs(s.find_entities_filtered{area={{x,y},{x+1,y+1}}}) do
    if e.name==vent or e.type=="entity-ghost" or e.type=="tile-ghost" or e.prototype.is_building then return end
  end
  s.set_tiles({{name="vt-light-halo",position=p}},false,"abort_on_collision",false,false)
end
F.events[events.script_raised_teleported]=function(ev)
  local e=ev.entity
  if not (e and e.valid and e.name==vent) or game.simulation then return end
  vacated(game.surfaces[ev.old_surface_index],ev.old_position)
  if planet.is_vitrea(e.surface) then show(e) end
end
F.events[events.script_raised_destroy]=function(ev)
  local e=ev.entity
  if not (e and e.valid and e.name==vent and planet.is_vitrea(e.surface)) or game.simulation then return end
  -- The entity is still present here. Wait for actual removal and allow
  -- a script to place a replacement in the same tick.
  local r=F.get(e)
  if r then r.removal={surface=e.surface,position=e.position} end
end
F.events[defines.events.on_object_destroyed]=function(ev)
  local r=storage.vitrea_fissures[ev.registration_number]
  if r then
    if r.removal then vacated(r.removal.surface,r.removal.position) end
    clear(r)
    storage.vitrea_fissures[ev.registration_number]=nil
  end
end
return F
