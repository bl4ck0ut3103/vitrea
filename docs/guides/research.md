# Vitrea research tree

[Mod page](https://mods.factorio.com/mod/vitrea) · [First landing](https://github.com/bl4ck0ut3103/vitrea/blob/main/docs/guides/first-landing.md) · [All guides](https://github.com/bl4ck0ut3103/vitrea#guides)

If your next research is locked, look up its name and follow the links back to the missing step. The five diagrams trace the main routes. The tables list every direct prerequisite, including technologies from other planets.

[1. The first landing](#landing) · [2. Glass, fibre and electronics](#optics) · [3. Power and storage](#power) · [4. Perimeter defence and vibration](#defence) · [5. Prism and laser turrets](#turrets)

At standard research cost, each unit consumes one of each science pack listed. The time is for one unit at base lab speed. Three steps require an action instead of science packs. The ∞ symbol marks research you can repeat indefinitely.

<a id="landing"></a>

## The first landing

Before you fly, craft a Big mining drill on Vulcanus to unlock Tungsten steel. You can already cut your first crystal while you wait for a delivery of holmium plates.

![Vitrea research routes for the first landing. The table below lists all the connections.](../images/vitrea-122/tree-landing.png)

| Technology and effect | Needs | Research or action |
| --- | --- | --- |
| <a id="planet-discovery-vitrea"></a>**Planet discovery Vitrea**<br>Fly from Vulcanus or Gleba. Bring a Big mining drill for prismatic sand and enough metal to build your way home. | Big mining drill<br>Space platform thruster<br>Lamp<br>Electric energy distribution 1 | 1,000 units · 60 s<br>Automation, logistic, chemical, space |
| <a id="glassworks"></a>**Glassworks**<br>Build the workshop where you’ll grow prism cores, polish diamonds and cut wafers. It needs a beam to run. | [Planet discovery Vitrea](#planet-discovery-vitrea) | Smelt 50 glass. |
| <a id="optical-processing"></a>**Optical processing**<br>Make the first fibre in an assembler. Collect light, lay guides, cross obstacles with bridges and wash sand for quartz and seed crystals. | [Glassworks](#glassworks) | 100 units · 30 s<br>Automation, logistic, chemical, space |
| <a id="photothermal-compression"></a>**Photothermal compression**<br>Turn light into steam in a Light Boiler. A Diamond Press compresses carbon into diamonds. Polish them with water and add tungsten plates to make a bit. | [Optical processing](#optical-processing)<br>Tungsten steel | 400 units · 60 s<br>Automation, logistic, chemical, space |
| <a id="crystal-excavator"></a>**Crystal excavator**<br>Fit the bit to an excavator on a violet crystal. You can also use this machine to extract sulfur or carbon. | [Photothermal compression](#photothermal-compression) | Craft one diamond drill bit. |
| <a id="prismatic-extraction"></a>**Prismatic extraction**<br>Cut whole crystals into wafers or crush them for more quartz and seed crystals. Sulfur and carbon deposits won’t advance this step. | [Crystal excavator](#crystal-excavator) | Finish one cut on a violet Prismatic crystal on Vitrea. |
| <a id="optical-science-pack"></a>**Optical science pack**<br>Ship holmium plates to Vitrea and make optical science packs in a Glassworks. The labs can stay on Nauvis. | [Prismatic extraction](#prismatic-extraction)<br>Holmium processing | 200 units · 30 s<br>Automation, logistic, chemical, space |

[Back to the branches](#vitrea-research-tree)

<a id="optics"></a>

## Glass, fibre and electronics

To reach the purest fibre, you’ll need two branches. Research Industrial metrology for the intermediate grade, then bring in cryogenic science from Aquilo for the last step.

![Vitrea research routes for glass, fibre and electronics. The table below lists all the connections.](../images/vitrea-122/tree-optics.png)

| Technology and effect | Needs | Research or action |
| --- | --- | --- |
| <a id="optical-switch"></a>**Optical switching**<br>Switch a beam between two destinations by hand or with the circuit network. | [Prismatic extraction](#prismatic-extraction)<br>Circuit network | 100 units · 30 s<br>Automation, logistic, chemical, space |
| <a id="precision-dispensing"></a>**Precision dispensing**<br>Crush stone for quartz. On Vitrea, use calibrated vials to make automation, logistic, military and chemical science packs. | [Optical science pack](#optical-science-pack)<br>Military science pack | 250 units · 60 s<br>Automation, logistic, chemical, space, optical |
| <a id="industrial-metrology"></a>**Industrial metrology**<br>Get more production and utility science packs from the same components by filling calibrated vials. | [Precision dispensing](#precision-dispensing)<br>Production science pack<br>Utility science pack | 750 units · 60 s<br>Automation, logistic, chemical, production, utility, space, optical |
| <a id="photonic-circuitry"></a>**Photonic circuitry**<br>Use prism cores to save electronic and advanced circuits on processing units, wherever you build them. | [Optical science pack](#optical-science-pack)<br>Processing unit<br>Production science pack | 1,000 units · 45 s<br>Automation, logistic, chemical, production, space, optical |
| <a id="optical-reconnaissance"></a>**Optical reconnaissance**<br>Keep more of an outpost in live radar view. Budget extra power for each Optical radar. | [Optical science pack](#optical-science-pack)<br>Radar<br>Processing unit | 750 units · 30 s<br>Automation, logistic, chemical, space, optical |
| <a id="vacuum-fining"></a>**Vacuum fining**<br>Draw 75% fibre from clarified glass for longer runs of guides and bridges. | [Optical science pack](#optical-science-pack) | 250 units · 30 s<br>Automation, logistic, chemical, space, optical |
| <a id="precision-fibre-optics"></a>**Precision fibre optics**<br>Draw 95% fibre from optical preforms on Vitrea. A nearby violet source can now reach a second row of machines more easily. | [Vacuum fining](#vacuum-fining)<br>[Industrial metrology](#industrial-metrology)<br>Metallurgic science pack | 1,500 units · 60 s<br>Automation, logistic, chemical, space, optical, production, utility, metallurgic |
| <a id="beam-splitting"></a>**Beam splitting**<br>Feed up to three lines from one beam. Better fibre cuts the loss at each outlet. | [Optical science pack](#optical-science-pack) | 500 units · 60 s<br>Automation, logistic, chemical, space, optical |
| <a id="wavelength-converter"></a>**Wavelength converter**<br>Pick a new wavelength and restore the beam to full strength. Weak inputs cost a lot of electricity. | Quantum processor<br>[Optical science pack](#optical-science-pack) | 1,500 units · 60 s<br>Automation, logistic, chemical, production, utility, space, metallurgic, agricultural, electromagnetic, cryogenic, optical |
| <a id="amplifying-splitter"></a>**Amplifying splitter**<br>Power up to three full-strength outputs at the original wavelength. Each extra output draws more power. | [Wavelength converter](#wavelength-converter)<br>[Beam splitting](#beam-splitting) | 2,000 units · 60 s<br>Automation, logistic, chemical, production, utility, space, metallurgic, agricultural, electromagnetic, cryogenic, optical |
| <a id="converter-efficiency"></a>**Wavelength converter efficiency**<br>Reduce the power draw of converters and amplifying splitters. The surcharge for weak signals stays the same. | [Wavelength converter](#wavelength-converter) | ∞ 1,500 units at level 1, doubling each level · 60 s<br>Automation, logistic, chemical, production, utility, space, metallurgic, agricultural, electromagnetic, cryogenic, optical |
| <a id="ultra-low-loss-fibre-optics"></a>**Ultra-low-loss fibre optics**<br>Refine preforms on Aquilo, then draw 100% fibre on Vitrea. The best guides double the original reach. | [Precision fibre optics](#precision-fibre-optics)<br>[Wavelength converter](#wavelength-converter)<br>Cryogenic science pack | 8,000 units · 60 s<br>Automation, logistic, chemical, space, optical, production, utility, military, metallurgic, agricultural, electromagnetic, cryogenic |

[Back to the branches](#vitrea-research-tree)

<a id="power"></a>

## Power and storage

Build the generating equipment in a Glassworks. A Solar Kiln or a Fissure Dynamo can travel with you. The Spectrum Reactor only works on Vitrea.

![Vitrea research routes for power and storage. The table below lists all the connections.](../images/vitrea-122/tree-power.png)

| Technology and effect | Needs | Research or action |
| --- | --- | --- |
| <a id="concentrator-solar-panel"></a>**Concentrator solar panel**<br>Collect more sunlight per tile than a standard solar panel. | [Optical science pack](#optical-science-pack)<br>Solar energy | 500 units · 60 s<br>Automation, logistic, chemical, space, optical |
| <a id="advanced-photovoltaics"></a>**Advanced photovoltaics**<br>A tandem panel produces twice the power of a concentrator in the same footprint. | [Concentrator solar panel](#concentrator-solar-panel)<br>Utility science pack | 1,000 units · 45 s<br>Automation, logistic, chemical, utility, space, optical |
| <a id="solar-kiln"></a>**Solar Kiln**<br>Store heat from daylight to keep the grid running after sunset. You can ship a finished kiln to another planet. | [Concentrator solar panel](#concentrator-solar-panel)<br>Production science pack<br>Utility science pack | 1,000 units · 60 s<br>Automation, logistic, chemical, production, utility, space, optical |
| <a id="fissure-dynamo"></a>**Fissure Dynamo**<br>Grow Resonance Crystals on Vitrea and use them as portable fuel for a dynamo anywhere. | [Solar Kiln](#solar-kiln)<br>[Prismatic extraction](#prismatic-extraction)<br>Metallurgic science pack<br>Electromagnetic science pack | 1,800 units · 60 s<br>Automation, logistic, chemical, production, utility, space, optical, metallurgic, electromagnetic |
| <a id="pulse-energy-storage"></a>**Pulse energy storage**<br>Pair supercapacitors with resonance crystals to carry the grid through sudden peaks in demand. | [Fissure Dynamo](#fissure-dynamo)<br>Electric energy accumulators | 1,500 units · 60 s<br>Automation, logistic, chemical, production, utility, metallurgic, electromagnetic, space, optical |
| <a id="spectrum-reactor"></a>**Spectrum Reactor**<br>On Vitrea, feed two different natural wavelengths into opposite ports. Strong violet and red beams give the highest output for each crystal. | [Fissure Dynamo](#fissure-dynamo)<br>[Beam splitting](#beam-splitting) | 3,000 units · 60 s<br>Automation, logistic, chemical, production, utility, space, optical, metallurgic, electromagnetic |

[Back to the branches](#vitrea-research-tree)

<a id="defence"></a>

## Perimeter defence and vibration

Both ammunition lines open before optical science. A few rounds in a regular gun turret can buy you time to research the Shotgun Turret.

![Vitrea research routes for perimeter defence and vibration. The table below lists all the connections.](../images/vitrea-122/tree-defence.png)

| Technology and effect | Needs | Research or action |
| --- | --- | --- |
| <a id="quartz-sabot-magazine"></a>**Quartz sabot ammunition**<br>A round can pass through the first enemy and hit a second. | Military 2<br>[Prismatic extraction](#prismatic-extraction) | 100 units · 30 s<br>Automation, logistic, chemical, space |
| <a id="crystal-lance-magazine"></a>**Crystal lance ammunition**<br>Each round can strike four enemies in a line. These rounds hit a Crystal Swarmhost especially hard. | [Quartz sabot ammunition](#quartz-sabot-magazine)<br>[Prismatic extraction](#prismatic-extraction)<br>Military science pack | 250 units · 30 s<br>Automation, logistic, military, chemical, space |
| <a id="quartz-sabot-shells"></a>**Quartz sabot shells**<br>Each shotgun pellet can pass through one enemy and strike a second. | Military 3<br>[Prismatic extraction](#prismatic-extraction) | 100 units · 30 s<br>Automation, logistic, military, chemical, space |
| <a id="crystal-lance-shells"></a>**Crystal lance shells**<br>A single pellet can reach the fourth enemy in a crowd. | [Quartz sabot shells](#quartz-sabot-shells)<br>[Prismatic extraction](#prismatic-extraction) | 250 units · 30 s<br>Automation, logistic, military, chemical, space |
| <a id="shotgun-turret"></a>**Shotgun Turret**<br>Put a drum-fed shotgun on the wall. It takes standard, piercing, quartz sabot and crystal lance shells. | Gun turret<br>[Quartz sabot shells](#quartz-sabot-shells)<br>[Optical science pack](#optical-science-pack) | 300 units · 30 s<br>Automation, logistic, military, chemical, space, optical |
| <a id="crystal-reinforcement"></a>**Crystal reinforcement**<br>Replace weak sections of an existing perimeter with tougher Crystal walls and gates. | [Optical science pack](#optical-science-pack)<br>Gate<br>Military science pack | 750 units · 30 s<br>Automation, logistic, chemical, military, space, optical |
| <a id="seismic-insulation"></a>**Seismic Insulation**<br>Lay Resonance Dampening Foundation to cut the vibration reaching the bedrock. | [Optical science pack](#optical-science-pack)<br>[Prismatic extraction](#prismatic-extraction)<br>Concrete<br>Production science pack<br>Utility science pack | 750 units · 60 s<br>Automation, logistic, chemical, production, utility, space, optical |
| <a id="resonance-suppression"></a>**Resonance Suppression**<br>Reduce vibration from working machines across Vitrea. Lamps can still attract the Brood at night. | [Seismic Insulation](#seismic-insulation) | ∞ 1,000 units at level 1, doubling each level · 60 s<br>Automation, logistic, chemical, production, utility, space, optical |
| <a id="seismic-sensor"></a>**Seismic sensor**<br>Read vibration, light levels and the countdown to the next Resonance Storm on the circuit network. | [Optical science pack](#optical-science-pack)<br>Circuit network<br>Production science pack<br>Utility science pack | 150 units · 60 s<br>Automation, logistic, chemical, production, utility, space, optical |
| <a id="resonance-beacon"></a>**Resonance beacon**<br>Lure a swarm towards a defended position. The pulse can reach nests that would otherwise leave you alone. | [Seismic sensor](#seismic-sensor)<br>[Seismic Insulation](#seismic-insulation) | 500 units · 60 s<br>Automation, logistic, chemical, production, utility, space, optical |

[Back to the branches](#vitrea-research-tree)

<a id="turrets"></a>

## Prism and laser turrets

Pick a Prism turret upgrade based on what gets past the wall. Save the laser upgrades for other planets.

![Vitrea research routes for prism and laser turrets. The table below lists all the connections.](../images/vitrea-122/tree-turrets.png)

| Technology and effect | Needs | Research or action |
| --- | --- | --- |
| <a id="prism-turret"></a>**Prism turret**<br>The beam damages one target. The flash briefly stops the creatures around it. | [Optical science pack](#optical-science-pack)<br>Laser turret | 750 units · 60 s<br>Automation, logistic, military, chemical, space, optical |
| <a id="prism-turret-blind-radius-1"></a>**Prism turret flash radius 1**<br>Widen the flash from 2 to 3 tiles. | [Prism turret](#prism-turret) | 750 units · 60 s<br>Automation, logistic, military, chemical, space, optical |
| <a id="prism-turret-blind-radius-2"></a>**Prism turret flash radius 2**<br>Widen the flash from 3 to 4 tiles. | [Prism turret flash radius 1](#prism-turret-blind-radius-1) | 1,500 units · 60 s<br>Automation, logistic, military, chemical, space, optical |
| <a id="prism-turret-blind-duration-1"></a>**Prism turret blind duration 1**<br>Hold a group still for 0.5 seconds, up from 0.3. | [Prism turret](#prism-turret) | 750 units · 60 s<br>Automation, logistic, military, chemical, space, optical |
| <a id="prism-turret-blind-duration-2"></a>**Prism turret blind duration 2**<br>Extend the effect to 0.6 seconds. | [Prism turret blind duration 1](#prism-turret-blind-duration-1) | 1,500 units · 60 s<br>Automation, logistic, military, chemical, space, optical |
| <a id="prism-turret-shooting-speed-1"></a>**Prism turret shooting speed 1**<br>Fire every 2 seconds, down from 3. | [Prism turret](#prism-turret) | 750 units · 60 s<br>Automation, logistic, military, chemical, space, optical |
| <a id="prism-turret-shooting-speed-2"></a>**Prism turret shooting speed 2**<br>Bring the interval down to 1.5 seconds. | [Prism turret shooting speed 1](#prism-turret-shooting-speed-1) | 1,500 units · 60 s<br>Automation, logistic, military, chemical, space, optical |
| <a id="laser-turret-multi-targeting-1"></a>**Laser turret multi-targeting 1**<br>A laser turret can fire at two enemies at once. Use it on planets where enemies take laser damage. | [Beam splitting](#beam-splitting)<br>Laser turret | 1,500 units · 60 s<br>Automation, logistic, military, chemical, space, optical |
| <a id="laser-turret-multi-targeting-2"></a>**Laser turret multi-targeting 2**<br>Add a third target. Each active beam draws power separately. | [Laser turret multi-targeting 1](#laser-turret-multi-targeting-1)<br>[Industrial metrology](#industrial-metrology) | 3,000 units · 60 s<br>Automation, logistic, military, chemical, production, utility, space, optical |
| <a id="laser-turret-efficiency"></a>**Laser turret efficiency**<br>Spend less energy per beam. Each further level saves a little less. | [Laser turret multi-targeting 2](#laser-turret-multi-targeting-2) | ∞ 1,000 units at level 1, doubling each level · 60 s<br>Automation, logistic, military, chemical, production, utility, space, optical |

[Back to the branches](#vitrea-research-tree)
