# Building a light network

[Vitrea](../../README.md) · [All guides](../../README.md#guides)

A powered Glassworks runs every recipe on **one beam of any wavelength**. With the [default settings](settings.md), the signal must reach the machine at **20% strength or higher**. Pick a wavelength for speed and a route short enough to deliver it.

![A single blue beam enters the west socket of the Glassworks and lights up the crystals under the dome.](../images/light-network.jpg)

## Connect a Glassworks

1. Run `/vitrea-guide` to find the **550 nm** starter fissure and a suitable Glassworks site. Centre a Light collector on the fissure and rotate its arrow towards the first guide. The dial, output lens and glass coupling to the first guide show the fissure's colour, even when the scanner stops.
2. Connect a continuous line of Light guides from the arrow to the middle of any side of the Glassworks. The last guide rises automatically to meet the socket.
3. Power the Glassworks and check the signal at the machine in Alt mode. Once the line works for Crystal growth, it works for optical science, Resonance Crystals and even the final draw of 100% fibre.

For the [first connection](first-landing.md#connect-the-collector), smelt glass in a furnace and draw 50% fibre in an assembler on Vitrea. A collector carries light day and night without power. Its scanner and circuit outputs need 150 kW.

Follow the glow in each glass coupling to see which wavelength reaches that port. A Wavelength converter can show two colours at once. If it loses power, the input stays lit and the output goes dark.

Hover over a recipe in the crafting menu. The **Glassworks** row shows the light requirement when you craft in that machine. Furnaces and assemblers can still run their own recipes without light.

## Update an existing factory

Keep your map. Save a copy and update all three [Vitrea packages](../../README.md#install) together.

### Coming from 1.2.0

Check places where three or four Light guides touch. They used to block the beam. Now the light splits automatically, even if a side branch is only one tile long. Remove spare ends, leave a gap between parallel runs and use a Light bridge where two independent beams cross.

A signal of **20%** is enough to start a Glassworks or Light Boiler. A Diamond Press applies the wavelength's speed modifier at the same threshold, so a newly connected red beam can slow it down. Check any circuits wired to the collector's signal `M`. A 25% signal now has five percentage points to spare.

**Coming from 1.1.0 or earlier?** Let the affected lines finish their current batches and check your overnight power supply. If you're still on 1.0.3, [finish any Resonant growth batches first](#coming-from-103).

### Breaking changes since 1.1.0

1. **Check the grid.** A normal [Solar Kiln](power-and-circuits.md#solar-kiln) now stores 5 GJ, down from 24 GJ. Heat above the new limit is lost on update. It can supply up to 300 MW, but collects only 80 MW at noon on Nauvis. Add backup power if you relied on stored heat at night. To build more kilns, supply six Thermal Storage Cores and 100 copper plates per kiln alongside the receivers, steel and processing units.
2. **Check the steam.** The [Diamond Press](crystal-mining.md#turn-carbon-into-diamonds) needs at least **500 °C**. If an ordinary boiler feeds it, disconnect the boiler and flush the press, pipes and tanks before connecting a Light Boiler or heat exchanger.
3. **Check the research queue.** Completed research carries over. If Photothermal compression is locked, check Optical processing and Tungsten steel. Craft a Big mining drill on Vulcanus to unlock Tungsten steel. If **Prismatic extraction** is still pending, let a Crystal excavator make one cut on a violet crystal. Sulfur and carbon don't count. Optical science pack research also needs **Holmium processing**. Recycle scrap on Fulgora to get holmium ore. Paused Vitrea research returns to the queue as you meet the new requirements.
4. **Restart optical science.** [Cut whole prismatic crystals with water](crystal-mining.md#split-the-crystal-supply) in a Glassworks. Each [batch of four packs](science-and-exports.md#a-first-batch-for-precision-dispensing) takes 6 Crystal Wafers, 20 glass, 2 prism cores, 2 advanced circuits and 4 holmium plates. Check your belts and any filtered inserters.
5. **Route spare wafers.** Supply the lines making Wavelength converters, Amplifying splitters, Optical radars and Resonance Chambers. Ship wafers to Aquilo with your optical preforms for [100% fibre](#make-high-purity-fibre).
6. **Inspect splitter connections.** Both splitters accept light from any side and detect up to three outputs. A guide touching a previously unused port can add a branch even if its far end is open. Check the ports in Alt mode. Remove stray guides and keep a single source per splitter. Leave a tile of clearance if a guide runs past a new Diamond Press light port.
7. **Budget for the new load.** At the same input strength, a two-output [Amplifying splitter](power-and-circuits.md#restore-a-beam) now draws **50% more power**. Three outputs double the old draw. On a standard passive [Beam splitter](#cross-or-split-a-line), each branch keeps 80% of the signal with one or two outputs and 75% with three.

### Coming from 1.0.3

**Before updating**, stop the inserters feeding **Resonant growth** and let each Glassworks finish its last batch.

An unfinished batch has already used 16 quartz sand and 2 seed crystals. After the update it produces one base prism core instead of three. Cancelling it after the update returns only 8 quartz sand and 1 seed crystal. If a batch can't finish, clear the recipe while you're still on 1.0.3.

After loading the save, check these lines as well.

1. **Find the machines waiting for light.** In chat, enter `/vitrea-light-check`. Each page lists up to five Glassworks on your team with a recipe selected and no usable light. Click a GPS link to locate one. Enter `/vitrea-light-check 2` for the next page.
2. **Reconnect production on Vitrea.** A single beam of any wavelength at **20% signal or higher** runs every recipe. Use Alt mode to check the signal at the machine. If you've run out of guides, smelt glass in a furnace and [draw 50% fibre in an assembler](first-landing.md#connect-the-collector) on Vitrea. One roll and two iron plates make five guides.
3. **Check converter outputs.** If a passive Beam splitter touches a Wavelength converter's output, move the splitter one tile farther along and place a Light guide between them. Check the [signal on each branch](#cross-or-split-a-line).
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

If a 500 nm line and a 600 nm line both reach the Glassworks at 20% strength or higher, it uses **500 nm for +12.5% speed**. If the 500 nm signal falls below 20%, it switches to 600 nm for **−20%**. When the faster line recovers, the machine switches back. Watch the working beam inside the dome to see which line is active.

The bonuses don't add together. At a given wavelength, a 35% signal gives the same crafting speed as a 90% signal. The stronger signal gives you more room to extend the line.

## Plan before you build

Turn on **Alt mode**. An open end shows how many straight tiles you can add. A finished line shows the wavelength and signal delivered to the machine. Hover over a guide to inspect its section of the route. Before a splitter or converter you see the input. After it you see what reaches the next device.

1. **Check a different fibre grade.** Hold the guide you want to build. The **Preview** uses it for the extension and keeps the cost of the installed guides. Place ghosts or order upgrades to compare the **Plan** with your **Live** setup.
2. **Measure a route.** Press **Shift + L** at the target to measure from the nearest open end. To plan a branch, press **Shift + L** on a lit guide first, then again at the target. Check the other outlets too, since adding a branch reduces the signal on all of them.
3. **Follow the markers.** The green square marks the start, blue marks the goal and red marks the first problem. The ruler checks both ways around a corner and counts only the guides you still need to place. It measures to the marked tile even if you join an existing line or keep building past it. Press **Shift + L** again to clear the measurement.

Leave enough range beyond the last guide to reach the centre of the machine. On a Glassworks you can check which input is active and which are backups. The Spectrum Reactor panel shows both natural inputs and explains why a pair cannot run the reactor. Try six practice layouts in `/vitrea-lessons` without spending materials.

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

Keep machine connections, walls, rails, large machines and other bridges out of the span. Each tower and each ground guide still needs its own tile.

A flat guide can pass under the beam until it connects directly to a machine port. Even the flush connections on an **Amplifying splitter** or **Optical switch** block the bridge. In Alt mode, hover over either tower to see the blocked tile and its cause. The red square marks the first obstruction from the incoming side. Move the machine one tile farther from the span and extend the guide so the connection sits outside the crossing.

### Branch with Light guides

Build a side branch anywhere along a lit guide. The junction finds the incoming beam automatically. A T feeds two outlets and a cross feeds three. Both keep the incoming wavelength and share the remaining distance budget. Only the guide at the junction determines the split loss. Item quality has no effect on it.

![A 500 nm collector feeds one Glassworks at a T. The next junction feeds two Diamond Presses and another Glassworks.](../images/light-guide-junctions.png)

| Fibre at the junction | Loss per outlet at a T | Loss per outlet at a cross |
|---|---:|---:|
| 50% | 50% | 60% |
| 75% | 47% | 57% |
| 95% | 44% | 54% |
| 100% | 40% | 50% |

With standard fibre and 80% arriving, a T sends **40%** down each branch. Connect a third outlet and all three get **32%**. The first tile of a branch counts even if its far end is open. Ghosts affect the preview only.

Losses multiply. In the picture, 100% fibre at both junctions leaves 60% × 50% = **30%** of the original beam on each of the last three branches before distance losses. With standard fibre the same route would leave at most 50% × 40% = **20%**, so even a short run would fall below the minimum.

Each guide still costs distance. A normal corner costs another 5% of the remaining signal. A branch turning off at a T or cross pays only the split loss on top of distance.

### Keep more light with a Beam splitter

Put a **1 × 1 Beam splitter** on a lit line. Feed one side and connect one, two or three of the others. The splitter finds its input automatically, so you can leave it in place when you reroute the supply. A third outlet increases the loss on **every branch**. A single attached guide counts even if its far end is open.

You can chain Beam splitters to reach machines farther along the same line. They can touch or have guides between them. In the layout below each splitter has two outputs. With standard splitters, the Glassworks branch keeps 80% of the original signal, and each Diamond Press branch keeps 80% × 80% = **64%** before guide losses. The distance budget continues from the collector.

<p align="center"><img src="../images/splitter-chain.png" width="650" alt="The first splitter feeds the Glassworks above it. The next splitter sends light to a Diamond Press on each side."></p>

Read the loss per outlet in the table below. The splitter's fibre purity and the number of connected outputs set that loss. Guide purity and item quality do not change it.

| Splitter purity | Loss with 1–2 outputs | Loss with 3 outputs | Each outlet at 80% input, 1–2 / 3 outputs | Research |
|---|---:|---:|---:|---|
| 50% | 20% | 25% | 64% / 60% | Beam splitting |
| 75% | 15% | 19% | 68% / 64.8% | Beam splitting + Vacuum fining |
| 95% | 12% | 15% | 70.4% / 68% | Beam splitting + Precision fibre optics |
| 100% | 10% | 11% | 72% / 71.2% | Beam splitting + Ultra-low-loss fibre optics |

You can research the fibre grades first and use their guides and bridges right away. When you finish **Beam splitting**, you also get the splitter recipes for every grade you already know.

Splitters from 1.1.0 become the 50% grade automatically. To craft the next grade, combine one splitter with one roll of the higher-grade fibre. Upgrade it in place to keep the branches connected. The wavelength and the remaining distance stay the same.

In **Alt mode**, hover over the splitter to see the input and active outputs. Hover over a guide on any branch to check how much reaches the far end.

The side outlets have no extra bend loss. Each bend in the guides costs 5% of the remaining signal. For example, a 550 nm beam travelling 48 tiles through standard guides reaches a Glassworks at 61.7% strength. With a standard splitter feeding two outputs along the same route, the machine gets **49.4%**. One guide bend at the same total length brings that down to **46.9%**.

Try the fifth exercise in `/vitrea-lessons`. At 700 nm over 500 standard tiles, each branch of a standard T gets **18.4%**. Upgrade the junction to 95% fibre and each gets about **20.6%**. A third outlet brings all three below the minimum. A standard Beam splitter handles all three at **27.6%** each.

If you only need one destination at a time, an [Optical switch](power-and-circuits.md#route-a-beam) avoids the split loss. If every branch needs full strength, check your grid before installing an [Amplifying splitter](power-and-circuits.md#restore-a-beam).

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

1. Refine 8 glass into 4 clarified glass in the Glassworks. Draw 75% fibre from it or save it for preforms. One beam at 20% or higher covers both steps. All yields here are before productivity bonuses.
2. Keep the same line connected. Combine 4 clarified glass, 2 prism cores and 100 water in the Glassworks. Each craft makes 2 optical preforms. Draw 95% fibre from the preforms or save them for Aquilo.
3. Ship [Crystal Wafers](crystal-mining.md#split-the-crystal-supply) to Aquilo with the preforms. Feed a cryogenic plant 8 optical preforms, 5 wafers, 100 fluorine and 200 cold fluoroketone per ultra-low-loss preform. Pipe the 200 hot fluoroketone back to cooling so the output stays clear.
4. Return the preform to Vitrea. One beam at **20% strength or higher** works for the final draw. At 400 nm the Glassworks draws 100% fibre 25% faster than at 550 nm.

## Find a fault

| Symptom | What to check |
|---|---|
| The junction goes dark | Check for two sources or a loop. Use a Light bridge to separate crossing paths. |
| A beam stops just outside a machine | Check the side centre and leave a guide between the socket and the nearest bridge end. |
| A beam arrives but the Glassworks waits | Check electricity, ingredients and the signal at the machine. Two signals below 20% cannot combine to meet the minimum. |
| The 100% draw stalls | Check that the ultra-low-loss preform made it back from Aquilo. The same light connection works for all four fibre grades. |

[First landing](first-landing.md) · [Power and circuits](power-and-circuits.md) · [Science and exports](science-and-exports.md)
