local world=require("shared.config.worldgen")
local vents=world.fissures
local mg = {property_expression_names={}, autoplace_controls={},
  autoplace_settings={tile={settings={}},entity={settings={},treat_missing_as_default=false},decorative={settings={}}}}
local function noise(id, expr)
  data:extend{{type="noise-expression",name="vt_"..id,expression=expr}}
  return "vt_"..id
end
local function field(id, seed, scale, n, rate)
  return noise(id, ("multioctave_noise{x=x,y=y,seed0=map_seed,seed1=%d,octaves=%d,persistence=0.56,input_scale=%s/%d,output_scale=0.75}"):format(seed,n or 3,rate or "1",scale))
end
-- These are planet-specific map controls. Changing Vitrea must never change
-- an ore setting on Nauvis. Keep the starter deposits and vents independent
-- of every slider, even when importing a map exchange string with zeroes.
local function control(key,id,order,kind)
  local name="vitrea_"..key
  local label=kind and {"vitrea-map."..kind} or {"entity-name."..id}
  data:extend{{type="autoplace-control",name=name,category="resource",
    order="z[vitrea]-"..order,richness=not kind,can_be_disabled=false,
    localised_name={"","[entity="..id.."] ",label},
    localised_description={"vitrea-map."..(kind or "deposit").."-description"}}}
  mg.autoplace_controls[name]={}
  -- Keep low-level scripts and old saves in the same range as the sliders.
  local config=kind and world[kind] or world.ores
  local function value(axis)
    local scale=config[axis]
    -- Keep the original noise strings at 1x. The map sliders still set
    -- the per-resource value within the same supported range.
    local factor=scale and scale~=1 and "*"..scale or ""
    return "clamp(control:"..name..":"..axis..factor..",1/6,6)"
  end
  return {frequency=value("frequency"),size=value("size"),richness=value("richness")}
end
local fissure_control=control("light_fissures","vitrea-light-fissure","c","fissures")
local group_control=control("crystal_groups","vitrea-prismatic-crystal","b","crystals")
local start=require("shared.compact-start")
-- These constants are folded once when the generator is compiled. Keep
-- normal seeds untouched, including the starter's eight orientations.
noise("narrow_map","min(map_width,map_height)<"..start.small)
noise("tiny_map","min(map_width,map_height)<"..start.tiny)
local function value(a,b,c)
  return ("(%s+(%s)*vt_narrow_map+(%s)*vt_tiny_map)"):format(a,b-a,c-b)
end
local function axis(key,i)
  local l=start.layouts
  return value(l[1][key][i],l[2][key][i],l[3][key][i])
end
local function distance_to(key)
  return ("sqrt((vt_u-%s)^2+(vt_v-%s)^2)"):format(axis(key,1),axis(key,2))
end
local function centered(id,key,r)
  return noise(id,"1-"..distance_to(key).."/"..(r or axis(key,3)))
end
-- A continuous periodic material preserves cracks across tile boundaries.
-- Keep Factorio's transition masks, walking sounds and water edge handling.
local spans={["glass-crest"]=8,
             ["brood-nest"]=8,["brood-heart"]=4}
local layer=36
local function tile(name,template,rgb,expr,tint)
  local t=table.deepcopy(data.raw.tile[template])
  t.name="vt-"..name
  t.map_color=rgb
  t.tint=tint
  layer=layer+1
  t.layer=layer
  -- Keep the optical placement and reserved area, sharing the surrounding
  -- shale's texture coordinates so the cracks alone mark the source.
  local bed=(name=="light-halo" or name=="light-fissure") and "shale-basin" or name
  local span=spans[bed] or 16
  t.variants={transition=t.variants.transition,
    material_background={picture="__vitrea-graphics-2__/graphics/strata/"..bed..".png",scale=.5,count=1},
    material_texture_width_in_tiles=span,material_texture_height_in_tiles=span}
  t.factoriopedia_alternative=nil
  if name=="light-fissure" then t.allows_being_covered=false end
  t.autoplace={default_enabled=false,probability_expression=expr}
  t.order="z[vitrea]-"..name
  t.next_direction=nil
  data:extend{t}
  mg.autoplace_settings.tile.settings[t.name]={}
