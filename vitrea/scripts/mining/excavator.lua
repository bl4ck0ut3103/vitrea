-- Factorio owns the resource, mining clock, bit, productivity and quality.
-- The outlet meters the resulting stacks from a native 48-slot inventory.
local deposits=require("scripts.mining.deposits")
local outlet=require("scripts.mining.excavator-output")
local governor=require("scripts.mining.excavator-governor")
local forecast=require("scripts.mining.mill-forecast")
local dust=require("scripts.mining.cutting-dust")
local M={events={}}
local V,S,D=defines.events,defines.entity_status,defines.entity_status_diode
local rig,drive="vitrea-crystal-excavator","vitrea-excavator-drive"
local function rows() return storage.vitrea_excavators end
local function remove(o) if o and o.valid then o.destroy() end end
local function status(r,key)
  if r.status==key then return end
  r.status=key
  r.machine.custom_status=key and {diode=D.red,label={"vitrea-tools."..key}} or nil
end
local function stop(r,v)
  if r.stopped~=v then r.machine.disabled_by_script=v r.stopped=v end
end
local function tint(r)
  local f,p=r.machine.force,r.owner
  if p and p.valid and p.force==f and not f.custom_color then return p.color end
  return f.color
end
local function layer(r,sprite,z,color,scale)
  local e=r.machine
  local a=rendering.draw_sprite{sprite=sprite,target=e,surface=e.surface,render_layer=z,tint=color,x_scale=scale,y_scale=scale}
  r.parts[#r.parts+1]=a
  return a
end
local function rock(r,phase,frame)
  local k=phase.."-"..frame
  if k==r.key then return end
  r.key=k
  local body,shade=deposits.sprites(r.crystal,phase,frame)
  if not r.body then
    r.shade=layer(r,shade,"ground-patch",{0,0,0,.37},r.scale)
    r.body=layer(r,body,"cargo-hatch",nil,r.scale)
  else
    r.body.sprite=body
    r.shade.sprite=shade
  end
end
local function sound(r,which)
  local e=r.machine
  e.surface.play_sound{path=rig.."-"..which,position=e.position}
  if which~="break" then r.cue_at,r.cue=game.tick,which end
end
local function power(r)
  local e=r.machine
  local motor=e.surface.find_entity(drive,e.position) or
    e.surface.create_entity{name=drive,position=e.position,force=e.force,create_build_effect_smoke=false}
  if motor then
    motor.destructible=false
    motor.operable=false
    motor.force=e.force
  end
  r.motor=motor
end
local function release(r,keep,event)
  forecast.remove(r)
  if not keep then outlet.remove(r,event) end
  for _,obj in ipairs(r.parts) do remove(obj) end
  remove(r.motor)
  deposits.show(r.ore)
end
-- Six 60-degree stops. Each powered station takes 300 simulation ticks.
-- Time here is independent of item production, module bonuses and quality.
-- The first pose in each old slot retains its original sprite name so a
-- save made mid-stroke still resolves both arms and both powder plumes.
-- Extra samples follow in tick order, excluding pressure and latch holds.
local poses={}
local advance={0,1,1.5,2,2.5,3,3.5,4,4.5,5,6,7}
local withdraw={56,57,58,59,60,60.5,61,61.5,62,62.5,63,63.5,64}
local travel={}
for i=65,69 do travel[#travel+1]=i end
for i=140,160 do travel[#travel+1]=i/2 end
for i=81,85 do travel[#travel+1]=i end
local function sample(keys,progress)
  local i=1
  while i<#keys and progress>=keys[i+1] do i=i+1 end
  return i-1
end
local events={[0]="feed",[44]="cut0",[84]="cut1",[124]="cut2",
              [164]="back",[204]="index",[292]="lock"}
local next_pose=6*104
for tick=0,1799 do
  local station,phase=math.floor(tick/300),tick%300
  local slot,u=0,0
  if phase<44 then
    -- Build hydraulic pressure for six ticks before extending the rams.
    slot=sample(advance,math.max(0,phase-6)*8/38)
  elseif phase<164 then
    slot=12+math.floor((phase-44)*2/5)
  elseif phase<204 then
    slot=60+sample(withdraw,56+(phase-164)*9/40)
  else
    -- Allow for backlash before travel, then let the latch take the load.
    u=math.max(0,math.min(1,(phase-208)/84))
    slot=73+sample(travel,65+u*20)
  end
  local prev=poses[tick-1]
  local id=station*104+slot
  if prev and prev.slot==slot then
    if phase<=6 or (phase>=204 and phase<=208) or phase>292 then
      id=prev.id
    else
      id=next_pose
      next_pose=next_pose+1
    end
  end
  local yaw=(station+u*u*(3-2*u))*math.pi/3
  local function depth(degrees)
    return math.sin(yaw+math.rad(degrees))>.2 and "object" or "higher-object-above"
  end
  poses[tick]={id=id,station=station,slot=slot,cue=events[phase],
    left=depth(-17),right=depth(202)}
end
local function pose(r,p)
  if r.pose==p.id then return end
  r.pose=p.id
  r.arm.sprite=r.front..p.id
  r.other.sprite=r.back..p.id
  dust.pose(r,p,layer)
  if p.left~=r.left then r.left=p.left r.arm.render_layer=p.left end
  if p.right~=r.right then r.right=p.right r.other.render_layer=p.right end
end
-- The drill itself turns the belt outlet. The two carriages keep their
-- current bearing on the circular race and continue the same cutting cycle.
local suffix={[0]="","-1","-2","-3"}
local function bearing(e)
  return suffix[math.floor((e.direction+2)/4)%4]..(e.mirroring and "-flip" or "")
end
local function orient(r)
  local tag=bearing(r.machine)
  -- Sort the solid deck just behind the paint, including on an old save
  -- where the moving parts already exist. The atlas offsets compensate.
  local deck=rig.."-base"..tag
  if r.deck then r.deck.sprite=deck
  else
    r.deck=layer(r,deck,"object")
    r.deck.target={entity=r.machine,offset={0,-1/64}}
  end
  r.paint.sprite=rig.."-paint"..tag
  r.shadow.sprite=rig.."-shadow"..tag
  r.dir,r.mirrored=r.machine.direction,r.machine.mirroring
  outlet.orient(r)
end
local function attach(e,owner,previous)
  if not (e and e.valid and e.name==rig) then return end
  if not rows() then storage.vitrea_excavators={} end
  local id=script.register_on_object_destroyed(e)
  local old=rows()[id] or previous
  if old and not previous then release(old,true) end
  local o=deposits.find(e.surface,e.position)
  -- Teleporting can leave the native drill targeting its previous deposit.
  -- Reapplying its filter mode triggers a resource search, even on a drill
  -- without filter slots. update_connections() alone keeps the old target.
  local target=e.mining_target
  if target~=o and (target or old) then
    e.mining_drill_filter_mode=e.mining_drill_filter_mode or "whitelist"
  end
  local r={machine=e,owner=owner or e.last_user,ore=o,parts={},position=e.position,surface=e.surface,
           initial=old and old.initial,clock=0,phase=o and deposits.stage(o) or 5}
  -- Rebuilding the runtime after an upgrade must not refill a used bit.
  if e.burner.currently_burning then r.last=e.burner.remaining_burning_fuel end
  rows()[id]=r
  -- The last mined batch can still be in the native drop queue, even
  -- after the resource entity is gone. Let it drain on reconfiguration.
  stop(r,not (r.initial and not o and not e.mining_target))
  power(r)
  outlet.init(r,old)
  governor.attach(r,old)
  forecast.start(r,old)
  if o then
    r.initial=deposits.initial(o)
    r.crystal=deposits.appearance(o)
    r.hue=deposits.tint(r.crystal)
    local size=deposits.size(o)
    r.scale=size.scale
    r.size=size.key
    deposits.hide(o)
    rock(r,r.phase,0)
  end
  local sheet=rig.."-mill-"..(r.size or "large").."-"
  r.front,r.back=sheet.."0-",sheet.."1-"
  if o then r.core=layer(r,rig.."-core-"..r.size,"object",r.hue) end
  r.shadow=layer(r,rig.."-shadow","ground-patch-higher",{0,0,0,.46})
  r.paint=layer(r,rig.."-paint","object",tint(r))
  orient(r)
  r.arm=layer(r,r.front.."0","higher-object-above")
  r.other=layer(r,r.back.."0","higher-object-above")
  pose(r,poses[0])
  return r
end
-- A pressure accumulator draws both heads clear during a stall. Travel
-- pauses in place. If the rail was already moving, resume that position.
local function cutting(r,active)
  if r.working==active then return end
  r.working=active
  if not active then dust.stop(r) end
  if not active and not r.rest then
    local last=(r.clock+1799)%1800
    local p=poses[last]
    if last%300>6 and p.slot<72 then
      local withdrawing=p.slot>=12
      local age=withdrawing and math.max(164,last%300) or last%300
      r.rest={station=p.station,age=age,withdrawing=withdrawing}
      if p.slot<60 then sound(r,"back") end
    end
  end
end
-- Fine powder follows the animated sliding head. Coarser specks fly
-- from each of the twelve contact points and fall independently.
local faces={}
for size,params in pairs{large={2.117,.60},medium={1.851,.49},small={1.603,.41}} do
  local stations={}
  for n=0,5 do
    local points={}
    for i,angle in ipairs{-17,202} do
      local a=math.rad(angle+60*n)
      local z=(n+i)%2==1 and 1.435 or params[1]
      points[i]={math.cos(a)*params[2],-math.sin(a)*params[2]*.825,z*.729}
    end
    stations[n]=points
  end
  faces[size]=stations
end
local function scatter(r,p,tick)
  local e=r.machine
  local pos=e.position
  local n=math.floor(tick/6)+e.unit_number
  local point=faces[r.size][p.station][n%2+1]
  for j=1,2 do
    local angle=n*2.39+j*1.72
    e.surface.create_particle{name="vitrea-cutting-chip-"..(r.hue and r.crystal:match("^%a+").."-" or "")..((n+j)%3+1),
      position={pos.x+point[1],pos.y+point[2]},height=point[3],
      movement={point[1]*.024+.038*math.cos(angle),point[2]*.024+.029*math.sin(angle)},
      frame_speed=1,vertical_speed=.014+.022*math.cos(angle+.48)}
  end
end
local function drive_arms(r,tick)
  if r.rest then
    local a=r.rest
    local target=a.withdrawing and 203 or 0
    a.age=a.withdrawing and math.min(target,a.age+1) or math.max(0,a.age-1)
    pose(r,poses[a.station*300+a.age])
    if a.age==target then
      r.rest=nil
      r.clock=a.station*300
    end
  elseif r.working then
    local p=poses[r.clock]
    if p.slot>=12 and p.slot<60 and tick%6==0 then scatter(r,p,tick) end
    if p.cue then
      if p.cue=="index" then r.index_at=tick end
      if p.cue=="lock" then r.seat_at=tick end
      sound(r,p.cue)
    end
    pose(r,p)
    r.clock=(r.clock+1)%1800
  end
end
local function fracture(r,tick)
  if not r.hit then
    if r.phase==5 then return end
    local target=r.ore.valid and math.max(1,5-math.ceil(4*r.ore.amount/r.initial)) or 5
    if target<=r.phase then return end
    r.hit=tick
    deposits.fracture(r.machine,r.crystal,r.scale,r.phase)
    sound(r,"break")
  end
  local age=tick-r.hit
  if age%2==0 then rock(r,r.phase,math.min(15,age/2)) end
  if r.phase==4 and r.core then
    local h=r.hue or {1,1,1}
    r.core.color={h[1],h[2],h[3],math.max(0,1-age/16)}
    if age>=16 then remove(r.core) r.core=nil end
  end
  if age>=30 then
    r.hit=nil
    r.phase=r.phase+1
    if r.phase<5 then rock(r,r.phase,0) end
  end
end
-- The native burner meters wear. Give the quality rebate over the first
-- 99% of its gauge so all bonus work is paid before Factorio removes the
-- bit. The last 1% (600 kJ) covers more than one 3-tick drive update.
-- Scale that first portion by 1 + level / (5 * .99) to preserve total life.
local function wear(r)
  local b=r.machine.burner
  local now=b.remaining_burning_fuel
  local tool=b.currently_burning
  local before=r.last
  local spent=0
  if tool then
    local capacity=tool.name.fuel_value
    if not before or before<now then
      spent=before or 0
      before=capacity
    end
    local used=before-now
    spent=spent+used
    local level=tool.quality.level
    local eligible=before-.01*capacity
    if level>0 and used>0 and eligible>0 then
      local refund=math.min(used*level/(4.95+level),eligible*level/4.95)
      b.remaining_burning_fuel=now+refund
    end
    r.last=b.remaining_burning_fuel
  else
    spent=before or 0
    r.last=nil
  end
  if spent>0 then r.motor.energy=math.max(0,r.motor.energy-spent) end
end
local function step(r,tick)
  local e=r.machine
  if not (r.motor and r.motor.valid) then power(r) end
  if not r.motor then stop(r,true) status(r,"power") cutting(r,false) return end
  if e.mining_target and e.mining_target~=r.ore then
    stop(r,true) status(r,"align") cutting(r,false) return
  end
  wear(r)
  if tick%60<3 then r.paint.color=tint(r) end
  if not (r.ore and r.ore.valid) then
    -- The resource disappears one tick before the native drill delivers
    -- its last item. Leave the output enabled until the buffer drains.
    if not r.initial or e.status==S.no_minable_resources then stop(r,true) end
    status(r,r.initial and "empty" or "align")
    cutting(r,false)
    if not r.retract then r.retract=tick end
    if tick>=r.retract+33 and not r.rest then r.parked=true end
    return
  end
  -- Reserve three ticks of power before starting the next work interval.
  if r.motor.energy<50000*math.max(1,1+(e.effects.consumption or 0)) then
    stop(r,true) status(r,"power") cutting(r,false)
    return
  end
  stop(r,false)
  -- A normal handoff to a chest can briefly signal a blocked output.
  -- Require two consecutive samples before unloading the hydraulic slide.
  local waiting=e.status==S.waiting_for_space_in_destination
  local running=e.status==S.working or (waiting and r.working and not r.waiting)
  r.waiting=waiting
  status(r,e.status==S.no_fuel and "missing" or nil)
  cutting(r,running)
end
function M.tick(ev)
  local tick=ev.tick
  if not rows() then M.init() end
  for id,r in pairs(rows()) do
    if not r.machine.valid then
      release(r)
      rows()[id]=nil
    else
      local e=r.machine
      local p=e.position
      -- Scripts may also move a drill without raising a teleport event.
      if not r.position or p.x~=r.position.x or p.y~=r.position.y or e.surface~=r.surface then
        r=attach(e,r.owner)
      end
      if r.motor and r.motor.valid then
        if r.motor.force~=e.force then r.motor.force=e.force end
      elseif r.parked then power(r) end
      if not r.deck or r.dir~=r.machine.direction or r.mirrored~=r.machine.mirroring then orient(r) end
      outlet.tick(r,tick,id)
      local due=(tick+id)%3==0
      if r.hit or (due and r.phase<5) then fracture(r,tick) end
      if due and not r.parked then step(r,tick)
      elseif r.parked and tick%120==0 then r.paint.color=tint(r) end
      if not r.parked then governor.advance(r,tick) end
      forecast.tick(r,tick,id)
      if not r.parked then drive_arms(r,tick) end
    end
  end
  outlet.refresh(tick)
end
function M.init()
  local upgrading=rows()~=nil
  local old=rows() or {}
  storage.vitrea_excavators={}
  if not storage.vitrea_mill_ghosts then
    -- Earlier builds drew a single south-facing preview. Reuse any surviving
    -- ghost overlays on upgrade, including their original tint and lifetime.
    storage.vitrea_mill_ghosts={}
    if upgrading then
      for _,o in pairs(rendering.get_all_objects("vitrea")) do
        if o.valid and o.type=="sprite" and o.sprite==rig.."-preview" then
          local ghost=o.target.entity
          if ghost and ghost.valid and ghost.name=="entity-ghost" and ghost.ghost_name==rig then
            o.sprite=rig.."-preview"..bearing(ghost)
            storage.vitrea_mill_ghosts[script.register_on_object_destroyed(ghost)]=o
          end
        end
      end
    end
  end
  for _,o in pairs(storage.vitrea_mill_ghosts) do
    if o.valid then o.render_layer="object-under" end
  end
  for _,r in pairs(old) do release(r,r.machine.valid) end
  for _,s in pairs(game.surfaces) do
    for _,m in pairs(s.find_entities_filtered{name=drive}) do m.destroy() end
    for _,e in pairs(s.find_entities_filtered{name=rig}) do
      local r=old[script.register_on_object_destroyed(e)]
      attach(e,r and r.owner,r)
    end
  end
  outlet.reopen()
end
local function built(ev)
  local e=ev.entity
  if not (e and e.valid) then return end
  if e.name==rig then
    local builder=ev.player_index or (ev.tags and ev.tags.vitrea_builder)
    attach(e,builder and game.get_player(builder))
  elseif e.name=="entity-ghost" and e.ghost_name==rig then
    if ev.player_index then
      local tags=e.tags or {}
      tags.vitrea_builder=ev.player_index
      e.tags=tags
    end
    local id=script.register_on_object_destroyed(e)
    local ghosts=storage.vitrea_mill_ghosts
    remove(ghosts[id])
    ghosts[id]=rendering.draw_sprite{sprite=rig.."-preview"..bearing(e),target=e,surface=e.surface,
      tint={.46,.75,1,.43},render_layer="object-under"}
  else outlet.changed(e)
  end
end
for _,event in ipairs{V.on_built_entity,V.on_robot_built_entity,V.script_raised_built,
                       V.script_raised_revive,V.script_raised_teleported} do M.events[event]=built end
M.events[V.on_entity_cloned]=function(ev)
  if not ev.destination.valid then return end
  if ev.destination.name==drive then
    -- Area clones can deliver the drive after its drill has already found it.
    local host=ev.destination.surface.find_entity(rig,ev.destination.position)
    local r=host and rows()[script.register_on_object_destroyed(host)]
    if not r or r.motor~=ev.destination then ev.destination.destroy() end
    return
  end
  if ev.destination.name=="vitrea-mill-meter" or outlet.helper(ev.destination) then
    ev.destination.destroy()
    return
  end
  if ev.destination.name==rig then
    attach(ev.destination,ev.source.last_user)
    outlet.copy(rows()[script.register_on_object_destroyed(ev.source)],rows()[script.register_on_object_destroyed(ev.destination)])
  else outlet.changed(ev.destination)
  end
end
local function rotated(ev)
  local e=ev.entity
  if not (e and e.valid) then return end
  if e.name==rig then
    local r=rows()[script.register_on_object_destroyed(e)]
    if r then orient(r) end
  elseif e.name=="entity-ghost" and e.ghost_name==rig then
    local o=storage.vitrea_mill_ghosts[script.register_on_object_destroyed(e)]
    if o and o.valid then o.sprite=rig.."-preview"..bearing(e) end
  else outlet.changed(e)
  end
end
M.events[V.on_player_rotated_entity]=rotated
M.events[V.on_player_flipped_entity]=rotated
M.events[V.on_blueprint_settings_pasted]=rotated

-- Restock the next tool in the slot, then the one currently cutting.
-- The excavator's own quality does not dictate the quality of its bits.
local function bit_quality(machine)
  local burner=machine.burner
  local spare=burner.inventory[1]
  if spare.valid_for_read then return spare.quality.name end
  local current=burner.currently_burning
  return current and current.quality.name or "normal"
end

M.events[V.on_entity_settings_pasted]=function(ev)
  local source,chest=ev.source,ev.destination
  if not (source.valid and source.name==rig and chest.valid) then return end
  local name=chest.name=="entity-ghost" and chest.ghost_name or chest.name
  if name~="requester-chest" then return end
  local point=chest.get_logistic_point(defines.logistic_member_index.logistic_container)
  if not point then return end
  local bit,quality="vitrea-diamond-drill-bit",bit_quality(source)
  local target,slot
  for _,section in ipairs(point.sections) do
    if section.is_manual and section.active then
      local filters=section.filters
      local empty,has_bit
      for i,filter in ipairs(filters) do
        local item=filter.value
        if item and item.name==bit and item.quality==quality then
          -- Factorio rounds a scaled request of half an item up to one.
          if (filter.min or 0)*section.multiplier>=.5 then return end
          -- Even a zero request occupies this item/quality in its section.
          has_bit=true
        end
        if not item and not empty then empty=i end
      end
      -- Never edit a shared logistics group or scale the two spare bits.
      if not target and not has_bit and section.group=="" and section.multiplier==1 and (empty or #filters<1000) then
        target,slot=section,empty or #filters+1
      end
    end
  end
  if not target then target,slot=point.add_section(),1 end
  if target then
    target.set_slot(slot,{value={type="item",name=bit,quality=quality,comparator="="},min=2})
  end
end

local function mined(ev)
  local e=ev.entity
  if e and e.valid and e.name==rig then
    local id=script.register_on_object_destroyed(e)
    if rows()[id] then release(rows()[id],false,ev) rows()[id]=nil end
  elseif e and e.valid then outlet.changed(e,true)
  end
end
M.events[V.on_player_mined_entity]=mined
M.events[V.on_robot_mined_entity]=mined
local function removing(ev)
  local e=ev.entity
  if e and e.valid then outlet.changed(e,true) end
end
M.events[V.script_raised_destroy]=removing
M.events[V.on_entity_died]=removing
M.events[V.on_gui_opened]=outlet.opened
M.events[V.on_gui_closed]=outlet.closed
M.events[V.on_gui_click]=outlet.clicked
M.events[V.on_object_destroyed]=function(ev)
  storage.vitrea_mill_ghosts[ev.registration_number]=nil
  local r=rows() and rows()[ev.registration_number]
  if r then release(r) rows()[ev.registration_number]=nil end
end
return M
