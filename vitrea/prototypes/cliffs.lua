-- Native cliffs preserve the grid, corner collision, pathfinding,
-- deconstruction and projectile handling of Cliff Explosives. Their
-- geology and all 20 joins are unique to Vitrea.
local config=require("shared.config.worldgen").cliffs
local id="vitrea-crystal-cliff"
local wall=table.deepcopy(data.raw.cliff.cliff)
wall.name=id
wall.icon="__vitrea__/icons/crystal-cliff.png"
wall.icon_size=64
wall.icons=nil
wall.cliff_explosive="cliff-explosives"
wall.deconstruction_alternative="cliff"
wall.factoriopedia_simulation=nil
wall.map_color={r=54,g=37,b=79}
local sides={north_to_south=true,south_to_north=true,east_to_west=true,west_to_east=true}
for direction,segment in pairs(wall.orientations) do
  segment.pictures_lower=nil
  segment.pictures={}
  for i=1,(sides[direction] and 4 or 2) do
    local path="__vitrea__/graphics/cliffs/"..direction.."-"..i
    segment.pictures[i]={layers={
      {filename=path..".png",width=480,height=480,scale=.5,shift={0,-.68}},
      {filename=path.."-shadow.png",width=544,height=448,scale=.5,shift={.94,0},
       draw_as_shadow=true,tint={0,0,0,.46}}
    }}
  end
end
data:extend{wall}

local mg=data.raw.planet.vitrea.map_gen_settings
mg.cliff_settings={name=id,cliff_elevation_0=10,cliff_elevation_interval=config.interval,
  cliff_smoothing=config.smoothing,richness=config.richness}
local function field(key,expression)
  local name="vt_"..key
  data:extend{{type="noise-expression",name=name,expression=expression}}
  return name
end
-- Trace one quartz-bearing shear plane on the existing fold. Its ridges
-- follow the same strata as the terrain instead of cutting across them.
mg.property_expression_names.cliff_elevation=field("cliff_elevation","10 + 16*(vt_relief + .21*vt_fold)")
-- Intersecting saddles, warped by the same wind field as the dunes, leave
-- natural walking-width gaps. Keep the starter basin, all sources, light
-- routes, wet ground, reef nests and resource access clear.
field("cliff_pass","min(abs(sin(x/32 + .75*vt_wind)),abs(sin(y/37 + .62*vt_fold)))")
field("cliff_coal","(vt_carbon_probability>vt_carbon_roll)*(vt_carbon_r<vt_carbon_radius+9)")
mg.property_expression_names.cliffiness=field("cliffiness",
  "10*(distance>max("..config.safe_radius..",1.22*starting_area_radius+12))*(vt_optics>11)*(1-vt_starter_optics)"..
  "*(vt_nest>22)*(vt_oasis < -.17)*(1-vt_cliff_coal)*(vt_prism_score < -.13)*(vt_stone_score < -.12)"..
  "*(vt_cliff_pass>.16)*(vt_rim<.24)")
