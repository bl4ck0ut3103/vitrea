-- Enamel follows the building's lifetime. Turrets also carry a rotating
-- layer for the owner's colour on the head.
local M={events={}}
local V=defines.events
local press="vitrea-diamond-press"
local fibre=require("shared.fibre-grades")
local guide=fibre.list[1].guide
local crowns={
  ["vitrea-prism-turret"]="vitrea-prism-crown",
  ["vitrea-shotgun-turret"]="vitrea-shotgun-crown"
}
local specs={}
for name,spec in pairs(require("shared.paint-spec")) do specs[name]=spec end
local switch=require("scripts.optics.switch-ports")
specs[switch.name]={directional=true}
for name in pairs(crowns) do specs[name]={directional=false} end
specs["vitrea-wavelength-converter"]={directional=true}
specs["vitrea-amplifying-splitter"]={directional=true}
for _,name in ipairs{"vitrea-solar-kiln","vitrea-fissure-dynamo","vitrea-spectrum-reactor"} do
  specs[name]={directional=true}
end
local passive={["vitrea-mirror"]="Mirror"}
-- All tiers use the original mechanical paint masks. Metal purity marks
-- belong to the native body and never to its player-coloured enamel.
for _,grade in ipairs(fibre.list) do
  specs[grade.bridge]=specs[fibre.list[1].bridge]
  specs[grade.splitter]=specs[fibre.list[1].splitter]
  passive[grade.bridge]="Mirror"
  passive[grade.splitter]="Splitter"
end
local function state()
  if not storage.vitrea_paint then M.init() end
  return storage.vitrea_paint
end
local function sprite(e)
  if crowns[e.name] then return "vitrea-prism-turret-paint-0" end
  if e.name==switch.name then return switch.name.."-paint-"..switch.pose(e) end
  local i=specs[e.name].directional and math.floor((e.direction+2)/4)%4 or 0
  if e.name=="vitrea-wavelength-converter" then return "vitrea-converter-mask-"..i end
  if e.name=="vitrea-amplifying-splitter" then return "vitrea-amplifier-mask-"..i end
  return fibre.kind(e.name).."-paint-"..i
end
-- A guide gets its enamel directly on its existing entity, never a render
-- object. An owner/force bucket gives O(1) removal and only the buckets
-- whose effective colour changed need to visit their guides.
local function colorFor(force,owner)
  if owner and owner.valid and owner.force==force and not force.custom_color then
    return owner.color
  end
  return force.color
end
local function tint(e,owner) return colorFor(e.force,owner) end
local function dropGuide(s,id)
  local bucket=s.guides[id]
  if not bucket then return end
  bucket.members[id],s.guides[id]=nil,nil
  bucket.count=bucket.count-1
  if bucket.count==0 then s.groups[bucket.key]=nil end
end
local function addGuide(s,e,id,owner)
  if owner and not owner.valid then owner=nil end
  local f=e.force
  local key=f.index..":"..(owner and owner.index or 0)
  local old=s.guides[id]
  if old and old.key==key then return end
  if old then dropGuide(s,id) end
  local bucket=s.groups[key]
  local c=colorFor(f,owner)
  if not bucket then
    bucket={key=key,force=f,owner=owner,members={},color=c,count=0}
    s.groups[key]=bucket
  end
  bucket.members[id],s.guides[id]=e,bucket
  bucket.count=bucket.count+1
  e.color=c
