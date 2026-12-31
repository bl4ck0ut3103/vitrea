# The Glass Brood and outpost defence

[Vitrea](../../README.md) · [All guides](../../README.md#guides)

Bring gun turrets on your first trip. They can hold the wall while you clear a path to the nests. The entire Glass Brood is immune to lasers and fire. You can [adjust raids, expansion and evolution](settings.md#the-glass-brood) for Vitrea independently.

![A Prism turret fires at the tall Thrower nest. Below it, a gun turret fires at the swarm against the wall. The low Runner nest is on the left.](../images/brood.jpg)

## Choose your weapons

These weapons work against the entire Glass Brood, including both nests, burrowing carriers and the [Crystal Swarmhost](#stop-a-crystal-swarmhost). Shotgun pellets, rockets and railgun rounds deal their usual damage even when the target's armour panel shows 100% physical or explosion resistance.

| Weapon | What to use it for |
| --- | --- |
| Gun turret or machine gun | Firearm, piercing and uranium rounds deal normal damage to the Swarmhost and double damage to the rest of the Brood. [Quartz sabot and Crystal lance magazines](#supply-the-firing-line) deal double damage to all of them. |
| Shotgun or combat shotgun | Regular and piercing shells work well up close. Load [Quartz sabot or Crystal lance shells](#shoot-through-a-swarm) to hit the runners behind the front row. |
| [Shotgun Turret](#cover-a-gap-with-a-shotgun-turret) | Fire through your walls with any of the four shell types. Keep a gun turret nearby for enemies that stay farther back. |
| Rocket launcher, rocket turret or Spidertron | Fire regular rockets at single targets. Switch to explosive rockets when a pack bunches up. The blast can catch several enemies. |
| Railgun or railgun turret | Aim down a crowded approach. One round can pass through several enemies. |
| [Prism turret](#add-a-prism-turret) | The beam damages its target. The flash briefly stops nearby attackers, giving your guns time to thin the pack. |

## Defend the first Glassworks

1. **Start at the sand patch.** Cover the Big mining drill, its power poles and the belt back to the furnaces with overlapping gun turret ranges. Load the guns before you start the drill. A break in this belt starves both glass production and sand washing.
2. **Follow the light path.** Check the Glassworks, the Light collector and every guide between them. Place guns along any exposed stretch. If you have a spare collector, a second line delivering at least 20% signal can keep the Glassworks running during repairs.
3. **Check the approaches.** Open the map's pollution layer to see **Seismic Resonance**. With live radar coverage, a gold pulse marks a nest the vibration has reached. Put walls across likely approaches and make sure the guns reach well beyond them. Shard throwers can fire over walls.
4. **Keep the guns fed.** Run an ammunition belt behind the guns and feed them with inserters. If the mine is far from the workshop, leave a chest of piercing rounds there for local resupply. Check the last turret on the belt before dusk. A full chest at the workshop tells you little about the guns at the far end.
5. **Watch the first night.** Lamps and active optics can attract the Brood even where the vibration overlay looks clear. In full darkness the attackers also move 10% faster. After a wave, repair the wall and check that sand is moving and the Glassworks still receives light.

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

If a shard is chasing you, keep moving. Each shard can fly five times its shooter's attack range. Even a turn counts towards that distance. A small thrower's shard breaks up after 60 tiles, while a behemoth worm's can travel 200. A soft click and a scatter of crystals mark the end of the chase. These fragments are harmless.

Clearing a nest contributes to evolution on Vitrea. Removing the last Thrower nest stops that colony from hatching more throwers, but any surviving Runner nests can still launch a wave. A nearby nest has no effect on the speed or yield of [Crystal growth](first-landing.md#grow-the-core).

## Stop a Crystal Swarmhost

<p align="center">
  <img src="../images/crystal-swarmhost.png" width="49%" alt="A Crystal Swarmhost opens its back plates and releases shard runners.">
  <img src="../images/shotgun-turret.jpg" width="49%" alt="A Shotgun Turret fires at an armoured attacker next to the ammunition belt.">
</p>

Watch the plates on its back. The first hit that draws blood starts a four-second hatch. Each time the plates lift and the seams light up, up to 25 small shard runners spill out. Kill the Swarmhost early to stop the remaining waves. Once all four waves have hatched, the Swarmhost can still bite, but it has no more young.

Keep the guns trained on the runners and aim rockets or a railgun at the Swarmhost. If you're fighting on foot, a combat shotgun can catch several newly hatched runners in one shot.

At 70% Vitrea evolution, each raid has a 3% chance to include one Swarmhost. The chance rises to 8% at full evolution. Larger night raids get the same single roll. After one emerges, no other Swarmhost can hatch within 192 tiles of that spot for five minutes.

## Supply the firing line

Both Vitrean magazines fit ordinary gun turrets and hold ten shots. Place the guns at the end of a long approach so each round can hit several enemies in line.

| Research | Ingredients | Base damage per shot against the Brood, in hit order |
| --- | --- | --- |
| Quartz sabot ammunition | 1 piercing rounds magazine, 24 quartz sand and 3 seed crystals for 1 magazine | 20, then 10 |
| Crystal lance ammunition | 10 Quartz sabot magazines, 1 prismatic crystal, 80 quartz sand, 10 seed crystals and 2 steel plates for 10 magazines | 28, 16, 8, then 4 |

Research Quartz sabot ammunition after Military 2 and [Prismatic extraction](first-landing.md#make-the-first-prismatic-cut). Three runs of Sand washing supply the quartz and seeds for one magazine. With military science available, follow up with Crystal lance ammunition. Set aside some whole prismatic crystals before crushing the rest.

### Shoot through a swarm

Fire down a line of runners as they come through a gap in the wall. Both shotguns scatter **18 pellets per shot**. Several pellets can hit the same runner, and each can carry on through the pack. A Quartz sabot pellet stops at its second hit. A Crystal lance pellet stops at its fourth.

| Research | Ingredients | Base damage per pellet, in hit order |
| --- | --- | --- |
| Quartz sabot shells | 1 pack of piercing shotgun shells, 24 quartz sand and 3 seed crystals for 1 pack | 12, then 6 |
| Crystal lance shells | 10 packs of Quartz sabot shells, 1 prismatic crystal, 80 quartz sand, 10 seed crystals and 2 steel plates for 10 packs | 14, 8, 4, then 2 |

Each pack gives you **10 shots**. Craft either type by hand or in an assembling machine. The shells have [their own research](science-and-exports.md#from-the-first-glass-to-the-first-shipment). You can skip the magazine research if you're fighting on foot.

The Brood takes normal pellet damage. With the combat shotgun's 50% bonus, a Quartz sabot pellet hits the first runner for 18 and the next for 9. Higher-quality shells and Physical projectile damage research raise both numbers.

Both handheld shotguns reach 15 tiles at normal quality and 22.5 at legendary. Pellets fade over the last two tiles and can still hit at the edge of that range. Against a large enemy, a single pellet can hit several body parts, such as a pentapod's leg and then its body.

On foot, keep a clear line of fire with regular or piercing shotgun shells. They can damage your walls and hit allies. Quartz sabot and Crystal lance pellets hit only enemies.

### Cover a gap with a Shotgun Turret

Put a Shotgun Turret just behind the wall where runners crowd together. Its base range is **12 tiles** and it fires one volley every **1.5 seconds** before upgrades. Keep gun turrets on either side to reach the shard throwers behind the pack. A Prism turret can hold the front row in place for the next volley.

The Shotgun Turret fits a **2 × 2** space. Load **regular shotgun shells, piercing shotgun shells, Quartz sabot shells or Crystal lance shells**. All four pass through friendly walls and past allies without hurting them when fired from this turret.

Shells from other mods may fit the turret but deal no damage. If the turret spends ammunition without hurting the target, try one of the four supported shell types.

With the two Vitrean loads, the turret fires 18 pellets at the [same base damage](#shoot-through-a-swarm) as a regular shotgun. Each pellet can still hit two or four targets.

Research **Shotgun Turret** after Gun turret, Quartz sabot shells and Optical science pack. Feed an assembling machine 1 gun turret, 2 shotguns, 2 prism cores, 8 steel plates and 4 advanced circuits.

### Add a Prism turret

Research **Prism turret** after Optical science pack and Laser turret. Build one from 3 laser turrets, 6 prism cores, 10 processing units and 20 steel plates. Its 36-tile range lets it fire over the front row. Each shot costs 3 MJ and deals 60 base damage to the primary target. The flash briefly stops nearby creatures from moving or attacking.

| Upgrade | Starting value | Level 1 | Level 2 |
| --- | ---: | ---: | ---: |
| Flash radius around the hit | 2 tiles | 3 tiles | 4 tiles |
| Blind duration | 0.3 s | 0.5 s | 0.6 s |
| Time between shots | 3 s | 2 s | 1.5 s |

Research each row separately. At standard research cost, each branch takes 750 of each required science pack for level 1 and 1,500 for level 2. If runners slip past the edges of the flash, widen it first. Keep the gun turrets supplied, as the flash itself does no damage to the rest of the pack.

## Quiet the mine or draw a pack to the wall

A working Crystal excavator on ordinary concrete emits 120 vibration units per minute. Research **Seismic Insulation** and cover its whole 7 × 7 footprint with Resonance Dampening Foundation. That takes 49 tiles and cuts the rate to 30. Five levels of Resonance Suppression reduce it again to 22.5. Partial paving helps in proportion to the area covered.

If attacks still spike at night, put a Seismic sensor beside the outpost. It reads vibration on `R` and artificial light on `L` without power. Paving leaves the light unchanged. Try switching off unnecessary lamps and running bright optics during the day.

The sensor also forecasts a 90-second storm every 20 minutes. Nests become 50% more sensitive to vibration during the storm. The storm itself deals no damage.

After Seismic sensor and Seismic Insulation, research **Resonance beacon**. Place one inside the perimeter near the guns and give it a switchable 25 MW supply. Only the strongest beacon competes with the normal target, and even then the pack may head for your machines. Watch the map for other nests waking up. Cut the power if more colonies start responding and allow time for vibration to fade.

[Crystal mining](crystal-mining.md) · [Light network](light-network.md) · [Power and circuits](power-and-circuits.md) · [Science and exports](science-and-exports.md)
