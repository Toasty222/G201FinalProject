# Cavern Crawler

G-201 field prototype for Redot 26.3. Run `Main/Main.tscn`. The fictional Mt. Inverse Abyss stands in the Desolation desert. The tube has basalt walls, ledges from an earlier lava level and a roof opening. Its 13 colored blocks represent comparison specimens from the lab tray. They did not all form in the tube.

1. Explore with WASD and the mouse. Space jumps and F switches the headlamp. Aim at a nearby block and left-click to scan.
2. Read the scan to the end. Click or press Enter to split the sample in the inspection view.
3. Fill in the blanks. Press Enter to check, then Enter again to advance. **Review scan** keeps the current answers. Finish the fourth question to resume exploring. Esc ends an inspection early. Rescanning starts at question one.

The split is a static model. The cave specimen stays intact for repeat testing. The prototype has no scoring, audio or animation.

## How the prototype fits together

- [Main](Main/Main.gd) builds the tube, places specimens and connects player signals to the interface. Ground and walls stay here while they are static.
- [Player](Player/Player.gd) handles movement, mouse look, the headlamp and the scan ray. It reports whether it can scan and which rock was selected.
- [Field UI](UI/UI.tscn) owns the HUD, field notes and analysis panels. [UI.gd](UI/UI.gd) handles the three states and reports when inspection closes. [SampleView](UI/SampleView.gd) shows the intact or split model using a separate camera and light.
- [RockDatabase](RockData/RockDatabase.gd) reads the [specimen CSV](RockData/rock_list.csv) and [questions JSON](RockData/rock_questions.json) once at startup. Both use the same rock IDs. See the [editing guide](RockData/QUESTION_FORMAT.md).

## Target and scope

The primary test build is the **Windows Desktop** x86-64 export with embedded game data, run on Linux through Wine or Proton. The native Linux preset remains available. Both presets include CSV and JSON.

Keep the prototype focused on one tube and the explore, scan, analyze, return loop. The next proposed playtest uses simple geometry for a handheld scanner. Check that the player can aim, read the display and resume exploring without losing their bearings. Leave detailed art, animation and sound for a later pass.

## Licensing and creator permissions

**Gameplay recordings, livestreams and educational demonstrations are welcome, including monetized ones.** Contribute something of your own. Your own gameplay counts, even without commentary. You can show the in-game art and keep incidental soundtrack audio in your presentation without asking first.

| Material | Terms |
| --- | --- |
| Code, technical documentation and functional scene definitions | [MIT](LICENSES/MIT.txt) |
| Original educational content and nonmusical sound effects | [CC BY 4.0](LICENSES/CC-BY-4.0.txt) |
| Toasty222's original artwork, models and soundtrack | [All rights reserved, with gameplay and presentation permissions](LICENSE.md#artwork-and-music) |
| Third-party works | Their respective terms |

See [the full policy](LICENSE.md) for attribution, examples and how to request permission for other uses.

## Field sources

The G-201 archive supplied the gameplay sketch, sample photo, lab observations and setting. The landscape references were Kaʻū Desert, Landmannalaugar and Loowit (Mount St. Helens).

- [USGS, Plate tectonics and volcanism in western California](https://www.usgs.gov/publications/plate-tectonics-and-volcanism-western-california) informed the subduction and slab window examples.
- [Oregon DOGAMI, MILO-4](https://www.oregon.gov/dogami/pubs/Pages/dds/p-MILO-4.aspx), chapter 6, supplied the Oregon mineral records and commodity uses. A listed element in a specimen does not establish an economic deposit. See the [2025 USGS list](https://www.usgs.gov/media/images/2025-list-critical-minerals) for the dated critical mineral references.
- The National Park Service guides to [igneous rocks](https://www.nps.gov/subjects/geology/igneous.htm) and [Lava Beds](https://www.nps.gov/labe/learn/nature/geology.htm) cover texture, origin and tube formation. Pumice is chiefly frothy glass. It may contain quartz crystals. Basalt forms from lava, and andesite typically has a fine groundmass.
- [Oregon State University](https://volcano.oregonstate.edu/volcanic-minerals/obsidian) and [Caltech’s study of fire obsidian](https://www.its.caltech.edu/~chima/publications/2007CM_Fire_obsidian.pdf) provide background on glass and magnetite inclusions.
- The USGS describes the [mostly solid mantle](https://www.usgs.gov/faqs/are-tectonic-plates-floating-magma) and [core layers](https://apps.usgs.gov/thesaurus/term-simple.php?code=211&thcode=2). The [International Mineralogical Association](https://www.mineralogy-ima.org/Former_CCM_pages_act.htm) covers the history of classification.

OpenAI Codex adapted the prototype code and wrote the scan and quiz additions. See [the question guide](RockData/QUESTION_FORMAT.md) to edit the content.