end
local function refreshGuides(s)
  local stale={}
  for key,bucket in pairs(s.groups) do
    local f,p=bucket.force,bucket.owner
    if not f.valid or (p and not p.valid) then
      stale[#stale+1]=bucket
    else
      local c,b=colorFor(f,p),bucket.color
      if c.r~=b.r or c.g~=b.g or c.b~=b.b or c.a~=b.a then
        bucket.color=c
        for _,e in pairs(bucket.members) do
          if e.valid then e.color=c end
        end
      end
    end
  end
  -- Merges retire a force. Removed player indices can be reused later.
  for _,bucket in ipairs(stale) do
    s.groups[bucket.key]=nil
    for id,e in pairs(bucket.members) do
      s.guides[id]=nil
      if e.valid then addGuide(s,e,id,bucket.owner) end
    end
  end
end
-- Sample a receiver's position once per surface. Follow the daylight arc
-- from the eastern stop to the western one, then park level overnight.
local function sun(surface)
  if surface.always_day then return 3 end
  local t=surface.daytime
  if t>=surface.evening and t<=surface.morning then return 3 end
  local noon=t>.5 and t-1 or t
  return math.max(0,math.min(6,math.floor(3.5+noon*12)))
end
local solar={}
for step=0,24 do
  local prefix="vitrea-concentrator-solar-panel-"
  local stop=math.floor((step+2)/4)
  local parked=step%4==0
  solar[step]={
    body=prefix..(parked and "angle-"..stop or "tilt-"..step),
    shade=prefix..(parked and "shade-"..stop or "cast-"..step),
    paint=prefix.."paint-"..stop,angle=stop
  }
end
local function pose(row,step)
  local e,frame=row.entity,solar[step]
  if not row.trough then
    row.trough=rendering.draw_sprite{sprite=frame.body,target=e,
      surface=e.surface,render_layer="object"}
    row.shade=rendering.draw_sprite{sprite=frame.shade,target=e,
      surface=e.surface,render_layer="lower-object"}
  else
    row.trough.sprite=frame.body
    row.shade.sprite=frame.shade
  end
  -- The enamel is on the fixed supports, outside the rotating troughs.
  if row.angle~=frame.angle then
    row.layer.sprite=frame.paint
    row.angle=frame.angle
  end
end
local function turn(field,start)
  if not field.surface.valid or not next(field.members) then return end
  local goal=field.angle*4
  local step=field.step+(goal>field.step and 1 or -1)
  local audible=start and {}
  for _,r in pairs(field.members) do
    if r.entity.valid and r.layer.valid and r.trough.valid and r.shade.valid then
      pose(r,step)
      if audible then
        -- Share one servo sound per chunk at the start of the entire slew.
        local p=r.entity.position
        local key=math.floor(p.x/32)*65536+math.floor(p.y/32)
        if not audible[key] then
          field.surface.play_sound{path="vitrea-works-Track",position=p}
          audible[key]=true
        end
      end
    end
  end
  field.step=step~=goal and step or nil
  return field.step
end
local function detach(r)
  for _,o in ipairs{r.layer,r.trough,r.shade} do if o.valid then o.destroy() end end
  if r.crown and r.crown.valid then r.crown.destroy() end
  if r.fittings and r.fittings.valid then r.fittings.destroy() end
  if r.field then r.field.members[r.id]=nil end
end
local function press_band(row)
  local e=row.entity
  row.crown=rendering.draw_sprite{sprite=sprite(e).."-band",surface=e.surface,
    target={entity=e,offset={0,1/64}},render_layer="above-inserters",tint=tint(e,row.owner)}
end
local function attach(e,owner)
  if not (e and e.valid and (specs[e.name] or fibre.kind(e.name)==guide)) then return end
  local id=script.register_on_object_destroyed(e)
  if fibre.kind(e.name)==guide then
    local s=state()
    local old=s.guides[id]
    addGuide(s,e,id,owner or (old and old.owner) or e.last_user)
    return
  end
  local rows=state().rows
  local old=rows[id]
  if old then detach(old) end
  owner=owner or (old and old.owner) or e.last_user
  -- Sort the mask one sprite pixel in front of its building so foreground
  -- objects still occlude it. The sprite shift cancels this vertical offset.
  local layer=rendering.draw_sprite{
    sprite=sprite(e),target={entity=e,offset={0,1/64}},surface=e.surface,
    tint=tint(e,owner),render_layer=crowns[e.name] and "lower-object" or "object"
  }
  local row={entity=e,owner=owner,layer=layer,sockets=old and old.sockets}
  rows[id]=row
  row.direction=e.direction
  row.mirrored=e.name==switch.name and e.mirroring or nil
  if passive[e.name] or e.name==press or e.name=="vitrea-light-boiler" then
    state().passive[id]=row
  end
  if e.name==press then
    press_band(row)
  elseif crowns[e.name] then
    row.crown=rendering.draw_animation{animation=crowns[e.name],surface=e.surface,
      target={entity=e,offset={0,1/64}},orientation_target=e,use_target_orientation=true,
      render_layer="higher-object-under",tint=tint(e,owner)}
  end
  if e.name=="vitrea-glassworks" then
    row.fittings=rendering.draw_sprite{sprite="vitrea-glassworks-fittings",
      target={entity=e,offset={0,2/64}},surface=e.surface,render_layer="object"}
  end
  if specs[e.name].tracker then
    local fields=state().fields
    local index=e.surface.index
    local field=fields[index] or {surface=e.surface,angle=sun(e.surface),members={}}
    fields[index]=field
    row.field,row.id=field,id
    field.members[id]=row
    pose(row,field.step or field.angle*4)
  end
end
function M.init()
  local old=storage.vitrea_paint
  storage.vitrea_paint={rows={},colors={},fields={},passive={},guides={},groups={},press_bands=true}
  if old then
    for _,r in pairs(old.rows) do
      detach(r)
    end
  end
  local names={}
  for _,grade in ipairs(fibre.list) do names[#names+1]=grade.guide end
  for name in pairs(specs) do names[#names+1]=name end
  for _,surface in pairs(game.surfaces) do
    for _,e in ipairs(surface.find_entities_filtered{name=names}) do
      local id=script.register_on_object_destroyed(e)
      local prior=old and (old.rows[id] or (old.guides and old.guides[id]))
      attach(e,prior and prior.owner)
    end
  end
end
local function built(event)
  local e=event.entity
  if not (e and e.valid) then return end
  if specs[e.name] or fibre.kind(e.name)==guide then
    local builder=event.player_index or (event.tags and event.tags.vitrea_builder)
    attach(e,builder and game.get_player(builder))
  elseif event.player_index and e.name=="entity-ghost" and (specs[e.ghost_name] or fibre.kind(e.ghost_name)==guide) then
    -- A later robot or platform build has no player_index.
    local tags=e.tags or {}
    tags.vitrea_builder=event.player_index
    e.tags=tags
  end
end
for _,id in ipairs{V.on_built_entity,V.on_robot_built_entity,V.on_space_platform_built_entity,
                   V.script_raised_built,V.script_raised_revive,V.script_raised_teleported} do
  M.events[id]=built
end
M.events[V.on_entity_cloned]=function(event)
  local e=event.source
  if e.valid and (specs[e.name] or fibre.kind(e.name)==guide) then
    local id=script.register_on_object_destroyed(e)
    local source=state().rows[id] or state().guides[id]
    attach(event.destination,source and source.owner)
  end
end
M.events[V.on_object_destroyed]=function(event)
  local s=state()
  dropGuide(s,event.registration_number)
  local rows=s.rows
  local r=rows[event.registration_number]
  if r then
    state().passive[event.registration_number]=nil
    detach(r)
    rows[event.registration_number]=nil
  end
end
-- A manual turn, a superforced blueprint and a scripted turn share a single
-- pose update. Keep the existing render object to preserve tint and owner.
function M.sync(e,audible)
  if not (e and e.valid and specs[e.name] and specs[e.name].directional) then return false end
  local row=state().rows[script.register_on_object_destroyed(e)]
  if row and row.layer.valid then
    local mirrored=e.name==switch.name and e.mirroring or nil
    if row.direction==e.direction and row.mirrored==mirrored then return false end
    row.direction=e.direction
    row.mirrored=mirrored
    row.layer.sprite=sprite(e)
    if e.name==press and row.crown then row.crown.sprite=sprite(e).."-band" end
  else
    attach(e)
  end
  local cue=audible and passive[e.name]
  if cue then e.surface.play_sound{path="vitrea-works-"..cue,position=e.position} end
  return true
end
local function rotate(event) M.sync(event.entity,true) end
M.events[V.on_player_rotated_entity]=rotate
M.events[V.on_player_flipped_entity]=rotate

-- A socket belongs to the attached machine's painter. The optical network
-- owns its lifetime and replaces the handle on each topology change.
function M.socket(machine,side,layer)
  local r=state().rows[script.register_on_object_destroyed(machine)]
  if not r then return end
  r.sockets=r.sockets or {}
  r.sockets[side]=layer
  layer.color=tint(machine,r.owner)
end
local function refresh()
  refreshGuides(state())
  for _,r in pairs(state().rows) do
    if r.entity.valid and r.layer.valid then
      local color=tint(r.entity,r.owner)
      r.layer.color=color
      if r.crown and r.crown.valid then r.crown.color=color end
      if r.sockets then
        for side,layer in pairs(r.sockets) do
          if layer.valid then layer.color=color else r.sockets[side]=nil end
        end
      end
    end
  end
end
for _,id in ipairs{V.on_player_color_changed,V.on_player_changed_force,V.on_player_removed,
                   V.on_forces_merged,V.on_player_joined_game} do
  M.events[id]=refresh
end
function M.tick(ev)
  -- A script can assign force.custom_color without a player colour event.
  -- Check only forces in steady state, never iterate the buildings per tick.
  local s=state()
  -- Same-version saves can bypass configuration changes. Restore only
  -- missing bands on existing presses, without rebuilding the other masks.
  if not s.press_bands then
    for _,row in pairs(s.passive) do
      if row.entity.valid and row.entity.name==press and not row.crown then press_band(row) end
    end
    s.press_bands=true
  end
  -- A full end-to-end slew lasts 24 ticks, shorter than the sun sample.
  -- Parked fields require no additional scans or per-panel callbacks.
  if s.turning then
    for index,field in pairs(s.turning) do
      if not turn(field,false) then s.turning[index]=nil end
    end
    if not next(s.turning) then s.turning=nil end
  end
  if ev.tick%30~=0 then return end
  for index,field in pairs(s.fields) do
    if not field.surface.valid or not next(field.members) then
      s.fields[index]=nil
    else
      local angle=sun(field.surface)
      if angle~=field.angle then
        field.step,field.angle=field.angle*4,angle
        if turn(field,true) then
          s.turning=s.turning or {}
          s.turning[index]=field
        end
      end
    end
  end
  if ev.tick%60~=0 or (not next(s.rows) and not next(s.groups)) then return end
  local cache=s.colors
  local changed=false
  for _,f in pairs(game.forces) do
    local c,old=f.color,cache[f.index]
    c.custom=f.custom_color~=nil
    if not old or old.r~=c.r or old.g~=c.g or old.b~=c.b or old.a~=c.a or old.custom~=c.custom then
      cache[f.index]=c
      changed=true
    end
  end
  if changed then refresh() end
end
return M
