<div align="center">

# POSKI

**Dark-gothic tactical dice-building roguelite in pure Godot 4.8**

*Slice & Dice* × *Darkest Dungeon* × *Slay the Spire*

[**Play Now**](#play-in-30-seconds) · [**Screenshots**](#in-action) · [**Hack & Mod**](#build-something-in-5-minutes) · [**Contribute**](CONTRIBUTING.md) · [**Suggest an Idea**](https://github.com/IamOumarIbrahim/poski/issues/new)

<br/>

![POSKI Title Screen](docs/screenshots/01_title_screen.jpg)

</div>

---

> **Pick 3 of 25 heroes. Roll their custom 6-sided dice. Read the enemy's intent. Rewrite your dice at the Forge.**

---

## In Action

![POSKI Boss Portrait-Combat Arena](docs/screenshots/04_portrait_combat.jpg)
*Enemies telegraph exact hits and targets. Red skulls flag fatal damage. Portraits snap across 12 live expressions as dice land.*

<table>
  <tr>
    <td width="50%">
      <img src="docs/screenshots/02_squad_select.jpg" alt="25-Hero Squad Select" />
      <p align="center"><em>25 heroes, custom 6-face dice & pair synergies</em></p>
    </td>
    <td width="50%">
      <img src="docs/screenshots/03_node_map.jpg" alt="Branching Parchment Map" />
      <p align="center"><em>3-Act branching map + Endless Act 4+</em></p>
    </td>
  </tr>
</table>

![POSKI Die-Forge](docs/screenshots/05_die_forge.jpg)
*Overwrite any hero's weak die faces with forged abilities (`execute`, `copy die`, `cantrip`, `vampiric`, `cleave`).*

---

## Play in 30 Seconds

Requires **Godot 4.8** (`godot` in `PATH` or `~/.local/bin/godot`) + assets placed/symlinked at `godot_game/assets/`.

```bash
git clone https://github.com/IamOumarIbrahim/poski.git
cd poski
./play.sh            # play immediately
./play.sh --editor   # open in Godot Editor
```

---

## Build Something in 5 Minutes

The entire game is pure, dependency-free GDScript with decoupled engine logic (`scripts/engine/`) and UI overlays (`scripts/*Overlay.gd`). Pick a bite-sized task and open a PR:

| What you want to add | Where to edit | Effort |
|---|---|---|
| **A new Relic or Daily Modifier** | `godot_game/scripts/data/RogueliteCatalog.gd` + `CombatEngine.gd` | ~20 lines |
| **A new Forgeable Die Face** | `RogueliteCatalog.get_forge_faces()` + `CombatEngine._resolve_face()` | ~15 lines |
| **A new Mystery Curio event** | `RogueliteCatalog.CURIOS` + `RogueliteEngine.resolve_curio()` | ~20 lines |
| **Combat juice (hit-stop, floating damage, hotkeys)** | `godot_game/scripts/CombatArenaView.gd` | 1 file |
| **A custom hero soundtrack** | Drop `<hero_id>.ogg` into `godot_game/assets/audio/music/themes/` | 0 code |

- **Ready to build?** Fork the repo and read [CONTRIBUTING.md](CONTRIBUTING.md).
- **Have a balance idea, relic concept, or bug?** [Open an Issue](https://github.com/IamOumarIbrahim/poski/issues/new).
- **Like what you see?** Star the repo to follow progress.

---

## License

Code, shaders, and tests: **[MIT License](LICENSE)**.  
Original art, portraits, cutscenes, and music live outside git (`.gitignore`) under their respective licenses.