end
-- Eight axis-aligned orientations, with all distances measured in tiles.
noise("flip","map_seed_small & 1")
noise("u","(floor(x)*(1-vt_flip)+floor(y)*vt_flip) * (1-(map_seed_small & 2))")
noise("v","(floor(y)*(1-vt_flip)+floor(x)*vt_flip) * (1-(map_seed_small & 4)/2)")
field("relief",3201,217,4)
field("wind",3202,111,3)
field("sand",3203,61,3)
field("dust",3204,17,3)
field("grit",3205,6,2)
field("fold",3206,84,3)
noise("rim","clamp(vt_dust * 0.21 + vt_grit * 0.12,-0.28,0.28)")
centered("basin","prism",value(42,19,12))
noise("drift","sin((x+0.38*y)/5 + 2.4*vt_sand + 0.6*vt_dust)")
noise("dune","max(vt_wind*0.68 + vt_sand*0.47, 0.83*vt_basin) + vt_drift*0.14 + vt_rim*0.5")
noise("ridge","abs(vt_relief + vt_fold*0.21 + vt_rim*0.22)")
noise("wild","clamp((distance-118)/45,0,1)")
-- Vent pairs, dry corridors and the associated nest share one cell. The
-- outer 100 tiles accommodate both collectors, the dry path and the nest.
-- One pair per 400 x 400 tiles by default. Keep the frequency slider useful
-- at both ends without crowding the protected landing zone.
noise("cell","2*floor("..vents.cell_base.."+"..vents.cell_extra.."/("..fissure_control.frequency..")^0.60)")
noise("spread","floor(0.5+slider_to_linear("..fissure_control.size..",-3,3))")
noise("cx","floor((vt_u+vt_cell/2)/vt_cell)")
noise("cy","floor((vt_v+vt_cell/2)/vt_cell)")
noise("remote","(abs(vt_cx)+abs(vt_cy))>0")
for i=1,8 do
  noise("d"..i, ("clamp(basis_noise{x=7.113*vt_cx+8.27,y=3.719*vt_cy-5.67,seed0=map_seed,seed1=%d,input_scale=1,output_scale=1.44},-1,1)"):format(520+i))
end
noise("dx","vt_u-vt_cell*vt_cx-floor((vt_cell/2-"..vents.margin..")*vt_d1)")
noise("dy","vt_v-vt_cell*vt_cy-floor((vt_cell/2-"..vents.margin..")*vt_d2)")
noise("rot","vt_d3>0")
noise("p","(vt_dx*(1-vt_rot)+vt_dy*vt_rot)*(1-2*(vt_d4>0))")
noise("q","(vt_dy*(1-vt_rot)+vt_dx*vt_rot)*(1-2*(vt_d5>0))")
-- Allow a rare violet/blue pair only beyond the four closest outposts.
-- Both short runs fit in 12 tiles. All other pairs have one long feed
-- along the local p axis and one shorter return along q (see fissures.lua).
noise("outer","(abs(vt_cx)+abs(vt_cy))>1")
noise("compact","vt_outer*(vt_d7>0.50)*(vt_d8>0.50)*(vt_d6>0)")
noise("wide","vt_outer*(vt_d7< -0.38)")
noise("regular","1-vt_compact-vt_wide")
noise("tight","5+floor(0.5+vt_spread/3)")
-- Keep each vent in its 0.4.0 chunk. Moving a vent across an exploration
-- frontier could otherwise duplicate it, or leave its partner stranded.
-- Reconstruct the signed physical tile axis from the local cell frame.
noise("u_sign","1-(map_seed_small & 2)")
noise("v_sign","1-(map_seed_small & 4)/2")
for _,axis in ipairs{"p","q"} do
  local direction=axis=="p" and "vt_d4" or "vt_d5"
  local swap=axis=="p" and "vt_rot" or "(1-vt_rot)"
  local function along(u,v) return "("..u.."+("..v.."-"..u..")*"..swap..")" end
  noise(axis.."_sign",along("vt_u_sign","vt_v_sign").."*(1-2*("..direction..">0))")
  noise(axis.."_origin",along("vt_u*vt_u_sign","vt_v*vt_v_sign").."-vt_"..axis.."*vt_"..axis.."_sign")
end
local function extend(id,old,axis,direction,more)
  noise(id.."_old",old)
  -- Convert the origin to tiles counted in the direction of expansion.
  -- Tile -1 mirrors tile 0 around the physical chunk boundary.
  local sign="("..direction.."*vt_"..axis.."_sign)"
  local start=axis.."_origin"
  local pos=noise(id.."_pos","vt_"..start.."*"..sign.."+("..sign.."-1)/2+vt_"..id.."_old")
  local room=noise(id.."_room","31-("..pos.."-32*floor("..pos.."/32))")
  noise(id,"vt_"..id.."_old+min("..room..","..more..")")
