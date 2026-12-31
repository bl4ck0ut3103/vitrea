-- Reserve a connected seam inside one generated chunk so an outcrop can
-- be anchored without scanning neighbouring chunks or delaying placement.
-- Jitter and erode its margins. An inland margin allows complete drill pads.
local coal=require("shared.config.worldgen").ores.coal
return function(control,noise,centered,resource,value)
  local knobs=control("coal","coal","d")
  centered("coal_spot","coal")
  local function cell(id,seed)
    noise("basin_"..id,("clamp(basis_noise{x=3.733*floor(x/32)+.217,y=5.074*floor(y/32)-.632,seed0=map_seed,seed1=%d,input_scale=1,output_scale=1.38},-1,1)"):format(seed))
  end
  cell("x",8103)
  cell("y",8106)
  cell("radius",8107)
  cell("slant",8108)
  noise("carbon_x","x-32*floor(x/32)-16-3*vt_basin_x")
  noise("carbon_y","y-32*floor(y/32)-16-3*vt_basin_y")
  noise("carbon_r","sqrt((vt_carbon_x+vt_carbon_y*.31*vt_basin_slant)^2+vt_carbon_y^2*1.38)")
  noise("carbon_erosion","clamp(.19*vt_breccia+.54*vt_rim,-.27,.25)")
  noise("carbon_scatter","63.409*basis_noise{x=3.73*floor(x/32)+.217,y=5.29*floor(y/32)-.632,seed0=map_seed,seed1=8109,input_scale=1,output_scale=1}")
  noise("carbon_roll","vt_carbon_scatter-floor(vt_carbon_scatter)")
  noise("carbon_probability",coal.chance.."*("..knobs.frequency..")^0.80")
  noise("carbon_radius","clamp(7.5+1.65*vt_basin_radius+slider_to_linear("..knobs.size..",-3,3),4.6,10.5)")
  noise("carbon_margin","12-max(abs(x-32*floor(x/32)-16),abs(y-32*floor(y/32)-16))")
  local score="min(vt_carbon_margin,vt_carbon_probability-vt_carbon_roll,1-vt_carbon_r/vt_carbon_radius+vt_carbon_erosion)"
  -- Preserve the original home field and its richness on all map sizes.
  resource("coal","coal","vt_coal_spot + vt_start_rim",score,
    coal.home.."*(0.4+max(0,vt_coal_spot))*"..value(1,2.5,6),
    coal.base.."+"..coal.peak.."*max(0,1-vt_carbon_r/vt_carbon_radius)",knobs)
end
