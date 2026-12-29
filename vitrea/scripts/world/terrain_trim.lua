-- Factorio corrects generated shorelines and thin ridges using the tiles in
-- surrounding chunks. Reopening a hole can change both sides of the seam.
-- Only remember natural ground around an explicit delete_chunk operation.
local planet=require("scripts.world.planet")
local M={events={}}
local V=defines.events
local natural={"water","vt-shale-basin","vt-mica-shale","vt-quartz-dust","vt-dune",
  "vt-dune-crest","vt-lagoon-shore","vt-crystal-reef","vt-crystal-ridge","vt-glass-crest",
  "vt-light-halo","vt-light-fissure","vt-brood-reef","vt-brood-nest","vt-brood-heart"}
local codes={}
for i,name in ipairs(natural) do codes[name]=string.char(64+i) end
-- Chunks lie in [-31250,31249] on each axis.
local function key(x,y) return x*65536+y end

local function snapshot(s,cx,cy)
  local tiles={}
  for y=cy*32,cy*32+31 do
    for x=cx*32,cx*32+31 do
      tiles[#tiles+1]=codes[s.get_tile(x,y).name] or "-"
    end
  end
  return helpers.encode_string(table.concat(tiles))
end

M.events[V.on_pre_chunk_deleted]=function(ev)
  local s=game.surfaces[ev.surface_index]
  if not planet.is_vitrea(s) then return end
  local seed=s.map_gen_settings.seed
  local t=storage.vitrea_trim
  if not t or t.surface~=s.index or t.seed~=seed then
    t={surface=s.index,seed=seed,ground={},pending={},count=0}
    storage.vitrea_trim=t
  end
  local seen={}
  for _,c in ipairs(ev.positions) do
    if s.is_chunk_generated(c) and not t.pending[key(c.x,c.y)] then
      t.pending[key(c.x,c.y)]=true
      t.count=t.count+1
      -- A surviving chunk can be corrected too. Share one compressed
      -- snapshot across all touching holes, even for a contiguous trim.
      for x=c.x-1,c.x+1 do
        for y=c.y-1,c.y+1 do
          local k=key(x,y)
          if not seen[k] and s.is_chunk_generated({x,y}) then
            seen[k]=true
            t.ground[k]=snapshot(s,x,y)
          end
        end
      end
    end
  end
  if t.count==0 then storage.vitrea_trim=nil end
end

-- If a map update moved an optical site, its new entity and ground
-- must stay together when a player explicitly regenerates the chunk.
local anchored={["vt-light-fissure"]=true,["vt-brood-heart"]=true}
local function restore(s,cx,cy,encoded)
  local old=helpers.decode_string(encoded)
  if not old or #old~=1024 then return end
  local changes={}
  for i=1,1024 do
    local name=natural[old:byte(i)-64]
    if name then
      local x,y=cx*32+(i-1)%32,cy*32+math.floor((i-1)/32)
      local current=s.get_tile(x,y).name
      if current~=name and codes[current] then
        if anchored[current] or anchored[name] then return end
        changes[#changes+1]={name=name,position={x,y}}
      end
    end
  end
  -- No second correction pass, no entity or decorative removal. In
  -- particular never reinstate landfill, paving or any modded floor.
  if #changes>0 then s.set_tiles(changes,false,"abort_on_collision",false,false) end
end

local function needed(t,cx,cy)
  for x=cx-1,cx+1 do
    for y=cy-1,cy+1 do
      if t.pending[key(x,y)] then return true end
    end
  end
end

M.events[V.on_chunk_generated]=function(ev)
  local t=storage.vitrea_trim
  local s,c=ev.surface,ev.position
  if not t or t.surface~=s.index or not planet.is_vitrea(s) or not t.pending[key(c.x,c.y)] then return end
  if s.map_gen_settings.seed~=t.seed then storage.vitrea_trim=nil return end
  t.pending[key(c.x,c.y)]=nil
  t.count=t.count-1
  for x=c.x-1,c.x+1 do
    for y=c.y-1,c.y+1 do
      local k=key(x,y)
      if t.ground[k] then
        if not t.pending[k] and s.is_chunk_generated({x,y}) then restore(s,x,y,t.ground[k]) end
        if not needed(t,x,y) then t.ground[k]=nil end
      end
    end
  end
  if t.count==0 then storage.vitrea_trim=nil end
end

local function clear(ev)
  local t=storage.vitrea_trim
  if t and t.surface==ev.surface_index then storage.vitrea_trim=nil end
end
M.events[V.on_surface_cleared]=clear
M.events[V.on_surface_deleted]=clear
return M
