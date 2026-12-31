-- Shared simulation controller. Factorio loads this file directly in each
-- tips/Factoriopedia sandbox. The regression fixture runs the same steps.
local M={}
local D=defines.direction
local ore,bit="vitrea-prismatic-crystal","vitrea-diamond-drill-bit"
local seed,sand="vitrea-seed-crystal","vitrea-quartz-sand"
local guide="vitrea-light-guide"
local function at(t,x,y)
  return {x=t.x+x+.5,y=t.y+y+.5}
end
local function build(t,id,x,y,direction,extra)
  local args=extra or {}
  args.name,args.position=id,at(t,x,y)
  args.force=args.force or "player"
  args.direction=direction or D.north
  args.raise_built=true
  args.create_build_effect_smoke=false
  local e=t.s.create_entity(args)
  -- Keep the diagrams free of overhead wires. Supply the actual electric
  -- buffers, including the hidden drives used by the optics and mill.
  local load=e
  if id=="vitrea-light-collector" then
    load=t.s.find_entity("vitrea-collector-load",args.position)
  elseif id=="vitrea-wavelength-converter" then
    load=t.s.find_entity("vitrea-converter-load",args.position)
  elseif id=="vitrea-amplifying-splitter" then
    load=t.s.find_entity("vitrea-amplifier-load",args.position)
  elseif id=="vitrea-crystal-excavator" then
    load=t.s.find_entity("vitrea-excavator-drive",args.position)
  end
  if load and load.electric_buffer_size then t.loads[#t.loads+1]=load end
  return e
end
local function patch(t,id,x,y,radius)
  local tiles={}
  for i=-radius,radius do
    for j=-radius,radius do
      if i*i+j*j<=radius*radius then
        tiles[#tiles+1]={name="vt-"..id,position={t.x+x+i,t.y+y+j}}
      end
    end
  end
  t.s.set_tiles(tiles)
end
local function icon(t,sprite,x,y)
  rendering.draw_sprite{sprite=sprite,target=at(t,x,y),surface=t.s,x_scale=.76,y_scale=.76,
    render_layer="light-effect"}
end
local function label(t,key,...)
  if not t.caption then return end
  t.caption.text={"vitrea-field."..key,...}
end
local function inserter(t,x,y,direction,filter)
  local e=build(t,"bulk-inserter",x,y,direction)
  if filter then
    e.use_filters=true
    e.set_filter(1,filter)
  end
  return e
end

local start,step={},{}
function start.washing(t)
  t.plant=build(t,"chemical-plant",0,0)
  game.forces.player.recipes["vitrea-sand-washing"].enabled=true
  t.plant.set_recipe("vitrea-sand-washing")
  t.input=build(t,"steel-chest",-3,0)
  inserter(t,-2,0,D.west)
  build(t,"pipe",-1,-2)
  t.outputs={}
  for _,row in ipairs{{-1,sand},{1,seed}} do
    local y,product=row[1],row[2]
    inserter(t,2,y,D.west,product)
    t.outputs[product]=build(t,"steel-chest",3,y)
    icon(t,"item/"..product,4.2,y-.12)
  end
  icon(t,"item/vitrea-prismatic-sand",-4.2,-.12)
  icon(t,"fluid/water",-1,-3)
end
function step.washing(t)
  local age=t.age%840
  if age==0 then
    for _,e in pairs(t.outputs) do e.clear_items_inside() end
    t.input.insert{name="vitrea-prismatic-sand",count=12}
    t.plant.insert_fluid{name="water",amount=20}
    label(t,"wash-input")
    t.batches=t.plant.products_finished
  elseif t.plant.products_finished>t.batches then
    t.batches=t.plant.products_finished
    label(t,"wash-output")
  end
end

-- Power alone starts the first line. The one-tile gap between machines
-- contains a real inserter, so the first guide can be made from an empty map.
function start.drawing(t)
  local recipes=game.forces.player.recipes
  local fibre="vitrea-glass-fibre"
  recipes[fibre].enabled=true
  recipes[guide].enabled=true
  t.workshop=build(t,"assembling-machine-2",-2,0)
  t.workshop.set_recipe(fibre)
  t.assembler=build(t,"assembling-machine-2",2,0)
  t.assembler.set_recipe(guide)
  t.blank=build(t,"steel-chest",-5,0)
  inserter(t,-4,0,D.west)
  inserter(t,0,0,D.west)
  t.plates=build(t,"steel-chest",2,-3)
  inserter(t,2,-2,D.north)
  inserter(t,4,0,D.west)
  t.guides=build(t,"steel-chest",5,0)
  icon(t,"item/vitrea-glass",-5,-1.2)
  icon(t,"item/iron-plate",3.1,-3)
  icon(t,"item/"..fibre,0,-1.4)
  icon(t,"item/"..guide,5,-1.3)
end
function step.drawing(t)
  local a=t.age%720
  if a==0 then
    t.blank.insert{name="vitrea-glass",count=3}
    t.plates.insert{name="iron-plate",count=6}
    t.guides.clear_items_inside()
    label(t,"drawing-input")
  elseif a==185 then label(t,"drawing-roll")
  elseif t.guides.get_item_count(guide)==15 then label(t,"drawing-done") end
end

function start.guides(t)
  patch(t,"light-halo",-6,2,2)
  patch(t,"light-fissure",-6,2,0)
  build(t,"vitrea-light-collector",-6,2,D.east)
  t.shop=build(t,"vitrea-glassworks",2,2)
  game.forces.player.recipes["vitrea-crystal-growth"].enabled=true
  t.shop.set_recipe("vitrea-crystal-growth")
  for x=-4,-2 do build(t,guide,x,2) end
end
function step.guides(t)
  local age=t.age%900
  if age==0 then
    t.running,t.ready=false,false
    if t.last and t.last.valid then t.last.destroy{raise_destroy=true} end
    t.shop.get_output_inventory().clear()
    local inv=t.shop.get_inventory(defines.inventory.crafter_input)
    inv.insert{name=sand,count=8}
    inv.insert{name=seed,count=1}
    rendering.draw_rectangle{surface=t.s,left_top=at(t,-1.49,1.51),right_bottom=at(t,-.51,2.49),
      color={1,.72,.15},width=4,time_to_live=105,render_layer="light-effect"}
    label(t,"guide-missing")
  elseif age==105 then
    t.last=build(t,guide,-1,2)
  elseif age>=105 and not t.running and not t.shop.disabled_by_script then
    t.running=true
    label(t,"guide-working")
  elseif t.running and not t.ready and t.shop.get_item_count("vitrea-prism-core")>0 then
    t.ready=true
    label(t,"guide-ready")
  end
end

function start.excavation(t)
  patch(t,"crystal-reef",0,0,5)
  build(t,ore,0,0,D.north,{amount=1000000,force="neutral"})
  t.drill=build(t,"vitrea-crystal-excavator",0,0,D.east)
  t.input=build(t,"steel-chest",-5,0)
  inserter(t,-4,0,D.west)
  t.output=build(t,"steel-chest",4,0)
  icon(t,"item/"..bit,-5,-1.24)
  icon(t,"item/"..ore,4,-1.24)
  label(t,"drill-tools")
end
function step.excavation(t)
  if t.age==75 then t.input.insert{name=bit,count=5} end
  if t.age==120 and t.batch then label(t,"drill-cut",t.mw,t.batch,t.seconds) end
  if t.age%5==0 then
    local n=t.output.get_item_count(ore)
    if n>0 and n~=t.last then
      t.last=n
      label(t,"drill-output",n)
    end
    -- The demonstration runs continuously. Drain the chest after three complete batches.
    if n>=3*(t.batch or 20) then t.output.clear_items_inside() end
    if t.age>120 and t.input.get_item_count(bit)==0 then t.input.insert{name=bit,count=5} end
  end
end

local function skin(t,active)
  if t.skin then t.skin.destroy() end
  t.skin=rendering.draw_animation{animation=active and "vitrea-nest-open" or "vitrea-nest-idle",
    surface=t.s,target=t.nest,animation_frame=0,render_layer="object"}
end
function start.warning(t)
  patch(t,"brood-reef",-4,0,5)
  patch(t,"brood-nest",-4,0,3)
  -- An isolated display nest keeps the guns trained on the first pack.
  t.nest=t.s.create_entity{name="vitrea-brood-nest",position=at(t,-4,0),force="neutral"}
  t.gun=build(t,"gun-turret",5.5,.5,D.west)
  t.gun.destructible=false
  t.gun.insert{name="firearm-magazine",count=5}
  t.pack={}
end
function step.warning(t)
  local age=t.age%330
  if age==0 then
    for _,e in ipairs(t.pack) do if e.valid then e.destroy() end end
    t.pack={}
    skin(t,false)
    label(t,"reef-defence")
    t.gun.insert{name="firearm-magazine",count=1}
  end
  if age==60 then
    skin(t,true)
  elseif age==120 then
    label(t,"reef-attack")
    -- Stagger the first rank along the edge of the reef.
    for _,p in ipairs{{-.85,-1.8},{-1.28,-.45},{-.8,.6},{-1.32,1.85},
                      {.14,-1.24},{.51,-.14},{.17,1.05},{-.17,2.25}} do
      local unit=build(t,"vitrea-shard-runner",p[1],p[2],D.east,{force="enemy"})
      if unit then
        unit.commandable.set_command{type=defines.command.attack,target=t.gun,distraction=defines.distraction.none}
        t.pack[#t.pack+1]=unit
      end
    end
  elseif age==180 then
    skin(t,false)
  end
end

-- Optical reference cards run in Factoriopedia's private simulation.
-- Use actual circuit wires, port rules, fluid buffers and accepted signals.
local function source(t,x,y,d)
  patch(t,"light-fissure",x,y,0)
  return build(t,"vitrea-light-collector",x,y,d)
end
local function run(t,x,y,dx,dy,n)
  for i=0,n-1 do build(t,guide,x+dx*i,y+dy*i) end
end
local function receiver(t,x,y,d)
  local e=build(t,"vitrea-light-boiler",x,y,d)
  t.receivers=t.receivers or {}
  t.receivers[#t.receivers+1]=e
  return e
end
local function flush(t)
  for _,e in ipairs(t.receivers) do
    e.remove_fluid(2,1000)
    e.insert_fluid{name="water",amount=500}
  end
end
local function controls(t,x,y,e)
  local c=build(t,"constant-combinator",x,y)
  local id=defines.wire_connector_id.circuit_green
  assert(c.get_wire_connector(id,true).connect_to(e.get_wire_connector(id,true)))
  local cb=c.get_or_create_control_behavior()
  t.controls=cb.get_section(1) or cb.add_section()
  return c
end
local function set(t,signal,count)
  t.controls.set_slot(1,{value={type="virtual",name="signal-"..signal,quality="normal"},min=count})
end
function start.bridges(t)
  t.source=source(t,-8,0,D.east)
  run(t,-6,0,1,0,3)
  build(t,"vitrea-light-bridge",-3,0,D.east)
  build(t,"vitrea-light-bridge",3,0,D.west)
  run(t,4,0,1,0,1)
  t.boiler=receiver(t,7,0,D.north)
  run(t,0,-3,0,1,7)
end
function step.bridges(t)
  local age=t.age%420
  if age==0 then
    -- Chests fit below the beam. A wall demonstrates an actual obstruction.
    t.block=build(t,"stone-wall",1,0)
    rendering.draw_rectangle{surface=t.s,left_top=at(t,.46,-.54),right_bottom=at(t,1.54,.54),
      color={1,.33,.13},width=4,time_to_live=120,render_layer="light-effect"}
  elseif age==120 then t.block.destroy{raise_destroy=true} end
  flush(t)
end
function start.convert(t)
  t.source=source(t,-7,0,D.east)
  run(t,-5,0,1,0,3)
  t.converter=build(t,"vitrea-wavelength-converter",0,0,D.east)
  run(t,3,0,1,0,2)
  t.boiler=receiver(t,7,0,D.north)
  controls(t,-1,4,t.converter)
end
function step.convert(t)
  local age=t.age%600
  if age==0 then set(t,"N",400)
  elseif age==240 then set(t,"N",650)
  elseif age==480 then set(t,"X",1) end
  flush(t)
end
-- The same west input works for both sizes. Connect the east boiler first,
-- then add a second and third outlet without ever rotating the splitter.
local function split_demo(t,id,port)
  t.source=source(t,-6,0,D.east)
  run(t,-4,0,1,0,5-port)
  t.fork=build(t,id,0,0,D.north)
  t.port=port
  run(t,port,0,1,0,2)
  receiver(t,port+4,0,D.north)
  for _,dy in ipairs{-1,1} do
    build(t,guide,0,dy*(port+1))
    receiver(t,0,dy*(port+4),D.east)
  end
end
function start.divert(t)
  split_demo(t,t.splitter or "vitrea-beam-splitter",1)
end
function start.amplify(t)
  split_demo(t,"vitrea-amplifying-splitter",2)
end
function step.divert(t)
  local age=t.age%480
  if age==0 then
    if t.north and t.north.valid then t.north.destroy{raise_destroy=true} end
    if t.south and t.south.valid then t.south.destroy{raise_destroy=true} end
  elseif age==120 then t.north=build(t,guide,0,-t.port)
  elseif age==240 then t.south=build(t,guide,0,t.port) end
  flush(t)
end
step.amplify=step.divert
function start.switch(t)
  t.source=source(t,-1,5,D.north)
  run(t,-1,1,0,1,3)
  t.switch=build(t,"vitrea-optical-switch",-.5,-.5,D.north)
  run(t,-1,-3,0,1,2)
  run(t,1,-1,1,0,2)
  t.boiler=receiver(t,5,-1,D.north)
  t.shop=build(t,"vitrea-glassworks",-1,-6)
  game.forces.player.recipes["vitrea-crystal-growth"].enabled=true
  t.shop.set_recipe("vitrea-crystal-growth")
  controls(t,2,2,t.switch)
end
function step.switch(t)
  local age=t.age%720
  if age==0 then set(t,"S",-1)
  elseif age==360 then set(t,"S",1) end
  local inv=t.shop.get_inventory(defines.inventory.crafter_input)
  if inv.is_empty() then
    inv.insert{name=sand,count=8}
    inv.insert{name=seed,count=1}
  end
  t.shop.get_output_inventory().clear()
  flush(t)
end

-- Camera position, zoom for the tip, zoom for the smaller Factoriopedia
-- preview, baseline for the step caption.
local camera={
  drawing={0,-.38,.84,.59,4.0},
  bridges={-.5,-.35,.72,.56,4.7},convert={0,.12,.74,.58,5.25},
  divert={0,-.8,.58,.47,8.35},amplify={.6,-.8,.53,.42,9.35},
  switch={-.7,-1.7,.58,.49,6.8},
  washing={0,-.8,1.25,1.05,2.5},
  guides={-1.6,2,.95,.77,5.65},
  excavation={-.5,-.2,1.04,.89,4.18},
  warning={-1,0,.98,.71,4.6}
}
function M.open(topic,s,x,y,compact,splitter)
  local t={topic=topic,s=s,x=x,y=y,age=0,loads={},splitter=splitter}
  local c=camera[topic]
  if game.simulation then
    game.simulation.camera_position=at(t,c[1],c[2])
    game.simulation.camera_zoom=compact and c[4] or c[3]
    game.simulation.camera_alt_info=false
  end
  game.forces.player.bulk_inserter_capacity_bonus=12
  game.forces.player.custom_color={r=.13,g=.68,b=.79,a=1}
  if s.get_property("vitrea")~=1 then s.set_property("vitrea",1) end
  s.daytime=0
  s.freeze_daytime=true
  local tiles={}
  for i=-23,23 do
    for j=-14,14 do
      local id=i*.22+math.sin(j*.55)>1.3 and "vt-mica-shale" or "vt-shale-basin"
      tiles[#tiles+1]={name=id,position={x+i,y+j}}
    end
  end
  s.set_tiles(tiles)
  if not compact then
    local h=c[5]
    rendering.draw_rectangle{surface=s,left_top=at(t,c[1]-4.9,h-.58),
      right_bottom=at(t,c[1]+4.9,h+.58),color={.018,.024,.027,.88},filled=true,
      render_layer="higher-object-above"}
    t.caption=rendering.draw_text{surface=s,text="",target=at(t,c[1],h),font="default-bold",
      alignment="center",vertical_alignment="middle",color={1,.94,.81},
      use_rich_text=true,scale=1.05/c[3],render_layer="light-effect"}
  end
  start[topic](t)
  return t
end
function M.update(t)
  for _,load in ipairs(t.loads) do load.energy=load.electric_buffer_size end
  step[t.topic](t)
  t.age=t.age+1
end
if game and game.simulation then
  local active
  function vitrea_lesson(topic,compact,splitter,mw,batch,seconds)
    active=active or M.open(topic,game.surfaces[1],0,0,compact,splitter)
    if batch then active.mw,active.batch,active.seconds=mw,batch,seconds end
    M.update(active)
  end
end
return M
