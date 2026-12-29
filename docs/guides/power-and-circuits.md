# Power and circuits

[Vitrea](../../README.md) · [All guides](../../README.md#guides)

A Light collector keeps sending light through a blackout. Its scanner goes silent, though, and any Optical switch on the line closes both outlets. If your Glassworks stops while the fissure is still glowing, check the electric network first.

## Choose a power source

<p align="center">
  <img src="../images/fissure-dynamo.png" width="30%" alt="Fissure Dynamo with copper windings around a charged Resonance Crystal">
  <img src="../images/spectrum-reactor.png" width="30%" alt="Spectrum Reactor with violet and red beams meeting at the crystal">
</p>

Build all three plants in a powered Glassworks on Vitrea. **One beam of any wavelength at 30% strength or higher** covers every step, including [Resonance Chambers](#build-resonance-chambers) and the Spectrum Reactor itself. You can ship finished Solar Kilns and Fissure Dynamos to other planets.

To **run** a Spectrum Reactor, you'll need two natural light sources. [Choose a site](#get-full-power-from-a-spectrum-reactor) before you start building.

| Plant | Normal quality | What it needs to run |
|---|---:|---|
| Solar Kiln | 200 MW | Sunlight and time to charge its heat store |
| Fissure Dynamo (left) | 550 MW | Resonance Crystals. No local fissure needed |
| Spectrum Reactor (right) | Up to 1.2 GW | Resonance Crystals and two natural beams on Vitrea |

Open a Dynamo or Reactor to compare **Available power** with **Power delivered**. The Solar Kiln shows **Solar input** and **Thermal storage**. A full kiln stores 24 GJ, enough for 120 seconds at 200 MW in darkness. If it runs out before dawn, check how much heat it stored during the day.

For smaller outposts, a Concentrator solar panel produces 120 kW in full sun on Nauvis and 198 kW on Vitrea. A Tandem solar panel doubles both figures. A fully charged Pulse accumulator of normal quality supplies 25 MW for 0.8 seconds.

## Build Resonance Chambers

Each Spectrum Reactor needs two Resonance Chambers. Use the same light connection for both chambers and for the reactor.

For a continuous supply of chambers, set **five Glassworks to Thermal Matrix, three to Induction Coil and one to Resonance Chamber**. With 550 nm at each of the first eight machines, they supply 30 matrices and 12 coils every 16 seconds on average. That's enough for one chamber craft. Supply one Light collector, 100 prism cores and 4 Cut Diamonds per craft as well.

With a 550 nm beam at the final Glassworks too, each chamber craft takes **16 seconds**. Two cycles give three chambers in **32 seconds** with the built-in productivity bonus. Allow room for spare coils and matrices on the belts. These figures assume normal quality without modules or beacons.

## Keep crystals in stock

You can switch the same Glassworks from chambers to Resonance Crystals. Any wavelength works. To increase output, [use a shorter wavelength](light-network.md#choose-a-wavelength) and check that the signal still reaches 30%.

Each craft takes 2 prismatic crystals, 4 prism cores, 1 industrial diamond and 8 glass. Feed the finished crystals into a Dynamo or Reactor by inserter.

Crystals wear as the grid draws power. A normal crystal supplies 66 GJ in a Dynamo or 144 GJ in a Reactor. At their respective full outputs of 550 MW and 1.2 GW, both plants run for two minutes on one crystal. At half load it lasts twice as long.

Dismantling a Spectrum Reactor returns its active crystal at the original quality only if the crystal has supplied no power.

Machine quality and crystal quality do different jobs. A legendary Kiln can deliver 500 MW and a legendary Dynamo 1,375 MW. A legendary crystal doubles the energy available from one item. If you upgrade just the Dynamo and use all its extra power, you'll go through your stock faster.

## Get full power from a Spectrum Reactor

The finished reactor can run on **any two different natural wavelengths**. The starter fissures at 550 and 600 nm work together, though they give less power than a violet and red pair.

1. Pick two fissures of **different wavelengths**. The wider the gap, the more power you can generate. Keep the reactor close to the shorter wavelength.
2. Rotate the reactor so its two **opposite** sockets face the incoming guides. Connect each line to the middle of its side. Leave Beam splitters, Amplifying splitters and Wavelength converters off both lines.
3. Insert a crystal and check the two readings on the power panel. Below 30% on either input, generation stops. The weaker beam limits output until both reach **Full gain per input**.

At normal quality the full-gain threshold is 80%. With both beams above it, 400 and 550 nm give 800 MW. Moving the second line to a 700 nm fissure gives 1.2 GW. If the weaker signal then falls to 60%, you get 60 ÷ 80 = 75% of that output, or 900 MW. A legendary reactor reaches full gain at 65% with the same 1.2 GW ceiling.

## Route a beam

Use an **Optical switch** to share a fissure between machines that run at different times. Supply 60 kW and put a Light guide at each socket. In the default orientation, light enters from the south. Outlet A points north and B points east. Rotate or mirror the switch to fit your layout. Alt mode labels the outlets.

Open the switch to choose its manual setting. A uses two tiles of range inside the switch. B uses three and takes a 5% turn loss. Both keep the incoming wavelength and continue the existing route.

Follow the glowing groove on the lid to see which outlet is carrying light. The other branch stays dark. If both are dark, check the power and the input first. A **blocked** outlet means light reached the switch but could not enter the first guide on that branch.

For two simultaneous outputs, a passive [Beam splitter](light-network.md#cross-or-split-a-line) sends 50% of the incoming signal to each branch. An **Amplifying splitter** takes light at the rear and starts two full-strength beams from its sides. A **Wavelength converter** starts one full-strength beam from the front. Set its slider, or hover over it and press **Alt + W** to advance by 50 nm. After 700 nm it wraps to 400 nm.

Both powered devices start a fresh range allowance and keep the original collector's identity. Each path can use one converter and one amplifying splitter. To split a converted beam, place a Light guide between the converter's output and the Beam splitter.

The T on the Amplifying splitter shows which guides carry light. Each arm lights up when the beam enters its first guide. Open the splitter to check the two outputs by compass direction. If only one arm is lit, check the guide at the dark socket first. A break farther down the line leaves the section before the break lit.

## Budget for conversion

A converter or amplifying splitter on standby draws **100 MW**. Before efficiency research, a converter keeping or increasing the wavelength starts at 100 MW. Every 50 nm step towards violet doubles that figure. Divide by the arriving signal fraction for inputs at 30% or higher.

For example, converting 550 nm to 450 nm takes two steps. The base draw is 100 × 2 × 2 = 400 MW. At 80% signal the converter needs **500 MW**. An Amplifying splitter starts at 1,000 MW, so the same signal costs **1,250 MW** to split at full strength.

**Below 30%, either device adds a 10–40 GW surcharge.** Check the Light planner's estimated load before you connect it. Shorten the input or upgrade the fibre. Converter efficiency research reduces ordinary demand above 100 MW, but leaves the surcharge in full.

## Read the circuit signals

A Light collector needs 150 kW to report its readings. With the scanner off, all its outputs drop to zero.

| Collector | Reading |
|---|---|
| `V` / `B` | Valid paths / blocked paths |
| `M` | Lowest signal margin above 30%, in whole percentage points |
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

A Resonance Storm lasts 90 seconds every 20 minutes. Nests become 50% more sensitive to vibration. Spectrum Reactors deliver 25% more power for the same crystal wear, up to 1.5 GW.

To pause crystal growth and make steam during those 90 seconds, share a single beam between a Glassworks and a Light Boiler.

1. Set an Optical switch to **A**. Run A to the Glassworks. Disconnect any other live inputs, since Crystal growth can continue on a single beam.
2. Run B to a side socket on the Light Boiler. Supply 1 MW, feed water at the rear and pipe steam out at the front. Select each outlet by hand and check that its beam delivers at least 30%. Leave the switch on A.
3. Connect a Seismic sensor to the switch with red or green wire. During a storm the sensor sends `S = 1`, selecting B. When the signal drops to zero, A takes over and growth resumes.

| Device | Circuit command |
|---|---|
| Optical switch | Positive `S` selects B, negative selects A. Zero restores the manual setting. |
| Wavelength converter | `N` selects 400–700 nm in steps of 50. Any other value restores the slider setting. |
| Wavelength converter | Positive `X` overrides `N` and shuts the converter down, including standby power. |

If a command seems to have no effect, check both wire colours. The devices add their signals together. Hold a command steady for 20 ticks so the device can read it twice.

[Light network](light-network.md) · [Crystal mining](crystal-mining.md) · [Brood and defence](brood-and-defence.md)