end
extend("a","vt_regular*(39+floor(vt_d6*6)+vt_spread)+vt_compact*vt_tight+vt_wide*(60+floor(vt_d6*4)+vt_spread)",
  "p",-1,"8*vt_regular+10*vt_wide+vt_compact*(6-vt_tight)")
extend("b","vt_regular*(31+floor(vt_d7*4)+vt_spread)+vt_compact*vt_tight+vt_wide*(56+floor(vt_d4*3)+vt_spread)",
  "p",1,"8*vt_wide+vt_regular*max(0,8-vt_a_room)+vt_compact*(6-vt_tight)")
extend("h","(1-vt_compact)*(17+floor(vt_d5*3))+vt_compact*(10+floor(vt_d5*2))",
  "q",-1,"vt_compact*(12-vt_h_old)")
-- Physical map boundaries can cut a cell in half. Either the complete
-- usable pair fits (including the Glassworks footprint) or neither vent
-- spawns. Keep the starter on its dedicated compact layout.
noise("swapped","(vt_rot+vt_flip)==1")
noise("p_extent","map_width+(map_height-map_width)*vt_swapped")
noise("q_extent","map_height+(map_width-map_height)*vt_swapped")
noise("pair","vt_remote"..
  "*(abs(vt_p_origin-vt_a*vt_p_sign+0.5)<=vt_p_extent/2-1.5)"..
  "*(abs(vt_p_origin+vt_b*vt_p_sign+0.5)<=vt_p_extent/2-2.5)"..
  "*(abs(vt_q_origin+0.5)<=vt_q_extent/2-2.5)"..
  "*(abs(vt_q_origin-vt_h*vt_q_sign+0.5)<=vt_q_extent/2-1.5)")
