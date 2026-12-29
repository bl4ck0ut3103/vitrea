# Building a light network

[Vitrea](../../README.md) · [All guides](../../README.md#guides)

For your first Glassworks, find two fissures and trace a line from each one. Put the Glassworks where those lines meet at a right angle. Give the shorter route to the shorter wavelength.

![A turquoise beam enters the west side of a Glassworks. An orange beam enters from the north, leaving the other two sides free for inserters and pipes.](../images/light-network.jpg)

## Connect the first pair

1. Centre a Light collector on each fissure. Rotate its arrow towards the first guide. The fissure sets the wavelength, so turning a collector won't change its colour.
2. Lay a continuous line of Light guides from each arrow to the middle of a different Glassworks side. Use **adjacent sides**, such as west and north in the picture. The last guide rises automatically to meet the socket.
3. Power the Glassworks and select **Crystal growth**. Each beam must arrive with **at least 30% signal**. Two fissures of the same colour work. Two branches from one fissure don't.

The fissures shine day and night. A collector can carry light without electricity. Its scanner and circuit outputs need 150 kW.

## Choose a wavelength

Measure along the route from the centre of the collector to the centre of the receiver. The four purity columns give the maximum distance in tiles for a straight run of one grade. The percentage under each wavelength is its effect on crystal growth speed.

| nm<br>Speed | 50% | 75% | 95% | 100% |
|:---:|---:|---:|---:|---:|
| 🟣 400<br>+25% | 12 | 15 | 18 | 24 |
| 450<br>+20% | 16 | 20 | 24 | 32 |
| 500<br>+12.5% | 32 | 40 | 48 | 64 |
| 🟢 550<br>0% | 48 | 60 | 72 | 96 |
| 600<br>−20% | 96 | 120 | 144 | 192 |
| 650<br>−45% | 192 | 240 | 288 | 384 |
| 🔴 700<br>−90% | 512 | 640 | 768 | 1,024 |

The Glassworks averages the two speed modifiers. In the picture, 500 nm gives +12.5% and 600 nm gives −20%. Together they give −3.75%, so Crystal growth runs at **96.25% speed** before modules. The starter pair at 550 and 600 nm runs at **90%**.

Signal strength determines whether a beam gets through. Once it clears the threshold, making that beam stronger won't speed up growth. If you connect a third collector, the Glassworks picks the fastest pair that meets the recipe's requirements.

## Plan before you build

- Turn on **Alt mode** and hover over a collector, guide or receiver. The Light planner shows the route, signal at the far end, speed modifier and remaining straight tiles. On a Glassworks, check how many inputs are live and which side still needs a beam.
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

To supply two Glassworks, put a **Beam splitter** on each of the two source lines. Send one branch from each source to each machine. Each outlet gets half of the signal that reaches the splitter. **80% in gives 40% at each outlet**, even if you connect only one. Both branches still count as the same source. Use at most one passive splitter per path.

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

For mirrors, feed **three Glassworks into two assembling machines 3**. Each mirror costs 6 glass and 2 iron plates. Both assemblers together use 3.75 glass per second, exactly what the three Glassworks supply. If you're making glass from stone, put two more assembling machines 3 on Stone crushing upstream.

| Product | Glassworks melting sand | Glassworks refining glass | Glassworks drawing fibre | Assembling machines 3 | Output per minute |
|---|---:|---:|---:|---:|---:|
| Mirrors | 3 | — | — | 2 | 37.5 mirrors |
| Standard guides (50%) | 4 | — | 3 | 6 | 2,250 guides |
| Clarified fibre (75%) | 4 | 3 | 5 | — | 337.5 spools |

These lines use normal quality machines without modules or beacons. The Glassworks delivers its 50% productivity bonus every second craft. Let a few batches collect on the belt before starting the next stage.

## Make high-purity fibre

Draw fibre in a Glassworks on Vitrea. For every grade, an assembler turns one spool and two iron plates into five matching guides. You can draw the first three grades without light, though making the optical preforms takes two beams.

1. Refine 8 glass into 4 clarified glass in the Glassworks. Draw 75% fibre from it or save it for preforms. All yields here are before productivity bonuses.
2. Combine 4 clarified glass, 2 prism cores and 100 water in a Glassworks with the usual pair of light inputs. Each craft makes 2 optical preforms. Draw 95% fibre here or set the preforms aside for Aquilo.
3. On Aquilo, put 8 optical preforms, 100 fluorine and 200 cold fluoroketone into a cryogenic plant. Each craft makes one ultra-low-loss preform. Pipe the 200 hot fluoroketone back to cooling so the output stays clear.
4. Return the preform to Vitrea. For the final draw, connect **400 and 700 nm** from separate fissures to adjacent sides. Both signals must reach **80%**. The wavelengths don't change drawing speed for this recipe.

## Find a fault

| Symptom | What to check |
|---|---|
| The path ends at a junction | Separate touching guides. Use a splitter for a branch or a bridge for a crossing. |
| A beam stops just outside a machine | Check the side centre and leave a guide between the socket and the nearest bridge end. |
| Both beams arrive but the Glassworks waits | Trace each beam back to its collector. A splitter or converter preserves the original source. Check the selected recipe's signal requirement. |
| The 100% draw stalls | Check violet first. At 400 nm, 8 straight standard tiles deliver 81.7%. A ninth leaves 79.6%. Upgrade part of that line. |

[First landing](first-landing.md) · [Power and circuits](power-and-circuits.md) · [Science and exports](science-and-exports.md)
