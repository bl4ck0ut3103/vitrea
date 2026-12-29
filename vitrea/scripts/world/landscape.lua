-- Decorate only after the finite reef sites have been resolved. The local
-- random stream, every test rectangle and every anchor stay inside one chunk.
local planet=require("scripts.world.planet")
local M={events={}}
local E=defines.events
local ores={"vitrea-prismatic-crystal","vitrea-carbonic-crystal","vitrea-sulfur-crystal"}
local deposits=require("scripts.mining.deposits")
local obsidian,sandstone,shards="vitrea-obsidian","vitrea-yardang","vitrea-glass-shards"
local rock={obsidian,sandstone}
local protected={"water","out-of-map","vt-brood-reef","vt-brood-nest","vt-brood-heart",
                 "vt-light-halo","vt-light-fissure"}
local basalt={["vt-glass-crest"]=.73,["vt-crystal-ridge"]=.61,["vt-crystal-reef"]=.33,
              ["vt-mica-shale"]=.092,["vt-lagoon-shore"]=.11}
local aeolian={["vt-dune-crest"]=.31,["vt-dune"]=.17,["vt-quartz-dust"]=.096,["vt-shale-basin"]=.036}
local function choose(tile,r)
  if basalt[tile] then
    if r<basalt[tile] then return obsidian end
    if r>.58 then return shards end
  elseif aeolian[tile] then
    if r<aeolian[tile] then return sandstone end
    if r>.85 then return shards end
  end
end
-- Random rejection gives the outcrops irregular spacing. Keep lower chips
-- closer to their neighbours than the taller fan and pedestal silhouettes.
local function room(out,x,y,name)
  for _,prev in ipairs(out) do
    local dx,dy=x-prev.position[1],y-prev.position[2]
    local wide=(name==shards and .86 or 2.12)+(prev.name==shards and .86 or 2.12)
    if dx*dx+dy*dy*1.38<wide*wide then return false end
  end
  return true
