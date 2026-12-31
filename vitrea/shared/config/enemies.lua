-- Percentages in the startup menu, factors in the simulation. These
-- settings scale Vitrea only. The map's own enemy switches still apply.
local O=require("shared.config.options")
local E={}
E.beacon_mw=25
local day=O.int("brood-day-wave-size",100,25,150,"c-01")/100
local night=O.int("brood-night-wave-size",100,25,150,"c-02")/100
E.guard_rate=O.int("brood-guard-spawn-rate",100,25,200,"c-03")/100
E.expansion_cooldown=O.int("brood-expansion-cooldown",100,50,200,"c-04")/100
E.evolution_rate=O.int("brood-evolution-rate",100,0,200,"c-05")/100
-- Weights applied to the map's own evolution factors on Vitrea.
E.pressure={time=.15,vibration=.50,light=.10,destroy=.25}

-- Evolution at birth for small, medium, big and behemoth variants.
E.thresholds={
  runner={0,.15,.50,.90},thrower={0,.25,.60,.95},
  heavy={.35,.60,.80,.98},worm={0,.25,.70,.98}
}
E.tier_share={0,.98,.79,.43}
-- Ranged and Mirrorback shares in percent at 0, 25, 50, 75 and 100%.
E.mix={{10,0},{20,0},{22,3},{25,5},{28,7}}
E.host={threshold=.70,initial=.03,increase=.05,span=.30,radius=192,cooldown=5*3600}
E.night={speed=.10,guard_rate=.75,exposure=.25,alert=.60,expansion=.12}

-- Upper evolution bound, day min/max, night min/max. Scale the endpoints
-- before twilight interpolation and round only after the usual single roll.
E.waves={{.15,24,48,40,72},{.35,40,72,64,110},{.60,64,110,96,160},
         {.85,96,150,140,220},{1.01,128,180,180,256}}
for _,row in ipairs(E.waves) do
  row[2],row[3]=row[2]*day,row[3]*day
  row[4],row[5]=row[4]*night,row[5]*night
end
-- Expansion defaults by evolution quintile. Minutes between attempts,
-- then total party size including carriers. Custom map values take priority.
E.expansion={{30,60,10,16},{20,45,14,24},{15,30,20,36},{10,20,30,50},{5,15,40,80}}
-- Keep the existing work and population budgets independent of multipliers.
E.raid={pack=8,interval=12,colony_cap=256,surface_cap=1024}
E.guard_cap=1024
E.party_cap=100
return E
