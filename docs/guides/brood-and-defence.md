# The Glass Brood and outpost defence

[Vitrea](../../README.md) · [All guides](../../README.md#guides)

Bring gun turrets and magazines on your first trip. The Glass Brood takes double damage from bullets. Laser turrets and flamethrowers can't hurt it. Later, a Prism turret can hold a pack still while your guns fire into it.

![A Prism turret fires at the tall Thrower nest. Below it, a gun turret fires at the swarm against the wall. The low Runner nest is on the left.](../images/brood.jpg)

## Defend the first Glassworks

1. Open the map's pollution layer. On Vitrea it shows **Seismic Resonance**, the vibration that spreads from working machines. With live radar coverage, a gold pulse marks a nest the vibration has reached.
2. Run a wall across the approach from the nests. Overlap the guns' firing arcs and check that they reach well past the wall. Shard throwers can hit a turret from the other side.
3. Cover the collectors and the guides leading to the Glassworks. A pack can head straight for the optics. Keep spare guides on hand and feed the guns from a local stock of magazines.
4. Watch the first night before you expand. Lamps and active optics can attract the Brood after dusk, even where the vibration overlay looks clear. In full darkness the attackers also move 10% faster.

## Set up an optional perimeter alarm

Factorio gives you the usual alerts when the Brood damages or destroys buildings. For advance notice, wire **one powered Light collector** to a programmable speaker. Set it to sound at `A ≥ 144`. Within 160 tiles the collector reports the highest alert on `A` and the earliest launch on `W`. Combining several collectors on the same wire adds their values and can set off a false alarm.

| Reading | What to do |
| --- | --- |
| `A` is climbing | Check the map. Pause nearby growth and noisy machinery while the alert can still fall. |
| `A ≥ 144` | A swarm is gathering. Check ammunition and repair gaps in the wall. |
| `A = 180` | The colony commits to an attack. Shutting down the factory now won't cancel it. |
| `W` counts down from 15 | Seconds until the pack **leaves the colony**. Travel time comes afterwards. |

A zero on `W` can mean the pack is already on its way. If every signal disappears, check the collector's power. Its beam still works when the scanner loses electricity.

### How many are coming?

The collector reports Vitrea's planet-wide evolution on `E` and darkness on `D`. Both round to the nearest percent, so an `E` of 15 can mean you're still just below the next threshold. Each colony rolls a wave size at launch. Dusk and dawn give intermediate numbers.

| Vitrea evolution | Daylight | Full darkness |
| --- | ---: | ---: |
| Below 15% | 24–48 | 40–72 |
| 15% to under 35% | 40–72 | 64–110 |
| 35% to under 60% | 64–110 | 96–160 |
| 60% to under 85% | 96–150 | 140–220 |
| 85% and up | 128–180 | 180–256 |

They emerge in groups of up to eight. A colony can have at most 256 raiders out at once, so a second wave may be smaller. Neighbouring colonies can attack at the same time.

## Pick your targets

- **Runner nests** are low and ribbed. They hatch fast melee attackers. From 35% evolution they can also send armoured mirrorbacks that soak up shots at the front of a pack.
- **Thrower nests** have tall chimneys. Their young fire shards over walls from 12 to 18 tiles away, depending on size. If your guns keep losing ground to ranged fire, clear these nests first.
- **Crystal worms** stay put and guard the colony. Their range rises from 22 to 40 tiles. Big and behemoth worms can hit several nearby targets with splinters. Spread out when you approach.
- **Brood carriers** travel with escorts to start a new colony. Watch for the carrier alert in areas you can see live. Once they reach the site, the escorts spend 30–90 seconds guarding it before digging begins. Kill the carriers before they burrow. They can't fight back.

Clearing a nest contributes to evolution on Vitrea. Removing the last Thrower nest stops that colony from hatching more throwers, but any surviving Runner nests can still launch a wave.

## Supply the firing line

Both Vitrean magazines fit ordinary gun turrets and hold ten shots. Place the guns at the end of a long approach so each round can hit several enemies in line.

| Research | Ingredients | Base damage per shot against the Brood, in hit order |
| --- | --- | --- |
| Quartz sabot ammunition | 1 piercing rounds magazine, 24 quartz sand and 3 seed crystals for 1 magazine | 20, then 10 |
| Crystal lance ammunition | 10 Quartz sabot magazines, 1 prismatic crystal, 80 quartz sand, 10 seed crystals and 2 steel plates for 10 magazines | 28, 16, 8, then 4 |

Research Quartz sabot ammunition after Military 2 and Optical processing. Three runs of Sand washing supply the quartz and seeds for one magazine. Once you've unlocked the Crystal excavator and military science, research Crystal lance ammunition. Set aside some whole prismatic crystals before crushing the rest.

### Add a Prism turret

Research **Prism turret** after Optical science pack and Laser turret. Build one from 3 laser turrets, 6 prism cores, 10 processing units and 20 steel plates. Its 36-tile range lets it fire over the front row. Each shot costs 3 MJ and deals 60 base damage to the primary target. The flash briefly stops nearby creatures from moving or attacking.

| Upgrade | Starting value | Level 1 | Level 2 |
| --- | ---: | ---: | ---: |
| Flash radius around the hit | 2 tiles | 3 tiles | 4 tiles |
| Blind duration | 0.3 s | 0.5 s | 0.6 s |
| Time between shots | 3 s | 2 s | 1.5 s |

Research each row separately. If runners slip past the edges of the flash, widen it first. Keep the gun turrets supplied, as the flash itself does no damage to the rest of the pack.

## Quiet the mine or draw a pack to the wall

A working Crystal excavator on ordinary concrete emits 120 vibration units per minute. Research **Seismic Insulation** and cover its whole 7 × 7 footprint with Resonance Dampening Foundation. That takes 49 tiles and cuts the rate to 30. Five levels of Resonance Suppression reduce it again to 22.5. Partial paving helps in proportion to the area covered.

If attacks still spike at night, put a Seismic sensor beside the outpost. It reads vibration on `R` and artificial light on `L` without power. Paving leaves the light unchanged. Try switching off unnecessary lamps and running bright optics during the day.

The sensor also forecasts a 90-second storm every 20 minutes. Nests become 50% more sensitive to vibration during the storm. The storm itself deals no damage.

After Seismic sensor and Seismic Insulation, research **Resonance beacon**. Place one inside the perimeter near the guns and give it a switchable 25 MW supply. Only the strongest beacon competes with the normal target, and even then the pack may head for your machines. Watch the map for other nests waking up. Cut the power if more colonies start responding and allow time for vibration to fade.

## Keep a nest for Resonant growth

Once you've researched **Optical science pack**, you can grow twice as many prism cores per minute near a live nest. Keep a nest outside turret range and protect the lines that feed the Glassworks. Resonant growth alerts the colony faster.

1. Place the Glassworks more than 130 tiles east, west, north **or** south of the map origin. At coordinates `(100, 100)` you're still inside the landing zone. At `(140, 0)` you're outside it.
2. Check that the machine's centre is within 112 tiles of a hostile living nest. A worm or an empty nest site won't work.
3. Feed two adjacent sides from separate fissures at 30% signal or higher. Choose **Resonant growth** and supply twice the ingredients per craft.

At crafting speed 3 with no wavelength modifier or modules, a Glassworks gets the following results with its built-in 50% productivity.

| Recipe | Quartz sand + seeds per craft | Time per craft | Cores per minute |
| --- | ---: | ---: | ---: |
| Crystal growth | 8 + 1 | 10 s | 9 |
| Resonant growth | 16 + 2 | 15 s | 18 |

Resonant growth uses eight seeds per minute instead of six. You get 50% more cores per seed. If the last nest in range dies, switch the recipe back to **Crystal growth** to restart production.

[Crystal mining](crystal-mining.md) · [Light network](light-network.md) · [Power and circuits](power-and-circuits.md) · [Science and exports](science-and-exports.md)
