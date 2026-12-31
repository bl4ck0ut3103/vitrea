-- Power machinery is finished on Vitrea. Off-world operation is independent
-- of the crafting restriction, except for the dual-input Spectrum Reactor.
local K,D,R="vitrea-solar-kiln","vitrea-fissure-dynamo","vitrea-spectrum-reactor"
local power=require("shared.config.power")
local quality=require("shared.config.quality")
local science=require("shared.config.research")
local kiln,dynamo,reactor=power.kiln,power.dynamo,power.reactor
local CELL,COIL,MATRIX="vitrea-resonance-crystal","vitrea-induction-coil","vitrea-thermal-matrix"
local RECEIVER,BANK,CHAMBER="vitrea-solar-receiver","vitrea-capacitor-bank","vitrea-resonance-chamber"
local CORE="vitrea-thermal-storage-core"
local home={{property="vitrea",min=1,max=1}}
local sound=require("__base__.prototypes.item_sounds")
local assets="__vitrea__/graphics/power/"
local icon_files={[CELL]="vitrea-flux-cell",[CORE]="thermal-storage-core"}
local function icon(id) return "__vitrea__/icons/"..(icon_files[id] or id)..".png" end
local function part(n,count) return {type="item",name=n,amount=count} end
local function product(id,step,duration,parts,stack,kg_each,building)
  local item={type="item",name=id,icon=icon(id),icon_size=128,
    subgroup=building and "energy" or "vitrea-processes",order="z[vitrea-power]-"..step,
    stack_size=stack,weight=kg_each*kg,default_import_location="vitrea",
    inventory_move_sound=sound.metal_large_inventory_move,pick_sound=sound.metal_large_inventory_pickup,
    drop_sound=sound.metal_large_inventory_move,auto_recycle=false}
  if building then item.place_result=id end
  if id==CELL then
    item.fuel_categories={"vitrea-resonance"}
    item.fuel_value=dynamo.cell_gj.."GJ"
    item.localised_description={"item-description."..id,tostring(require("shared.spectral").percent),
      tostring(quality.wear_per_level*100)}
  end
  local tint={primary={1,1,1,1},secondary={0,0,0,0}}
  if id==CELL then tint.primary,tint.secondary=tint.secondary,tint.primary end
  -- The new subassemblies add an extra productivity step. Keep all module
  -- tiers usable, with 25 points of headroom above the shop's inherent 50%.
  -- Finished stations never gain a bonus. Existing intermediate caps stay.
  local module_stage=id==RECEIVER or id==CORE or id==BANK or id==CHAMBER
  data:extend{item,{type="recipe",name=id,categories={"vitrea-glassworking"},enabled=false,
    ingredients=parts,results={part(id,1)},energy_required=duration,surface_conditions=home,
    allow_quality=true,allow_productivity=not building,maximum_productivity=building and 0 or module_stage and .75 or nil,
    crafting_machine_tint=tint,auto_recycle=false}}
end
data:extend{
  {type="fuel-category",name="vitrea-resonance"},
  {type="burner-usage",name="vitrea-resonance",
    empty_slot_sprite={filename=icon(CELL),size=128,scale=.5,flags={"gui-icon"},tint={.45,.45,.45,.45}},
    icon={filename=icon(CELL),size=128,scale=.5,flags={"icon"}},
    empty_slot_caption={"item-name."..CELL},empty_slot_description={"vitrea-power.crystal-slot"},
    no_fuel_status={"vitrea-power.empty"},accepted_fuel_key="vitrea-power.accepted-crystals",
    burned_in_key="vitrea-installed-in"}
}
product(MATRIX,"a",12,{part("stone-brick",24),part("vitrea-glass",12),part("steel-plate",4),
  part("copper-plate",8)},50,10)
product(RECEIVER,"a-receiver",15,{part(MATRIX,5),part("vitrea-concentrator-solar-panel",3),
  part("electric-engine-unit",5)},10,100)
