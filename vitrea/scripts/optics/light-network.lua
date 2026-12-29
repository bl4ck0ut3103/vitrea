-- Physical light guides. One ground node per tile, one elevated span per
-- air tile. End fittings are visuals on the last guide, never extra items.
local N={}
local F=require("scripts.world.fissures")
local pump=require("scripts.optics.converter-power")
local display=require("scripts.optics.converter-display")
local paint=require("scripts.paint")
local switch=require("scripts.optics.switch-ports")
local planner=require("scripts.optics.light-planner")
local grades=require("shared.fibre-grades")
local grid=require("scripts.optics.light-grid")
local budget=require("scripts.optics.light-budget")
local hardware=require("scripts.optics.fibre-hardware")
local SW=switch.name
local REACTOR="vitrea-spectrum-reactor"
local BOILER="vitrea-light-boiler"
local XFORM,AMP="vitrea-wavelength-converter","vitrea-amplifying-splitter"
local G,B="vitrea-light-guide","vitrea-light-bridge"
local C,W,S="vitrea-light-collector","vitrea-glassworks","vitrea-beam-splitter"
N.names={G,B,C,W,S,XFORM,AMP,REACTOR,BOILER,SW}
local bridges={}
for _,row in ipairs(grades.list) do
  bridges[#bridges+1]=row.bridge
  if row.guide~=G then
    N.names[#N.names+1]=row.guide
    N.names[#N.names+1]=row.bridge
  end
end
N.member={}
for _,name in ipairs(N.names) do N.member[name]=true end
local direction,shift,key=grid.direction,grid.shift,grid.key
local bits={[0]=1,2,4,8}
local function opposite(d) return (d+2)%4 end
local function clear(list)
  for _,o in ipairs(list) do if o.valid then o.destroy() end end
end
local function sprite(list,e,name,at,layer,color,x,y)
  list[#list+1]=rendering.draw_sprite{sprite="vitrea-"..name,surface=e.surface,
    target=at,render_layer=layer,tint=color,x_scale=x,y_scale=y}
  return list[#list]
end
function N.new()
  return {members={},nodes={},watch={},art={},dirty=true}
end
function N.clear(net) clear(net.art) end
function N.queue(net,e,remove)
  if N.member[e.name] then
    if remove then net.members[e.unit_number]=nil else net.members[e.unit_number]=e end
    net.dirty=true
  elseif not net.dirty and next(net.watch) then
    local box=e.bounding_box
    for x=math.floor(box.left_top.x),math.floor(box.right_bottom.x) do
      for y=math.floor(box.left_top.y),math.floor(box.right_bottom.y) do
        if net.watch[x*grid.stride+y] then net.dirty=true return end
      end
    end
  end
end

-- Placing a second pole in the same direction with the cursor completes
-- the facing pair. Preserve explicit rotations on ghosts and blueprints.
function N.snap(e)
  if grades.kind(e.name)~=B then return end
  local d=direction(e)
  for dist=1,budget.max_span do
    local other=e.surface.find_entities_filtered{
      name=bridges,position=shift(e.position,d,-dist),limit=1}[1]
    if other then
      if dist>=budget.min_span and other.force==e.force and direction(other)==d then
        e.direction=opposite(d)*4
      end
      return
    end
  end
end

local function obstructed(net,surface,p)
  net.watch[key(p)]=true
  return grid.blocked(surface,p,false)
end

local function neighbor(net,p,d,f)
  local node=net.nodes[key(shift(p,d,1))]
  if not node or not node.e.valid or node.e.force~=f then return end
  if node.port and node.dir~=opposite(d) then return end
  if node.kind==B and node.dir~=d then return end
  return node
end

local function guide(net,n)
  local e=n.e
  local mask,floor_mask,ways=0,0,{}
  local sockets,primary,feed,raised
  for d=0,3 do
    local endpiece=neighbor(net,e.position,d,e.force)
    if endpiece then
      ways[#ways+1]=d
      mask=mask+bits[d]
      local flush=endpiece.kind==SW or endpiece.kind==AMP
      if endpiece.port then
        n.docks=n.docks or {}
        n.outputs=n.outputs or {}
        n.outputs[d]=endpiece.kind==C or ((flush or endpiece.kind==XFORM) and not endpiece.input)
        n.docks[d]=flush and "flat" or endpiece.kind==C and "collector" or "shop"
      end
      if endpiece.port and not flush then
        -- The guide ends underneath the lift. The port is above ground,
        -- so it contributes to pathfinding but never to the inlaid rail.
        sockets=sockets or {}
        sockets[d]=endpiece.e
        if not primary or (n.outputs[primary] and not n.outputs[d]) then primary=d end
        -- Every lateral coupling sits on the floor axis. If a perpendicular
        -- north/south spigot shares its tile, retain the raised head too.
        if d%2==0 then raised=raised or d end
      else
        -- Flat ports reserve this tile for the connection but use the
        -- regular rail and its wavelength glow all the way to the seam.
        feed=d
        floor_mask=floor_mask+bits[d]
      end
      if endpiece.kind==S then
        local side=opposite(d)
        sprite(net.art,endpiece.e,"light-dock-splitter-"..side,endpiece.e,
          side==0 and "object-under" or "higher-object-above")
      end
    end
  end
  n.ways,n.mask,n.floor_mask=ways,mask,floor_mask
  local picture=floor_mask+1
  if n.docks then
    n.flush=not primary
    n.busy=obstructed(net,e.surface,e.position)
    if primary and not n.busy then
      -- One bearing and one direction mark, even for a single guide
      -- between two appliances. Only the extra spigot is duplicated.
      -- When two machines share a north/south guide the upper appliance
      -- hides a north-facing secondary spigot behind its footprint.
      -- Always render the north-facing sleeve with the main casting and
      -- attach the south-facing sleeve in front. The outlet arrow reverses.
      local r=raised or primary
      local body,index="light-riser",r
      if r%2==1 then
        -- Keep the actual inlaid guide, including bends and live colour,
        -- under the short transverse coupling. It rises at the tile centre.
        body="glass-riser"
        if floor_mask==0 then picture=17 end
      elseif feed and #ways==2 then
        -- Four possible appliance faces, each with a left, straight or
        -- right ground entry. All three are modelled from the tile seam.
        index=3*r+(feed-r)%4-1
        n.elbow=index
        body,picture="guide-elbow",17
      elseif floor_mask==0 then
        picture=17
      end
      sprite(net.art,e,body.."-shadow-"..index,e,"ground-patch-higher",{0,0,0,.46})
      sprite(net.art,e,hardware.terminal(e.name,body,n.outputs[r],index),e,"object")
      local mask_layer=sprite(net.art,e,body.."-mask-"..index,e,"higher-object-under",e.force.color)
      paint.socket(sockets[r],opposite(r),mask_layer)
      for d=0,3 do
        if sockets[d] then
          local low=d%2==1
          local dock=(low or sockets[d].name==W) and "glass" or "collector"
          if d~=r and not low then
            sprite(net.art,e,"light-riser-link-shadow-"..d,e,"ground-patch-higher",{0,0,0,.46})
            sprite(net.art,e,"light-riser-link-"..d,e,d==0 and "object-under" or "higher-object-under")
          end
          sprite(net.art,e,"light-dock-"..dock.."-"..d,e,"higher-object-above")
        end
      end
    end
  end
  if e.graphics_variation~=picture then e.graphics_variation=picture end
end

-- Pair the hardware independently of its current signal. A converter can
-- change the usable distance without rebuilding either tower. The planner
-- supplies an overlay and must never register a watch in the live network.
function N.pair(n,nodes,overlay,watch)
  local e,d=n.e,n.dir
  -- Recognise a tower one tile past the global limit for the same
  -- distance warning as every other colour. Never reserve that airspace.
  for k=1,budget.max_span+1 do
    local p=shift(e.position,d,k)
    local i=key(p)
    local other=overlay and overlay[i] or nodes[i]
    if other and other.kind==B then
      if other.e.valid and k>=budget.min_span and other.e.force==e.force and other.dir==opposite(d) then
        n.mate,n.gap=other.e,k
        if k>budget.max_span then n.reason="bridge-range" end
      else n.reason="pair" end
      return
    end
    if k>budget.max_span then break end
    if watch then watch[i]=true end
    local blocked,pending,blocker=grid.span_blocked(e.surface,p,other,overlay~=nil)
    if blocked then
      n.reason,n.stop="obstruction",p
      if watch then n.blocker=blocker end
      return
    end
    if watch and pending then planner.remember(pending) end
  end
  n.reason="pair"
end

-- The optical axis is 96 px above the foot in the 64 px/tile render.
-- The glass sits 12 px from the centre toward the other tower.
-- On the north-facing head the lid hides the last 10 px of the beam.
local function span(list,n,hue)
  local e=n.e
  local vertical=n.dir%2==0
  local axis=vertical and 2 or 1
  local first=n.dir==axis and e or n.mate
  local inset=12/64
  local covered=vertical and 10/64 or 0
  local a=shift(first.position,axis,inset)
  a.y=a.y-1.5
  local length=n.gap-2*inset-covered
  local b=shift(a,axis,length)
  local mid=shift(a,axis,length*.5)
  local sx,sy=vertical and 1 or length,vertical and length or 1
  local suffix=vertical and "v" or "h"
  sprite(list,e,"bridge-beam-"..suffix,mid,"light-effect",hue,sx,sy)
  sprite(list,e,"bridge-core-"..suffix,mid,"light-effect",nil,sx,sy)
  sprite(list,e,"bridge-lens",a,"light-effect",hue,vertical and 1 or .82,1)
  sprite(list,e,"bridge-lens",b,"light-effect",hue,.82,vertical and .65 or 1)
end

function N.rebuild(net)
  clear(net.art)
  net.nodes,net.art,net.watch={},{},{}
  local guides,bridges={},{}
  for id,e in pairs(net.members) do
    if not e.valid then net.members[id]=nil
    else
      local kind,p=grades.kind(e.name),e.position
      if kind==SW then
        local ports=switch.ports(e)
        for _,id in ipairs{"input","a","b"} do
          local q=ports[id]
          net.nodes[key(q)]={e=e,kind=kind,port=true,dir=q.dir,input=id=="input"}
        end
      elseif kind==REACTOR or kind==BOILER then
        local d=(direction(e)+1)%4
        for _,side in ipairs{d,opposite(d)} do
          net.nodes[key(shift(p,side,kind==REACTOR and 3 or 2))]={e=e,kind=kind,port=true,dir=side,input=true}
        end
      elseif kind==AMP then
        local d=direction(e)
        for i=1,3 do
          local side=(d+i)%4
          net.nodes[key(shift(p,side,1))]={e=e,kind=kind,port=true,dir=side,input=i==2}
        end
      elseif kind==XFORM then
        local d=direction(e)
        for _,side in ipairs{d,opposite(d)} do
          net.nodes[key(shift(p,side,2))]={e=e,kind=kind,port=true,dir=side,input=side~=d}
        end
      elseif kind==W or kind==C then
        for d=0,3 do
          if kind==W or d==direction(e) then
            local q=shift(p,d,kind==W and 2 or 1)
            net.nodes[key(q)]={e=e,kind=kind,port=true,dir=d}
          end
        end
      else
        local n={e=e,kind=kind,dir=direction(e)}
        net.nodes[key(p)]=n
        if kind==G then guides[#guides+1]=n end
        if kind==B then bridges[#bridges+1]=n end
      end
    end
  end
  for _,n in ipairs(guides) do guide(net,n) end
  local air={}
  for _,n in ipairs(bridges) do
    N.pair(n,net.nodes,nil,net.watch)
    if n.mate and not n.reason and n.e.unit_number<n.mate.unit_number then
      for step=1,n.gap-1 do
        local k=key(shift(n.e.position,n.dir,step))
        if air[k] then
          n.reason="crossing"
          air[k].reason="crossing"
        else air[k]=n end
      end
    end
  end
  for _,n in ipairs(bridges) do
    if n.mate then
      local other=net.nodes[key(n.mate.position)]
      n.reason=n.reason or other.reason
      -- A facing pair can be aligned before its exit guide is built.
      -- Only draw a laser when the incoming path has a guide at both ends.
      local outlet=neighbor(net,n.mate.position,n.dir,n.e.force)
      n.coupled=outlet and outlet.kind==G
    end
  end
  net.bridges=bridges
  net.dirty=false
end

-- A solve can change the wavelength without changing the map. Show the
-- same local measurement at both heads, including on an unsuccessful hop.
local function bridge_status(net,owners)
  local diode=defines.entity_status_diode
  for _,n in ipairs(net.bridges or {}) do
    if not n.e.valid or (n.mate and not n.mate.valid) then return end
    local leg=owners[n.e.unit_number] or (n.mate and owners[n.mate.unit_number])
    local nm=leg and leg.band.nm
    local reason=n.reason
    if leg and leg.conflict then reason="crossing"
    elseif leg and leg.bridge and (leg.bridge==n or leg.bridge.mate==n.e) then reason=leg.reason end
    if n.shown_nm~=(nm or 0) or n.shown_reason~=reason then
      n.shown_nm,n.shown_reason=nm or 0,reason
      local text
      if reason=="bridge-range" and nm then text=budget.span_error(nm,n.gap)
      elseif reason then text={"vitrea-optics."..reason}
      elseif nm then text={"vitrea-optics.span-live",nm,n.gap,budget.span[nm]}
      else text={"vitrea-optics.link",n.gap} end
      n.e.custom_status={diode=reason and diode.red or diode.green,label=text}
    end
  end
end

-- Each path is one optical leg up to a splitter, an input socket or an
-- error. After a fork each child inherits distance and the source identity.
local function trace(net,c,owners,preview)
  local source=c.entity
  local function walk(p,d,dist,bends,parts,split,visited,band,converted,amplified,needs_guide,cost,step)
    local leg={tiles={},p=p,band=band,needs_guide=needs_guide}
    -- Only sources and active restoration start a fresh measurement. Shell
    -- tiles inside a machine use the fibre fitted to the adjoining port.
    -- Until its first guide exists, show the base estimate to the planner.
    local pending=cost==nil
    step=step or grades.unit
    cost=cost or dist*step
    local maximum=band.range*grades.unit
    local function stop(reason,point)
      leg.reason,leg.p=reason,point or leg.p
      leg.direction,leg.dist,leg.bends,leg.split=d,dist,bends,split
      leg.cost,leg.step,leg.purity,leg.pending=cost,step,grades.purity(step),pending
      return leg
    end
    -- If a guide exhausts the budget exactly, inspect the next tile before
    -- stopping. A red range marker belongs on the first *unreachable* tile.
    while cost<=maximum do
      local n=neighbor(net,p,d,source.force)
      if not n then return stop(cost==maximum and "range" or "open") end
      if n.kind==SW and cost+step>maximum then
        dist,cost=dist+1,cost+step
        return stop("range",shift(p,d,1))
      end
      if (dist==1 or leg.needs_guide) and n.kind~=G then return stop("socket") end
      local e=n.e
      if n.port then leg.machine,leg.mate=e,n end
      if n.kind==SW then
        if not leg.last_guide then return stop("socket") end
        if not n.input then return stop("backward") end
        local id=e.unit_number
        if visited[id] then return stop("loop") end
        visited[id]=true
        if owners[id] then
          owners[id].conflict,leg.conflict=true,true
          return stop("crossing")
        end
        owners[id]=leg
        local ports=preview and preview.ports and preview.ports(e) or switch.ports(e)
        local selected
        if preview then selected=preview.switch(e) else selected=switch.selected(e) end
        dist,cost=dist+1,cost+step
        if selected~="a" and selected~="b" then return stop("switch-power") end
        local output=ports[selected]
        -- A travels straight. B crosses one more internal tile and turns
        -- once. Neither path resets attenuation, bends or the split budget.
        local inside=selected=="b" and 2 or 1
        dist,cost=dist+inside,cost+inside*step
        if selected=="b" then bends=bends+1 end
        if cost>maximum then
          -- Both routes pass the straight socket before B turns sideways.
          -- Use the real port geometry, including the mirrored side.
          local missed=(inside==2 and cost-step>maximum) and ports.a or output
          return stop("range",{x=missed.x,y=missed.y})
        end
        parts[#parts+1]=e
        leg.branch=selected
        d=output.dir
        local exit={x=output.x,y=output.y}
        leg.children={walk(exit,d,dist,bends,parts,split,visited,band,converted,amplified,true,cost,step)}
        return stop(nil,exit)
      end
      if n.kind==W or n.kind==XFORM or n.kind==AMP or n.kind==REACTOR or n.kind==BOILER then
        if not leg.last_guide then return stop("socket") end
        local inside=n.kind==AMP and 2 or n.kind==REACTOR and 4 or 3
        dist,cost=dist+inside,cost+inside*step
        if cost>maximum then
          local beyond=inside-math.floor((cost-maximum-1)/step)
          return stop("range",shift(p,d,beyond))
        end
        local power=budget.power(band,cost,bends,split)
        leg.power,leg.len=power,dist
        if n.kind==REACTOR then
          -- Natural routes cannot multiply output by branching or refreshing a beam.
          if split or converted or amplified then return stop("direct") end
          -- Keep a weak physical connection visible to the reactor meter.
          -- read_inputs gates electrical generation at the same 30% limit.
        end
        if power<.30 and (n.kind==W or n.kind==BOILER) then return stop("weak") end
        if n.kind==XFORM or n.kind==AMP then
          if not n.input then return stop("backward") end
          if n.kind==AMP and amplified then return stop("amplified") end
          if n.kind==XFORM and converted then return stop("cascade") end
          local machine
          if preview then machine=preview.power(e,band,power)
          else machine=storage.vitrea_converters[e.unit_number] end
          if not machine then return stop("unpowered") end
          if not preview then
            machine.seen=true
            pump.set(machine,band.nm,power)
          end
          if machine.disabled then return stop("converter-off") end
          if not machine.powered then return stop("unpowered") end
          parts[#parts+1]=e
          -- Restart optical losses, retaining the source and ownership of
          -- the route. An upstream splitter still consumes the single fork.
          local next_band=F.bands[machine.nm]
          if n.kind==AMP then
            local left,right=(d+3)%4,(d+1)%4
            local other,seen={},{}
            for i,v in ipairs(parts) do other[i]=v end
            for k in pairs(visited) do seen[k]=true end
            -- Each exit starts at its own 100% reference. The two paths
            -- remain independent but carry the original collector ID.
            leg.children={
              walk(shift(e.position,left,1),left,1,0,parts,split and "spent",visited,next_band,converted,true),
              walk(shift(e.position,right,1),right,1,0,other,split and "spent",seen,next_band,converted,true)}
          else
            -- The converter shell is two tiles deep. It still needs a
            -- guide at the output, including before a passive splitter.
            leg.children={walk(shift(e.position,d,2),d,2,0,parts,split and "spent",visited,next_band,true,amplified,true)}
          end
          return stop()
        end
        leg.hit={id=source.unit_number,machine=e,dir=d,power=power,parts=parts,
          nm=band.nm,bonus=band.bonus,length=dist,cost=cost,step=step,purity=grades.purity(step)}
        return stop()
      end
      if n.kind==C then return stop("crossing") end
      -- A guide pays its own tile. A bridge pays both heads and all the
      -- space in between at the lower grade, regardless of traversal order.
      -- Passive splitters and switches continue in the incoming material.
      if n.kind==G then
        step=grades.step(grades.name(e))
      elseif n.kind==B then
        if n.mate and not n.mate.valid then return stop("pair") end
        step=grades.step(grades.name(e))
        if n.mate then step=math.max(step,grades.step(grades.name(n.mate))) end
      end
      if pending then cost,pending=dist*step,false end
      dist,cost=dist+1,cost+step
      if cost>maximum then return stop("range",e.position) end
      p=e.position
      leg.p=p
      local id=e.unit_number
      if visited[id] then return stop("loop") end
      visited[id]=true
      if n.kind==G and #n.ways>2 then return stop("junction") end
      if owners[id] and owners[id]~=leg then
        owners[id].conflict=true
        leg.conflict=true
        return stop("crossing")
      end
      owners[id]=leg
      if n.kind==G then
        if n.busy then return stop("socket") end
        leg.tiles[#leg.tiles+1]=n
        leg.last_guide,leg.needs_guide=true,false
        local from=opposite(d)
        if #n.ways<2 then return stop("open") end
        local out=n.ways[1]==from and n.ways[2] or n.ways[1]
        if d~=out then bends=bends+1 end
        d=out
      elseif n.kind==B then
        if not leg.last_guide then return stop("socket") end
        leg.bridge=n
        if n.reason then
          leg.obstruction=n.stop
          return stop(n.reason)
        end
        if n.gap>budget.span[band.nm] then return stop("bridge-range") end
        if cost+n.gap*step>maximum then
          local beyond=math.floor((maximum-cost)/step)+1
          dist,cost=dist+beyond,cost+beyond*step
          return stop("range",shift(p,d,beyond))
        end
        local far=n.mate
        if visited[far.unit_number] then return stop("loop") end
        visited[far.unit_number]=true
        owners[far.unit_number]=leg
        leg.bridge=nil
        leg.tiles[#leg.tiles+1]=n
        parts[#parts+1]=e
        parts[#parts+1]=far
        p=far.position
        leg.p=p
        dist,cost=dist+n.gap,cost+n.gap*step
        leg.last_guide,leg.needs_guide=false,true
      elseif n.kind==S then
        if split then return stop("split") end
        if cost>=maximum then return stop("range") end
        leg.splitter=e.unit_number
        parts[#parts+1]=e
        local next_parts,seen={},{}
        for i,v in ipairs(parts) do next_parts[i]=v end
        for k in pairs(visited) do seen[k]=true end
        local turn=(1+2*n.dir-d)%4
        leg.children={walk(p,d,dist,bends,parts,true,visited,band,converted,amplified,nil,cost,step),
                      walk(p,turn,dist,bends,next_parts,true,seen,band,converted,amplified,nil,cost,step)}
        return stop()
      end
    end
    return stop("range")
  end
  return walk(shift(source.position,c.direction,1),c.direction,1,0,{},false,{},c.band,false)
end

-- A break further down the route leaves the first guide lit. An empty
-- socket, exhausted range or a conflicting leg cannot carry the beam.
local function carries(leg)
  return not leg.conflict and leg.tiles[1]~=nil
end
local function present(c,root)
  local e=c.entity
  local minimum=1
  c.valid,c.blocked,c.hits,c.reasons=0,0,{},{}
  clear(c.graphics or {})
  c.graphics={}
  local function add(o) c.graphics[#c.graphics+1]=o end
  local function visit(s)
    local hue=s.band.hue
    local reason=s.conflict and "crossing" or s.reason
    if not s.conflict then
      for _,tile in ipairs(s.tiles) do
        if tile.kind==G then
          if tile.elbow then
            sprite(c.graphics,e,"guide-elbow-glow-"..tile.elbow,
              {entity=tile.e,offset={0,1/64}},"object",hue)
          elseif tile.floor_mask~=0 then
            -- A flush socket exposes the live fibre under the casting's
            -- shadow. A shared, raised terminal still covers its own feed.
            local layer=tile.flush and "object-under" or "floor"
            sprite(c.graphics,e,"guide-glow-"..tile.floor_mask,tile.e,layer,hue)
          end
        elseif tile.kind==B and tile.coupled then
          span(c.graphics,tile,hue)
        end
      end
    end
    if s.branch and not reason then
      local r=storage.vitrea_switches[s.machine.unit_number]
      if r then
        r.incoming=s.band.nm
        r.forwarding=carries(s.children[1])
      end
    end
    if s.children and not reason then
      if s.machine and s.machine.name==AMP then
        local m=storage.vitrea_converters[s.machine.unit_number]
        local left,right=carries(s.children[1]),carries(s.children[2])
        m.outlets=left and (right and "active" or "left") or (right and "right" or "input")
      elseif s.machine and s.machine.name==XFORM then
        local child=s.children[1]
        if child.reason=="socket" and child.pending then
          storage.vitrea_converters[s.machine.unit_number].socket=true
        end
      end
      for _,child in ipairs(s.children) do visit(child) end
      return
    end
    if s.power then minimum=math.min(minimum,s.power) end
    if reason then
      c.blocked=c.blocked+1
      c.reasons[reason]=true
    else
      c.valid=c.valid+1
      c.hits[#c.hits+1]=s.hit
    end
    local text=reason and {"vitrea-optics."..reason} or
      {"vitrea-optics.signal",s.len,math.floor(1000*s.power)/10,s.band.nm,F.signed(s.band.bonus)}
    s.label=rendering.draw_text{surface=e.surface,forces={e.force},target={s.p.x,s.p.y-.91},
      text=text,color=reason and {1,.37,.16,1} or hue,scale=.78,alignment="center",only_in_alt_mode=true}
    add(s.label)
  end
  visit(root)
  c.margin=minimum<1 and math.floor(100*minimum-30) or 0
end

function N.solve(net,sources)
  local owners,paths={},{}
  for id,e in pairs(net.members) do
    if e.valid and e.name==SW then
      local r=storage.vitrea_switches and storage.vitrea_switches[id]
      if r then r.incoming,r.forwarding=nil,false end
    end
    if e.valid and (e.name==XFORM or e.name==AMP) then
      local m=storage.vitrea_converters[id]
      if m then m.seen,m.outlets,m.socket=false,nil,nil end
    end
  end
  for i,c in ipairs(sources) do paths[i]=trace(net,c,owners) end
  bridge_status(net,owners)
  for i,c in ipairs(sources) do
    present(c,paths[i])
    planner.update(c,paths[i])
  end
  for id,e in pairs(net.members) do
    if e.valid and e.name==SW then
      local r=storage.vitrea_switches[id]
      if r then switch.draw(r) end
    end
    if e.valid and (e.name==XFORM or e.name==AMP) then
      local m=storage.vitrea_converters[id]
      if m then
        if not m.seen then pump.set(m,nil) end
        display.update(m)
      end
    end
  end
end
N.trace=trace
planner.bind(N,switch)
return N
