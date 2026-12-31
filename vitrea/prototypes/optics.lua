-- Vitrea industrial optics. All workshop images resolve inside this mod.
local ports=require("shared.optical-ports")
local function light(kind,hue,w,h)
  local name="optical-"..kind.."-"..hue
  data:extend{{type="animation",name="vitrea-"..name,
    filename="__vitrea__/graphics/"..name..".png",width=w,height=h,
    scale=.5,line_length=6,frame_count=24,animation_speed=1,draw_as_glow=true}}
end
light("ray","prism",256,64)
local function building(kind, name, size, health)
  local r = size/2
  return {
    type=kind, name="vitrea-"..name, icon="__vitrea__/icons/"..name..".png", icon_size=64,
    flags={"placeable-player","player-creation"},
    minable={mining_time=0.25,result="vitrea-"..name},
    max_health=health, resistances={{type="fire",percent=65}},
    collision_box={{-r+0.15,-r+0.15},{r-0.15,r-0.15}}, selection_box={{-r,-r},{r,r}},
    dying_explosion=size==1 and "constant-combinator-explosion" or "medium-explosion",
    impact_category="metal"
  }
end

local function sprite(name,w,up)
  return {filename="__vitrea__/graphics/"..name..".png",width=w,height=w,scale=0.5,shift={0,-up}}
end
-- These prototypes have no native player-tint callback. Register individual
-- directional masks so the control stage can attach just the visible layer.
local paint=require("shared.paint-spec")
local collector_sheet="roadmap/ports-collector/"
local dock_masks={
  ["vitrea-light-collector"]=collector_sheet.."mask",
  ["vitrea-light-boiler"]="roadmap/ports-boiler/mask"
}
for name,spec in pairs(paint) do
  local sheet=dock_masks[name] or name:sub(8).."-mask"
  for i=0,spec.tracker and 6 or spec.directional and 3 or 0 do
    data:extend{{type="sprite",name=name.."-paint-"..i,flags={"mask"},
      filename="__vitrea__/graphics/"..sheet..".png",
      width=spec.size,height=spec.size,x=i*spec.size,scale=.5,shift={0,-spec.up-1/64}}}
  end
end
local function shadow(name,tiles,folder)
  local dims=({[1]={224,128,0.75},[3]={448,256,1.5},[5]={704,384,2.5}})[tiles]
  local sheet=folder and folder.."shadow" or name.."-shadow"
  return {filename="__vitrea__/graphics/"..sheet..".png",width=dims[1],height=dims[2],
          scale=0.5,draw_as_shadow=true,shift={dims[3],0}}
end

local function sound(id, volume)
  return {filename="__vitrea__/sound/"..id..".ogg", volume=volume, audible_distance_modifier=0.55}
end

-- Scripted one-shots are positional. Limit the nearest copies of each cue
-- independently so a field of trackers cannot drown out the shop.
for _,cue in ipairs{{"Mirror",.36},{"Splitter",.35},{"Track",.19},
                     {"Pump",.30},{"Pick",.36},{"Engage",.31}} do
  local take={filename="__vitrea__/sound/Works"..cue[1]..".ogg",
              volume=cue[2],min_speed=.963,max_speed=1.037}
  data:extend{{type="sound",name="vitrea-works-"..cue[1],
    variations={take},audible_distance_modifier=cue[1]=="Track" and .36 or .49,
    aggregation={max_count=cue[1]=="Track" and 1 or 2,remove=true,
                 count_already_playing=cue[1]~="Pump",priority="closest"}}}
end