product(CORE,"a-storage",15,{part(MATRIX,4),part("tungsten-plate",5),part("copper-plate",20),
  part("refined-concrete",20),part("vitrea-glass",5)},10,100)
product(K,"b",60,{part(RECEIVER,8),part("steel-plate",200),part("copper-plate",100),
  part("processing-unit",30),part(CORE,6)},1,1000,true)
product(COIL,"c",18,{part("copper-cable",100),part("steel-plate",8),
  part("superconductor",4),part("vitrea-glass",6)},20,25)
product(CELL,"d",30,{part("vitrea-prismatic-crystal",2),part("vitrea-prism-core",4),
  part("vitrea-industrial-diamond",1),part("vitrea-glass",8)},20,25)
product(BANK,"d-bank",20,{part("supercapacitor",8),part("processing-unit",5),
  part("steel-plate",10)},20,50)
product(D,"e",90,{part(COIL,12),part(BANK,10),part("copper-plate",300),part("steel-plate",150),
  part("vitrea-prism-core",60),part("tungsten-plate",80)},1,1000,true)
-- Five Glassworks making matrices and three making coils supply one chamber craft every 16 s.
product(CHAMBER,"e-chamber",48,{part("vitrea-light-collector",1),part(COIL,12),part(MATRIX,30),
  part("vitrea-prism-core",100),part("vitrea-cut-diamond",4),part("vitrea-crystal-wafer",40)},5,200)
