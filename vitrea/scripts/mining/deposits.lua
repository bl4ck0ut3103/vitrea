-- The native resource owns the amount, map marker and drill targeting.
-- Stationary formations use static sprites and no per-tick searches.
local planet=require("scripts.world.planet")
local chart=require("scripts.world.chart-markers")
local M={events={}}
local V=defines.events
local sizes=require("scripts.mining.crystal_sizes")
local tips=require("scripts.mining.crystal_tips")
local generate=require("scripts.mining.crystal_groups")
function M.find(surface,position)
  return surface.find_entity("vitrea-prismatic-crystal",position)
      or surface.find_entity("vitrea-carbonic-crystal",position)
      or surface.find_entity("vitrea-sulfur-crystal",position)
end
-- Sort the body with buildings at the ore's foot. The ground shadow stays
-- underneath them. Keep the Alt label on the mineral, clear of the next row.
local body_layer="object"
local function anchor(e,k,shadow)
  return {entity=e,offset={0,-.65*k+(shadow and .06 or 0)}}
end

-- Older saves can have player-filtered formations and a second miniature
-- sprite for the builder. Restore only the affected rows, leaving ore
-- under installed excavators to the machine's own animation.
local function restore_formations(t)
  for _,view in pairs(t.views) do
    for id in pairs(view.near) do
      local r=t.rows[id]
      if r then
        if r.compact and r.compact.valid then r.compact.destroy() end
        r.compact=nil
        for _,key in ipairs{"body","shade","label","outline"} do
          local o=r[key]
          if o and o.valid then
            o.players={}
            o.visible=true
          end
        end
      end
    end
  end
  t.views=nil
end

