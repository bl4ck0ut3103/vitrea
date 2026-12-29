# ![Vitrea • Precision optics. A violet crystal forms the letter I against the sunrise over the planet Vitrea.](docs/images/vitrea-logo.png)

<img align="right" src="vitrea/graphics/vitrea.png" width="17%" alt="Vitrea from orbit, with violet ridges and turquoise lakes">

Vitrea adds a planet to *Factorio: Space Age* where you route light through your factory alongside belts and pipes. Light collectors tap glowing fissures in the rock. Where beams from two fissures meet, you can grow crystals.

Fly in from Vulcanus or Gleba. There's no iron or copper ore on Vitrea, so expect a busy supply route.

<br clear="right">

![Turquoise and amber beams enter the Glassworks from the left and above. A blue beam heats water in the Light Boiler beside the Diamond Press.](docs/images/outpost.jpg)

## Building with light

<img align="right" src="docs/images/glassworks.png" width="23%" alt="Prism cores growing under the glass dome of a Glassworks">

The best spot for a **Glassworks** depends on which two fissures you can reach. Violet light grows prism cores quickly but fades after a short run. Red light can reach a distant outpost, though you'll wait much longer for each core.

Every bend weakens the beam. Purer glass fibre buys you more range. Splitters and circuit-controlled switches let several workshops share a source.

<br clear="right">

![Prismatic and sulfur crystal formations on Vitrea](docs/images/crystal-fields.jpg)

<img align="right" src="docs/images/crystal-excavator.png" width="23%" alt="A Crystal excavator with its drill heads around a prismatic crystal">

The **Crystal excavator** cuts into giant deposits of prismatic crystal, sulfur and carbon. It wears out diamond drill bits as it goes. A Light Boiler can supply the steam your Diamond Press needs to keep up.

<br clear="right">

## The Glass Brood

![A Prism turret fires at a nest while a gun turret holds the wall against a swarm.](docs/images/brood.jpg)

The brood can feel your machines through the ground. After dark, even factory lights can draw a swarm. Ordinary laser turrets won't hurt them. Prism turrets stun attackers while gun turrets fire piercing crystal rounds through the pack.

Far from the landing site, you might spare a nest on purpose. The Glassworks can use light scattered by a nearby colony to double prism core output with Resonant growth.

## Power at home and away

<p align="center">
  <img src="docs/images/fissure-dynamo.png" width="30%" alt="Fissure Dynamo with a charged Resonance Crystal">
  <img src="docs/images/spectrum-reactor.png" width="30%" alt="Spectrum Reactor receiving violet light on the left and red on the right">
</p>

The **Fissure Dynamo** (left) runs on Resonance Crystals you can ship to any planet. The **Spectrum Reactor** (right) needs Vitrea's natural light. Resonance storms boost its output and make the brood more sensitive to vibration.

Ship optical science packs home to your labs. Prism cores save circuits on processing units and go into the calibrated vials that let a Glassworks make more science packs per craft. Optical radar keeps distant outposts in view.

## Guides

[First landing](docs/guides/first-landing.md) · [Light network](docs/guides/light-network.md) · [Mining](docs/guides/crystal-mining.md)<br>
[Defence](docs/guides/brood-and-defence.md) · [Power](docs/guides/power-and-circuits.md) · [Science and exports](docs/guides/science-and-exports.md)

## Install

Vitrea requires Factorio 2.1 with Space Age enabled. The mod is in English.

In Factorio, open **Mods → Install** and search for [Vitrea • Precision optics](https://mods.factorio.com/mod/vitrea). The game downloads both graphics packs automatically.

For a **manual install**, put all three ZIPs in your Factorio `mods` folder without unpacking them. Enable all three under **Mods** and restart when prompted.

- [`vitrea_1.0.3.zip`](https://github.com/bl4ck0ut3103/vitrea/releases/download/v1.0.3/vitrea_1.0.3.zip)
- [`vitrea-graphics-1_1.0.3.zip`](https://github.com/bl4ck0ut3103/vitrea/releases/download/v1.0.3/vitrea-graphics-1_1.0.3.zip)
- [`vitrea-graphics-2_1.0.3.zip`](https://github.com/bl4ck0ut3103/vitrea/releases/download/v1.0.3/vitrea-graphics-2_1.0.3.zip)

The earlier [single-file release 1.0.0](https://github.com/bl4ck0ut3103/vitrea/releases/download/v1.0.0/vitrea_1.0.0.zip) includes its own graphics.

<details>
<summary>Build from source</summary>

Run `python3 tools/package.py` from the repository root, or `py -3 tools/package.py` on Windows. The script builds all three ZIPs and prints their paths. It only needs Python 3.9 or later.

</details>

Reporting a bug? Open a [GitHub issue](https://github.com/bl4ck0ut3103/vitrea/issues) with your Factorio and Vitrea versions, active mods, steps to reproduce and what you expected to happen.

[Changelog](vitrea/changelog.txt) · [Sound and music credits](vitrea/SOUND-CREDITS.md) · [MPL 2.0](LICENSE)
