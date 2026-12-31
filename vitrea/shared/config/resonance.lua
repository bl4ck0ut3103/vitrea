-- The same storm clock drives the simulation, sensor and progress bar.
local reactor=require("shared.config.power").reactor
local R={
  storm={period_minutes=20,duration_seconds=90,fade_seconds=5},
  sensitivity={limit=10,ground=3.3,storm=4.95,light=1.65},
  light_radius=6,light_falloff=2.5, -- chunks
  suppression_limit=.5,suppression_scale=5,
  spread=.6,max_spread=.9,retained=.979,cutoff=.005
}
local storm=R.storm
storm.calm_seconds=storm.period_minutes*60-storm.duration_seconds
assert(storm.calm_seconds>0 and storm.fade_seconds>0 and 2*storm.fade_seconds<=storm.duration_seconds,
  "Invalid Vitrea storm duration or fade")
assert(R.retained>0 and R.retained<1 and R.max_spread<=1 and R.spread>0 and R.cutoff>0
  and R.light_radius%1==0 and R.light_radius>0 and R.light_falloff>0, "Invalid resonance propagation")

-- Full-load vibration per minute and night light at 550 nm.
R.rates={
  ["vitrea-resonance-beacon"]={900,0},
  ["vitrea-crystal-excavator"]={120,0},["vitrea-light-collector"]={2,5},
  ["vitrea-glassworks"]={35,15},["vitrea-amplifying-splitter"]={75,40},
  ["vitrea-wavelength-converter"]={60,30},["vitrea-light-boiler"]={16,10},
  ["vitrea-diamond-press"]={65,0},["vitrea-solar-kiln"]={80,20},
  ["vitrea-fissure-dynamo"]={180,35},["vitrea-spectrum-reactor"]={400,100},
  ["chemical-plant"]={8,0},["big-mining-drill"]={35,0},
  ["assembling-machine"]={5,0},["mining-drill"]={10,0},
  furnace={4,0},generator={12,0},inserter={.1,0},lamp={0,1},radar={0,2}
}
R.coupling={
  ["vt-crystal-ridge"]=1.5,["vt-crystal-reef"]=1.3,["vt-glass-crest"]=1.2,
  ["vt-mica-shale"]=1.1,["vt-quartz-dust"]=.75,["vt-dune"]=.5,["vt-dune-crest"]=.5,
  water=.2,deepwater=.2,["out-of-map"]=0,["vitrea-resonance-dampening-foundation"]=.25
}
function R.storm_text(key)
  local function gain(factor) return string.format("%.0f",(factor-1)*100) end
  return {key,tostring(storm.duration_seconds),tostring(storm.period_minutes),
    gain(R.sensitivity.storm/R.sensitivity.ground),gain(reactor.storm_gain)}
end
return R
