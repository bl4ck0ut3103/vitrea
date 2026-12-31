-- Data-stage noise and scripted outcrops share these settings. Multipliers
-- apply to wild deposits only. The landing site never uses these sliders.
local O=require("shared.config.options")
local W={}
W.ores={
  frequency=O.double("world-resource-frequency",1,.25,4,"d-01"),
  richness=O.double("world-resource-richness",1,.25,4,"d-02"),
  prism={home=265,scale=31,cutoff=1.40,base=3500,peak=14000},
  stone={home=162,scale=45,cutoff=1.15,base=220,peak=2000},
  coal={home=180,chance=.071,base=300,peak=1100}
}
W.crystals={
  frequency=O.double("world-crystal-frequency",1,.25,4,"d-03"),
  richness=O.double("world-crystal-richness",1,.25,4,"d-04"),
  -- The unscaled ranges are also the size thresholds in older saves.
  small ={key="small", scale=.65, low= 250000, high= 500000},
  medium={key="medium",scale=.82, low= 750000, high=1500000},
  large ={key="large", scale=1,   low=2000000, high=4000000},
  small_roll=50,medium_roll=85,fast_reserve=8,
  sulfur_one_in=3,sulfur_max=4,prism_max=5,
  exposure_base=.16,exposure_bonus=.60
}
W.fissures={
  frequency=O.double("world-fissure-frequency",1,.25,4,"d-05"),
  -- One pair and one brood reef share a cell. Centre jitter must leave
  -- space for both collectors, the straight routes and the reef.
  cell_base=128.5,cell_extra=72,margin=100,
  outpost={x=1,y=0,far=650,near=450},
  -- Cumulative limits on one inclusive 1..100 roll per source.
  compact={{38,400},{100,450}},
  wide={{66,650},{100,700}},
  far={{39,600},{80,650},{100,700}},
  near={{20,500},{49,550},{76,600},{92,650},{100,700}}
}
-- Coordinates precede the seed's rotation and reflection. The third
-- coordinate of water and ore fields is the footprint radius in tiles.
W.start={
  small=192,tiny=96,primary=550,secondary=600,
  legacy={64,78,700},
  layouts={
    {a={40,-50},b={64,-90},water={-94,58,18},reef={85,-36},
     prism={85,-6,9},coal={-65,15,14},stone={49,56,14},
     sulfur={{-80,-70},{-87,-80}},carbon={-70,15}},
    {a={12,-12},b={36,-40},water={-29,29,12},reef={21,21},
     prism={-31,-14,6.5},coal={-31,-35,9},stone={-12,-28,9},
     sulfur={{-9,9},{-21,7}},carbon={-27,-37}},
    {a={9,-9},b={25,-23},water={-18,18,7},reef={12,12},
     prism={-20,-11,4.5},coal={-20,-24,5.7},stone={-8,-21,5.7},
     sulfur={{-9,9},{-21,7}},carbon={-20,-24}}
  }
}
W.cliffs={interval=90,smoothing=.36,richness=1,safe_radius=196}
return W
