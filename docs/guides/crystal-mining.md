# Crystal mining

[Vitrea](../../README.md) · [All guides](../../README.md#guides)

If you brought just enough carbon for one drill bit, put your first Crystal excavator on a **black Carbonic Crystal**. At the base rate, 13 cuts take about 17.3 seconds and yield 260 carbon, enough for another bit. Keep a supply of tungsten plates coming from Vulcanus.

![A black Carbonic Crystal behind a purple prismatic formation, with yellow sulfur crystals and small shards on the right](../images/crystal-fields.jpg)

## Pick a formation

Run `/vitrea-guide` on Vitrea for nearby targets. Alt mode shows the original size of each formation. Small, medium and large deposits all take the same machine and give 20 items per cut. Size affects how long the deposit lasts.

Near the landing site you'll find five small formations. Two violet Prismatic Crystals supply quartz sand and seed crystals when crushed, two yellow Sulfur Crystals sit among hand-minable shards, and one glossy black Carbonic Crystal gives you carbon directly.

Farther out, groups are separated by at least one full chunk (32 tiles). Only some coal fields contain Carbonic Crystals.

| Product | Per cut | Rate | Per bit |
| --- | ---: | ---: | ---: |
| Prismatic crystals | 5 s | 4/s | 240 |
| Sulfur | 1⅓ s | 15/s | 900 |
| Carbon | 1⅓ s | 15/s | 900 |

These figures assume uninterrupted cutting with a normal bit at 1 MW and no bonuses. Use ordinary drills on the coal around Carbonic Crystals and a Big mining drill on loose prismatic sand. The Crystal excavator fits over the solid formations.

## Supply the first bit

After **Optical processing**, research **Photothermal compression**. To get started before you can mine carbon directly, pick one of these routes. The landing manifest budgets enough for five industrial diamonds before productivity.

| Bring | What to do on Vitrea |
| --- | --- |
| 250 carbon | Feed it straight to the Diamond Press. |
| 100 sulfuric acid barrels | Empty them in an assembler. Combine the 5,000 acid with 500 local coal in a chemical plant. |
| 500 sulfur and 100 iron plates | Add 10,000 water to make 5,000 sulfuric acid. Combine with 500 local coal. |
| 100 iron plates | Gather 500 sulfur from the yellow shards by hand, then follow the sulfur route. Small, medium and large shards give 50, 90 and 130 sulfur each. |

### Turn carbon into diamonds

1. **Make steam.** Craft two Thermal Matrices in a Glassworks with one beam at 30% signal or higher. Assemble an extra Light collector for the Light Boiler recipe. On Vitrea, pipe water into the rear of the boiler. Connect a guide to either side with at least 30% signal. At 550 nm the boiler turns 100 water per second into 100 steam at 500 °C.
2. **Press the diamonds.** Pipe steam to a Diamond Press and feed in carbon. A base press uses 50 carbon and 1,000 steam every 10 seconds, so one 550 nm boiler keeps one press busy. Allow 1 MW for the boiler and 3 MW for the press.
3. **Grind them.** Once you have the industrial diamonds, reroute the 550 nm line from the boiler to the Glassworks. Select Cut Diamond and supply 200 water per industrial diamond through either offset pipe fitting. To run both machines at once, install an optional second collector on the 600 nm fissure. Either machine needs at least 30% signal.
4. **Assemble the bit.** Combine five Cut Diamonds with five tungsten plates in an assembler. Making the first Diamond drill bit unlocks the Crystal excavator and Crystal crushing.

The full five-diamond budget uses **6,000 water**. That's 5,000 for steam and 1,000 for grinding, plus any water for acid. If you're short on carbon, grind four diamonds in a row. With the Glassworks’ 50% productivity bonus, 200 carbon and 4,800 water yield six Cut Diamonds. You'll have one Cut Diamond left after making the bit.

## Install the excavator

<p align="center"><img src="../images/crystal-excavator.png" width="300" alt="The excavator surrounds a prismatic formation, with its belt outlet pointing down"></p>

Build it on Vitrea with a Big mining drill, 30 steel plates, 12 electric engine units, 20 advanced circuits and 12 glass. An assembler makes one per craft. If you have two spare drills, run the recipe twice in a lit Glassworks to get three excavators.

1. Clear a 7 × 7 square and centre the machine on the root of the crystal. Rotate the output arrow towards your belt.
2. Supply 1 MW at base load. Feed Diamond drill bits into the tool slot with an inserter. The machine fits a spare automatically when the current bit wears out.
3. Put a belt directly against the arrow, running away from the machine. The outlet feeds both lanes. You can also put a chest directly against it.

To have robots deliver spares, **Shift + right-click** the excavator and **Shift + left-click** a Requester chest. The chest requests two Diamond drill bits of the quality in the tool slot. If the slot is empty, it uses the bit currently cutting, or normal quality if there’s no bit at all. Pasting again keeps your existing request amount.

For prism cores, crush one prismatic crystal in an assembler on Vitrea. The 16 quartz sand and two seed crystals supply two cycles of Crystal growth. With the Glassworks’ built-in productivity, that gives you three prism cores.

For ten [Crystal lance magazines](brood-and-defence.md#supply-the-firing-line) or ten [packs of Crystal lance shells](brood-and-defence.md#shoot-through-a-swarm), **crush 20 crystals and keep one whole**. The 20 give you 320 quartz sand and 40 seed crystals before productivity. That's enough for both upgrades from piercing ammunition.

## Plan belt capacity

A single excavator on sulfur or carbon fills both lanes of an unstacked yellow belt at 15 items/s. The **48-slot buffer** holds each batch while the belt carries it away. If the belt backs up, the excavator pauses when the buffer fills.

The outlet automatically waits for a full belt stack of one item and quality. At height four, three rare crystals will sit in the buffer until a fourth arrives. Open the machine within reach and click a slot to take the whole stack, or right-click for half. A chest accepts partial stacks.

Each excavator has eight module slots. Speed, mining productivity and beacons can raise production to **240 items/s** across all qualities combined. A turbo belt stacked four high can carry that rate. Once the excavator reaches the cap, extra productivity saves the deposit. A newly connected chest can receive stored items faster than the machine mines them.

## Check tool life and quality

Bit quality extends cutting time. Excavator quality lowers the chance of using up a resource point on each regular cut. You can upgrade them separately.

| Quality | Bit life at 1 MW | Excavator resource drain |
| --- | ---: | ---: |
| Normal | 60 s | 100% |
| Uncommon | 72 s | 83.3% |
| Rare | 84 s | 66.7% |
| Epic | 96 s | 50% |
| Legendary | 120 s | 16.7% |

For example, a legendary bit on an unmodified prismatic excavator gives about **480 crystals over two minutes**, still at 4/s. Higher energy consumption wears bits out faster. Pauses don't use them up.

Open the machine to see the buffer and the gauges beside it. All 16 readings are available on a red or green wire. For a low-tool warning, connect a programmable speaker and set **Tool supply (s) < 120**.

| Symptom | What to check |
| --- | --- |
| Low **Tool supply** | This counts active cutting time left in the fitted bit and all spares. Check the feed inserter and the quality of the next batch. |
| A low 60-second mean despite a high rated output | Check for power cuts, missing bits or a full buffer. The mean includes stops. |
| **Deposit life** running out | This estimate assumes continuous resupply. Once the heads retract, empty any partial stacks and move the excavator to a fresh formation. |

[First landing](first-landing.md) · [Light network](light-network.md) · [Power and circuits](power-and-circuits.md) · [Science and exports](science-and-exports.md)
