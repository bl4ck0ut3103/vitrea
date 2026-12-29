-- A site's thermal emission is intrinsic. Rebuilding or rotating the
-- collector never changes its wavelength. Distances are centre to centre.
local planet=require("scripts.world.planet")
local F={events={}}
local compact=require("shared.compact-start")
local vent="vitrea-light-fissure"
F.bands={}
-- Colours are display approximations. Violet and deep red are brightened
-- so the ends of the spectrum are visible against Vitrea's stone.
-- Per-tile loss compounds. A powered output restarts the distance and
-- efficiency count with the new band. Growth speed is fixed within reach.
for _,band in ipairs{
  {nm=400,key="violet", hue={.71,.19,1,1},    range=12,  bonus=25,   loss=.025},
  {nm=450,key="blue",   hue={.13,.53,1,1},    range=16,  bonus=20,   loss=.020},
  {nm=500,key="aqua",   hue={.035,1,.75,1},   range=32,  bonus=12.5, loss=.0125},
  {nm=550,key="lime",   hue={.64,1,.07,1},    range=48,  bonus=0,    loss=.010},
  {nm=600,key="orange", hue={1,.45,.025,1},   range=96,  bonus=-20,  loss=.0075},
  {nm=650,key="scarlet",hue={1,.17,.03,1},    range=192, bonus=-45,  loss=.004},
  {nm=700,key="red",    hue={1,.025,.10,1},   range=512, bonus=-90,  loss=.002}
} do F.bands[band.nm]=band end
function F.signed(value)
  return value>0 and "+"..value or tostring(value)
end
-- A fresh pair can always use two straight guides. The negative-p
-- collector spans a+b (up to 94 regular or 147 wide) to a Glassworks
-- at (b,0), beside the reef. The other spans h (at most 20 tiles).
-- Roll independently at each end, even if its partner is unexplored.
function F.natural(seed,x,y,p,is_compact,is_wide)
  local h=(seed*65537+73856093*x+19349663*y)%4294967296
  local roll=game.create_random_generator(h)(1,100)
  if is_compact then return roll<=38 and 400 or 450 end
  if p<0 then
    if is_wide then return roll<=66 and 650 or 700 end
    if roll<=39 then return 600 end
    return roll<=80 and 650 or 700
  end
  if roll<=20 then return 500 end
  if roll<=49 then return 550 end
  if roll<=76 then return 600 end
  return roll<=92 and 650 or 700
end
local fields={"vt_p","vt_compact","vt_wide","vt_cx","vt_cy"}
local function site(e)
  local p=e.position
  local x,y=math.floor(p.x),math.floor(p.y)
  local index=(x*37+y*71+math.floor(x/7)+math.floor(y/5))%3+1
  if not planet.is_vitrea(e.surface) then return F.bands[550],index end
  local starter=compact.wavelength(e.surface,x,y)
  if starter then return F.bands[starter],index end
  -- Fold the eight possible starter orientations back onto the same pair.
  local dx,dy=math.min(math.abs(x),math.abs(y)),math.max(math.abs(x),math.abs(y))
  if dx==40 and dy==50 then return F.bands[550],index
  elseif dx==64 and dy==90 then return F.bands[600],3 end
  if dx==64 and dy==78 then return F.bands[700],3 end
  local seed=e.surface.map_gen_settings.seed
  local f=e.surface.calculate_tile_properties(fields,{p})
  -- Reserve the first outpost along the starter's positive u axis.
  -- Its regular layout keeps the long arm within 94 tiles and the short
  -- one within 20, exactly blue's range with 75% fibre. The map generator
  -- still decides whether both sources fit inside the map.
  if f.vt_cx[1]==1 and f.vt_cy[1]==0 then
    return F.bands[f.vt_p[1]<0 and 650 or 450],index
  end
  local nm=F.natural(seed,x,y,f.vt_p[1],f.vt_compact[1]==1,f.vt_wide[1]==1)
  return F.bands[nm],index
end
function F.at(collector)
  local e=collector.surface.find_entity(vent,collector.position)
  if e then
    local r=F.get(e)
    if r and F.bands[r.nm] then return F.bands[r.nm] end
    return site(e)
  end
  return F.bands[550]
end
function F.get(e)
  return storage.vitrea_fissures[script.register_on_object_destroyed(e)]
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
  if old and old.glow.valid then return end
  local b,i=site(e)
  -- Previously explored deposits keep their wavelength across upgrades,
  -- even without a collector or after removing and replacing one.
  local saved=previous and previous[id] or old
  if saved and F.bands[saved.nm] then b=F.bands[saved.nm] end
  e.destructible=false
  e.custom_status={diode=defines.entity_status_diode.green,label={"vitrea-optics.deposit",b.nm,F.signed(b.bonus),b.range}}
  local glow=rendering.draw_sprite{sprite="vitrea-fault-"..b.key.."-"..i,
    surface=e.surface,target=e,render_layer="ground-patch"}
  storage.vitrea_fissures[id]={glow=glow,band=b.key,nm=b.nm}
end
function F.init()
  local previous=storage.vitrea_fissures or {}
  for _,r in pairs(previous) do
    if r.glow.valid then r.glow.destroy() end
  end
  storage.vitrea_fissures={}
  local s=planet.surface()
  if s then for _,e in ipairs(s.find_entities_filtered{name=vent}) do show(e,previous) end end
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
F.events[defines.events.on_object_destroyed]=function(ev)
  storage.vitrea_fissures[ev.registration_number]=nil
end
return F