local shop = building("assembling-machine","glassworks",5,750)
shop.crafting_categories={"vitrea-glassworking"}
-- Two mirrored coolant taps keep both blueprint reflections possible.
-- The optical centres stay clear. Active and idle machines accept water.
-- A solid-only recipe parks the closed collars in their current direction.
shop.fluid_boxes={require("prototypes.pipe-collars")({
  production_type="input", filter="water", volume=1000,
  pipe_connections={{flow_direction="input",direction=defines.direction.south,position={1,2}},
                    {flow_direction="input",direction=defines.direction.south,position={-1,2}}}
},true)}
shop.fluid_boxes_off_when_no_fluid_recipe=false
shop.crafting_speed=3
shop.module_slots=4
shop.allowed_effects={"speed","consumption","productivity","pollution","quality"}
-- A 700 nm input runs at 10% speed. The default 20% floor would mask the last ten points.
shop.effect_receiver={base_effect={productivity=0.5},speed_limits={low=-.9,high=1000}}
shop.circuit_wire_max_distance=9
shop.circuit_connector=table.deepcopy(data.raw["assembling-machine"]["assembling-machine-3"].circuit_connector)
shop.energy_source={type="electric",usage_priority="secondary-input",emissions_per_minute={pollution=4}}
shop.energy_usage="2.4MW"
shop.match_animation_speed_to_activity=true
shop.animation_random_start_frame=false
shop.icon_draw_specification={shift={0,-0.35},scale=1.2}
shop.working_sound={
  sound=sound("WorksDraft",.39), max_sounds_per_prototype=3,
  fade_in_ticks=10,fade_out_ticks=22,sound_accents={}
}
for _,offset in ipairs{0,120} do
  for _,cue in ipairs{{0,"Index",.32},{50,"Stamp",.41},{75,"Relief",.30}} do
    local accent=sound("Works"..cue[2],cue[3])
    accent.min_speed,accent.max_speed=.98,1.02
    table.insert(shop.working_sound.sound_accents,{frame=offset+cue[1],sound=accent})
  end
end