noise("near","min("..distance_to("a")..","..distance_to("b")..")")
noise("starter_optics","(vt_u>="..axis("a",1).."-5)*(vt_u<="..axis("b",1).."+5)*(vt_v>="..axis("b",2).."-4)*(vt_v<="..axis("a",2).."+5)")
noise("far","min(sqrt((vt_p+vt_a)^2+vt_q^2),sqrt((vt_p-vt_b)^2+(vt_q+vt_h)^2))")
noise("source","min(vt_near,vt_far+999*(1-vt_pair))")
noise("optics","sqrt(vt_p^2+((vt_q+9)*1.6)^2)-65-24*vt_wide+999*(1-vt_pair)")
noise("nest","sqrt((vt_p-54)^2 + (vt_q-39)^2)+999*(1-vt_pair)")
-- Allow offshore pumps and reserve dry ground at the landing site and beam paths.
centered("lagoon","water")
noise("start_rim","vt_rim*(1-0.75*vt_narrow_map)")
-- Local depressions in lowlands can fill with water.
-- Fade out water near beam paths to avoid perfectly circular islands.
field("aquifer",3208,63,3)
noise("pool","vt_aquifer - 0.66 - 0.12*clamp(vt_relief,-1,1) + 0.32*vt_rim")
noise("shore","vt_pool - 2*clamp(1-vt_wild,0,1) - 2*clamp(1-vt_optics/32,0,1) - 2*clamp(1-(vt_nest-14)/27,0,1)")
noise("oasis","max(vt_lagoon+vt_start_rim, min((distance-145)/10, (vt_optics-5)/10, (vt_nest-17)/10, -vt_relief*0.38+0.03, vt_shore))")
field("pass",3207,90,2)
noise("seam","vt_ridge + 0.19*(1-vt_wild) + 0.19*clamp(1-vt_optics/32,0,1) + max(0,0.14-abs(vt_pass))")
noise("crag","min(vt_nest-13,0.044-vt_seam)")
-- Erosion exposes the quartz bed on rift margins and along two starter
-- terraces. Only the original pale crests interrupt optical paths.
field("breccia",3212,29,3)
noise("terrace","min(abs(vt_lagoon+0.44+vt_rim*0.89+0.08*vt_drift),abs(vt_basin-0.27+vt_rim*0.54+0.09*vt_drift)*2.1)+0.19*vt_breccia+0.12*vt_dust")
noise("reef","min(vt_seam-0.115+0.045*vt_breccia,vt_terrace-0.178)")
mg.autoplace_settings.tile.settings.water={}
mg.property_expression_names["tile:water:probability"]=noise("water","100*(vt_oasis>0)")
tile("shale-basin","dirt-4",{78,72,101},"1")
tile("mica-shale","dirt-5",{89,89,121},"2*(0.49*vt_breccia+vt_rim+0.29*vt_fold+0.12*vt_drift>0.18)")
tile("quartz-dust","sand-1",{119,102,136},"3*(vt_dune>0.21)")
tile("dune","sand-2",{139,124,161},"4*(vt_dune>0.37)")
tile("dune-crest","sand-3",{155,144,182},"5*(vt_dune>0.55)")
-- Tone the blue shore material towards the surrounding mica shale, including its transitions.
tile("lagoon-shore","dirt-3",{92,94,123},"7*(vt_oasis > -0.157+0.035*vt_grit)",{1,.84,.85})
tile("crystal-reef","dirt-6",{97,74,120},"8*(vt_reef<0)*(vt_oasis< -0.10)")
tile("crystal-ridge","dirt-7",{115,101,153},"10*(vt_crag>0)")
tile("glass-crest","sand-3",{143,135,179},"11*(vt_crag>0.033)")
tile("light-halo","dirt-4",{78,72,101},"13*(vt_source<4.2+vt_remote*vt_spread*0.42+1.04*vt_grit+0.67*vt_dust+1.3*sin((x+y*1.35)/3))")
-- A source needs space for all nine collector tiles, even on maps with
-- odd dimensions. The same predicate drives the ground and the entity.
noise("fissure_mask","(vt_source<0.5)*(floor(x)>-floor(map_width/2))*(floor(x)<floor((map_width-1)/2))*(floor(y)>-floor(map_height/2))*(floor(y)<floor((map_height-1)/2))")
tile("light-fissure","dirt-4",{252,162,72},"14*vt_fissure_mask")
tile("brood-reef","dirt-6",{128,69,102},"15*(vt_nest<10+13*vt_rim+2.6*vt_grit+1.42*sin(y*0.45+x*0.68))")
tile("brood-nest","dirt-7",{164,87,118},"16*(vt_nest<5.7+6*vt_rim+1.9*vt_grit)")
tile("brood-heart","dirt-7",{188,112,137},"17*(vt_nest<0.5)")
-- Prismatic grains are bound in a dense silica crust. Only the Vulcanus
-- machine breaks it. Keep the category separate from all ordinary ores.
data:extend{{type="resource-category",name="vitrea-crystalline"}}
require("prototypes.integration").append_once(data.raw["mining-drill"]["big-mining-drill"],
  "resource_categories","vitrea-crystalline")
-- The single permanent reference at the middle of a halo does not consume ore.
data:extend({
  {
    type="simple-entity",name="vitrea-light-fissure",flags={"placeable-neutral","not-deconstructable"},
    icon="__vitrea__/icons/light-fissure.png",order="z[vitr]-b",
    render_layer="resource",max_health=1000000,
    collision_box={{-0.09,-0.09},{0.09,0.09}},collision_mask={layers={out_of_map=true}},
    selection_box={{-0.49,-0.49},{0.49,0.49}},map_color={255,150,40},
    autoplace={default_enabled=false,probability_expression=0,richness_expression=1},
    picture={filename="__core__/graphics/empty.png",size=1}
  },
  {
    type="resource",name="vitrea-prismatic-sand",flags={"placeable-neutral"},
    icon="__vitrea__/icons/prismatic-sand.png",category="vitrea-crystalline",order="z[vitr]-a",
    minable={mining_time=1,result="vitrea-prismatic-sand"},
    collision_box={{-0.1,-0.1},{0.1,0.1}},selection_box={{-0.5,-0.5},{0.5,0.5}},
    map_color={215,145,199},mining_visualisation_tint={.83,.63,.94},
    autoplace={default_enabled=false,probability_expression=0,richness_expression=1},
    stages={sheet={filename="__vitrea-graphics-2__/graphics/strata/silica-crust.png",size=96,scale=.535,frame_count=8,variation_count=4}},
    stage_counts={320,39,14,1}
  }
})
mg.autoplace_settings.entity.settings["vitrea-light-fissure"]={}
mg.property_expression_names["entity:vitrea-light-fissure:probability"]="vt_fissure_mask"
mg.property_expression_names["entity:vitrea-light-fissure:richness"]=noise("fissure_yield","1")
noise("open","(vt_optics>5)*(vt_nest>16)*(vt_oasis < -0.055)*(vt_crag<=0)*(distance>184)")
-- Give each tile to one resource even where deposit boundaries overlap.
local occupied = "0"
local function resource(id,code,home,away,initial,rich,knobs)
  mg.autoplace_settings.entity.settings[id]={}
  local prev="entity:"..id..":"
  local score=noise(code.."_score",away)
  mg.property_expression_names[prev.."probability"]=noise(code.."_mask",
    "max(("..home..")>0,vt_open*("..score..">0)*("..occupied.."<=0))")
  occupied = noise(code.."_covered","max("..occupied..", "..score..")")
  mg.property_expression_names[prev.."richness"]=noise(code.."_yield",
    ("max(1,(distance<164)*(%s)+(distance>=164)*(%s)*(1+distance/1800)*%s)"):format(initial,rich,knobs.richness))
