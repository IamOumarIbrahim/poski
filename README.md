<div align="center">

# POSKI

**A Dark Gothic Pixel-Art Tactical Portrait-Combat Dice-Allocation Roguelite**

*Slice & Dice* × *Darkest Dungeon* × *Slay the Spire* — built **100% standalone in native Godot 4.8 (GDScript)**.

[![Engine](https://img.shields.io/badge/Godot-4.8%20(Pure%20GDScript)-478CBF?logo=godotengine&logoColor=white)](#architecture)
[![Tests](https://img.shields.io/badge/V--Model%20Tests-9%2F9%20Passing-2ea44f)](#running-the-test-suite)
[![License](https://img.shields.io/badge/Code%20License-MIT-d4af37)](LICENSE)
[![Contributions](https://img.shields.io/badge/PRs-Welcome-8b5cf6)](CONTRIBUTING.md)

<br/>

![POSKI Title Screen](docs/screenshots/01_title_screen.jpg)

</div>

---

> **Forge your dice. Read the intent. Outsmart the Eclipse.**
>
> Pick any **3 of 25 heroes** — all unlocked from Day 1 — roll their **custom 6-sided Ability Dice**, lock & reroll under pressure, allocate attacks/shields/combos with anti-scum Undo, and rewrite your heroes' dice faces at the **Die-Forge** across a 3-Act branching descent and an optional **Endless Loop (Act 4+)**.

---

## Live Gameplay Showcase

### Portrait-Combat Arena — Living Expressions, Telegraphed Intents & Custom Dice
Every enemy telegraphs its exact target and damage visually (`[Icon] Value -> [Target Portrait]` or `-> all`), while hero cards surface live unblocked damage and crimson **Lethal Skull** alerts. Every cast snaps hero and boss portraits across **12 live expressions** with punchy 3–5 word combat barks.

![POSKI Boss Portrait-Combat Arena](docs/screenshots/04_portrait_combat.jpg)

### 25/25 Heroes Unlocked Day 1 — Sandbox Squad Select & 6-Face Die Inspector
Zero meta-grind walls. Filter all 25 heroes by role (`striker`, `warden`, `arcanist`, `mender`, `trickster`), inspect every hero's passive and 6 custom die faces at a glance, pair lore allies to activate **8 Duo Synergies**, or jump straight into today's seeded **Daily Eclipse** challenge.

![POSKI 25-Hero Squad Select](docs/screenshots/02_squad_select.jpg)

### 3-Act × 7-Column Parchment Map & Die-Forge Buildcraft
Chart your path across **Skirmishes**, **Elites**, **Die-Forges**, **Relic Vaults**, **Hearth Taverns**, **Mystery Curios**, and **Act Bosses** over a hand-crafted gothic map — then overwrite any of your heroes' 6 die faces with rare/legendary forged abilities (`execute`, `copy die`, `cantrip`, `vampiric`, `cleave`).

<table>
  <tr>
    <td width="50%">
      <img src="docs/screenshots/03_node_map.jpg" alt="3x7 Parchment Node Map" />
      <p align="center"><em>Branching 3×7 Parchment Map with glowing gold paths & bespoke pins</em></p>
    </td>
    <td width="50%">
      <img src="docs/screenshots/05_die_forge.jpg" alt="Post-Combat Reward & Die-Forge" />
      <p align="center"><em>Post-Combat Spoils & 6-Face Die-Forge Editor</em></p>
    </td>
  </tr>
</table>

---

## Why Play or Build on POSKI?

- **25 Distinct Heroes, 150 Custom Die Faces:** Every hero owns a bespoke 6-sided Ability Die built from **16 face mechanics** (`strike`, `cleave`, `shield`, `shield_all`, `heal`, `heal_all`, `poison`, `shock`, `empower`, `cleanse`, `reroll`, `copy_die`, `steal_shield`, `execute`, `curse_flip`, `blank`) and keywords (`cantrip`, `vampiric`, `cleave`).
- **Deep Tactical Puzzles, Zero Clutter:** Lock padlock per die + 2 rerolls per turn + **Anti-Scum Undo** (undo misclicks freely before End Turn; stack clears on Reroll) + 100% honest incoming damage & lethal previews.
- **Built for Daily Replayability:**
  - **Daily Eclipse (`YYYY-MM-DD`)**: Deterministic daily seed + **10 Daily Modifiers** (*Glass Eclipse*, *Blood Moon*, *Alchemical Fog*, *Cantrip Surge*, *Iron Vigil*, etc.) + personal-best history.
  - **Ascension 0–20**: Escalating tactical mastery culminating in Act II+ Boss `ember_ward` and tighter economy.
  - **Optional Endless Loop (Act 4+)**: Keep scaling after beating Act 3 without double-counting wins.
  - **Fast Daily Mode**: Skip transitions and milestone cutscenes for rapid 20-minute daily sessions.
- **Rich Buildcraft Content:** **30 Forgeable Die Faces**, **24 Gothic Relics**, **8 Duo Synergies**, **25+ Enemies & Bosses**, **48 Unique 1080p Arenas** (16 per Act, zero repeats per Act), **14 Painterly Loading Paintings**, and **4 Voiced 28-Frame Cutscenes** in the Gallery.
- **100% Native Zero-Dependency Godot 4.8:** Pure GDScript, zero Python sidecar, zero external TTS, zero native GDExtension compilation required. Includes **8 adaptive crossfading music tracks** + **25 procedurally synthesized character entrance motifs** (`musicbox`, Karplus-Strong `pluck`, iron `bell`, `abyss` brass, `chord` swell) + custom drop-in `.ogg` theme support.
- **V-Model Clean Codebase:** Every single engine module has a 1-to-1 headless automated test module covering deterministic math, full 3-Act + Endless simulations, and exploit regressions.

---

## Quickstart

### Prerequisites
- **Godot 4.8** (Standard or .NET build) in your `PATH` or `~/.local/bin/godot` (override with `POSKI_GODOT_BIN=/path/to/godot`).
- **Game Assets (`godot_game/assets/`):** Art, portrait sheets, backgrounds, fonts, and audio are kept out of git (`.gitignore`) to keep the repository lightweight. Drop your asset pack (or symlink your local art vault) into `godot_game/assets/`.

### Launch the Game
```bash
git clone https://github.com/IamOumarIbrahim/poski.git
cd poski
./play.sh
```

### Open in the Godot Editor
```bash
./play.sh --editor
```

### Running the Test Suite
POSKI ships with a complete **headless V-Model verification suite** (engine unit tests, exploit regressions, full 3-Act + Endless simulation, and live `Main.tscn` UI integration):

```bash
godot --headless --path godot_game --script res://tests/RunTests.gd
```

Expected output:
```text
PASS [RogueliteCatalog (25 Heroes, 48 BGs, 32 UI Icons)]
PASS [CombatEngine (Dice, Reroll, Anti-Scum Undo, Lethal)]
PASS [RunMapEngine (3x7 DAG, Daily Determinism, Endless)]
PASS [MetaStore (Run CRUD, Ascension 0-20, Daily Records)]
PASS [RogueliteEngine (Full 3-Act Victory + Endless Act 4)]
PASS [UI Boot, Daily Banner & Alagard Font]
PASS [UI 25-Hero Sandbox Squad Select]
PASS [UI Branching 3x7 Parchment Node Map]
PASS [UI 1920x1080 Portrait-Combat Arena & Custom Ability Dice]
ALL POSKI ROGUELITE V-MODEL TESTS PASSED!
```

---

## Architecture

Everything in `godot_game/` follows a strict separation between **pure deterministic engine logic** (`RefCounted` classes with zero UI coupling) and **reactive 1920×1080 UI overlays**:

```text
poski/
├── play.sh                                 # One-command launcher (game or --editor)
├── CONTRIBUTING.md                         # Contributor & modding guide
├── LICENSE                                 # MIT License (code)
├── docs/screenshots/                       # Live 1920x1080 captures
└── godot_game/
    ├── Main.tscn & project.godot           # Standalone Godot 4.8 entry point
    ├── autoload/
    │   ├── GameClient.gd                   # In-process reactive signal facade
    │   └── AudioManager.gd                 # Dual-deck adaptive music + 25 synth motifs + SFX
    ├── scripts/
    │   ├── data/RogueliteCatalog.gd        # 25 heroes, dice, duos, relics, forge faces, foes, mods
    │   ├── engine/
    │   │   ├── CombatEngine.gd             # Pure deterministic combat, cantrips, undo, previews
    │   │   ├── RunMapEngine.gd             # Seeded 3x7 DAG generator & reward drafts
    │   │   ├── MetaStore.gd                # Atomic JSON save CRUD, Ascension 0-20 & Daily records
    │   │   └── RogueliteEngine.gd          # Full run state-machine orchestrator
    │   ├── Main.gd                         # Screen router & painterly loading transitions
    │   ├── SquadSelectOverlay.gd           # 25-hero sandbox picker & 6-face die inspector
    │   ├── NodeMapOverlay.gd               # Interactive parchment 3x7 DAG map
    │   ├── CombatArenaView.gd              # Living-portrait arena & custom ability dice tray
    │   ├── RewardDraftOverlay.gd           # Die-Forge, Vault, Tavern, Curio, Victory & Endless
    │   ├── GalleryOverlay.gd               # Cutscenes, paintings & Daily/Ascension records
    │   ├── SaveSlotsOverlay.gd             # Run archive CRUD
    │   ├── SettingsOverlay.gd              # Audio bus sliders & live toggles
    │   └── CutscenePlayerOverlay.gd        # 28-frame illustrated voiced cutscene player
    ├── shaders/
    │   ├── living_portrait.gdshader        # Subtle breathing & cloth motion on portraits
    │   └── atmosphere_overlay.gdshader     # Crisp dark vignette & 1px rising embers
    └── tests/                              # 1-to-1 V-Model headless test modules
```

---

## Contribute, Mod & Extend

Contributions are warmly welcome — whether you want to balance dice math, add new relics and curios, design new Daily Modifiers, improve combat juice/animations, or expand the moddable catalog!

**Great first PR ideas:**
- **Add new Relics, Forge Faces, or Mystery Curios** in `scripts/data/RogueliteCatalog.gd` + matching handlers in `CombatEngine.gd` / `RogueliteEngine.gd`.
- **Design new Daily Eclipse Modifiers or Duo Synergies** for fresh daily puzzles.
- **Add Combat Juice & Micro-Animations** (floating damage numbers, dice roll tumble tweens, hit-stop flashes) in `CombatArenaView.gd`.
- **Keyboard & Gamepad Navigation** (silent hotkeys for die selection, lock, reroll, undo, end turn).
- **Custom Drop-In Character Themes:** Drop any `<hero_id>.ogg` into `godot_game/assets/audio/music/themes/` and `AudioManager.gd` automatically crossfades to it.

Read [CONTRIBUTING.md](CONTRIBUTING.md) for the setup checklist, V-Model testing expectations, and PR workflow — or open an Issue to pitch an idea!

---

## License

All source code, GDScript engine modules, UI overlays, shaders, and test suites in this repository are released under the **[MIT License](LICENSE)**.  
Original artwork, portrait sheets, cutscenes, and music assets are excluded from git (`.gitignore`) and retain their respective creators' rights and licenses.