-- The two recipe tints are complementary opacity masks, so changing a recipe
-- swaps artwork without replacing the machine, inventories or circuit wires.
local masks={primary={r=1,g=1,b=1,a=1},secondary={r=0,g=0,b=0,a=0}}
-- Crafting speed 3 gives the standard machine 1.5x visual activity.
-- One four-second clock for two press strokes and three blower turns.
local shop_frames,shop_rate=240,2/3
-- The four common mounts sit over painted piping. Sort them one pixel
-- above the enamel layer, with the same position compensation as paint.lua.
local fittings={}
for i,side in pairs({[0]="north",[1]="east",[2]="south",[3]="west"}) do
  local lens=sprite("optical-receiver-"..side,96,0)
  lens.shift={ports.receiver[i][1],ports.receiver[i][2]-2/64}
  fittings[#fittings+1]=lens
end
data:extend{{type="sprite",name="vitrea-glassworks-fittings",layers=fittings}}
-- Both recipe rigs include the sealed lid for idle machines and ghosts.
-- The upper half of the sheet holds the moving insert, the lower half
-- only the exposed melt. Its centre is (156,116) on the 448px rig.
local function iris_layer(heat)
  return {filename="__vitrea__/graphics/glassworks-iris.png",
    width=112,height=112,scale=.5,shift={-68/64,-paint[shop.name].up-110/64},
    frame_count=48,line_length=8,y=heat and 672 or 0,draw_as_glow=heat}
end
data:extend{{type="animation",name="vitrea-glassworks-iris",
  layers={iris_layer(false),iris_layer(true)}}}
-- The two workheads focus at different heights on the same 448px rig.
-- These eight strips are indexed by the incoming ray's travel direction.
-- Keep the ray just above the fittings while preserving its pixel anchor.
for head,origin in ipairs{{244,248},{245,204}} do
  for dir=0,3 do
    data:extend{{type="animation",name="vitrea-glassworks-beam-"..head.."-"..dir,
      filename="__vitrea__/graphics/glassworks-beam.png",width=144,height=120,
      x=0,y=((head-1)*4+dir)*480,frame_count=48,line_length=12,animation_speed=1,
      scale=.5,shift={(origin[1]-224)/64,(origin[2]-227)/64-paint[shop.name].up},
      draw_as_glow=true,blend_mode="additive"}}
  end
end
-- Each insert shares the housing's camera. The last two coordinates are
-- the centre of its crop on the 448px rig. Only moving parts use an atlas.
local function insert(name,w,h,count,columns,x,y)
  local part=sprite(name,w,0)
  part.height=h
  part.shift={(x-224)/64,(y-224)/64-paint[shop.name].up}
  part.frame_count,part.line_length=count,columns
  part.repeat_count,part.animation_speed=shop_frames/count,shop_rate
  return part
end
local function cycle(name)
  local layers={
    insert(name.."-body",448,448,1,1,224,224),
    insert("glassworks-blower",76,68,80,10,298,110),
    insert("glassworks-dial",36,36,120,12,150,360)
  }
  if name=="glassworks" then
    layers[#layers+1]=insert("glassworks-animation",248,228,120,12,232,260)
  else
    layers[#layers+1]=insert("crystal-growth-animation",156,132,240,16,258,212)
    layers[#layers+1]=insert("crystal-growth-lamp",44,36,120,12,246,346)
  end
  local shade=shadow(name,5)
  shade.frame_count=1
  shade.repeat_count=shop_frames
  shade.animation_speed=shop_rate
  layers[#layers+1]=shade
  return {layers=layers}
end
local clock={filename="__core__/graphics/empty.png",width=1,height=1,
             frame_count=1,repeat_count=shop_frames,animation_speed=shop_rate}
shop.graphics_set={
  animation=clock,default_recipe_tint=masks,recipe_not_set_tint=masks,
  working_visualisations={
    {always_draw=true,apply_recipe_tint="primary",animation=cycle("glassworks")},
    {always_draw=true,apply_recipe_tint="secondary",animation=cycle("crystal-growth")}
  }
}
local panel=building("solar-panel","concentrator-solar-panel",3,300)
panel.energy_source={type="electric",usage_priority="solar"}
panel.production="120kW"
panel.picture=sprite("concentrator-solar-panel",paint[panel.name].size,paint[panel.name].up)
-- The original seven stops remain addressable in existing saves. Between
-- adjacent stops the reflector and its cast shadow pass three more angles.
for i=0,6 do
  local p=sprite("concentrator-solar-panel-tracking",paint[panel.name].size,paint[panel.name].up)
  p.type,p.name,p.x="sprite",panel.name.."-angle-"..i,i*p.width
  local shade=shadow("concentrator-solar-panel",3)
  shade.type,shade.name,shade.x="sprite",panel.name.."-shade-"..i,i*shade.width
  data:extend{p,shade}
end
for stop=0,5 do
  for step=1,3 do
    local index=stop*4+step
    local p=sprite("roadmap/solar-midpoints",paint[panel.name].size,paint[panel.name].up)
    local shade=shadow("concentrator-solar-panel",3)
    shade.filename="__vitrea__/graphics/roadmap/solar-midpoints-shadow.png"
    local x,y=(stop%2)*3+step-1,math.floor(stop/2)
    p.type,p.name,p.x,p.y="sprite",panel.name.."-tilt-"..index,x*p.width,y*p.height
    shade.type,shade.name="sprite",panel.name.."-cast-"..index
    shade.x,shade.y=x*shade.width,y*shade.height
    data:extend{p,shade}
  end
end
-- The southern cutout also includes the pulsing pupil below the rotor.
local discs={[0]={144,84,64},{131,74,64},{144,116,172},{157,74,64}}
for i=0,3 do
  local disc=discs[i]
  local sheet=i%2==1 and collector_sheet.."tracking-" or "light-collector-run-"
  local wheel=sprite(sheet..i,72,0)
  wheel.height=disc[3]
  wheel.shift={(disc[1]-144)/64,(disc[2]-144)/64-.5625}
  wheel.type,wheel.name="animation","vitrea-light-collector-disc-"..i
  wheel.frame_count,wheel.line_length,wheel.animation_speed=60,10,1
  -- The three shutters expose the same windows every third of a turn.
  -- The mask only covers the upper dial, even on the tall south sheet.
  local filter=sprite(collector_sheet.."spectrum",56,0)
  filter.height,filter.y=48,i*2*48
  local dial_y=disc[2]-disc[3]/2+32
  filter.shift={(disc[1]-144)/64,(dial_y-144-1)/64-.5625}
  filter.draw_as_glow=true
  -- The stationary model parks halfway between two animation frames.
  -- Its four matching windows occupy the last row of the same sheet.
  local idle=table.deepcopy(filter)
  idle.type,idle.name="sprite","vitrea-light-collector-filter-idle-"..i
  idle.x,idle.y=i*filter.width,8*filter.height
  filter.type,filter.name="animation","vitrea-light-collector-filter-"..i
  filter.frame_count,filter.line_length,filter.animation_speed=20,10,1
  data:extend{wheel,filter,idle}
end
-- The rear of the barrel hides the north-facing lens. East and west use
-- the smaller inspection lenses on the sides of the collector.
for i,centre in ipairs{{233,180},{144,186},{55,180}} do
  local lens=sprite(collector_sheet.."outlet",64,0)
  lens.height=48
  lens.shift={(centre[1]-144)/64,(centre[2]-144-1)/64-.5625}
  lens.draw_as_glow=true
  lens.name="vitrea-light-collector-outlet-"..i
  if i==2 then
    -- Match the pulse of the south-facing pupil in the 60-frame rotor sheet.
    local pulse=table.deepcopy(lens)
    pulse.type="animation"
    pulse.frame_count,pulse.line_length,pulse.animation_speed=60,10,1
    data:extend{pulse}
  end
  lens.type,lens.x,lens.y="sprite",(i-1)*lens.width,6*lens.height
  data:extend{lens}
end
panel.fast_replaceable_group="solar-panel"

-- A constant combinator supplies cardinal rotation, a directional blueprint
-- and a wireable output. Only its scanner needs electricity.
local function optic(id,size,hp,folder)
  local t=building("constant-combinator",id,size,hp)
  t.flags[#t.flags+1]="hide-alt-info"
  t.allow_copy_paste=false
  t.sprites={}
  t.activity_led_light_offsets={{0,0},{0,0},{0,0},{0,0}}
  t.circuit_wire_connection_points={}
  for i,key in ipairs{"north","east","south","west"} do
    local pic=sprite(folder and folder.."body" or id,paint[t.name].size,paint[t.name].up)
    pic.x=(i-1)*pic.width
    local shade=shadow(id,size,folder)
    shade.x=(i-1)*shade.width
    t.sprites[key]={layers={pic,shade}}
    t.circuit_wire_connection_points[i]={
      wire={red={-0.12,-0.3*size},green={0.12,-0.3*size}},
      shadow={red={-0.12,0},green={0.12,0}}}
  end
  t.circuit_wire_max_distance=size==3 and 9 or 0
  return t
end
local collector=optic("light-collector",3,450,collector_sheet)
local mirror=optic("mirror",1,150)
local splitter=optic("beam-splitter",1,180)
-- Existing mirrors can still be recovered from upgraded saves. Their
-- silver inserts now go inside bridges and splitters.
mirror.hidden=true
local bridge=optic("light-bridge",1,170)
local guide=building("simple-entity-with-owner","light-guide",1,100)
guide.flags={"placeable-player","player-creation","get-by-unit-number"}
guide.selection_priority=25
guide.random_variation_on_create=false
guide.render_layer="floor"
guide.minable.mining_time=.1
guide.pictures={}
data:extend{{type="collision-layer",name="vitrea-guide-layer"}}
-- Reserve the tile in both placement directions, including ghosts. Object
-- covers machines, belts and rails. Floor covers walkable pipe ends and
-- signals. Leave player and vehicle layers clear for traffic on foot.
guide.collision_mask={layers={
  ["vitrea-guide-layer"]=true,object=true,floor=true,elevated_rail=true
}}
guide.tile_buildability_rules={{area={{-.35,-.35},{.35,.35}},
  colliding_tiles={layers={water_tile=true,empty_space=true,lava_tile=true}},remove_on_collision=false}}
local crest=data.raw.tile["vt-glass-crest"]
crest.collision_mask=table.deepcopy(crest.collision_mask)
crest.collision_mask.layers["vitrea-guide-layer"]=true
for _,dev in ipairs{shop,collector,mirror,splitter,bridge} do
  dev.collision_mask={layers={item=true,object=true,player=true,water_tile=true,["vitrea-guide-layer"]=true}}
end
for mask=0,15 do
  local base=sprite("light-guide",128,0)
  base.x,base.y=128*(mask%4),128*math.floor(mask/4)
  -- Painted retaining clips occupy the rail edges only. The independent
  -- wavelength glow below still uses its own neutral source and signal tint.
  local accent=table.deepcopy(base)
  accent.filename="__vitrea__/graphics/light-guide-mask.png"
  accent.flags={"mask"}
  accent.apply_runtime_tint=true
  guide.pictures[#guide.pictures+1]={layers={base,accent}}
  if mask~=0 then
    local glow=table.deepcopy(base)
    glow.filename="__vitrea__/graphics/light-guide-glow.png"
    glow.type,glow.name,glow.draw_as_glow="sprite","vitrea-guide-glow-"..mask,true
    data:extend{glow}
  end
end
-- Stretch the beam only along its axis. Keep the two lens flares at
-- native size, independent of the distance between towers.
for i,part in ipairs{"beam-h","beam-v","core-h","core-v","lens"} do
  data:extend{{type="sprite",name="vitrea-bridge-"..part,
    filename="__vitrea__/graphics/bridge-laser.png",size=64,x=(i-1)*64,scale=.5,
    draw_as_glow=true,blend_mode=i>2 and "additive" or "normal"}}
end
-- A complete riser includes the last tile of rail. The native guide
-- still owns the tile and its collision but must not draw a second bed.
guide.pictures[17]={filename="__core__/graphics/empty.png",width=1,height=1}
-- Directly drawn sprites use one ground layer and the same fixed world
-- projection as the native bridge. Bearings select a cell, never a rotation.
local function terminal_shadow(name,i,cols)
  local sh=shadow(name,1)
  sh.draw_as_shadow=nil
  sh.x,sh.y=sh.width*(i%cols),sh.height*math.floor(i/cols)
  sh.type,sh.name="sprite","vitrea-"..name.."-shadow-"..i
  data:extend{sh}
end
-- The cast elbow is darker than a buried guide. Carry the guide's own
-- quartz and soft beam right up to the ferrule, including the one pixel
-- of overlap at the seam. Coordinates here are at 64 px per tile.
local function guide_mouth(piece,i,suffix)
  -- The rear feed is hidden by the head. Enamel stays on the casting.
  if i==7 or suffix=="-mask" then return piece end
  local glow=suffix=="-glow"
  local half=glow and 10 or 6
  local channel=sprite(glow and "light-guide-glow" or "light-guide",2*half,0)
  channel.draw_as_glow=glow
  local layers={piece,channel}
  -- The glow target sorts one pixel in front of the metal. Cancel that
  -- offset for the glass too. Trim the old emission to avoid a double core.
  local trim=glow and 1 or 0
  if i==1 then
    -- Vertical straight (mask 5), from the pressure collar to the south edge.
    channel.x,channel.y,channel.height=192-half,192,32
    channel.shift={0,(17-trim)/64}
    if glow then
      piece.height=136
      piece.shift={0,piece.shift[2]-(192-piece.height)/128}
    end
  else
    -- Horizontal straight (mask 10). The last eight pixels run straight
    -- before the glass curves up into the housing.
    local side=i%3==0 and 1 or -1
    channel.x,channel.y,channel.width=316+28*side,320-half,8
    channel.shift={29*side/64,-trim/64}
    if glow then
      -- Keep the bend up to 25 px from the centre. Both crops have
      -- even dimensions so the two layers stay on the same pixel grid.
      piece.width=120
      piece.x=piece.x+36-35*side
      piece.shift={-35*side/64,piece.shift[2]}
    end
    -- Fade the flat glass into the rising bend over the next six pixels.
    -- The fibres turn upwards in screen space on both sides of the head.
    for j=1,3 do
      local facet=table.deepcopy(channel)
      local x=(26-2*j)*side
      local alpha=1-j/4
      facet.x,facet.width=319+x,2
      facet.shift={x/64,(-math.floor(j/2)-trim)/64}
      facet.tint={alpha,alpha,alpha,alpha}
      layers[#layers+1]=facet
    end
  end
  local name=piece.name
  piece.name,piece.type=nil,nil
  return {type="sprite",name=name,layers=layers}
end
-- Only north and south select a raised elbow, with three possible feeds
-- per face. East and west use the compact transverse riser instead.
for _,i in ipairs{0,1,2,6,7,8} do
  terminal_shadow("guide-elbow",i,3)
  for _,suffix in ipairs{"","-out","-mask","-glow"} do
    local piece=sprite("guide-elbow"..suffix,192,.625)
    piece.x,piece.y=192*(i%3),192*math.floor(i/3)
    piece.type,piece.name="sprite","vitrea-guide-elbow"..suffix.."-"..i
    if suffix=="-mask" then piece.flags={"mask"} end
    if suffix=="-glow" then
      piece.draw_as_glow=true
      -- Cancel the one-pixel sort offset used to keep the light on its
      -- fitting, behind any bridge tower closer to the camera.
      piece.shift={0,-.625-1/64}
    end
    data:extend{guide_mouth(piece,i,suffix)}
  end
end
for dir=0,3 do
  local function socket(name,size,mask,offset)
    local id=name.."-"..dir
    local part=sprite(id,size,0)
    part.type,part.name="sprite","vitrea-"..id
    if mask then part.flags={"mask"} end
    if offset then part.name,part.shift="vitrea-glass-riser-shadow-"..dir,offset end
    data:extend{part}
  end
  socket("light-dock-glass",dir==0 and 320 or 128)
  if dir==1 or dir==3 then
    socket("glass-riser",96)
    socket("glass-riser-mask",96,true)
    socket("glass-riser",96,false,{.09,.04})
  end
  if dir%2==0 then terminal_shadow("light-riser",dir,4) end
  if dir==2 then terminal_shadow("light-riser-link",dir,4) end
  local elbow=sprite("light-dock-splitter",160,.625)
  elbow.x,elbow.type,elbow.name=dir*160,"sprite","vitrea-light-dock-splitter-"..dir
  data:extend{elbow}
  if dir%2==0 then
    local dock=sprite("light-dock-collector",192,.625)
    dock.x,dock.type,dock.name=dir*192,"sprite","vitrea-light-dock-collector-"..dir
    data:extend{dock}
    -- If both vertical sockets share a guide, the first (north) owns
    -- the casting. Only the secondary south socket gets a link.
    local suffixes={"","-out","-mask"}
    if dir==2 then suffixes[4]="-link" end
    for _,suffix in ipairs(suffixes) do
      local piece=sprite("light-riser"..suffix,160,.625)
      piece.x,piece.type,piece.name=dir*160,"sprite","vitrea-light-riser"..suffix.."-"..dir
      if suffix=="-mask" then piece.flags={"mask"} end
      data:extend{piece}
    end
  end
end

-- Raised end fittings are anchored on the guide, facing the machine.
-- Sort the shared rear sleeve between the casting and its glass, all
-- behind the collector. Cancel the render offsets in the sprite shifts.
local link=sprite("light-riser-link",160,.625+1/64)
link.x,link.type,link.name=2*link.width,"sprite","vitrea-collector-rear-link"
data:extend{link}
-- The last cell is the second quartz window above the raised guide head.
for i,centre in ipairs{{0,-110},{28,0},{0,-20,2},{-28,0},{0,-70}} do
  local glass=sprite(collector_sheet.."coupling",32,0)
  glass.type,glass.name="sprite","vitrea-collector-coupling-"..(i-1)
  glass.x=(i-1)*glass.width
  glass.shift={centre[1]/64,(centre[2]-(centre[3] or 1))/64}
  glass.draw_as_glow=true
  data:extend{glass}
end

-- The first row contains the small sleeves, the rest are 96 px cells.
-- Compensate for the sort offsets used to place the glass over its frame.
local function window(name,col,row,x,y,offset)
  local size=row==0 and 48 or 96
  local glass=sprite("optical-couplings",size,0)
  glass.type,glass.name="sprite","vitrea-coupling-"..name
  glass.x,glass.y=col*size,row==0 and 0 or row*96-48
  glass.shift={x/64,(y-offset)/64}
  glass.draw_as_glow=true
  data:extend{glass}
end
-- The Glassworks has longer vertical sockets. The other appliances share
-- the collector fittings. Splitter sleeves are centred on the splitter
-- itself, with the north window completely hidden behind the housing.
for i,cell in ipairs{
  {"glassworks-0",0,-96},{"glassworks-2",0,-21},
  {"splitter-1",35,-26},{"splitter-2",0,14},{"splitter-3",-35,-26}
} do
  window(cell[1],i-1,0,cell[2],cell[3],1)
end
-- The converter's small rear window fits beside the sleeves on row 0.
window("converter-2",5,0,0,-185,2)
-- The boiler's pipes hide different parts of its sight glass when reversed.
for i,d in ipairs{1,3} do
  local x=d==1 and -120 or 120
  window("boiler-"..d,i-1,1,x,-28,2)
  window("boiler-reversed-"..d,i+1,1,x,-28,2)
  window("converter-"..d,i,2,x,-28,2)
end
window("boiler-0",0,2,0,62,2)
window("converter-0",3,2,0,62,2)
-- Each bridge grade leaves a different amount of glass between the rings.
for i,grade in ipairs(require("shared.fibre-grades").list) do
  for d=0,3 do
    window("bridge-"..grade.purity.."-"..d,d,i+2,0,d==2 and -56 or -16,1)
  end
end

-- Native placement is checked for ghosts and robots as well as manual builds.
-- Restrict only the center tile, leaving the eight surrounding tiles paveable.
data:extend{{type="collision-layer",name="vitrea-fissure-layer"}}
local fissure=data.raw.tile["vt-light-fissure"]
fissure.collision_mask=table.deepcopy(fissure.collision_mask)
fissure.collision_mask.layers["vitrea-fissure-layer"]=true
collector.tile_buildability_rules={{
  area={{-0.4,-0.4},{0.4,0.4}},required_tiles={layers={["vitrea-fissure-layer"]=true}},
  remove_on_collision=false
}}
local load={
  type="electric-energy-interface",name="vitrea-collector-load",
  icon=collector.icon,icon_size=64,hidden=true,hidden_in_factoriopedia=true,
  flags={"not-on-map","not-deconstructable","not-blueprintable","not-flammable",
         "not-upgradable","not-in-kill-statistics","hide-alt-info"},
  collision_mask={layers={}},collision_box={{-1.34,-1.34},{1.34,1.34}},
  selectable_in_game=false,gui_mode="none",allow_copy_paste=false,
  energy_source={type="electric",buffer_capacity="25kJ",usage_priority="secondary-input",
                 input_flow_limit="300kW",output_flow_limit="0W",drain="0W"},
  energy_usage="150kW",energy_production="0W",
  working_sound={sound=sound("WorksDisc",.27),max_sounds_per_prototype=3,fade_in_ticks=10,fade_out_ticks=14},
  picture={filename="__core__/graphics/empty.png",width=1,height=1}
}
data:extend{shop,panel,collector,mirror,splitter,load,guide,bridge}
