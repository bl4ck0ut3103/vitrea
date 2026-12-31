-- One spectrum for collector sites, guides, power plants and resonance.
-- Violet and deep red are brightened for visibility against Vitrea's rock.
local O=require("shared.config.options")
local optics=require("shared.config.optics")
local W={bands={},nms={},list={
  {nm=400,key="violet", hue={.71,.19,1,1},    range=12,  bonus=25,   loss=.025,  bridge=2, resonance=2.5},
  {nm=450,key="blue",   hue={.13,.53,1,1},    range=16,  bonus=20,   loss=.020,  bridge=3, resonance=2},
  {nm=500,key="aqua",   hue={.035,1,.75,1},   range=32,  bonus=12.5, loss=.0125, bridge=4, resonance=1.5},
  {nm=550,key="lime",   hue={.64,1,.07,1},    range=48,  bonus=0,    loss=.010,  bridge=6, resonance=1},
  {nm=600,key="orange", hue={1,.45,.025,1},   range=96,  bonus=-20,  loss=.0075, bridge=8, resonance=.8},
  {nm=650,key="scarlet",hue={1,.17,.03,1},    range=192, bonus=-45,  loss=.004,  bridge=10,resonance=.6},
  {nm=700,key="red",    hue={1,.025,.10,1},   range=512, bonus=-90,  loss=.002,  bridge=12,resonance=.4}
}}
for i,band in ipairs(W.list) do
  local nm=band.nm
  -- The longest straight starter run is 24 standard tiles at 550 nm.
  -- Even at double attenuation it delivers over 61% signal.
  local minimum=nm>=550 and 24 or 8
  band.range=O.int("range-"..nm,band.range,minimum,512,"a-0"..i)
  band.loss=band.loss*optics.attenuation_multiplier
  local span=math.floor(band.bridge*optics.bridge_multiplier+.5)
  band.bridge=math.max(optics.min_span,math.min(optics.max_span,span))
  W.nms[i],W.bands[nm]=nm,band
end
return W
