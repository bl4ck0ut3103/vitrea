local dir="__vitrea__/graphics/landscape/"
local effects=require("__core__/lualib/surface-render-parameter-effects")
local planet=data.raw.planet.vitrea
-- The original render table is shared with Nauvis. Vitrea owns its copy.
local view=table.deepcopy(planet.surface_render_parameters or {})
planet.surface_render_parameters=view
view.day_night_cycle_color_lookup={
  {.24,dir.."day.png"},{.345,dir.."sunset.png"},
  {.45,dir.."night.png"},{.555,dir.."night.png"},
  {.653,dir.."dawn.png"},{.76,dir.."day.png"}
}
view.clouds=effects.default_clouds_effect_properties()
view.clouds.opacity=.19
view.clouds.movement_speed_multiplier=.87
view.shadow_opacity=.57
view.fog=effects.default_fog_effect_properties()
view.fog.fog_type="gleba"
view.fog.tick_factor=.0000038
view.fog.color1={.38,.36,.63,.16}
view.fog.color2={.60,.55,.80,.19}
for _,tile in ipairs{"quartz-dust","shale-basin","dune"} do
  data.raw.tile["vt-"..tile].lowland_fog=true
end

local function rocks(name,atlas,size,radius)
  local renders={}
  for i,k in ipairs{.85,.94,.71,1,.77,.91} do
    local path=dir..atlas.."-"..i
    if atlas=="obsidian" then k=k*.82 end
    if atlas=="yardang" then k=k*.93 end
    renders[i]={layers={
      {filename=path..".png",width=320*size,height=288*size,shift={0,-.83*k*size},scale=.5*k},
      {filename=path.."-shadow.png",width=416*size,height=224*size,shift={1.05*k*size,0},
       draw_as_shadow=true,scale=.5*k,tint={0,0,0,.49}}
    }}
  end
  local d={type="optimized-decorative",name="vitrea-"..name,order="z[vitrea]-"..atlas,
    pictures=renders,render_layer="lower-object-above-shadow",grows_through_rail_path=false,
    collision_box={{-radius,-radius*.6},{radius,radius*.6}}}
  if atlas=="yardang" then
    -- Thin local wisps stripped from the lee sides of the wind-cut stones.
    -- Native particles are restricted to decoratives visible in this view.
    d.stateless_visualisation={
      count=2,period=331,particle_tick_offset=153,probability=.74,
      begin_scale=.7,end_scale=1.6,offset_x={-1,.5},offset_y={-.9,.2},
      speed_x={.006,.014},speed_y={-.004,.001},affected_by_wind=true,
      fade_in_progress_duration=.31,fade_out_progress_duration=.52,
      render_layer="smoke",animation={filename=dir.."veil.png",width=384,height=128,scale=.97}
    }
  end
  data:extend{d}
end
rocks("obsidian","obsidian",1,1.31)
rocks("yardang","yardang",1,1.26)
rocks("glass-shards","shards",.5,.57)

local strata="__vitrea-graphics-2__/graphics/strata/"
for i=1,7 do
  for row,colour in ipairs{"violet","blue","aqua","lime","orange","scarlet","red"} do
    data:extend{{type="sprite",name="vitrea-fault-"..colour.."-"..i,filename=strata.."fissures.png",
      x=(i-1)*320,y=(row-1)*320,size=320,scale=.25,draw_as_glow=true}}
  end
  data:extend{{type="animation",name="vitrea-fault-glint-"..i,filename=strata.."fissure-glints.png",
    y=(i-1)*8*64,width=96,height=64,line_length=12,frame_count=96,scale=.5,shift={0,.15625},
    blend_mode="additive",draw_as_glow=true}}
end
for name,size in pairs{facet={96,96},caustic={224,128},["sand-glint"]={32,32}} do
  data:extend{{type="animation",name="vitrea-"..name,filename=dir..name..".png",
    width=size[1],height=size[2],frame_count=24,line_length=6,scale=.5,draw_as_glow=true,blend_mode="additive"}}
end