end
M.events[E.on_chunk_generated]=function(event)
  local s,p=event.surface,event.area.left_top
  if not planet.is_vitrea(s) then return end
  local seed=(s.map_gen_settings.seed+104723+p.x*1914433+p.y*2718739)%4294967296
  local rng=game.create_random_generator(seed)
  local out={}
  for _=1,28 do
    local x=p.x+.5+rng(3,28)
    local y=p.y+.5+rng(3,28)
    local name=choose(s.get_tile(x,y).name,rng())
    if name and (math.abs(x)>25 or math.abs(y)>25) and room(out,x,y,name) then
      local r=name==shards and 1.45 or 3.2
      local box={{x-r,y-r},{x+r,y+r}}
      if s.count_entities_filtered{area=box,limit=1}==0 and
         s.count_tiles_filtered{area=box,name=protected,limit=1}==0 then
        out[#out+1]={name=name,position={x,y},amount=1}
      end
    end
  end
  if #out>0 then s.create_decoratives{check_collision=false,decoratives=out} end
end

local function clear(s,x,y,right,bottom)
  -- Only a few sub-second flashes near connected players can be active.
  -- Remove those covered by a new building or tile immediately, even paused.
  local glints=storage.vitrea_glints
  if glints then
    for i=#glints,1,-1 do
      local r=glints[i]
      if r.x>=x-.16 and r.x<right+.16 and r.y>=y-.16 and r.y<bottom+.16 then
        if r.fx.valid then r.fx.destroy() end
        table.remove(glints,i)
      end
    end
  end
  -- The tips project above their roots, so clear extra space to the south.
  s.destroy_decoratives{name=rock,area={{x-1.91,y-1.06},{right+1.91,bottom+2.64}}}
  s.destroy_decoratives{name=shards,area={{x-.76,y-.53},{right+.76,bottom+.69}}}
end
require("scripts.world.decorative-events")(M.events,clear)

-- The deposit chooses a surviving facet in the current size, variant and
-- depletion stage. A crystal inside an excavator has no static body.
local function flash(s,e,players,offset,k,fan)
  return rendering.draw_animation{
    animation=fan and "vitrea-caustic" or "vitrea-facet",surface=s,players=players,
    target={entity=e,offset={offset[1]*k,offset[2]*k}},x_scale=k,y_scale=k,
    animation_frame=0,animation_speed=.6,time_to_live=40,
    render_layer=fan and "ground-patch" or "higher-object-above"
  }
end
function M.sunrise(s,center,player,tick)
  -- Factorio counts morning (.55) before dawn (.75).
  if not planet.is_vitrea(s) or s.daytime<s.morning+.038 or s.daytime>s.dawn+.013 then return 0 end
  local views=storage.vitrea_deposits.views
  if player and views and views[player.index] then return 0 end
  local count=0
  local t=math.floor(tick/24)
  local players=player and {player} or nil
  for _,e in ipairs(s.find_entities_filtered{name=ores,position=center,radius=62,limit=32}) do
    local p=e.position
    local hash=math.floor(p.x)*29+math.floor(p.y)*47
    if (hash+t)%4==0 then
      local r=storage.vitrea_deposits.rows[script.register_on_object_destroyed(e)]
      if r and r.body and r.body.valid then
        local k=deposits.size(e).scale
        local tip=deposits.tip(e,(hash+math.floor(t/4))%3+1)
        local gleam=flash(s,e,players,tip,k,false)
        local fan=flash(s,e,players,{2.22,.31},k,true)
        if player then
          local current=storage.vitrea_facets or {}
          local list=current[player.index] or {}
          list[#list+1],list[#list+2]=gleam,fan
          current[player.index]=list
          storage.vitrea_facets=current
        end
        count=count+1
      end
    end
  end
  return count
end
local sand={["vt-dune"]=true,["vt-dune-crest"]=true,["vt-quartz-dust"]=true}
local hues={{.92,.94,1},{.85,.69,1},{.64,.86,1}}
-- The viewport is in world tiles. Sampling only the visible area and using a
-- private random stream keeps both the number of probes and the UPS cost flat.
function M.night(s,center,player,tick,width,height)
  if not planet.is_vitrea(s) or s.always_day or s.darkness<=.15 then return end
  if player then
    if player.render_mode~=defines.render_mode.game then return end
    local dim=player.display_resolution
    local px=32*player.zoom
    width,height=dim.width/px,dim.height/px
  end
  local rng=game.create_random_generator((tick*23497+(player and player.index or 0)*75679+1357337)%4294967296)
  if rng()>.985 then return end
  for _=1,5 do
    local x=center.x+(rng()-.5)*width*.9
    local y=center.y+(rng()-.5)*height*.87
    if s.is_chunk_generated{math.floor(x/32),math.floor(y/32)}
      and sand[s.get_tile(x,y).name]
      and s.count_entities_filtered{area={{x-.46,y-.46},{x+.46,y+1.15}},limit=1}==0
      and not s.find_decoratives_filtered{area={{x-.46,y-.46},{x+.46,y+1.25}},limit=1}[1] then
      local hue=hues[rng(1,#hues)]
      local facet=rng()
      local intensity=math.min(1,(s.darkness-.15)*1.8)*(.315+.13*facet+.155*facet^2)
      local life=rng(34,35)
      local fx=rendering.draw_animation{
        animation="vitrea-sand-glint",surface=s,players=player and {player} or nil,
        target={x,y},render_layer="ground-patch",animation_frame=0,
        animation_speed=24/life,time_to_live=life,
        tint={hue[1]*intensity,hue[2]*intensity,hue[3]*intensity,1}}
      local list=storage.vitrea_glints or {}
      list[#list+1]={fx=fx,x=x,y=y}
      storage.vitrea_glints=list
      return fx
    end
  end
end
function M.tick(ev)
  local night,daybreak=ev.tick%12==0,ev.tick%24==0
  if not (night or daybreak) then return end
  local facets=storage.vitrea_facets
  if facets and daybreak then
    for index,list in pairs(facets) do
      for i=#list,1,-1 do
        if not list[i].valid then table.remove(list,i) end
      end
      if #list==0 then facets[index]=nil end
    end
    if not next(facets) then storage.vitrea_facets=nil end
  end
  local glints=storage.vitrea_glints
  if glints and night then
    for i=#glints,1,-1 do
      if not glints[i].fx.valid then table.remove(glints,i) end
    end
    if #glints==0 then storage.vitrea_glints=nil end
  end
  for _,player in pairs(game.connected_players) do
    if planet.is_vitrea(player.surface) and player.render_mode==defines.render_mode.game then
      if daybreak then M.sunrise(player.surface,player.position,player,ev.tick) end
      if night then M.night(player.surface,player.position,player,ev.tick) end
    end
  end
end
return M