function M.init()
  local old=storage.vitrea_deposits
  if old then
    if old.views then restore_formations(old) end
    -- Render objects persist in saves. No surface scan, ore replacement or
    -- redraw of a crystal already hidden beneath a working Crown Mill.
    if not old.field_variants then
      for _,r in pairs(old.rows) do
        if r.body and r.body.valid then
          local e=r.body.target.entity
          if e and e.valid then
            M.show(e)
          end
        end
      end
      old.depth_sorted=true
      old.field_variants=true
    end
    return
  end
  local state={rows={},depth_sorted=true,field_variants=true}
  storage.vitrea_deposits=state
  local s=planet.surface()
  if not s then return end
  -- Existing saves: queue chunk coordinates once. Only a handful of local
  -- searches per tick, never enumerate all the entities on a planet.
  state.pending={}
  state.surface=s
  for c in s.get_chunks() do
    if s.is_chunk_generated(c) then state.pending[#state.pending+1]={c.x*32,c.y*32} end
  end
end

local function row(e)
  if not storage.vitrea_deposits then M.init() end
  local rows=storage.vitrea_deposits.rows
  local key=script.register_on_object_destroyed(e)
  if not rows[key] then rows[key]={initial=e.amount} end
  return rows[key],key
end
function M.initial(e)
  return row(e).initial
end
function M.size(e)
  local r=row(e)
  return sizes.from_initial(r.initial,e.name,r.formation_size)
end
function M.appearance(e)
  local r=row(e)
  if not r.art then
    local p=e.position
    local v=1+(math.floor(p.x)*31+math.floor(p.y)*77+math.floor(r.initial))%10
    r.art=sizes.ores[e.name].."-"..M.size(e).key.."-"..v
  end
  return r.art
end
function M.tint(art)
  if art and art:find("^sulfur") then return {1,.73,.11} end
  if art and art:find("^carbonic") then return {.32,.38,.43} end
end
function M.sprites(art,phase,frame)
  -- The broken crown disappears under a separate, short-lived debris
  -- animation. Keep the final bare bed and compatibility with saved rigs.
  if art and (phase<4 or frame<3) then
    local name="vitrea-field-"..art.."-"..(frame<3 and phase or phase+1)
    return name,name.."-shadow"
  end
  if art then frame=15 end
  local id=phase.."-"..frame
  return "vitrea-break-"..id,"vitrea-break-shadow-"..id
end
function M.fracture(machine,art,scale,phase)
  if not art then return end
  local tint=M.tint(art) or {.74,.66,1}
  rendering.draw_animation{animation="vitrea-field-shatter",surface=machine.surface,
    target=machine,x_scale=scale,y_scale=scale*(1-.09*(phase-1)),tint=tint,
    render_layer="cargo-hatch",animation_speed=1,animation_frame=0,time_to_live=32}
end
function M.tip(e,index)
  return tips[M.appearance(e).."-"..M.stage(e)][index]
end
function M.stage(e)
  return math.max(1,math.min(4,5-math.ceil(4*e.amount/M.initial(e))))
end
function M.hide(e)
  if not (e and e.valid) then return end
  local r=row(e)
  if r.body and r.body.valid then r.body.destroy() end
  if r.shade and r.shade.valid then r.shade.destroy() end
  if r.label and r.label.valid then r.label.destroy() end
  if r.outline and r.outline.valid then r.outline.destroy() end
  r.body,r.shade,r.label,r.outline=nil,nil,nil,nil
end
function M.show(e,variant,generated_size)
  if not (e and e.valid and sizes.ores[e.name]) then return end
  M.hide(e)
  local r,id=row(e)
  -- A richness multiplier can move a small deposit into a larger reserve
  -- band. Preserve the actual formation across upgrades and excavator use.
  if generated_size and generated_size~=sizes.from_initial(r.initial,e.name) then
    r.formation_size=generated_size.key
  end
  chart.track(e,id)
  local size=M.size(e)
  if variant then r.art=sizes.ores[e.name].."-"..size.key.."-"..variant end
  local body,shade=M.sprites(M.appearance(e),M.stage(e),0)
  local k=size.scale
  r.shade=rendering.draw_sprite{sprite=shade,target=e,surface=e.surface,x_scale=k,y_scale=k,
    render_layer="ground-patch",tint={0,0,0,.37}}
  r.body=rendering.draw_sprite{sprite=body,target=e,surface=e.surface,x_scale=k,y_scale=k,
    render_layer=body_layer}
  local function caption(shadow,color)
    return rendering.draw_text{text={"vitrea-size."..size.key},
      target=anchor(e,k,shadow),surface=e.surface,scale=1.07,
      alignment="center",color=color,only_in_alt_mode=true,font="default-bold"}
  end
  r.outline=caption(true,{.045,.028,.08})
  r.label=caption(false,{1,.94,.84})
end
M.events[V.on_object_destroyed]=function(ev)
  local s=storage.vitrea_deposits
  if s then s.rows[ev.registration_number]=nil end
end
M.events[V.script_raised_built]=function(ev) M.show(ev.entity) end
M.events[V.on_entity_cloned]=function(ev)
  local e=ev.destination
  if e and e.valid and sizes.ores[e.name] then
    local r=row(e)
    r.initial,r.art=M.initial(ev.source),M.appearance(ev.source)
    r.formation_size=row(ev.source).formation_size
    M.show(e)
  end
end

M.events[V.on_chunk_generated]=function(ev)
  local p=ev.area.left_top
  if planet.is_vitrea(ev.surface) then generate(ev.surface,p.x,p.y,M.show) end
end
function M.tick(ev)
  if not storage.vitrea_deposits then M.init() end
  local t=storage.vitrea_deposits
  -- A script-only reload can skip on_configuration_changed.
  if t.views then restore_formations(t) end
  if not t.pending then return end
  for _=1,4 do
    local p=table.remove(t.pending)
    if not p or not planet.is_vitrea(t.surface) then
      t.pending,t.surface=nil,nil
      return
    end
    generate(t.surface,p[1],p[2],M.show,true)
  end
end
return M
