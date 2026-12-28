-- Vitrea uses the game's native pod flight and hatch timing, including its
-- matching arrival/departure styles. The dust and optics are planet-specific.
local ids=require("__base__/prototypes/planet/procession-graphic-catalogue-types")
local graphics="__vitrea__/graphics/travel/"
local reference=data.raw.planet.nauvis
local catalogue=table.deepcopy(reference.procession_graphic_catalogue)
local sheets={}
for _,entry in ipairs(catalogue) do sheets[entry.index]=entry end
local function cover(key,name,width,height)
  local entry=assert(sheets[key],"Missing travel catalogue index "..key)
  entry.sprite={filename=graphics..name..".png",width=width,height=height,
    priority="medium",flags={"procession-cover"}}
end
local layers={"planet_cloudscape","planet_cloudscape_lvl0","planet_cloudscape_lvl1",
  "planet_cloudscape_lvl2","planet_cloudscape_lvl3"}
for i,key in ipairs(layers) do
  local h=i==1 and 896 or 672
  cover(ids[key],"haze-"..(i-1),896,h)
  cover(ids[key.."_mask"],"depth-"..(i-1),448,h/2)
end
cover(ids.planet_tint,"tint",16,16)

local arrival=table.deepcopy(data.raw.procession["platform-to-planet-b"])
arrival.name="vitrea-quartz-descent"
local function incoming(timeline,ground)
  -- The lowest dust layer bends east. Wind at altitude runs across the
  -- descent, revealing the terrain in successive bands instead of one wipe.
  local wind={
    [ids.planet_cloudscape]={1.75,-4.6},
    [ids.planet_cloudscape_lvl0]={-.9,-5.3},
    [ids.planet_cloudscape_lvl1]={-1.6,-4.2},
    [ids.planet_cloudscape_lvl2]={-2.25,-3.65},
    [ids.planet_cloudscape_lvl3]={-2.85,-3.2}
  }
  for _,layer in ipairs(timeline.layers) do
    local motion=layer.type=="cover-graphic" and layer.graphic and wind[layer.graphic.catalogue_id]
    if motion then
      for _,f in ipairs(layer.frames) do
        if f.offset and f.timestamp>100 then f.offset=motion end
      end
    end
  end
  -- A short diffraction arc passes behind the passenger during the first
  -- braking burn, then reappears near the lower edge of the quartz dust.
  table.insert(timeline.layers,{
    type="single-graphic",render_layer="air-object",secondary_draw_order=-8,
    relative_to="pod",is_passenger_only=true,rotates_with_pod=false,
    graphic={type="sprite",sprite={filename=graphics.."corona.png",width=384,height=384,
      blend_mode="additive",draw_as_glow=true,scale=.5}},
    frames={{timestamp=0,opacity=0,scale=.6},
      {timestamp=166,opacity=0,scale=.6},
      {timestamp=207,opacity=.56,scale=.94},
      {timestamp=241,opacity=.17,scale=1.14},
      {timestamp=280,opacity=0,scale=1.25},
      {timestamp=320,opacity=.04,scale=.8},
      {timestamp=350,opacity=.36,scale=1.1},
      {timestamp=393,opacity=0,scale=1.58}}
  })
  if ground then
    -- Play just once while the thrusters blow loose grains off the ground.
    -- A landing pad is sealed, so station deliveries omit the wash.
    table.insert(timeline.layers,{
      type="single-graphic",render_layer="air-object",secondary_draw_order=-9,
      relative_to="ground-origin",is_passenger_only=false,rotates_with_pod=false,
      animation_driven_by_curve=true,start_time=505,end_time=600,
      graphic={type="animation",animation={filename=graphics.."wash.png",
        width=320,height=208,frame_count=32,line_length=8,scale=.64}},
      frames={{timestamp=505,frame=0},{timestamp=599,frame=31}}
    })
  end
end
incoming(arrival.timeline,false)
incoming(arrival.ground_timeline,true)
data:extend{arrival}
local planet=table.deepcopy(reference.planet_procession_set)
planet.arrival={arrival.name}
return {planet=planet,platform=table.deepcopy(reference.platform_procession_set),catalogue=catalogue}
