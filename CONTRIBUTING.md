# Contributing to POSKI

Thanks for your interest in contributing to **POSKI**! Whether you are fixing a subtle combat edge case, adding a new relic or Daily Modifier, polishing combat animations, or writing tests, your pull requests and issues are welcome.

---

## Development Setup

1. **Fork & Clone** the repository:
   ```bash
   git clone https://github.com/<your-username>/poski.git
   cd poski
   ```
2. **Install Godot 4.8** (Standard or .NET) and make sure `godot` is on your `PATH` (or export `POSKI_GODOT_BIN=/path/to/godot`).
3. **Run the Headless V-Model Test Suite** to verify your environment:
   ```bash
   godot --headless --path godot_game --script res://tests/RunTests.gd
   ```
   *(Note: `test_roguelite_catalog.gd` checks asset presence under `godot_game/assets/`. Engine-only logic tests in `CombatEngine`, `RunMapEngine`, `MetaStore`, and `RogueliteEngine` are pure GDScript `RefCounted` modules with zero UI dependencies.)*

---

## Architectural Conventions

POSKI follows a clean **V-Model architecture** — every core engine module maps 1-to-1 to an automated test module:

| Functional Module | Test Module | Responsibility |
|---|---|---|
| `scripts/data/RogueliteCatalog.gd` | `tests/test_roguelite_catalog.gd` | Declarative definitions for heroes, dice, duos, relics, forge faces, foes, curios, ascensions & daily mods |
| `scripts/engine/CombatEngine.gd` | `tests/test_combat_engine.gd` | Pure deterministic combat math, cantrips, lock/reroll, anti-scum undo & incoming damage previews |
| `scripts/engine/RunMapEngine.gd` | `tests/test_run_map_engine.gd` | Seeded 3×7 branching DAG generation, Endless Act 4+ scaling & draft rolls |
| `scripts/engine/MetaStore.gd` | `tests/test_meta_store.gd` | Atomic local JSON run saves, Ascension 0–20 unlocks & Daily Eclipse records |
| `scripts/engine/RogueliteEngine.gd` | `tests/test_roguelite_engine.gd` | Full run state-machine orchestrator (nodes, modals, rewards, tavern, curios, victory/defeat) |

### Key Guidelines
- **Keep Engine Modules Pure:** `scripts/engine/*.gd` must remain pure `RefCounted` GDScript — never depend on `SceneTree`, `Control` nodes, or audio inside engine logic.
- **Guard All State Transitions:** Any modal action (`claim_relic`, `claim_forge_face`, `resolve_curio`, `tavern_action`) must validate `state["status"]`, verify offer membership, and reject duplicate claims.
- **Honest Telegraphed Intents:** Whenever combat resolution math changes (modifiers, statuses, target fallbacks), update `CombatEngine.compute_incoming_preview()` and `CombatArenaView.gd` in lockstep so the UI never lies to the player.
- **GDScript Lambda Gotcha:** Primitives (`int`, `bool`, `float`) are captured **by value** in GDScript lambdas — mutate loop counters outside lambdas or inside a `Dictionary`/`Array`.
- **Icon-First Minimal UI & Alagard Font Safety:** Keep UI text short and icon-driven, and stick to ASCII punctuation (`-`, `/`, `|`, `(t2)`) so pixel fonts never render missing-glyph boxes.
- **Zero Headless Leaks:** Clean up any new `AudioStreamPlayer`, `Tween`, or dynamically instantiated nodes on exit so `RunTests.gd` finishes cleanly.

---

## Common Ways to Extend POSKI

- **Add a Relic:** Register it in `RogueliteCatalog.RELICS`, hook its trigger in `CombatEngine.gd` or `RogueliteEngine._grant_relic()`, and add a test in `test_combat_engine.gd` / `test_roguelite_engine.gd`.
- **Add a Forgeable Die Face:** Add an entry to `RogueliteCatalog.get_forge_faces()` (and if introducing a new face `kind`, implement it in `CombatEngine._resolve_face()` and `_effective_face_value()`).
- **Add a Daily Eclipse Modifier:** Add it to `RogueliteCatalog.DAILY_MODIFIERS`, implement its rule cleanly in `CombatEngine.gd` / `RogueliteEngine.gd`, and verify deterministic seeding.
- **Add a Mystery Curio:** Append to `RogueliteCatalog.CURIOS`, wire its `op` in `RogueliteEngine.resolve_curio()`, and mirror affordability checks in `RewardDraftOverlay._build_curio()`.

---

## Submitting a Pull Request

1. Create a focused branch from `main` (e.g., `feat/relic-crimson-hourglass` or `fix/copy-die-edge-case`).
2. Add or update 1-to-1 tests covering your change or bug fix.
3. Confirm `godot --headless --path godot_game --script res://tests/RunTests.gd` passes with exit code `0`.
4. Open a Pull Request describing **what** changed, **why**, and include a screenshot if you modified any UI screen.
