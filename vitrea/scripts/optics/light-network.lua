-- Physical light guides. One ground node per tile, one elevated span per
-- air tile. End fittings are visuals on the last guide, never extra items.
local N={}
local bands=require("shared.config.wavelengths").bands
local pump=require("scripts.optics.converter-power")
local display=require("scripts.optics.converter-display")
local paint=require("scripts.paint")
local switch=require("scripts.optics.switch-ports")
local planner=require("scripts.optics.light-planner")
local grades=require("shared.fibre-grades")
local grid=require("scripts.optics.light-grid")
local budget=require("scripts.optics.light-budget")
local spectral=require("shared.spectral")
local hardware=require("scripts.optics.fibre-hardware")
local SW=switch.name
local REACTOR="vitrea-spectrum-reactor"
local BOILER="vitrea-light-boiler"
local PRESS="vitrea-diamond-press"
local XFORM,AMP="vitrea-wavelength-converter","vitrea-amplifying-splitter"
local G,B="vitrea-light-guide","vitrea-light-bridge"
local C,W,S="vitrea-light-collector","vitrea-glassworks","vitrea-beam-splitter"
N.names={G,B,C,W,S,XFORM,AMP,REACTOR,BOILER,PRESS,SW}
local bridges={}
for _,row in ipairs(grades.list) do
  bridges[#bridges+1]=row.bridge
  if row.guide~=G then
    N.names[#N.names+1]=row.guide
    N.names[#N.names+1]=row.bridge
    N.names[#N.names+1]=row.splitter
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

local function splitter_dock(net,e,side)
  sprite(net.art,e,"light-dock-splitter-"..side,e,side==0 and "object-under" or "higher-object-above")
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
        splitter_dock(net,endpiece.e,opposite(d))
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
      -- A collector south of the guide hides the bottom of the casting,
      -- including its player-coloured enamel and any shared sleeve.
      local rear_collector=sockets[2] and sockets[2].name==C
      local mask_layer=sprite(net.art,e,body.."-mask-"..index,e,
        rear_collector and "object" or "higher-object-under",e.force.color)
      paint.socket(sockets[r],opposite(r),mask_layer)
      for d=0,3 do
        if sockets[d] then
          local low=d%2==1
          local dock=(low or sockets[d].name==W or sockets[d].name==PRESS) and "glass" or "collector"
          if d~=r and not low then
            sprite(net.art,e,"light-riser-link-shadow-"..d,e,"ground-patch-higher",{0,0,0,.46})
            if rear_collector then
              sprite(net.art,e,"collector-rear-link",{entity=e,offset={0,1/64}},"object")
            else
              sprite(net.art,e,"light-riser-link-"..d,e,d==0 and "object-under" or "higher-object-under")
            end
          end
          sprite(net.art,e,"light-dock-"..dock.."-"..d,e,"higher-object-above")
        end
      end
    end
  end
  if e.graphics_variation~=picture then e.graphics_variation=picture end
end

-- The first obstruction is already final. Record its cause for the planner
-- without claiming the blocked span or pairing the towers for the solver.
local function describe_stop(n,nodes,overlay,index,other,blocker,distance)
  local function at(i) return overlay and overlay[i] or nodes[i] end
  if other and other.kind==G and other.docks then
    for _,side in ipairs(other.ways) do
      local port=at(index+grid.steps[side])
      if port and port.port and port.e.valid then
        n.stop_name=grades.name(port.e)
        n.stop_kind=(port.kind==SW or port.kind==AMP) and "flat" or "socket"
        break
      end
    end
  end
  if not n.stop_kind then
    local object=blocker or (other and other.kind~=G and other.e)
    if object and object.valid then n.stop_kind,n.stop_name="entity",grades.name(object)
    else n.stop_kind="terrain" end
  end
  -- The far tower can display the same problem when hovered. It is not
  -- a mate and must never conduct, reserve airspace or light up.
  for k=distance+1,budget.max_span do
    index=index+grid.steps[n.dir]
    local far=at(index)
    if far and far.kind==B then
      if far.e.valid and far.e.force==n.e.force and far.dir==opposite(n.dir) then
        n.stop_far=far.e.unit_number
      end
      break
    end
  end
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
      describe_stop(n,nodes,overlay,i,other,blocker,k)
      if watch then n.blocker=blocker end
      -- A ghost-only span has no live watch. Track its first obstruction
      -- so cancelling a wall ghost can clear the cached prediction too.
      if blocker and ((overlay and blocker.type=="entity-ghost") or
          (watch and blocker.to_be_deconstructed())) then
        planner.remember(blocker,true)
      end
      return
    end
    if watch and pending then planner.remember(pending) end
  end
  n.reason="pair"
end

local function tower_window(list,e,d,hue)
  local grade=grades.by_name[e.name]
  sprite(list,e,"coupling-bridge-"..grade.purity.."-"..d,
    {entity=e,offset={0,1/64}},"object",hue)
end

-- The optical axis is 96 px above the foot in the 64 px/tile render.
-- The glass sits 12 px from the centre toward the other tower.
-- On the north-facing head the lid hides the last 10 px of the beam.
local function span(list,n,hue)
  local e=n.e
  tower_window(list,e,n.dir,hue)
  tower_window(list,n.mate,opposite(n.dir),hue)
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
  local guides,bridges,splitters={},{},{}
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
      elseif kind==REACTOR or kind==BOILER or kind==PRESS then
        local d=(direction(e)+1)%4
        for _,side in ipairs{d,opposite(d)} do
          net.nodes[key(shift(p,side,kind==REACTOR and 3 or 2))]={e=e,kind=kind,port=true,dir=side,input=true}
        end
      elseif kind==AMP then
        for side=0,3 do
          net.nodes[key(shift(p,side,1))]={e=e,kind=kind,port=true,dir=side}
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
        if kind==S then splitters[#splitters+1]=e end
      end
    end
  end
  for _,n in ipairs(guides) do guide(net,n) end
  -- Adjacent splitters have no guide tile to install their sleeves.
  for _,e in ipairs(splitters) do
    for d=0,3 do
      local next_node=neighbor(net,e.position,d,e.force)
      if next_node and next_node.kind==S then splitter_dock(net,e,d) end
    end
  end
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

-- The incident ray fixes the inlet. Only physical connections affect the
-- share or the electrical load. Keep the remaining faces for the ruler.
local turns={0,3,1}
local function outlets(net,leg,e,d,amp)
  local p,force=e.position,e.force
  local connected,spare={},{}
  local mask=0
  for _,turn in ipairs(turns) do
    local side=(d+turn)%4
    local node=neighbor(net,amp and shift(p,side,1) or p,side,force)
    -- A guide itself satisfies the last-guide requirement of a socket
    -- or bridge. A splitter needs a guide before either of these.
    if node and (leg.guide_fork or node.kind==G or not amp and node.kind==S) then
      connected[#connected+1]=side
      mask=mask+bits[side]
    else
      spare[#spare+1]=side
    end
  end
  leg.input_side,leg.output_count,leg.output_mask=opposite(d),#connected,mask
  leg.outputs={connected[1] or false,connected[2] or false,connected[3] or false}
  for _,side in ipairs(spare) do connected[#connected+1]=side end
  return connected
end

-- A splitter has one inlet. If two independent feeds reach it, neither
-- gets to claim its side branches by being traced first. A collision
-- between branches of the same tree only stops the colliding branches.
local function conflict(a,b)
  if a.source~=b.source then
    a.conflict,b.conflict=true,true
    local first,second=a.feed or a,b.feed or b
    first.conflict,second.conflict=true,true
    return
  end
  -- Follow both arms to their last shared fork. A depth-first walk can
  -- already have reached a second splitter through the opposite arm.
  -- Its receivers must go dark, but siblings at the first fork stay lit.
  while a~=b do
    if a.depth>=b.depth then a.conflict=true a=a.parent
    else b.conflict=true b=b.parent end
  end
end

-- Each path is one optical leg up to a splitter, an input socket or an
-- error. After a fork each child inherits distance and the source identity.
local function trace(net,c,owners,preview,waiting)
  local source=c.entity
  local single=not waiting
  waiting=waiting or {}
  local walk,overlap
  local function fork(leg,sides,p,dist,bends,parts,split,band,converted,amplified,cost,step,feed,grade)
    local count=leg.output_count
    local retained,prospective=false,false
    if grade then
      local share=leg.guide_fork and grades.guide_share or grades.split_share
      leg.split_share,leg.split_purity=share(grade.purity,count),grade.purity
      retained=(split or 1)*leg.split_share
      if count<3 then prospective=(split or 1)*share(grade.purity,count+1) end
    end
    leg.children={}
    for i,side in ipairs(sides) do
      -- Only connected branches can append devices to a route.
      local path=parts
      if i<count then
        path={}
        for j,v in ipairs(parts) do path[j]=v end
      end
      local origin=grade and p or shift(p,side,1)
      local child=walk(origin,side,dist,bends,path,i>count and prospective or retained,
        band,converted,amplified,i>count,cost,step,feed,leg)
      if i>count then child.vacant=true end
      leg.children[i]=child
    end
  end
  walk=function(p,d,dist,bends,parts,split,band,converted,amplified,needs_guide,cost,step,feed,parent)
    local leg={tiles={},p=p,band=band,entry=d,needs_guide=needs_guide,feed=feed,
      last_guide=parent and parent.guide_fork and not needs_guide,
      source=source,parent=parent,depth=parent and parent.depth+1 or 0}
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
    -- Each visited tile already has an owner. Check ancestry only on
    -- contact, instead of copying every upstream tile at every junction.
    local function ancestor(owner)
      if owner.source~=source then return false end
      local path=leg
      while path.depth>owner.depth do path=path.parent end
      return path==owner
    end
    local function claim(id)
      local owner=owners[id]
      if not owner then owners[id]=leg return end
      if owner.source~=source then
        -- Even a contested beam may reach another source further along
        -- the same passive line. Trace its full reach in either order.
        -- Only disputed tiles need a separate owner for local loop checks.
        overlap=overlap or {}
        if not overlap[id] then
          overlap[id]=leg
          conflict(owner,leg)
          return
        end
        owner=overlap[id]
      end
      if owner==leg then return "loop" end
      conflict(owner,leg)
      return ancestor(owner) and "loop" or "crossing"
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
        local collision=claim(id)
        if collision then return stop(collision) end
        local ports=preview and preview.ports and preview.ports(e) or switch.ports(e)
        local selected
        if preview then selected=preview.switch(e) else selected=switch.selected(e) end
        dist,cost=dist+1,cost+step
        if selected~="a" and selected~="b" then return stop("switch-power") end
        local output=ports[selected]
        -- A travels straight. B crosses one more internal tile and turns
        -- once. Neither path resets attenuation or bends.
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
        leg.children={walk(exit,d,dist,bends,parts,split,band,converted,amplified,true,cost,step,nil,leg)}
        return stop(nil,exit)
      end
      if n.kind==W or n.kind==PRESS or n.kind==XFORM or n.kind==AMP or n.kind==REACTOR or n.kind==BOILER then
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
          -- The reactor checks the shared threshold for the pair.
        end
        if power<spectral.threshold and (n.kind==W or n.kind==PRESS or n.kind==BOILER) then return stop("weak") end
        if n.kind==XFORM or n.kind==AMP then
          local function start(sides)
            local machine
            if preview then machine=preview.power(e,band,power,leg.output_count)
            else machine=storage.vitrea_converters[e.unit_number] end
            if not machine then return stop("unpowered") end
            if not preview then
              leg.device=machine
              pump.set(machine,band.nm,power,leg.output_count)
            end
            if machine.disabled then return stop("converter-off") end
            if not machine.powered then return stop("unpowered") end
            parts[#parts+1]=e
            -- Restore each output separately. A downstream collision
            -- cannot turn a valid amplifier inlet into a second source.
            if sides then
              fork(leg,sides,e.position,1,0,parts,false,band,converted,true)
            else
              local output=bands[machine.nm]
              leg.children={walk(shift(e.position,d,2),d,2,0,parts,false,output,true,amplified,true,nil,nil,nil,leg)}
            end
            return stop()
          end
          if n.kind==AMP then
            local id=e.unit_number
            if amplified then
              local prior=owners[id]
              if not prior or not ancestor(prior) then return stop("amplified") end
              conflict(prior,leg)
              return stop("loop")
            end
            waiting[#waiting+1]={leg=leg,start=start,id=id,owners=owners,sides=outlets(net,leg,e,d,true)}
            return stop()
          end
          if not n.input then return stop("backward") end
          if converted then return stop("cascade") end
          local queue=waiting.converters or {}
          waiting.converters=queue
          queue[#queue+1]={leg=leg,start=start}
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
      local collision=claim(id)
      if collision then return stop(collision) end
      if n.kind==G then
        if n.busy then return stop("socket") end
        leg.tiles[#leg.tiles+1]=n
        leg.last_guide,leg.needs_guide=true,false
        local from=opposite(d)
        if #n.ways<2 then return stop("open") end
        if #n.ways>2 then
          -- Charge this guide exactly once, in its own material. A
          -- branched socket can feed a machine on the adjacent tile.
          leg.guide_fork,leg.splitter=true,id
          local sides=outlets(net,leg,e,d,false)
          local grade=grades.by_name[grades.name(e)]
          fork(leg,sides,p,dist,bends,parts,split,band,converted,amplified,cost,step,feed or leg,grade)
          return stop()
        end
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
        local far_contact=claim(far.unit_number)
        if far_contact then return stop(far_contact) end
        leg.bridge=nil
        leg.tiles[#leg.tiles+1]=n
        parts[#parts+1]=e
        parts[#parts+1]=far
        p=far.position
        leg.p=p
        dist,cost=dist+n.gap,cost+n.gap*step
        leg.last_guide,leg.needs_guide=false,true
      elseif n.kind==S then
        if cost>=maximum then return stop("range") end
        local sides=outlets(net,leg,e,d,false)
        leg.splitter=e.unit_number
        local grade=grades.by_name[grades.name(e)]
        parts[#parts+1]=e
        fork(leg,sides,p,dist,bends,parts,split,band,converted,amplified,cost,step,feed or leg,grade)
        return stop()
      end
    end
    return stop("range")
  end
  local root=walk(shift(source.position,c.direction,1),c.direction,1,0,{},false,c.band,false)
  if single then N.energize(waiting) end
  return root
end

local function connected(leg)
  while leg and not leg.conflict do leg=leg.parent end
  return not leg
end
-- A contested inlet must never create a fresh beam behind a converter.
-- Snapshot every valid feed in the stage before tracing its outputs.
local function convert(waiting)
  local queue=waiting.converters
  if not queue then return end
  waiting.converters=nil
  for _,job in ipairs(queue) do job.live=connected(job.leg) end
  for _,job in ipairs(queue) do if job.live then job.start() end end
end
-- Resolve passive conflicts first. An inlet cut off upstream must not
-- reserve an amplifier against a different, still connected collector.
function N.energize(waiting)
  convert(waiting)
  if not waiting[1] then return end
  local first={}
  for _,job in ipairs(waiting) do
    job.live=connected(job.leg)
  end
  for _,job in ipairs(waiting) do
    if job.live then
      local prior=first[job.id]
      if not prior then
        first[job.id]=job
      else
        -- Different sources only cancel the pump. Rejoining arms of the
        -- same source also form a loop back to their last shared fork,
        -- even when a third inlet was discovered before either arm.
        local a,b=prior.leg,job.leg
        a.conflict,b.conflict=true,true
        prior.feeds=prior.feeds or {[a.source.unit_number]=a}
        local sibling=prior.feeds[b.source.unit_number]
        if sibling then conflict(sibling,b)
        else prior.feeds[b.source.unit_number]=b end
      end
    end
  end
  -- Reserve all viable inlets before tracing any powered outlet. As a
  -- second amplifier is forbidden, this pass cannot queue another job.
  for _,job in ipairs(waiting) do
    job.live=job.live and connected(job.leg)
    if job.live then job.owners[job.id]=job.leg end
  end
  for _,job in ipairs(waiting) do
    if job.live then job.start(job.sides) end
  end
  -- The only other legal order is amplifier followed by converter.
  convert(waiting)
end

-- A break further down the route leaves the first guide lit. An empty
-- socket, exhausted range or a conflicting leg cannot carry the beam.
local function carries(leg)
  if leg.conflict or leg.vacant then return false end
  if leg.tiles[1] or leg.splitter then return true end
  -- The fork itself can serve as the terminal guide. Include the port
  -- when light reaches it even if the machine cannot use that signal.
  return leg.mate~=nil and leg.reason~="range" and leg.reason~="backward"
    and leg.reason~="crossing" and leg.reason~="socket" and leg.reason~="loop"
end
-- Both the planner and live rendering use the resolved branches. The
-- physical count still sets the load if a connected line is obstructed.
function N.active_mask(leg)
  local mask,count=0,0
  if not leg.conflict and not leg.reason and leg.children then
    for _,child in ipairs(leg.children) do
      if carries(child) then mask,count=mask+bits[child.entry],count+1 end
    end
  end
  return mask,count
end
local outlet_status={[0]="input","single","active","triple"}
-- The converter has a sight glass in its rear cap. The boiler's rear
-- window is hidden. Directions here point from the guide to the machine.
local function inner_window(c,machine,d,hue)
  local name
  if machine.name==BOILER and d~=2 then
    name=d~=0 and direction(machine)==2 and "boiler-reversed-" or "boiler-"
  elseif machine.name==XFORM then
    name="converter-"
  else return end
  sprite(c.graphics,machine,"coupling-"..name..d,
    {entity=machine,offset={0,2/64}},"object",hue)
end

-- Follow the hardware assembled in guide(). A single guide between two
-- machines has two independent sleeves, even when it has no floor rail.
local function splitter_glow(c,machine,side,hue)
  if side~=0 then
    sprite(c.graphics,machine,"coupling-splitter-"..side,
      {entity=machine,offset={0,1/64}},"higher-object-above",hue)
  end
end
local function coupling(c,n,machine,d,hue)
  if not n or n.kind~=G or n.busy then return end
  if grades.kind(machine.name)==S then return splitter_glow(c,machine,opposite(d),hue) end
  if not n.docks or not n.docks[d] or n.docks[d]=="flat" then return end
  inner_window(c,machine,d,hue)
  local at={entity=n.e,offset={0,1/64}}
  local layer="higher-object-above"
  local glass="collector-coupling-"
  if (machine.name==W or machine.name==PRESS) and d%2==0 then
    glass="coupling-glassworks-"
  elseif d==2 then
    -- The south sleeve sits behind the machine. On a shared guide a
    -- separate link carries it above the north-facing casting.
    local shared=n.docks[0] and n.docks[0]~="flat"
    layer=shared and machine.name~=C and "higher-object-under" or "object"
    at.offset[2]=2/64
  end
  sprite(c.graphics,n.e,glass..d,at,layer,hue)
  if d==0 then
    sprite(c.graphics,n.e,"collector-coupling-4",at,"object",hue)
  end
end
local function present(c,root,net)
  local e=c.entity
  local minimum=1
  c.valid,c.blocked,c.hits,c.reasons=0,0,{},{}
  clear(c.graphics or {})
  c.graphics={}
  -- The collector's own window stays lit even when the route is broken.
  if c.fissure then
    local first=net.nodes[key(shift(e.position,c.direction,2))]
    coupling(c,first,e,opposite(c.direction),c.band.hue)
  end
  local function visit(s,parent)
    if s.vacant then return end
    local hue=s.band.hue
    local reason=s.conflict and "crossing" or s.reason
    if not s.conflict then
      if s.device then
        local m=s.device
        m.seen=true
        if m.amplifier then
          m.input_side=s.input_side
          local mask,count=N.active_mask(s)
          m.output_mask,m.outlets=mask,not reason and outlet_status[count] or nil
        end
      end
      -- Each leg has its own wavelength. Reaching an input lights it even
      -- when the appliance has no power to start the next leg.
      if parent then
        coupling(c,s.tiles[1],parent,opposite(s.entry),hue)
      end
      local terminal=s.tiles[#s.tiles]
      if not terminal and s.parent and s.parent.guide_fork then
        terminal=s.parent.tiles[#s.parent.tiles]
      end
      if s.splitter and not s.guide_fork then
        local splitter=net.members[s.splitter]
        if #s.tiles==0 and parent and grades.kind(parent.name)==S then
          splitter_glow(c,parent,s.entry,hue)
          splitter_glow(c,splitter,opposite(s.entry),hue)
        else
          coupling(c,terminal,splitter,s.direction,hue)
        end
        -- The diagonal etched in the lid is cosmetic. Face the single
        -- reflected ray when there is one, only on the built machine.
        if s.outputs and s.output_count<3 then
          local a,b=s.outputs[1],s.outputs[2]
          local turn
          if a==s.direction then turn=b elseif not b then turn=a end
          if turn and (1+2*direction(splitter)-s.direction)%4~=turn then
            splitter.direction=(splitter.direction+4)%16
            paint.sync(splitter,false)
          end
        end
      elseif s.mate and s.mate.kind~=C and s.mate.input~=false then
        if terminal and (#s.tiles>0 or carries(s)) then
          coupling(c,terminal,s.machine,opposite(s.mate.dir),hue)
        end
      end
      for _,tile in ipairs(s.tiles) do
        if tile.kind==G then
          if tile.elbow then
            sprite(c.graphics,e,"guide-elbow-glow-"..tile.elbow,
              {entity=tile.e,offset={0,1/64}},"object",hue)
          elseif tile.floor_mask~=0 then
            -- A flush socket exposes the live fibre under the casting's
            -- shadow. A shared, raised terminal still covers its own feed.
            local layer=tile.flush and "object-under" or "floor"
            local mask=tile.floor_mask
            if s.guide_fork and tile==terminal then
              local active=N.active_mask(s)
              mask=bit32.band(mask,bits[s.input_side]+active)
            end
            if mask~=0 then sprite(c.graphics,e,"guide-glow-"..mask,tile.e,layer,hue) end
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
      if s.output_count==0 then
        -- One open end at the splitter, not three phantom consumers.
        c.blocked=c.blocked+1
        c.reasons.open=true
        return
      end
      if s.machine and s.machine.name==XFORM then
        local child=s.children[1]
        if child.reason=="socket" and child.pending then
          storage.vitrea_converters[s.machine.unit_number].socket=true
        end
      end
      local distributor=s.splitter and net.members[s.splitter] or s.machine
      for _,child in ipairs(s.children) do visit(child,distributor) end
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
  end
  visit(root)
  c.margin=minimum<1 and math.floor(100*minimum-spectral.percent) or 0
end

function N.solve(net,sources)
  local owners,paths,waiting={},{},{}
  for id,e in pairs(net.members) do
    if e.valid and e.name==SW then
      local r=storage.vitrea_switches and storage.vitrea_switches[id]
      if r then r.incoming,r.forwarding=nil,false end
    end
    if e.valid and (e.name==XFORM or e.name==AMP) then
      local m=storage.vitrea_converters[id]
      if m then
        m.seen,m.outlets,m.socket=false,nil,nil
        if m.amplifier then m.input_side,m.output_mask=nil,0 end
      end
    end
  end
  for i,c in ipairs(sources) do paths[i]=trace(net,c,owners,nil,waiting) end
  N.energize(waiting)
  bridge_status(net,owners)
  for i,c in ipairs(sources) do
    present(c,paths[i],net)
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