end
local function patch(code,seed,scale,knobs)
  -- Compress the vein field for more patches. Lower the cutoff slightly to
  -- compensate for smaller patches. Size expands the contour independently.
  field(code,seed,scale,3,"sqrt("..knobs.frequency..")")
  return ("+slider_to_linear(%s,-0.16,0.16)+slider_to_linear(%s,-0.24,0.24)"):format(knobs.frequency,knobs.size)
end
local function solid(id,code,seed,region,order)
  local deposit=world.ores[code]
  local knobs=control(code,id,order)
  centered(code.."_spot",code)
  local adjust=patch(code.."_patch",seed,deposit.scale,knobs)
  resource(id,code,"vt_"..code.."_spot + vt_start_rim",
    ("vt_%s_patch+0.055*vt_grit+(%s)-%s"):format(code,region,deposit.cutoff)..adjust,
    ("(%d)*(0.4+max(0,vt_%s_spot))*%s"):format(deposit.home,code,value(1,2.5,6)),
    ("%d+%d*max(0,vt_%s_score)"):format(deposit.base,deposit.peak,code),knobs)
end
solid("vitrea-prismatic-sand","prism",8105,"0.57*vt_dune","a")
require("prototypes.coal")(control,noise,centered,resource,value)
solid("stone","stone",8104,"0.19-vt_ridge*0.6","e")
-- Old surface settings may still reference these expressions while the
-- save loads. Their probability is zero even before configuration changes.
for _,id in ipairs{"iron","copper","oil"} do
  noise(id.."_mask","0")
  noise(id.."_yield","0")
end

-- Protect the corner chunks of the central 256 x 256 as well as the
-- 160-tile landing radius when a player raises crystal frequency.
noise("crystal_rate","1+(distance>160)*(max(abs(x),abs(y))>128)*("..group_control.frequency.."-1)")
noise("starter_reef","max(abs(vt_u-"..axis("reef",1).."),abs(vt_v-"..axis("reef",2).."))")
require("prototypes.reefs")(mg,noise)

local travel=data.raw.planet.nauvis
local routes=require("prototypes.travel")
local landing=require("prototypes.arrival")
data:extend({
  {type="surface-property", name="vitrea", default_value=0,order="z[vitrea]"},
  {
    type="planet",name="vitrea",order="d[vitrea]",subgroup="planets",
    icon="__vitrea__/icons/vitrea.png",starmap_icon="__vitrea__/graphics/vitrea.png",starmap_icon_size=512,
    gravity_pull=10,distance=14,orientation=0.825,magnitude=1.05,solar_power_in_space=344,
    map_gen_settings=mg,asteroid_spawn_influence=1,
    asteroid_spawn_definitions=routes.orbit,
    surface_properties={["day-night-cycle"]=21600,["magnetic-field"]=42,["solar-power"]=165,pressure=720,gravity=12,vitrea=1},
    planet_procession_set=landing.planet,platform_procession_set=landing.platform,
    procession_graphic_catalogue=landing.catalogue,
    persistent_ambient_sounds=travel.persistent_ambient_sounds,
    surface_render_parameters=travel.surface_render_parameters
  },
  {
    type="space-connection",name="gleba-vitrea",subgroup="planet-connections",from="gleba",to="vitrea",
    order="c[vitrea]", length=15000,shape="arc",asteroid_spawn_definitions=routes.icy
  },
  {
    type="space-connection",name="vulcanus-vitrea",subgroup="planet-connections",from="vulcanus",to="vitrea",
    order="c[vitrea]-b",length=12000,shape="line",asteroid_spawn_definitions=routes.metallic
  }
})
