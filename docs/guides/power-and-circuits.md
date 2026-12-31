# Power and circuits

[Vitrea](../../README.md) · [All guides](../../README.md#guides)

A Light collector keeps sending light through a blackout. Its scanner goes silent, though, and any Optical switch on the line closes both outlets. If your Glassworks stops while the fissure is still glowing, check the electric network first.

## Choose a power source

<p align="center">
  <img src="../images/fissure-dynamo.png" width="30%" alt="Fissure Dynamo with copper windings around a charged Resonance Crystal">
  <img src="../images/spectrum-reactor.png" width="30%" alt="Spectrum Reactor with violet and red beams meeting at the crystal">
</p>

Build all three plants in a powered Glassworks on Vitrea. **One beam of any wavelength at 20% strength or higher** covers every step, including [Resonance Chambers](#build-resonance-chambers) and the Spectrum Reactor itself. You can ship finished Solar Kilns and Fissure Dynamos to other planets.

To **run** a Spectrum Reactor, you'll need two natural light sources. [Choose a site](#get-full-power-from-a-spectrum-reactor) before you start building.

| Plant | Normal quality | What it needs to run |
|---|---:|---|
| Solar Kiln | Up to 300 MW on any planet | Sunlight or heat stored in the core |
| Fissure Dynamo (left) | 550 MW | Resonance Crystals. No local fissure needed |
| Spectrum Reactor (right) | Up to 1.2 GW | Resonance Crystals and two natural beams on Vitrea |

Open any of the three plants to compare **Available power** with **Power delivered**. The blue bar shows how much power the grid drew from this plant over the last ten ticks. A Solar Kiln also shows **Solar input**, **Thermal storage** and how long its charge would last at full load in darkness.

### Solar Kiln

**Photothermal compression** unlocks the Thermal Matrix for your first Light Boiler. Keep that line running. Once you research **Solar Kiln**, feed the matrices to two Glassworks recipes on Vitrea.

| Recipe | Ingredients per craft |
| --- | --- |
| Solar Receiver | 5 Thermal Matrices, 3 Concentrator solar panels, 5 electric engine units |
| Thermal Storage Core | 4 Thermal Matrices, 5 tungsten plates, 20 copper plates, 20 refined concrete, 5 glass |
| Solar Kiln | 8 Solar Receivers, 6 Thermal Storage Cores, 200 steel plates, 100 copper plates, 30 processing units |

The receivers collect sunlight and the cores store heat for the night. At 550 nm, a normal Glassworks makes all six cores in four crafts (20 seconds) with its built-in productivity bonus. Once the kiln is built, the cores stay inside.

**Rated output** is the most a kiln can deliver to the grid. Quality sets this limit on every planet. **Available power** shows how much the kiln can supply right now from sunlight and stored heat combined.

| Quality | Rated output | Heat storage | Peak solar input on Vitrea |
|---|---:|---:|---:|
| Normal | 300 MW | 5 GJ | 132 MW |
| Uncommon | 390 MW | 6.5 GJ | 171.6 MW |
| Rare | 480 MW | 8 GJ | 211.2 MW |
| Epic | 570 MW | 9.5 GJ | 250.8 MW |
| Legendary | 750 MW | 12.5 GJ | 330 MW |

**Solar input** depends on the planet, time of day and quality. In full sun on Vitrea, a normal kiln collects 132 MW. To supply 300 MW it draws the other 168 MW from storage. Once the core runs dry, output drops to 132 MW. On Vulcanus the same kiln collects 320 MW and can store 20 MW while supplying 300 MW.

| Planet | Local solar power | Peak solar input at normal quality |
|---|---:|---:|
| Vulcanus | 400% | 320 MW |
| Vitrea | 165% | 132 MW |
| Nauvis | 100% | 80 MW |
| Gleba | 50% | 40 MW |
| Fulgora | 20% | 16 MW |
| Aquilo | 1% | 0.8 MW |

At every quality, a full core supplies rated output for **16.7 seconds** in darkness. Lower loads stretch that reserve. When you [upgrade from 1.1.0](light-network.md#update-an-existing-factory), each existing kiln keeps its stored heat up to the new capacity for its quality.

For smaller outposts, a Concentrator solar panel produces 120 kW in full sun on Nauvis and 198 kW on Vitrea. A Tandem solar panel doubles both figures. A fully charged Pulse accumulator of normal quality supplies 25 MW for 0.8 seconds.

## Build Resonance Chambers

Each Spectrum Reactor needs two Resonance Chambers. Use the same light connection for both chambers and for the reactor.

For a continuous supply of chambers, set **five Glassworks to Thermal Matrix, three to Induction Coil and one to Resonance Chamber**. With 550 nm at each of the first eight machines, they supply 30 matrices and 12 coils every 16 seconds on average. That's enough for one chamber craft. Supply one Light collector, 100 prism cores, 40 [Crystal Wafers](crystal-mining.md#split-the-crystal-supply) and 4 Cut Diamonds per craft as well.

With a 550 nm beam at the final Glassworks too, each chamber craft takes **16 seconds**. Two cycles give three chambers in **32 seconds** with the built-in productivity bonus. Allow room for spare coils and matrices on the belts. These figures assume normal quality without modules or beacons.

## Keep crystals in stock

You can switch the same Glassworks from chambers to Resonance Crystals. Any wavelength works. To increase output, [use a shorter wavelength](light-network.md#choose-a-wavelength) and check that the signal still reaches 20%.

Each craft takes 2 prismatic crystals, 4 prism cores, 1 industrial diamond and 8 glass. Feed the finished crystals into a Dynamo or Reactor by inserter.

Crystals wear as the grid draws power. A normal crystal supplies 66 GJ in a Dynamo or 144 GJ in a Reactor. At normal machine quality, both plants run for two minutes on one normal crystal at full output. At half load it lasts twice as long.

Dismantling a Spectrum Reactor returns its active crystal at the original quality only if the crystal has supplied no power.

Machine quality raises peak output. Crystal quality determines how much energy one crystal holds. A legendary Dynamo can supply 1,375 MW. A legendary Spectrum Reactor can supply 3 GW. At those loads, one normal crystal lasts 48 seconds in either machine. A legendary crystal doubles that to 96 seconds.

## Get full power from a Spectrum Reactor

The finished reactor can run on **any two different natural wavelengths**. The starter fissures at 550 and 600 nm work together, though they give less power than a violet and red pair.

1. Pick two fissures of **different wavelengths**. The wider the gap, the more power you can generate. Keep the reactor close to the shorter wavelength.
2. Rotate the reactor so its two **opposite** sockets face the incoming guides. Connect each line to the middle of its side. Keep both lines free of guide junctions, splitters and Wavelength converters.
3. Insert a crystal and check the two readings on the power panel. Below 20% on either input, generation stops. The weaker beam limits output until both reach **Full gain per input**.

**Rated output** is the most the reactor can generate with 400 nm and 700 nm beams. It has no power reserve. **Available power** follows the two beams and the active crystal. **Power delivered** shows how much the grid actually uses.

| Reactor quality | Full gain per input | Peak output | Peak during a Resonance Storm |
|---|---:|---:|---:|
| Normal | 80% | 1.2 GW | 1.5 GW |
| Uncommon | 77% | 1.56 GW | 1.95 GW |
| Rare | 74% | 1.92 GW | 2.4 GW |
| Epic | 71% | 2.28 GW | 2.85 GW |
| Legendary | 65% | 3 GW | 3.75 GW |

At normal quality, two beams at 80% strength or higher give 800 MW with 400 and 550 nm. Moving the second line to a 700 nm fissure gives 1.2 GW. If the weaker signal then falls to 60%, you get 60 ÷ 80 = 75% of that output, or 900 MW.

## Route a beam

Use an **Optical switch** to share a fissure between machines that run at different times. Supply 60 kW and put a Light guide at each socket. In the default orientation, light enters from the south. Outlet A points north and B points east. Rotate or mirror the switch to fit your layout. Alt mode labels the outlets.

Open the switch to choose its manual setting. A uses two tiles of range inside the switch. B uses three and takes a 5% turn loss. Both keep the incoming wavelength and continue the existing route.

Follow the glowing groove on the lid to see which outlet is carrying light. The other branch stays dark. If both are dark, check the power and the input first. A **blocked** outlet means light reached the switch but could not enter the first guide on that branch.

For short branches, [join the guides directly](light-network.md#branch-with-light-guides). For longer runs, a passive [Beam splitter](light-network.md#cross-or-split-a-line) passes part of the incoming signal to each branch. The loss depends on the splitter's fibre grade and whether you connect a third output.

## Restore a beam

Feed one light source into the middle of any side of a **3 × 3 Amplifying splitter**. Connect Light guides to one, two or three of the other sides. The splitter recognises its input without rotation. Each active output starts at **100% strength** with the same wavelength and a fresh distance allowance.

<p align="center"><img src="../images/arc-cradle.png" width="650" alt="A violet 400 nm beam enters the Amplifying splitter from the south. Arcs meet at the central crystal and three lit guides lead west, north and east."></p>

Open the splitter to check the input side, active outputs and power draw. Even a single guide touching a free port can add an output. If a line breaks farther along, the first guide still counts. To save power, disconnect that guide at the splitter.

To change the wavelength, use a **Wavelength converter**. It starts one full-strength beam from the front. Set its slider, or hover over it and press **Alt + W** to advance by 50 nm. After 700 nm it wraps to 400 nm.

A Wavelength converter uses **20 Crystal Wafers**. An Amplifying splitter takes a complete converter and **15 more wafers**, so set aside **35 wafers** to build one from scratch.

Each light path can use one converter and **one Amplifying splitter**. A converter in between won't let you chain two Amplifying splitters. Use passive splitters for further branches. Place a Light guide between the converter's output and the next splitter.

## Budget for conversion

An Amplifying splitter draws **100 MW** in standby without an input or without any connected output. Marking it for deconstruction stops its power draw. With light and at least one output, check the following loads before efficiency research.

| Connected outputs | Total power factor | 100% input | 80% input | 50% input |
|---:|---:|---:|---:|---:|
| 1 | 100% | 1 GW | 1.25 GW | 2 GW |
| 2 | 150% | 1.5 GW | 1.875 GW | 3 GW |
| 3 | 200% | 2 GW | 2.5 GW | 4 GW |

A Wavelength converter on standby draws **100 MW**. Keeping or increasing the wavelength starts at 100 MW. Every 50 nm step towards violet doubles that figure. Before research, divide by the arriving signal fraction for inputs at 20% or higher. For example, converting 550 nm to 450 nm at 80% input costs 100 × 2 × 2 ÷ 0.8 = **500 MW**.

**Below 20%**, the base cost stays at the 20% rate and a converter or single-output amplifier adds a **10–40 GW** surcharge. Exactly 20% carries no surcharge. Converter efficiency research reduces ordinary demand above 100 MW and leaves the surcharge intact. For an Amplifying splitter, multiply the resulting total by the power factor in the table. With three outputs, the surcharge alone can reach **80 GW**. Try the amplifier in exercise 5 of `/vitrea-lessons` to see the effect with your current research.

## Read the circuit signals

A Light collector needs 150 kW to report its readings. With the scanner off, all its outputs drop to zero.

| Collector | Reading |
|---|---|
| `V` / `B` | Valid paths / blocked paths |
| `M` | Lowest signal margin above 20%, in whole percentage points |
| `A` | Highest brood alert within 160 tiles |
| `W` | Seconds until the next announced pack leaves |
| `R` / `L` | Local vibration / artificial light after dusk |
| `E` / `D` | Vitrea evolution / darkness, in percent |

For an early warning, wire a lamp to one collector and set it to `A ≥ 144`. At 180 the colony commits to an attack. Set a second lamp to `W > 0` to light up during the 15 seconds before the pack leaves.

A **Seismic sensor** works without power on Vitrea. Open it for a storm forecast. It samples a 32 × 32 tile area once a second.

| Sensor | Reading |
|---|---|
| `S` | 1 during a storm |
| `T` / `H` | Seconds until the storm starts / seconds remaining during the storm |
| `R` / `L` | Rounded vibration / artificial light after dusk |
| `V` | Vibration in thousandths |

Keep the sensor's `V` on a separate wire from the collector's path count if you use either reading.

## Switch production during a storm

A Resonance Storm lasts 90 seconds every 20 minutes. Nests become 50% more sensitive to vibration. Spectrum Reactors deliver 25% more power for the same crystal wear, up to 1.5 GW at normal quality or 3.75 GW at legendary.

To pause crystal growth and make steam during those 90 seconds, share a single beam between a Glassworks and a Light Boiler.

1. Set an Optical switch to **A**. Run A to the Glassworks. Disconnect any other live inputs, since Crystal growth can continue on a single beam.
2. Run B to a side socket on the Light Boiler. Supply 1 MW, feed water at the rear and pipe steam out at the front. Select each outlet by hand and check that its beam delivers at least 20%. Leave the switch on A.
3. Connect a Seismic sensor to the switch with red or green wire. During a storm the sensor sends `S = 1`, selecting B. When the signal drops to zero, A takes over and growth resumes.

| Device | Circuit command |
|---|---|
| Optical switch | Positive `S` selects B, negative selects A. Zero restores the manual setting. |
| Wavelength converter | `N` selects 400–700 nm in steps of 50. Any other value restores the slider setting. |
| Wavelength converter | Positive `X` overrides `N` and shuts the converter down, including standby power. |

If a command seems to have no effect, check both wire colours. The devices add their signals together. Hold a command steady for 20 ticks so the device can read it twice.

[Light network](light-network.md) · [Crystal mining](crystal-mining.md) · [Brood and defence](brood-and-defence.md)
