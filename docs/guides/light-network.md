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

You can walk across a guide. Belts, pipes, rails and buildings need their own tiles. To cross a second guide, place two Light bridges **2 to 6 tiles apart**, measured from centre to centre. Face the ends towards each other and put a guide behind each one. Only a flat guide can pass underneath. Keep its raised connectors outside the crossing.

To supply two Glassworks, put a **Beam splitter** on each of the two source lines. Send one branch from each source to each machine. Each branch keeps 45% of the incoming signal. You can use one passive splitter per path.

Every ordinary bend costs another 5% of the remaining signal. A 40-tile path at 550 nm through standard guides carries 66.9% straight through. With one splitter, the straight branch arrives at **30.1%**. Add one bend at the same total length and only **28.6%** arrives. The machine stops even though the path is shorter than 48 tiles.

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
