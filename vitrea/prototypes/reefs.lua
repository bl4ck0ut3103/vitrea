-- Large outcrops are converted into finite resources on chunk generation.
-- Their old decorative name also lets us convert previously explored reefs.
local crystal=require("shared.config.worldgen").crystals
return function(mg,noise)
  local function jitter(axis,seed)
    -- Keep centres inside each chunk so the entire 7x7 footprint is
    -- generated before placement, regardless of chunk exploration order.
    local u="(floor("..axis..")-32*floor("..axis.."/32))"
    return ("(%s-10*floor(%s/10)==4+clamp(floor(1.5+2.9*basis_noise{x=floor(x/10),y=floor(y/10),seed0=map_seed,seed1=%d,input_scale=0.91,output_scale=1}),0,2))"):format(u,u,seed)
  end
  noise("outcrop",jitter("x",881).."*"..jitter("y",882))
  noise("barren","(max(vt_prism_mask,vt_coal_mask,vt_stone_mask)<=0)")
  noise("shelf","vt_barren*(1-vt_starter_optics)*(vt_optics>5)*(vt_source>6)*(vt_nest>14)*(distance>44)*(vt_oasis< -0.12)")
  noise("exposed","clamp(0.7-3*vt_reef+0.38*vt_grit-0.47*vt_breccia,0,1)")
  -- Resolve each size to sparse, separate candidates before decorative
  -- competition. A high scree probability must not suppress all outcrops.
  local function scatter(seed,density)
    return ("(random_penalty{x=x,y=y,seed=%d,source=1,amplitude=1}>1-(%s))"):format(seed,density)
  end
  local ridge={"vt-crystal-reef","vt-crystal-ridge","vt-glass-crest"}
  local slopes=table.deepcopy(ridge)
  for _,id in ipairs{"mica-shale","dune","quartz-dust","dune-crest","shale-basin","lagoon-shore"} do
    slopes[#slopes+1]="vt-"..id
  end
  local function formation(id,family,w,shift,footprint,tiles,score)
    local pictures={}
    for i=1,6 do
      local dir="__vitrea__/graphics/reefs/"..family.."-"..i
      local scale=({.96,.79,.64,1,.72,.90})[i]
      -- The background chips must stay much smaller than a Small mine site.
      if family=="medium" then scale=scale*.48 end
      if family=="small" then scale=scale*.73 end
      pictures[i]={layers={
        {filename=dir..".png",width=w,height=w,scale=.5*scale,shift={0,-shift*scale}},
        {filename=dir.."-shadow.png",width=w*1.5,height=w*2/3,scale=.5*scale,shift={shift*scale*1.4,0},
         draw_as_shadow=true,tint={0,0,0,.46}}
      }}
    end
    local name="vitrea-crystal-"..id
    data:extend{{type="optimized-decorative",name=name,order="z[vitrea]-"..family,
      render_layer="lower-object-above-shadow",pictures=pictures,
      collision_box={{-footprint,-footprint},{footprint,footprint}},
      autoplace={default_enabled=false,tile_restriction=tiles,placement_density=1,
        probability_expression=id=="spire" and score or "(vt_starter_reef>3)*"..score,
        richness_expression=1}}}
    mg.autoplace_settings.decorative.settings[name]={}
  end
  formation("scree","shale",192,.625,.74,slopes,
    "vt_barren*(vt_source>3)*(vt_nest>7)*(1-vt_outcrop)*"..scatter(886,
      "0.009+0.070*clamp(vt_grit+vt_dust*0.49,0,1)^2+0.027*(vt_oasis> -0.22)"))
  formation("spire","large",384,1.25,1.58,slopes,
    "max(vt_starter_reef<0.5,(vt_starter_reef>9)*vt_shelf*vt_outcrop*(vt_reef<0.025*max(0,vt_crystal_rate-1))*"..
      scatter(883,"min(1,vt_crystal_rate*("..crystal.exposure_base.."+"..crystal.exposure_bonus.."*vt_exposed))")..")")
  formation("cluster","medium",192,.625,.87,slopes,
    "vt_shelf*(1-vt_outcrop)*"..scatter(884,"0.0014+0.042*vt_exposed^3"))
  formation("shards","small",96,.3125,.38,slopes,
    "vt_barren*(vt_source>2)*(vt_nest>10)*(1-vt_outcrop)*"..scatter(885,"0.009+0.093*vt_exposed^2+0.08*(vt_source<7)"))
end
