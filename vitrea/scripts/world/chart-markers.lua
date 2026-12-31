-- The chart overlay never creates map tags, proxy ores or selectable entities.
-- The resource at the centre supplies Factorio's native remaining-amount hover.
local planet=require("scripts.world.planet")
local ores=require("scripts.mining.crystal_sizes").ores
local V=defines.events
local M={events={}}
local vent="vitrea-light-fissure"
local names={vent}
for name in pairs(ores) do names[#names+1]=name end
local function key(x,y) return x..":"..y end

local function clear(r)
  if r.icon and r.icon.valid then r.icon.destroy() end
  if r.label and r.label.valid then r.label.destroy() end
  r.icon,r.label=nil,nil
end

local function draw(r,forces)
  local e=r.entity
  if not e.valid or #forces==0 then return clear(r) end
  if not (r.icon and r.icon.valid) then
    r.icon=rendering.draw_sprite{sprite=r.sprite,target=e,surface=e.surface,
      sprite_width=9,sprite_height=9,render_mode="chart",forces=forces}
  else r.icon.forces=forces end
  if not r.nm then return end
  if not (r.label and r.label.valid) then
    -- Rich text keeps the whole badge at a legible size when zooming out.
    r.label=rendering.draw_text{text="[img=vitrea-chart-label-"..r.nm.."]",
      use_rich_text=true,surface=e.surface,
      target={entity=e,offset={5.2,0}},font="default-bold",color={1,1,1},
      alignment="left",vertical_alignment="middle",scale=1.4,scale_with_zoom=true,
      only_in_alt_mode=true,render_mode="chart",forces=forces}
  else r.label.forces=forces end
end

-- A charted location stays known after radar coverage lapses. Empty force
-- lists mean "everyone" in LuaRendering, so remove the drawing in that case.
local function refresh(chunk,force_refresh)
  local viewers={}
  for _,f in pairs(game.forces) do
    if f.is_chunk_charted(chunk.surface,chunk.position) then viewers[#viewers+1]=f end
  end
  if not force_refresh and #viewers==#chunk.viewers then
    local same=true
    for i,f in ipairs(viewers) do
      if chunk.viewers[i]~=f then same=false break end
    end
    if same then return end
  end
  chunk.viewers=viewers
  for _,r in pairs(chunk.sites) do draw(r,viewers) end
end

local interval=60
local function forget(state,id)
  local chunk=state.sites[id]
  if not chunk then return end
  clear(chunk.sites[id])
  chunk.sites[id],state.sites[id]=nil,nil
  if not next(chunk.sites) then
    state.chunks[chunk.key]=nil
    state.buckets[chunk.bucket][chunk.key]=nil
  end
end

function M.track(e,id,nm)
  local state=storage.vitrea_chart
  if not state then return end
  if not planet.is_vitrea(e.surface) then return forget(state,id) end
  local p=e.position
  local x,y=math.floor(p.x/32),math.floor(p.y/32)
  local k=key(x,y)
  local prev=state.sites[id]
  if prev then
    if prev.key==k and prev.sites[id].nm==nm and prev.surface==e.surface then return end
    forget(state,id)
  end
  state.surface_index=e.surface.index
  local chunk=state.chunks[k]
  if not chunk then
    local b=(x*37+y*17)%interval
    chunk={surface=e.surface,position={x,y},key=k,bucket=b,sites={},viewers={}}
    state.chunks[k]=chunk
    state.buckets[b]=state.buckets[b] or {}
    state.buckets[b][k]=chunk
    refresh(chunk)
  end
  local r={entity=e,nm=nm,sprite="vitrea-chart-"..(nm and "fissure-"..nm or ores[e.name])}
  chunk.sites[id]=r
  state.sites[id]=chunk
  draw(r,chunk.viewers)
end

local function register(e)
  if not (e and e.valid and (ores[e.name] or e.name==vent)) then return end
  local id=script.register_on_object_destroyed(e)
  if e.name==vent then
    local info=storage.vitrea_fissures and storage.vitrea_fissures[id]
    if info then M.track(e,id,info.nm) end
  else M.track(e,id) end
end

local function reset()
  local state=storage.vitrea_chart
  if state then
    for id,chunk in pairs(state.sites) do clear(chunk.sites[id]) end
  end
  storage.vitrea_chart={chunks={},sites={},buckets={}}
end

function M.init()
  reset()
  local s=planet.surface()
  if not s then return end
  -- Also recover roots whose world sprite is hidden by a working excavator.
  for _,e in ipairs(s.find_entities_filtered{name=names}) do register(e) end
end

M.events[V.on_chunk_charted]=function(ev)
  local t=storage.vitrea_chart
  if not t or t.surface_index~=ev.surface_index then return end
  local c=t.chunks[key(ev.position.x,ev.position.y)]
  if c then refresh(c) end
end
M.events[V.on_object_destroyed]=function(ev)
  if storage.vitrea_chart then forget(storage.vitrea_chart,ev.registration_number) end
end
M.events[V.on_forces_merged]=function()
  local t=storage.vitrea_chart
  if t then for _,c in pairs(t.chunks) do refresh(c,true) end end
end
local function cleared(ev)
  local t=storage.vitrea_chart
  if t and t.surface_index==ev.surface_index then reset() end
end
M.events[V.on_surface_cleared]=cleared
M.events[V.on_surface_deleted]=cleared
local function placed(ev) register(ev.entity) end
M.events[V.script_raised_teleported]=placed
M.events[V.on_built_entity]=placed
M.events[V.on_robot_built_entity]=placed
M.events[V.script_raised_revive]=placed
function M.tick(ev)
  -- Same-version test saves can skip the configuration change event.
  local t=storage.vitrea_chart
  if not t then return M.init() end
  -- Unchart, clear_chart and copy_chart have no dedicated event. Check
  -- only occupied chunks once a second, staggered without any area searches.
  local batch=t.buckets[ev.tick%interval]
  if batch then for _,c in pairs(batch) do refresh(c) end end
end
return M