product(R,"f",120,{part(CHAMBER,2),part(BANK,24),part("tungsten-plate",300),part("steel-plate",200)},1,1000,true)
local function research(name,folder,pre,unlocks,count)
  local effects={}
  for _,id in ipairs(unlocks) do effects[#effects+1]={type="unlock-recipe",recipe=id} end
  data:extend{{type="technology",name=name,icon=assets..folder.."/tech.png",icon_size=512,
    prerequisites=pre,effects=effects,unit=science.unit(count,name==K and "advanced" or "energy")}}
end
research(K,"kiln",{"vitrea-concentrator-solar-panel","production-science-pack","utility-science-pack"},{RECEIVER,CORE,K},1000)
research(D,"dynamo",{K,"vitrea-prismatic-extraction","metallurgic-science-pack","electromagnetic-science-pack"},{COIL,CELL,BANK,D},1800)
research(R,"spectrum",{D,"vitrea-beam-splitting"},{CHAMBER,R},3000)
local function face(sheet,s,d,offset)
  return {filename=sheet..".png",width=s,height=s,x=s*d,scale=.5,shift={0,-.5-(offset or 0)/64}}
end
local function build(id,folder,size,kind,hp)
  local s=(size+1)*64
  local r=size/2
  local p={type=kind,name=id,icon=icon(id),icon_size=128,max_health=hp,
    flags={"placeable-player","player-creation","hide-alt-info"},minable={mining_time=1,result=id},
    collision_box={{.17-r,.17-r},{r-.17,r-.17}},selection_box={{-r,-r},{r,r}},
    collision_mask={layers={item=true,object=true,player=true,water_tile=true,["vitrea-guide-layer"]=true}},
    dying_explosion="big-explosion",impact_category="metal",resistances={{type="fire",percent=80}},
    allow_copy_paste=false}
  local images={}
  local dir=id==R and "__vitrea__/graphics/roadmap/ports-spectrum/" or assets..folder.."/"
  local body=id==R and "body" or "still"
  local paint=id==R and dir.."mask" or assets.."frames/"..folder.."-paint"
  for i,key in ipairs{"north","east","south","west"} do
    local d=i-1
    local shadow=face(dir.."shadow",s,d)
    shadow.draw_as_shadow=true
    images[key]={layers={face(dir..body,s,d),shadow}}
    local mask=face(paint,s,d,1)
    mask.type,mask.name,mask.flags="sprite",id.."-paint-"..d,{"mask"}
    data:extend{mask}
    if id==R then
      for _,side in ipairs{"left","right"} do
        local glass=face(dir..side,s,d,2)
        glass.type,glass.name="sprite",id.."-"..side.."-"..d
        glass.draw_as_glow,glass.blend_mode=true,"additive"
        data:extend{glass}
      end
    end
  end
  if id==K then
    p.localised_description={"entity-description."..id,tostring(kiln.rated_mw),tostring(kiln.storage_gj)}
    p.pictures=images
    p.gui_mode="all"
    -- Dynamic dispatch honours the individual kiln's output limit.
    p.energy_source={type="electric",usage_priority="dynamic",render_no_power_icon=false,
      buffer_capacity=kiln.storage_gj.."GJ",input_flow_limit="0W",output_flow_limit=kiln.rated_mw.."MW",drain="0W"}
    p.energy_production,p.energy_usage="0W","0W"
  elseif id==D then
    p.localised_description={"entity-description."..id,tostring(dynamo.rated_mw)}
    p.animation=images
    p.energy_source={type="electric",usage_priority="secondary-output"}
    p.max_power_output=dynamo.rated_mw.."MW"
    p.burner={type="burner",fuel_categories={"vitrea-resonance"},burner_usage="vitrea-resonance",
      fuel_inventory_size=1,effectivity=1}
    p.working_sound={sound={filename="__vitrea__/sound/WorksDisc.ogg",volume=.22},
      fade_in_ticks=18,fade_out_ticks=30,max_sounds_per_prototype=3}
  else
    local legendary=data.raw.quality.legendary.level
    p.localised_description={"entity-description."..id,tostring(reactor.rated_mw/1000),
      tostring(reactor.rated_mw*quality.machine_factor(legendary)/1000),tostring((reactor.storm_gain-1)*100)}
    p.picture=images
    p.direction_count=4
    p.inventory_type="with_filters_and_bar"
    p.inventory_size=1
    p.quality_affects_inventory_size=false
    p.surface_conditions=home
  end
  data:extend{p}
end
build(K,"kiln",7,"electric-energy-interface",1800)
build(D,"dynamo",5,"burner-generator",2200)
build(R,"spectrum",7,"container",3200)
-- The hidden alternator covers the whole reactor. Its normal-quality
-- defaults allow one storm tick. The controller sizes it to the host.
local gen=table.deepcopy(data.raw["electric-energy-interface"]["vitrea-collector-load"])
gen.name,gen.icon,gen.icon_size="vitrea-spectrum-output",icon(R),128
gen.collision_box={{-3.32,-3.32},{3.32,3.32}}
gen.energy_source={type="electric",usage_priority="dynamic",render_no_power_icon=false,
  render_no_network_icon=false,buffer_capacity=(reactor.peak_mw/60).."MJ",
  input_flow_limit="0W",output_flow_limit=reactor.peak_mw.."MW",drain="0W"}
gen.energy_production,gen.energy_usage="0W","0W"
gen.working_sound=nil
data:extend{gen}
local function loop(key,src,w,h,cols,count,up,speed,blend)
  data:extend{{name="vitrea-power-"..key,type="animation",filename=assets..src..".png",
    width=w,height=h,frame_count=count,line_length=cols,scale=.5,animation_speed=speed,
    shift={0,-up-3/64},draw_as_glow=true,blend_mode=blend or "normal"}}
end
-- Keep the receiver's original 16 / .36 tick period at the higher sample rate.
loop("heat","kiln/active",192,256,9,45,2.5,45*.36/16)
loop("run","dynamo/run",192,192,8,48,.5,1)
loop("exchange","dynamo/exchange",192,192,12,96,.5,1)
loop("loaded","dynamo/loaded",192,192,1,1,.5,1)
loop("pulse","spectrum/pulse",128,128,8,32,1.25,1,"additive")
