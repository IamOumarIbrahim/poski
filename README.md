<div align="center">

# POSKI

**A dark-gothic tactical dice-building roguelite in pure Godot 4.8**

*Slice & Dice* × *Darkest Dungeon* × *Slay the Spire*

[![Godot 4.8](https://img.shields.io/badge/Godot-4.8%20GDScript-478CBF?logo=godotengine&logoColor=white)](#project-layout)
[![License: MIT](https://img.shields.io/badge/License-MIT-d4af37)](LICENSE)
[![PRs Welcome](https://img.shields.io/badge/PRs-Welcome-8b5cf6)](CONTRIBUTING.md)

<br/>

![POSKI Title Screen](docs/screenshots/01_title_screen.jpg)

</div>

---

> **Forge your dice. Read the threat. Survive the Eclipse.**
>
> Build a party of 3 from 25 heroes, roll their custom 6-sided ability dice, lock & reroll under fire, and rewrite weak die faces at the Die-Forge across a 3-Act gothic descent and Endless mode.

---

## Screenshots

### Portrait Combat
Enemies telegraph who they're about to hit — red skulls warn when a hero won't survive the turn. Portraits snap across 12 live expressions as dice land.

![POSKI Boss Portrait-Combat Arena](docs/screenshots/04_portrait_combat.jpg)

### Party & Custom Dice
25 heroes with distinct passives, custom 6-face dice, and pair synergies.

![POSKI 25-Hero Squad Select](docs/screenshots/02_squad_select.jpg)

### Branching Map & Die-Forge
Pick your route across fights, vaults, taverns, curios, and bosses — then overwrite any hero's die faces with stronger abilities.

<table>
  <tr>
    <td width="50%">
      <img src="docs/screenshots/03_node_map.jpg" alt="Branching Parchment Map" />
      <p align="center"><em>3-Act branching map</em></p>
    </td>
    <td width="50%">
      <img src="docs/screenshots/05_die_forge.jpg" alt="Die-Forge Editor" />
      <p align="center"><em>6-face Die-Forge & post-combat draft</em></p>
    </td>
  </tr>
</table>

---

## Highlights

- **25 Heroes, Custom Dice** — every hero rolls a bespoke 6-sided ability die.
- **Readable Tactics** — lock, reroll, undo, telegraphed intents, and live lethal warnings.
- **Built to Replay** — seeded Daily Eclipse runs, Ascension 0–20, and Endless mode.
- **Deep Buildcraft** — 30 forgeable faces, 24 relics, 8 duo synergies, and 48 pixel arenas.
- **Zero-Dependency Godot 4.8** — pure GDScript, adaptive music, and 25 synthesized character motifs.

---

## Run Locally

Requires **Godot 4.8** (`godot` in `PATH` or `~/.local/bin/godot`) and the game asset pack placed/symlinked at `godot_game/assets/`.

```bash
git clone https://github.com/IamOumarIbrahim/poski.git
cd poski
./play.sh            # launch the game
./play.sh --editor   # open in Godot Editor
```

---

## Project Layout

Pure game logic lives in decoupled engine scripts (`scripts/engine/`); all UI lives in standalone overlays.

```text
poski/
├── play.sh
├── CONTRIBUTING.md
├── LICENSE
└── godot_game/
    ├── Main.tscn & project.godot
    ├── autoload/         # GameClient, AudioManager (adaptive music + synth motifs)
    ├── scripts/
    │   ├── data/         # RogueliteCatalog (heroes, dice, relics, foes, modifiers)
    │   ├── engine/       # CombatEngine, RunMapEngine, MetaStore, RogueliteEngine
    │   └── *Overlay.gd   # Squad, Map, CombatArena, RewardDraft, Tutorial, Gallery, Saves, Settings
    ├── shaders/          # Living portraits & gothic vignette/embers
    └── tests/            # Headless automated test suite
```

---

## Contribute & Mod

PRs and forks are welcome. The catalog and combat engine are designed to be easy to extend:

- Add new **Relics, Forge Faces, Curios, or Daily Modifiers** in `scripts/data/RogueliteCatalog.gd`.
- Add **combat polish** (floating numbers, dice roll animations, keyboard/gamepad shortcuts) in `CombatArenaView.gd`.
- Drop custom `<hero_id>.ogg` tracks into `godot_game/assets/audio/music/themes/` for automatic character themes.

See [CONTRIBUTING.md](CONTRIBUTING.md) to get started, or open an Issue with an idea.

---

## License

Code, shaders, and tests are licensed under the **[MIT License](LICENSE)**.  
Game art, portraits, cutscenes, and audio assets live outside git (`.gitignore`) under their respective licenses.
