# Vitrea mod settings

[Vitrea](../../README.md) · [All guides](../../README.md#guides)

Open **Settings → Mod settings → Startup** and find **Vitrea**. Change a value, confirm and restart Factorio. The 29 settings apply to the whole game, including existing saves. Everyone in a multiplayer game uses the same values.

The other guides assume the defaults below. Save a copy of your factory before experimenting. Changing light settings recalculates existing routes when the save loads. Check your busiest junctions with the Light Planner before you leave the factory running.

## Wavelengths and distance

Each colour has its own distance limit. The game measures from building centre to building centre in tiles of standard 50% fibre.

| Wavelength | Default distance | Allowed distance |
| --- | ---: | ---: |
| 400 nm | 12 | 8–512 |
| 450 nm | 16 | 8–512 |
| 500 nm | 32 | 8–512 |
| 550 nm | 48 | 24–512 |
| 600 nm | 96 | 24–512 |
| 650 nm | 192 | 24–512 |
| 700 nm | 512 | 24–512 |

Purer fibre carries the beam farther. A weak beam can still fall short of its distance limit. For example, increasing violet's range to 512 leaves its high loss per tile in place. Check the usable distance in the planner. The 550 nm minimum keeps the straight route to your [first Glassworks](first-landing.md#connect-the-collector) within reach.

| Light network | Default | Allowed | Effect |
| --- | ---: | ---: | --- |
| Signal loss per bend | 5% | 0–25% | Each turn removes this share of the remaining light. |
| Signal loss per tile | 1× | 0.1–2× | Scales each colour's loss per tile. |
| Light Bridge span | 1× | 0.5–2× | Rounds to the nearest tile, with 2 to 12 tiles between tower centres. |
| Minimum signal strength | 20% | 10–30% | A signal exactly at the minimum works. |

Glassworks, Light Boilers and each Spectrum Reactor input need the minimum signal. Below it a Diamond Press runs at base speed. An Amplifying Splitter or Wavelength Converter can restore weaker light within range at a steep power cost.

## Branching Light Guides

Set the loss **per outlet** separately for each fibre grade and junction shape. All eight settings accept 0–90%. A branching tile uses the junction loss instead of a bend loss.

| Fibre purity | T-junction, two outputs | Cross, three outputs |
| --- | ---: | ---: |
| 50% | 50% | 60% |
| 75% | 47% | 57% |
| 95% | 44% | 54% |
| 100% | 40% | 50% |

An 80% signal entering a standard T-junction leaves at 40% on each side. Another such split leaves 20% before any travel losses. Dedicated Beam Splitters keep their own rates, so very low guide losses can make a plain junction the better choice.

## The Glass Brood

All five settings start at **100%**. To keep days familiar and make nights quieter, try lowering just the night raid size. Raids shift gradually between the two sizes at dawn and dusk.

| Setting | Allowed | Effect |
| --- | ---: | --- |
| Day raid size | 25–150% | Scales the number of attackers in daylight. |
| Night raid size | 25–150% | Scales the number of attackers after dark. Each colony still has a 256-attacker limit. |
| Nest guard replacement rate | 25–200% | Changes how quickly a nest replaces its guards. |
| Time between expansion attempts | 50–200% | 200% doubles the wait. Custom map cooldowns take priority. |
| Evolution rate | 0–200% | 0% freezes evolution at its current level. |

The map's enemy and expansion switches still apply. These settings affect Vitrea only.

## New terrain

Each multiplier starts at **1×** and accepts **0.25–4×**. The landing supplies stay in place. Already generated terrain keeps its deposits, even where you have yet to explore it. Restoring the defaults later affects the next new chunks.

| Multiplier | What changes |
| --- | --- |
| Deposit frequency | Potential sites for Prismatic Sand, coal and stone. Carbonic Crystals follow coal seams. |
| Deposit richness | Amount of sand, coal and stone in each patch. |
| Crystal group frequency | Potential sites for Prismatic and Sulfur Crystal groups. Terrain and spacing limit how many fit. |
| Crystal reserves | Amount in each new Prismatic, Sulfur and Carbonic Crystal. Size and mining speed stay the same. |
| Light fissure frequency | Spacing of fissure pairs and their associated brood reefs. A higher value brings pairs closer together. |

If you want fewer mining outposts without changing the landscape much, try increasing reserves first. Frequency changes where deposits can appear, so doubling it won't necessarily give you twice as many patches.
