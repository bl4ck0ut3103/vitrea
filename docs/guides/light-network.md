# Building a light network

[Vitrea](../../README.md) · [All guides](../../README.md#guides)

A powered Glassworks runs every recipe on **one beam of any wavelength**. The signal must reach the machine at **30% strength or higher**. Pick a wavelength for speed and a route short enough to deliver it.

![A single blue beam enters the west socket of the Glassworks and lights up the crystals under the dome.](../images/light-network.jpg)

## Connect a Glassworks

1. Run `/vitrea-guide` to find the **550 nm** starter fissure and a suitable Glassworks site. Centre a Light collector on the fissure and rotate its arrow towards the first guide. The fissure sets the wavelength.
2. Connect a continuous line of Light guides from the arrow to the middle of any side of the Glassworks. The last guide rises automatically to meet the socket.
3. Power the Glassworks and check the signal at the machine in Alt mode. Once the line works for Crystal growth, it works for optical science, Resonance Crystals and even the final draw of 100% fibre.

For the [first connection](first-landing.md#connect-the-collector), smelt glass in a furnace and draw 50% fibre in an assembler on Vitrea. A collector carries light day and night without power. Its scanner and circuit outputs need 150 kW.

Hover over a recipe in the crafting menu. The **Glassworks** row shows the light requirement when you craft in that machine. Furnaces and assemblers can still run their own recipes without light.

## Update an existing factory

**Before upgrading from 1.0.3**, stop the inserters feeding **Resonant growth** and let each Glassworks finish its last batch. Save a copy of your factory, then update all three [Vitrea packages](../../README.md#install) to 1.1.0.

An unfinished batch has already used 16 quartz sand and 2 seed crystals. After the update it produces one base prism core instead of three. Cancelling it after the update returns only 8 quartz sand and 1 seed crystal. If a batch can't finish, clear the recipe while you're still on 1.0.3.

Once you've loaded the save in 1.1.0, check your factory in this order.

1. **Find the machines waiting for light.** In chat, enter `/vitrea-light-check`. Each page lists up to five Glassworks on your team with a recipe selected and no usable light. Click a GPS link to locate one. Enter `/vitrea-light-check 2` for the next page.
2. **Reconnect production on Vitrea.** A single beam of any wavelength at **30% signal or higher** runs every recipe. Use Alt mode to check the signal at the machine. If you've run out of guides, smelt glass in a furnace and [draw 50% fibre in an assembler](first-landing.md#connect-the-collector) on Vitrea. One roll and two iron plates make five guides.
3. **Check converter outputs.** If a passive Beam splitter touches a Wavelength converter's output, move the splitter one tile farther along and place a Light guide between them. Check the [signal on both branches](#cross-or-split-a-line).
4. **Check off-world production.** Only Vitrea has natural light fissures. Move [calibrated vials and precision dispensing](science-and-exports.md#fill-calibrated-vials-on-vitrea) there and ship the finished science packs. You can still smelt quartz sand in a furnace and make ordinary science packs in assemblers on other planets.

Keep your existing light lines. The fastest usable beam sets the speed, and another takes over if it fails. For example, the 550 and 600 nm starter lines used to average 90% speed for Crystal growth. With both connected, the Glassworks now runs at 100% on 550 nm and drops to 80% if only 600 nm remains. Even [100% fibre](#make-high-purity-fibre) takes just one beam.

Leave both lines connected to a running [Spectrum Reactor](power-and-circuits.md#get-full-power-from-a-spectrum-reactor). The Glassworks can build it with one beam, but generating power still takes two different natural wavelengths on opposite sides.

### Restore prism core output

Machines set to **Resonant growth** switch automatically to **Crystal growth**. Nearby nests no longer improve speed or yield. Lines already using Crystal growth keep their recipe.

At the same crafting speed and productivity, a converted machine makes **half as many prism cores per minute**. Each core takes **50% more quartz sand and seed crystals**. A normal Glassworks at crafting speed 3 with its built-in 50% productivity now averages 9 cores per minute, down from 18.

To restore that output, run two Glassworks at 550 nm. Feed each one 8 quartz sand and 1 seed crystal every 10 seconds. [One chemical plant per machine](first-landing.md#grow-the-core) can supply both ingredients. Check the [optical science line](science-and-exports.md#a-first-batch-for-precision-dispensing) once the belts fill up.

## Find a faster source

The starter line can supply every Glassworks recipe. If you're short on output, look for a blue **450 nm** fissure. That beam adds 20% speed, but you'll need to build close to it. A straight 450 nm run reaches 16 tiles with standard guides or 20 tiles with 75% guides.

On a fresh standard map at default fissure frequency, check the coordinates of the 550 nm starter fissure. Follow the axis with the smaller absolute coordinate away from the origin. For example, if the fissure is at `(−40, 50)`, explore west towards `(−400, 0)`.

After researching Quantum processor and Optical science pack, research **Wavelength converter** to tune a beam at your factory. Check the [power budget](power-and-circuits.md#budget-for-conversion) first. Shortening a wavelength can cost hundreds of megawatts.

## Choose a wavelength

Measure along the route from the centre of the collector to the centre of the receiver. The four purity columns give the maximum distance in tiles for a straight run of one grade. The percentage under each wavelength is its effect on Glassworks crafting speed.

| nm<br>Speed | 50% | 75% | 95% | 100% |
|:---:|---:|---:|---:|---:|
| 🟣 400<br>+25% | 12 | 15 | 18 | 24 |
| 450<br>+20% | 16 | 20 | 24 | 32 |
| 500<br>+12.5% | 32 | 40 | 48 | 64 |
| 🟢 550<br>0% | 48 | 60 | 72 | 96 |
| 600<br>−20% | 96 | 120 | 144 | 192 |
| 650<br>−45% | 192 | 240 | 288 | 384 |
| 🔴 700<br>−90% | 512 | 640 | 768 | 1,024 |

If a 500 nm line and a 600 nm line both reach the Glassworks at 30% strength or higher, it uses **500 nm for +12.5% speed**. If the 500 nm signal falls below 30%, it switches to 600 nm for **−20%**. When the faster line recovers, the machine switches back. Watch the working beam inside the dome to see which line is active.

The bonuses don't add together. At a given wavelength, a 35% signal gives the same crafting speed as a 90% signal. The stronger signal gives you more room to extend the line.

## Plan before you build

- Turn on **Alt mode** and hover over a collector, guide or receiver. The Light planner shows the route, signal at the far end, speed modifier and remaining straight tiles. On a Glassworks, check which input is active and which lines can serve as backups.
- Place ghosts to try another route. Compare **Live** with **Plan** to see how a new connection or a scheduled upgrade would affect the machine.
- Hold the grade of guide you want to use, point at the last tile you want to reach and press **Shift + L**. The ruler measures from the nearest open end. It tries both ways around a corner and marks the first obstruction if the route fails. Press **Shift + L** again to clear it.

The ruler stops at your pointer. Leave enough range to reach the centre of the machine beyond it. You can practise with six layouts in `/vitrea-lessons` without spending materials.

## Cross or split a line

To run light across a belt, place a **Light bridge** tower on each side. Face them towards each other and connect a guide behind each one. Measure from the centre of one tower to the centre of the other. The minimum spacing is **2 tiles**, leaving one clear tile for the belt.

| Incoming wavelength | Maximum centre distance | Free tiles between towers |
|---:|---:|---:|
| 400 nm | 2 | 1 |
| 450 nm | 3 | 2 |
| 500 nm | 4 | 3 |
| 550 nm | 6 | 5 |
| 600 nm | 8 | 7 |
| 650 nm | 10 | 9 |
| 700 nm | 12 | 11 |

Each crossing uses the wavelength at its entrance. For example, a 700 nm beam can span 12 tiles before a converter. If you tune the output to 400 nm, the next pair of towers must be exactly 2 tiles apart. Higher fibre purity saves distance on the whole route. The maximum spacing of each pair stays the same.

When light reaches the second tower, a laser links the two lenses. Its colour matches the incoming light. If the gap stays dark, hover over a tower in Alt mode to compare its spacing with the local limit. Check both guides and the remaining range at the first tower too.

You can build either the bridge or the equipment underneath first. The span clears belts of every speed, underground belt entrances and exits, belt splitters, pipes, inserters, chests, combinators, display panels, lamps and flat Light guides. You can also pave the ground with concrete or refined concrete.

Keep raised guide connectors, walls, rails, large machines and other bridges out of the span. Each tower and each ground guide still needs its own tile.

To share one fissure between two Glassworks, put a **Beam splitter** on the line. Send one branch to each machine. For example, use the first to grow prism cores and the second to make optical science packs. Each outlet gets half of the signal that reaches the splitter. **80% in gives 40% at each outlet**, even if you connect only one. Use at most one passive splitter per path.

In **Alt mode**, hover over the splitter to see the input and both outputs at the housing. Hover over a guide on either branch to check how much reaches the far end.

The splitter's side outlet has no extra bend loss. Each bend in the guides costs 5% of the remaining signal. A straight 48-tile path at 550 nm through standard guides delivers 61.7% without a splitter. With one splitter, a branch of the same total length delivers **30.9%**. Add one guide bend at that length and the signal drops to **29.3%**, just below the Glassworks threshold.

If you only need one destination at a time, an [Optical switch](power-and-circuits.md#route-a-beam) avoids the split loss.

## Upgrade a stretch of guide

Fibre purity sets the range. Factorio quality is separate. A legendary 50% guide reaches just as far as a normal 50% guide.

| Purity | Points per tile | Draw fibre from | Research |
|---|---:|---|---|
| 50% | 30 | Glass | Optical processing |
| 75% | 24 | Clarified glass | Vacuum fining |
| 95% | 20 | Optical preform | Precision fibre optics |
| 100% | 15 | Ultra-low-loss preform | Ultra-low-loss fibre optics |

At 550 nm you have 48 × 30 = 1,440 points. A straight run of 20 standard tiles and 40 ultra-low-loss tiles costs 20 × 30 + 40 × 15 = 1,200 points. That's 60 physical tiles with the loss of 40 standard tiles. About 67% signal reaches the end.

The fibre next to each machine also covers the distance inside its housing. On a bridge, the lower purity applies to both ends and the gap. If one end is 50% and the other is 95%, upgrade the 50% end first.

## Size a production line

The figures below assume normal quality machines without modules or beacons. One 550 nm beam at each Glassworks gives the reference speed of 3. The built-in 50% productivity bonus gives an extra batch every second craft.

For mirrors, feed **three Glassworks into two assembling machines 3**. Each mirror costs 6 glass and 2 iron plates. Both assemblers together use 3.75 glass per second, exactly what the three Glassworks supply. If you're making glass from stone, put two more assembling machines 3 on Stone crushing upstream.

| Product | Glassworks melting sand | Glassworks refining glass | Glassworks drawing fibre | Assembling machines 3 | Output per minute |
|---|---:|---:|---:|---:|---:|
| Mirrors | 3 | — | — | 2 | 37.5 mirrors |
| Standard guides (50%) | 4 | — | 3 | 6 | 2,250 guides |
| Clarified fibre (75%) | 4 | 3 | 5 | — | 337.5 spools |

With only 600 nm at each Glassworks, the standard line makes **1,800 guides per minute** (2,250 × 80%). The assemblers still run at full speed when supplied, so they sometimes wait for fibre. Let a few batches collect on the belt before starting the next stage.

## Make high-purity fibre

On Vitrea, an assembler can draw **50% fibre** at one roll per glass. A lit Glassworks can draw all four grades and adds its built-in 50% productivity bonus. For every grade, an assembler turns one roll and two iron plates into five matching guides.

1. Refine 8 glass into 4 clarified glass in the Glassworks. Draw 75% fibre from it or save it for preforms. One beam at 30% or higher covers both steps. All yields here are before productivity bonuses.
2. Keep the same line connected. Combine 4 clarified glass, 2 prism cores and 100 water in the Glassworks. Each craft makes 2 optical preforms. Draw 95% fibre from the preforms or save them for Aquilo.
3. On Aquilo, put 8 optical preforms, 100 fluorine and 200 cold fluoroketone into a cryogenic plant. Each craft makes one ultra-low-loss preform. Pipe the 200 hot fluoroketone back to cooling so the output stays clear.
4. Return the preform to Vitrea. One beam at **30% strength or higher** works for the final draw. At 400 nm the Glassworks draws 100% fibre 25% faster than at 550 nm.

## Find a fault

| Symptom | What to check |
|---|---|
| The path ends at a junction | Separate touching guides. Use a splitter for a branch or a bridge for a crossing. |
| A beam stops just outside a machine | Check the side centre and leave a guide between the socket and the nearest bridge end. |
| A beam arrives but the Glassworks waits | Check electricity, ingredients and the signal at the machine. Two signals below 30% cannot combine to meet the minimum. |
| The 100% draw stalls | Check that the ultra-low-loss preform made it back from Aquilo. The same light connection works for all four fibre grades. |

[First landing](first-landing.md) · [Power and circuits](power-and-circuits.md) · [Science and exports](science-and-exports.md)
