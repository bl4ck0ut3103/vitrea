# ![Vitrea • Precision optics. A violet crystal forms the letter I against the sunrise over the planet Vitrea.](docs/images/vitrea-logo.png)

<img align="right" src="vitrea/graphics/vitrea.png" width="17%" alt="Vitrea from orbit, with violet ridges and turquoise lakes">

Vitrea adds a planet to *Factorio: Space Age* where you route light through your factory alongside belts and pipes. Tap a glowing fissure, grow your first prism core and turn it into optical science packs.

Fly in from Vulcanus or Gleba. There's no iron or copper ore on Vitrea, so expect a busy supply route.

<br clear="right">

## 1.1.0 – The Brood Awakens

Wound a [Crystal Swarmhost](docs/guides/brood-and-defence.md#stop-a-crystal-swarmhost) and the plates on its back open. Up to a hundred runners spill out in four waves. Take it down early or load a [Shotgun Turret](docs/guides/brood-and-defence.md#cover-a-gap-with-a-shotgun-turret) with Crystal lance shells to catch several rows at once.

> [!WARNING]
> **Breaking changes for existing saves.** Before updating, let **Resonant growth** finish and save a copy. Machines switch to Crystal growth and lose their nest bonus. Every Glassworks now needs a beam at 30% strength or higher. Off-world Glassworks will stop. Run `/vitrea-light-check` to find machines waiting for light. [Update your factory](docs/guides/light-network.md#update-an-existing-factory).

![One collector sends a green 550 nm beam to the Glassworks. The belt above carries quartz sand and seed crystals. The belt below carries prism cores.](docs/images/outpost.jpg)

## Building with light

<img align="right" src="docs/images/glassworks.png" width="23%" alt="Prism cores growing under the glass dome of a Glassworks">

Smelt your first glass in a furnace. On Vitrea, an assembler can turn that glass into standard fibre for your first [Light guides](docs/guides/first-landing.md#connect-the-collector).

Every **Glassworks** needs electricity and light. [One beam](docs/guides/light-network.md#connect-a-glassworks) runs every recipe, from melting sand to drawing the purest fibre. Watch the light inside the dome change colour as the machine picks the fastest available beam.

Violet light grows prism cores quickly but fades after a short run. Red light can reach a distant outpost, though you'll wait much longer for each core.

Every bend weakens the beam. Purer glass fibre buys you more range. Splitters and circuit-controlled switches let several workshops share a source.

<br clear="right">

![Prismatic and sulfur crystal formations on Vitrea](docs/images/crystal-fields.jpg)

<img align="right" src="docs/images/crystal-excavator.png" width="23%" alt="A Crystal excavator with its drill heads around a prismatic crystal">

The **Crystal excavator** cuts into giant deposits of prismatic crystal, sulfur and carbon. It wears out diamond drill bits as it goes. A Light Boiler can supply the steam your Diamond Press needs to keep up.

<br clear="right">

## The Glass Brood

![A Prism turret fires at a nest while a gun turret holds the wall against a swarm.](docs/images/brood.jpg)

The brood can feel your machines through the ground. After dark, even factory lights can draw a swarm. Ordinary laser turrets won't hurt them. Prism turrets stun attackers while gun turrets fire piercing crystal rounds through the pack.

## Power at home and away

<p align="center">
  <img src="docs/images/fissure-dynamo.png" width="30%" alt="Fissure Dynamo with a charged Resonance Crystal">
  <img src="docs/images/spectrum-reactor.png" width="30%" alt="Spectrum Reactor receiving violet light on the left and red on the right">
</p>

The **Fissure Dynamo** (left) runs on Resonance Crystals you can ship to any planet. To run the **Spectrum Reactor** (right), feed it crystals and two natural beams of different wavelengths on opposite sides. Resonance storms boost its output and make the brood more sensitive to vibration.

Use **Crystal growth** to make prism cores. On Vitrea, turn them into optical science packs or calibrated vials for the Glassworks. Ship finished packs home to your labs and spare cores to factories where they save circuits on processing units. Optical radar keeps distant outposts in view.

## Guides

[First landing](docs/guides/first-landing.md) · [Light network](docs/guides/light-network.md) · [Mining](docs/guides/crystal-mining.md)<br>
[Defence](docs/guides/brood-and-defence.md) · [Power](docs/guides/power-and-circuits.md) · [Science and exports](docs/guides/science-and-exports.md)

## Install

Vitrea requires Factorio 2.1 with Space Age enabled. The mod is in English.

In Factorio, open **Mods → Install** and search for [Vitrea • Precision optics](https://mods.factorio.com/mod/vitrea). The game downloads both graphics packs automatically.

For a **manual install**, put all three matching ZIPs in your Factorio `mods` folder without unpacking them. Enable all three under **Mods** and restart when prompted.

- [`vitrea_1.1.0.zip`](https://github.com/bl4ck0ut3103/vitrea/releases/download/v1.1.0/vitrea_1.1.0.zip)
- [`vitrea-graphics-1_1.1.0.zip`](https://github.com/bl4ck0ut3103/vitrea/releases/download/v1.1.0/vitrea-graphics-1_1.1.0.zip)
- [`vitrea-graphics-2_1.1.0.zip`](https://github.com/bl4ck0ut3103/vitrea/releases/download/v1.1.0/vitrea-graphics-2_1.1.0.zip)

<details>
<summary>Build from source</summary>

Run `python3 tools/package.py` from the repository root, or `py -3 tools/package.py` on Windows. The script builds all three ZIPs and prints their paths. It only needs Python 3.9 or later.

</details>

Reporting a bug? Open a [GitHub issue](https://github.com/bl4ck0ut3103/vitrea/issues) with your Factorio and Vitrea versions, active mods, steps to reproduce and what you expected to happen.

[Changelog](vitrea/changelog.txt) · [Sound and music credits](vitrea/SOUND-CREDITS.md) · [MPL 2.0](LICENSE)
