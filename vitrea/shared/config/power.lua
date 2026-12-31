-- Internal balance values. The prototypes and the running machines use
-- the same units here, regardless of the save's optical signal threshold.
local P={
  kiln={rated_mw=300,nauvis_input_mw=80,storage_gj=5},
  dynamo={rated_mw=550},
  reactor={rated_mw=1200,storm_gain=1.25,full_signal=.8,signal_discount_per_level=.03},
  crystal_seconds=120,
  optical={
    standby_mw=100,amplifier_mw=1000,extra_outlet=.5,
    doubling_nm=50,maximum_saving=.4,remaining_per_level=.85,
    surcharge_min_mw=10000,surcharge_max_mw=40000,surcharge_exponent=6,
    hold_ticks=18,recharge_factor=2,minimum_headroom=.04,
    converter_flow_gw=75,amplifier_flow_gw=110
  }
}

-- A normal crystal lasts equally long at each generator's rated output.
-- Storms boost the reactor's grid offer without increasing crystal wear.
P.dynamo.cell_gj=P.dynamo.rated_mw*P.crystal_seconds/1000
P.reactor.cell_gj=P.reactor.rated_mw*P.crystal_seconds/1000
P.reactor.peak_mw=P.reactor.rated_mw*P.reactor.storm_gain
return P
