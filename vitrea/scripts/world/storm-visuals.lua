-- Cosmetic only. Each observer sees a bounded selection of crystals
-- and fissures. Never change the deposit art, its ore or the fault band.
local planet=require("scripts.world.planet")
local M={events={}}
local V=defines.events
local seismic=require("scripts.world.seismic")
local deposits=require("scripts.mining.deposits")
local sites={"vitrea-prismatic-crystal","vitrea-carbonic-crystal","vitrea-sulfur-crystal","vitrea-light-fissure"}
local sands={["vt-dune"]=true,["vt-dune-crest"]=true,["vt-quartz-dust"]=true}
local tau=2*math.pi
local function erase(obj) if obj.valid then obj.destroy() end end
function M.clear(scene)
  for _,o in pairs(scene.glows) do erase(o) end
  for _,o in ipairs(scene.flashes) do erase(o) end
end
local function discard(index)
  local views=storage.vitrea_storm_views
  if views and views[index] then M.clear(views[index]) views[index]=nil end
end
function M.init()
  for _,scene in pairs(storage.vitrea_storm_views or {}) do M.clear(scene) end
  storage.vitrea_storm_views=nil
end
local function glint(scene,name,target,scale,life,gain,layer)
  local a=rendering.draw_animation{animation=name,target=target,players=scene.users,
    surface=scene.s,animation_frame=0,x_scale=scale,y_scale=scale,animation_speed=24/life,
    time_to_live=life,render_layer=layer,tint={gain,gain,gain,1}}
  scene.flashes[#scene.flashes+1]=a
end
local function sand(scene,tick,strength)
  local rng=game.create_random_generator((tick*72097+scene.seed)%4294967296)
  local count=0
  for i=1,16 do
    local x=scene.x+(rng()-.5)*scene.w
    local y=scene.y+(rng()-.5)*scene.h
    local s=scene.s
    if s.is_chunk_generated{math.floor(x/32),math.floor(y/32)} and sands[s.get_tile(x,y).name]
      and s.count_entities_filtered{area={{x-.5,y-.5},{x+.5,y+.8}},limit=1}==0 then
      glint(scene,"vitrea-sand-glint",{x,y},.85+rng()*.49,30+rng(1,13),(.44+.42*rng())*strength,"ground-patch")
      count=count+1
      if count>=3 then break end
    end
  end
end
local function source(e,id,index)
  if e.name==sites[4] then
    local r=storage.vitrea_fissures and storage.vitrea_fissures[id]
    return r and r.glow,true
  end
  local d=storage.vitrea_deposits
  if not d or (d.views and d.views[index]) then return end
  local r=d.rows[id]
  return r and r.body,false
end
function M.scene(s,p,centre,w,h,tick)
  local users=p and {p} or nil
  w,h=math.min(w,120),math.min(h,90)
  local x,y=centre.x,centre.y
  local index=p and p.index or 0
  local scene={s=s,x=x,y=y,w=w,h=h,users=users,glows={},flashes={},sites={},
    seed=index*71357+93419,index=index,created=tick}
  local found=s.find_entities_filtered{name=sites,area={{x-w/2-2,y-h/2-2},{x+w/2+2,y+h/2+4}},limit=24}
  for _,e in ipairs(found) do
    local id=script.register_on_object_destroyed(e)
    local ref,fault=source(e,id,index)
    if ref and ref.valid and ref.visible then
      local pos=e.position
      local phase=math.floor(pos.x+pos.y*.43)
      local k=ref.x_scale
      -- Add the same lit silhouette with zero opacity in premultiplied
      -- colour. This preserves the exact hue, alpha boundary and variant.
      local fx=rendering.draw_sprite{sprite=ref.sprite,players=users,surface=s,target=e,
        x_scale=k,y_scale=k,render_layer=ref.render_layer,tint={0,0,0,0}}
      scene.glows[id]=fx
      scene.sites[#scene.sites+1]={fx=fx,ref=ref,e=e,fault=fault,id=id,k=k,phase=phase}
    end
  end
  return scene
end
function M.animate(scene,tick,strength)
  for i=#scene.flashes,1,-1 do
    if not scene.flashes[i].valid then table.remove(scene.flashes,i) end
  end
  for _,v in ipairs(scene.sites) do
    if v.fx.valid then
      if not (v.e.valid and v.ref.valid and v.ref.visible and source(v.e,v.id,scene.index)==v.ref) then
        v.fx.destroy()
      else
        local pulse=(.5+.5*math.sin((tick-v.phase)*tau/159))^2
        local gain=(v.fault and .35+.65*pulse or .06+.42*pulse)*strength
        v.fx.color={gain,gain,gain,0}
        if not v.fault and (math.floor(tick/6)+v.phase)%34==0 then
          local tip=deposits.tip(v.e,(math.floor(tick/204)+v.phase)%3+1)
          glint(scene,"vitrea-facet",{entity=v.e,offset={tip[1]*v.k,tip[2]*v.k}},
            v.k,39,.84*strength,"higher-object-above")
        end
      end
    end
  end
  if tick%12==0 then sand(scene,tick,strength) end
end
function M.tick(ev)
  local tick=ev.tick
  if tick%6~=0 then return end
  local s=planet.surface()
  local active,_,strength=seismic.storm(s,tick)
  if not active then
    if storage.vitrea_storm_views then M.init() end
    return
  end
  for _,p in pairs(game.connected_players) do
    local id=p.index
    if p.surface~=s or p.render_mode~=defines.render_mode.game then discard(id)
    else
      local views=storage.vitrea_storm_views or {}
      storage.vitrea_storm_views=views
      local view=views[id]
      local pt=p.position
      if not view or tick-view.created>=90 or math.abs(pt.x-view.x)>10 or math.abs(pt.y-view.y)>10 then
        local previous=view
        local dim,px=p.display_resolution,32*p.zoom
        view=M.scene(s,p,pt,dim.width/px,dim.height/px,tick)
        if previous then
          -- Refreshing the list of sites must not cut off a glint in
          -- mid-animation. Every flash has a native, short lifetime.
          for _,o in pairs(previous.glows) do erase(o) end
          view.flashes=previous.flashes
        end
        views[id]=view
      end
      M.animate(view,tick,strength)
    end
  end
end
for _,id in ipairs{V.on_player_left_game,V.on_pre_player_removed,V.on_player_changed_surface,
  V.on_player_cursor_stack_changed,V.on_player_controller_changed} do
  M.events[id]=function(ev) discard(ev.player_index) end
end
M.events[V.on_entity_died]=function(ev)
  local e=ev.entity
  if not (e and e.valid and (e.name=="vitrea-brood-nest" or e.name=="vitrea-thrower-nest")) then return end
  local s,p=e.surface,e.position
  if not planet.is_vitrea(s) then return end
  local rng=game.create_random_generator((e.unit_number*367+ev.tick)%4294967296)
  for j=1,18 do
    local a=tau*(j+rng()*.75)/18
    local vx,vy=math.cos(a),math.sin(a)
    local magnitude=.026+rng()*.066
    s.create_particle{name="vitrea-nest-fragment-"..(j%3+1),
      position={p.x+vx*.74,p.y+vy*.74},movement={vx*magnitude,vy*magnitude},
      height=.28+rng()*.52,vertical_speed=.017+rng()*.063,frame_speed=.82+rng()*.26}
  end
  -- The flying particles vanish on contact on some terrain. Leave a
  -- handful of broken facets on the former nest floor for 2–3 seconds.
  -- Native render-object expiry costs no per-tick script or pathfinding.
  for j=1,9 do
    local a=tau*(j+rng()*.8)/9
    local d=.52+1.6*rng()
    local shade=.67+.31*rng()
    rendering.draw_sprite{sprite="vitrea-nest-remnant-"..(j%3+1).."-"..rng(1,4),surface=s,
      target={p.x+math.cos(a)*d,p.y+math.sin(a)*d*.89},orientation=rng(),render_layer="ground-patch-higher",
      time_to_live=126+6*j,tint={shade,shade,shade,.98}}
  end
end
return M
