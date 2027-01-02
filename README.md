# ![Vitrea • Precision optics. A violet crystal forms the letter I against the sunrise over the planet Vitrea.](docs/images/vitrea-logo.png)

<img align="right" src="vitrea/graphics/vitrea.png" width="17%" alt="Vitrea from orbit, with violet ridges and turquoise lakes">

Vitrea adds a planet to *Factorio: Space Age* where you route light through your factory alongside belts and pipes. Tap a glowing fissure, grow prism cores and cut wafers from the crystals under your feet.

Fly in from Vulcanus or Gleba. There's no iron or copper ore on Vitrea, so expect a busy supply route.

<br clear="right">

## Vitrea 1.2.2

Can’t see what’s blocking a Light bridge? Turn on Alt mode and hover over either tower. The [Light Planner](docs/guides/light-network.md#plan-before-you-build) marks the tile in red and tells you what’s in the way. Press `Shift + L` to measure a new route or check how much light each branch will get after a splitter upgrade.

Construction robots now keep the charge left in a crystal when they upgrade a Spectrum Reactor or Fissure Dynamo. The Landing Manifest and all six light exercises are also available in German.

[Release notes](https://github.com/bl4ck0ut3103/vitrea/releases/tag/v1.2.2) · [Upgrading from 1.2.0 or earlier](docs/guides/light-network.md#update-an-existing-factory)

![A Light collector feeds red light into a Wavelength converter. The violet beam leaving the converter speeds up the Glassworks on the right.](docs/images/wavelength-converter.png)

## Building with light

<img align="right" src="docs/images/glassworks.png" width="23%" alt="Prism cores growing under the glass dome of a Glassworks">

Smelt your first glass in a furnace. On Vitrea, an assembler can turn that glass into standard fibre for your first [Light guides](docs/guides/first-landing.md#connect-the-collector).

Every **Glassworks** needs electricity and light. [One beam](docs/guides/light-network.md#connect-a-glassworks) runs every recipe, from melting sand to drawing the purest fibre. Watch the light inside the dome change colour as the machine picks the fastest available beam.

Violet light grows prism cores quickly but fades after a short run. Red light can reach a distant outpost, though you'll wait much longer for each core.

Every bend weakens the beam. Purer glass fibre buys you more range. Connect a Light guide to the side of another to [split a beam](docs/guides/light-network.md#branch-with-light-guides). If the light runs short, use a Beam splitter or [restore it to full strength](docs/guides/power-and-circuits.md#restore-a-beam) with an Amplifying splitter.

<br clear="right">

![Prismatic and sulfur crystal formations on Vitrea](docs/images/crystal-fields.jpg)

<img align="right" src="docs/images/crystal-excavator.png" width="23%" alt="A Crystal excavator with its drill heads around a prismatic crystal">

The **Crystal excavator** wears down diamond drill bits as it cuts into giant deposits of prismatic crystal, sulfur and carbon. Keep it supplied with a [diamond line](docs/guides/crystal-mining.md#supply-the-first-bit). A Light Boiler supplies steam to the Diamond Press, where carbon becomes industrial diamonds.

<br clear="right">

## The Glass Brood

![A Prism turret fires at a nest while a gun turret holds the wall against a swarm.](docs/images/brood.jpg)

The brood can feel your machines through the ground. After dark, even factory lights can draw a swarm. Ordinary laser turrets won't hurt them. Prism turrets stun attackers while gun turrets fire piercing crystal rounds through the pack.

Wound a [Crystal Swarmhost](docs/guides/brood-and-defence.md#stop-a-crystal-swarmhost) and up to a hundred runners spill out in four waves. Load a [Shotgun Turret](docs/guides/brood-and-defence.md#cover-a-gap-with-a-shotgun-turret) with Crystal lance shells to catch several rows at once.

## Power at home and away

<p align="center">
  <img src="docs/images/fissure-dynamo.png" width="30%" alt="Fissure Dynamo with a charged Resonance Crystal">
  <img src="docs/images/spectrum-reactor.png" width="30%" alt="Spectrum Reactor receiving violet light on the left and red on the right">
</p>

The **Fissure Dynamo** (left) runs on Resonance Crystals you can ship to any planet. To run the **Spectrum Reactor** (right), feed it crystals and two natural beams of different wavelengths on opposite sides. Resonance storms boost its output and make the brood more sensitive to vibration.

Bring holmium plates from Fulgora to Vitrea. A Glassworks combines them with prism cores, crystal wafers, glass and advanced circuits to make [optical science packs](docs/guides/science-and-exports.md). Ship the packs home to your labs and spare cores to factories where they save circuits on processing units.

## Guides

[First landing](docs/guides/first-landing.md) · [Research tree](docs/guides/research.md) · [Light network](docs/guides/light-network.md) · [Mining](docs/guides/crystal-mining.md)<br>
[Defence](docs/guides/brood-and-defence.md) · [Power](docs/guides/power-and-circuits.md) · [Science and exports](docs/guides/science-and-exports.md) · [Mod settings](docs/guides/settings.md)

## Install

Vitrea requires Factorio 2.1 with Space Age enabled. The mod is in English, with German translations for the Light Planner, splitter controls, Landing Manifest and light exercises.

In Factorio, open **Mods → Install** and search for [Vitrea • Precision optics](https://mods.factorio.com/mod/vitrea). The game downloads both graphics packs automatically.

For a **manual install**, put all three matching ZIPs in your Factorio `mods` folder without unpacking them. Enable all three under **Mods** and restart when prompted.

- [`vitrea_1.2.2.zip`](https://github.com/bl4ck0ut3103/vitrea/releases/download/v1.2.2/vitrea_1.2.2.zip)
- [`vitrea-graphics-1_1.2.2.zip`](https://github.com/bl4ck0ut3103/vitrea/releases/download/v1.2.2/vitrea-graphics-1_1.2.2.zip)
- [`vitrea-graphics-2_1.2.2.zip`](https://github.com/bl4ck0ut3103/vitrea/releases/download/v1.2.2/vitrea-graphics-2_1.2.2.zip)

<details>
<summary>Build from source</summary>

Run `python3 tools/package.py` from the repository root, or `py -3 tools/package.py` on Windows. The script builds all three ZIPs and prints their paths. It only needs Python 3.9 or later.

</details>

Reporting a bug? Open a [GitHub issue](https://github.com/bl4ck0ut3103/vitrea/issues) with your Factorio and Vitrea versions, active mods, steps to reproduce and what you expected to happen.

[Changelog](vitrea/changelog.txt) · [Sound and music credits](vitrea/SOUND-CREDITS.md) · [MPL 2.0](LICENSE)
