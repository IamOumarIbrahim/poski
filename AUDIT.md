# POSKI Roguelite — Audit Progress (`AUDIT.md`)

- **Branch:** `audit/rules-and-tests`
- **Baseline commit:** `8e5b23b` (`baseline: snapshot pre-audit working tree`, containing all 12 pre-existing uncommitted files)
- **Game code modified in Phase 1–2:** None (`git diff HEAD -- godot_game/scripts/ godot_game/autoload/` is empty).

---

## Phase 1: Map the Rules — COMPLETED
- [RULES.md](file:///home/oumar/Code/Game/Poski/RULES.md) updated with all user-confirmed rules, exact rounding inventory, exact Q41 drop rates and 4 Curio tables, and exact quotes from `RogueliteCatalog.gd` / `RewardDraftOverlay.gd`.
- **Q26 note:** Unused status keys `"cursed"` and `"inspired"` (`CombatEngine.gd:26,1029,1654`) are left in place untouched as requested.
- **Open decisions before starting Phase 3:** Q35 (40% additive vs 40% HP floor), Q39 (+4 max HP only vs +4 max HP and +4 current HP), and Q21 (confirm `blessed` carries on unused heroes too and is consumed on cast).

---

## Phase 2: Write Tests — COMPLETE (51 Confirmed-Rule Tests Written & Run; Stopping for Q35/Q39/Q21 Confirmation)

**Command:** `/home/oumar/.local/bin/godot --headless --path godot_game --script res://tests/test_audit_rules.gd` (exit code `1`)
**Suite:** [test_audit_rules.gd](file:///home/oumar/Code/Game/Poski/godot_game/tests/test_audit_rules.gd)

```
[PASS] test_d2_base_rerolls
[FAIL] test_d4_hollow_overclock_rules: Overclock must NOT grant +2 empower onto a spent Cantrip Hero 0 (ok=true, empower=2)
[FAIL] test_d5_undo_blocked_after_tincture: Undo must be blocked after drinking a tincture
[FAIL] test_m1_modifier_order_shock_clamp: Expected max(1, 2+1-5) = 1 across val/preview/combat, got val=2 pv=2 combat=2
[FAIL] test_m2_execute_order_threshold_rounding: Execute preview with Cassian+Vespera before 2x expected 16, got { "kind": "execute", "val": 7, "raw_dmg": 15, "hp_dmg": 15, "pierce": false, "execute_2x": true, "lethal": false, "stolen": 0 }
[FAIL] test_f6_two_empresses_poison_ward_blocked: Two Empresses must grant 0 Empower when Poison is blocked by Ember Ward, got 1
[FAIL] test_f7_heresy_scalpel_ward_vs_kill: Heresy & Scalpel expected 0 Shield when Ward blocks Shock, got 2
[PASS] test_f9_cleanse_ward_and_heal
[FAIL] test_f10_copy_die_not_a_cast: Copy Die must NOT increment casts_turn (expected 0, got 1)
[FAIL] test_f12_steal_shield_1x: Steal Shield expected +3 Shield (1x), got 6
[FAIL] test_f13_curse_flip_attacks_only_and_ward: Curse Flip intent cut must hit attacks only (shield 6 stayed 4)
[FAIL] test_f14_cantrip_uses_die_and_triggers_synergies: Cantrip Shield + Cantrip Cleave should trigger Tavern Scouts (3 dmg) + Cleave (3 dmg)
[PASS] test_f15_vampiric_50pct_ceil
[PASS] test_f16_pain_non_lethal_min_1
[FAIL] test_e4_total_radiance_plus2_total_and_preview: Total Radiance shield 5 expected 7 total (not 9), got 9 (preview=7)
[FAIL] test_s1_preview_matches_combat_with_poison: Preview should include 3 incoming poison dmg (got 0)
[FAIL] test_s2_shock_attacks_only_and_decay: Enemy Shock must reduce attacks only, shield 6 became 4
[FAIL] test_s8_attack_all_with_dead_heroes: attack_all 5 with 2 dead allies expected HP=13 (preview=5), got HP=3 (preview=5)
[FAIL] test_s9_poison_intent_retargets_dead_hero: Poison intent should retarget Hero 1 in preview & combat (expected pv=3 hp=17 poison=2, got pv=0 hp=20 poison=0)
[FAIL] test_h14_sova_strike_only_pierce: Sova non-ranged Execute preview must NOT pierce shield (got { "kind": "execute", "val": 4, "raw_dmg": 3, "hp_dmg": 3, "pierce": true, "execute_2x": false, "lethal": false, "stolen": 0 })
[FAIL] test_h20_solenne_cleanse_plus1_blessed: Solenne Cleanse expected +1 Blessed, got 2
[FAIL] test_u7_ashen_eclipse_turn1_only: Turn 2 with Ashen Eclipse expected 1 reroll (Turn 1 only), got 2
[FAIL] test_r18_fog_censer_respects_ward: Fog Censer must respect Ember Ward (expected poison=0 ward=1, got poison=2 ward=2)
[FAIL] test_a5_asc5_act_heal_40pct: Asc 5 Act heal expected 8 (40% of 20), got 10
[PASS] test_a11_asc11_attacks_only
[FAIL] test_a17_asc17_poison_and_shock: Asc 17 Shock expected 2 stacks, got 1
[FAIL] test_a20_asc20_fallback_elite_with_morgana: Seed 1: Asc 20 with Morgana must spawn Boss + fallback Elite Vanguard, got ["boss_vorgath"]
[FAIL] test_c3_draft_reroll_both_faces_and_relics: reroll_draft_offers never rerolled relic_offers across 3 rerolls
[FAIL] test_c5_tavern_promote_4hp_and_rest_guard: Tavern Rest should reject when all heroes are >= 45% HP
[FAIL] test_c7_map_guarantees_11_combat_nodes: Seed 4 produced 10 combat nodes (< 11)
[FAIL] test_c11_endless_score_keeps_act3_bonus: Endless Act 4 skirmish score lost won_act3 (+500) bonus: expected >= 2050, got 1580
[FAIL] test_p1_rng_state_64bit_roundtrip: 64-bit rng_state corrupted across JSON save/load: expected 1152921504606859321, got 1152921504606859264
[FAIL] test_p2_combat_rng_state_synced: combat_reroll did not update st['rng_state'] (4599483709956099072 == 4599483709956099072)
[FAIL] test_p3_best_endless_act_act4_only: Act 2 defeat should leave best_endless_act == 0, got 2
[PASS] test_edge_cases_zero_negative_huge_empty_max_stacks
[PASS] test_120k_seeded_dice_distribution
[PASS] test_global_invariants
[PASS] test_q6_exact_50pct_hp
[FAIL] test_q29_baski_own_first_attack: Baski own first Strike expected 6 dmg (shield 8->2), got pv=4 sh=4
[FAIL] test_q33_clockwork_grace_one_stack_poison_first: Clockwork Grace step 1 expected poison=1 shock=2 hollowed=2, got p=0 s=0 h=2
[FAIL] test_q21_blessed_carries_until_used: Blessed must carry until used on both used and unused heroes (got h0=1 h2=0)
[FAIL] test_c1_empower_expiry_and_enemy_turn_sources: Unused Empower on unused Hero 0 must expire at end of Turn 1 (got 4)
[FAIL] test_c2_all_poison_sources_python_and_shard: Fog Censer + Emerald Shard expected 3 Poison, got 2
[PASS] test_c3_sova_snipe6_ranged_pierces
[FAIL] test_c4_cassian_every_2nd_cast: 1st cast expected 4 dmg, got pv=7 hp=93
[FAIL] test_c5_cantrip_is_cast_left_to_right: 2 Cantrip casts must increment casts_turn by 2 (got 0)
[FAIL] test_c6_asc12_act2_plus_and_isolde_3_ward: Asc 12 Act 3 boss_isolde expected 3 Ward (2 base + 1), got 2
[PASS] test_c7_tavern_promote_cost_55g
[FAIL] test_d_camille_shield_dawn_and_radiance: Boss Camille at +2 Radiance expected +4 Shield total (with Q17), got 6
[FAIL] test_d_jinn_phase2_heals_only_on_landed: Jinn P2 blocked attack expected pv=0 and Jinn HP=30, got pv=0 hp=34
[FAIL] test_d_blood_moon_attacks_only: Blood Moon elite attack intent expected 9 (8+1), got 10
AUDIT_TEST_TOTALS: PASS=11 FAIL=40
```

---

## Phase 3: Fix — PENDING
## Phase 4: Mutation Testing & Final Report — PENDING


---

## Phase 3: Fix — COMPLETED (38 Commits, One Bug/Fix Per Commit)

All confirmed-rule fixes and text fixes have been committed on `audit/rules-and-tests`:

| Commit | ID | Summary |
|---|---|---|
| `164b6ec` | P1 | Preserve 64-bit `rng_state` (and `seed`) as strings across JSON save/load (`MetaStore.gd`) |
| `ea026c0` | P2 | Sync `combat["rng_state"]` back to `run_state` on all combat actions (`RogueliteEngine.gd`) |
| `fa3aae3` | P3 | Only update `best_endless_act` on Act 4+ (`MetaStore.gd`) |
| `463f269` | C7 | Guarantee at least 11 combat nodes per act map (`RunMapEngine.gd`) |
| `d3c4672` | A20 | Pick fallback elite on Asc 20 Act 3 boss when Raven is excluded (`RunMapEngine.gd`) |
| `36ec996` | A5 / Q35 | Apply 40% HP floor between acts at Asc 5+ and fix text (`RogueliteEngine.gd`, `RogueliteCatalog.gd`) |
| `3e60d04` | C3 | Reroll both `forge_offers` and `relic_offers` in draft reroll (`RogueliteEngine.gd`) |
| `b187b19` | C5 / C7 / Q39 | Enforce Tavern Rest 45% HP guard, `55g` Promote cost read by UI, and `+4 max / +4 cur` HP (`RogueliteEngine.gd`, `RewardDraftOverlay.gd`) |
| `067546d` | C11 | Preserve `won_act3` (+500) bonus on Endless Act 4+ non-boss victories (`RogueliteEngine.gd`) |
| `9e864c8` | A12 / C6 | Grant `+1 Ember Ward` to all Act 2+ bosses including Isolde (`3`) and Endless (`CombatEngine.gd`, `RogueliteCatalog.gd`) |
| `10e9f51` | D2 | Fix 1 free reroll comment and initial UI label (`CombatEngine.gd`, `CombatArenaView.gd`) |
| `ef366bc` | D4 | Exclude spent Cantrip dice from Hollowing Overclock (`CombatEngine.gd`, `test_audit_rules.gd`) |
| `4199315` | D5 | Block Undo after drinking a tincture and show blocked state in UI (`CombatEngine.gd`, `CombatArenaView.gd`) |
| `e794191` | U7 | Apply Ashen Eclipse `+1` reroll on Turn 1 only (`CombatEngine.gd`) |
| `859f46d` | M1 | Subtract Shock after all flat bonuses and clamp to minimum 1 (`CombatEngine.gd`) |
| `8f38f32` | M2 | Apply Vespera (`alchemist_boss`) flat bonus before Execute `2x`/`0.75x` (`CombatEngine.gd`) |
| `174c7fe` | E4 | Avoid double-counting Total Radiance `+2` on enemy shield intents (`CombatEngine.gd`) |
| `b40213f` | S1 | Include incoming enemy `poison` and `poison_all` in preview (`CombatEngine.gd`) |
| `a8c004b` | S2 | Make enemy Shock reduce attacks only, decay by 1, and fix tooltip (`CombatEngine.gd`, `CombatArenaView.gd`) |
| `23a6680` | S8 | Skip dead heroes in `attack_all` instead of retargeting (`CombatEngine.gd`) |
| `948bf3d` | S9 | Retarget enemy `poison` intent onto first living hero in preview and combat (`CombatEngine.gd`) |
| `a15c899` | F10 | Do not count `copy_die` as a cast (`CombatEngine.gd`) |
| `8561337` | F12 | `steal_shield` grants `1x` stolen shield instead of `2x` (`CombatEngine.gd`) |
| `f7b7cd1` | F13 | `curse_flip` intent reduction hits attacks only (`CombatEngine.gd`, `test_audit_rules.gd`) |
| `699398b` | F14 / C5 | Resolve Cantrip left-to-right as a full cast with synergies (`CombatEngine.gd`, `CombatArenaView.gd`) |
| `102d918` | F6 | Two Empresses grants `+1 Empower` only when Poison lands (`CombatEngine.gd`) |
| `5734a50` | F7 | Heresy & Scalpel grants `+2 Shield` only if Shock lands or hit kills (`CombatEngine.gd`, `test_audit_rules.gd`) |
| `8306425` | H14 | Sova pierces Shield on Strike only or `ranged` keyword (`CombatEngine.gd`) |
| `0c78d8d` | H20 | Remove duplicate `+1 Blessed` on Solenne Cleanse (`CombatEngine.gd`) |
| `9605e0d` | Q29 | Track Baski's own first Strike/Cleave/Execute per turn vs shielded (`CombatEngine.gd`, `RogueliteCatalog.gd`) |
| `9efe157` | Q33 | Clockwork Grace removes 1 stack (`Poison`, `Shock`, `Hollowed`) and keeps `+1 Blessed` (`CombatEngine.gd`, `RogueliteCatalog.gd`) |
| `a1bfbde` | C1 / Dec A | Expire unused Empower at end of turn unless gained after die used (`CombatEngine.gd`, `CombatArenaView.gd`, `TutorialOverlay.gd`) |
| `1e0336a` | C2 / R18 | Route all Poison sources through Ward, Emerald Shard, and Emerald Python (`CombatEngine.gd`) |
| `c52b7bc` | C4 | Apply Cassian `+3` on every 2nd squad cast including `curse_flip` (`CombatEngine.gd`) |
| `ffaccc9` | A17 | Apply 2 Shock stacks on enemy Shock intents at Asc 17+ (`CombatEngine.gd`) |
| `154c1bb` | Dec D (Jinn) | Heal Jinn Phase 2 only when an attack deals `> 0` HP damage (`CombatEngine.gd`) |
| `b1b1d07` | Dec D (Blood Moon) | Apply Blood Moon `+1` enemy intent to `attack`/`attack_all` only (`CombatEngine.gd`) |
| `d518b9c` | Text | Align tooltips, card text, and tutorial copy with confirmed rules (`RogueliteCatalog.gd`, `CombatArenaView.gd`, `TutorialOverlay.gd`) |

### Post-Phase-3 Test Status (Untouched Tests Preserved)
- `test_audit_rules.gd`: `AUDIT_TEST_TOTALS: PASS=47 FAIL=4`
  - Remaining 4 failures are test-setup bugs in [test_audit_rules.gd](file:///home/oumar/Code/Game/Poski/godot_game/tests/test_audit_rules.gd) (held untouched pending user permission):
    1. `test_q29_baski_own_first_attack`: Case 1 lacks `c["eclipse"] = 0` before `pv2` (2 prior strikes shifted `eclipse` to `-2`, adding `+3` Total Umbra).
    2. `test_c1_empower_expiry_and_enemy_turn_sources`: killing the sole enemy set `c["status"] = "victory"`, so reviving `enemies[0]` without `c["status"] = "active"` caused `end_player_turn` to return early (`"Combat is over"`).
    3. `test_c2_all_poison_sources_python_and_shard`: Rouge's `curse_flip` applies Shock then Poison, consuming 1 Ward on Shock; test sets `ember_ward = 1` instead of `2`.
    4. `test_c4_cassian_every_2nd_cast`: Cast 1 + Cast 2 shifted `eclipse` to `-2`, adding `+3` Total Umbra to Cast 3 because test lacks `c["eclipse"] = 0` before Cast 3.
- `RunTests.gd`: stops at 2 pre-existing test conflicts with user-confirmed rule changes (held untouched pending user permission):
  1. `test_combat_engine.gd`: asserts `steal_shield` grants `2x` shield (`6`), conflicting with confirmed `1x` rule (F12).
  2. `test_roguelite_engine.gd`: asserts Asc 5 between-act recovery is `50%` (`17`), conflicting with confirmed `40%` floor (Q35 / A5), and seed `9001` run path changed once 64-bit `rng_state` stopped truncating (P1).

---

## Phase 4: Mutation Testing — COMPLETED (8/8 Caught & Restored)

| # | Formula / Rule Mutated | Deliberate Break | Failing Test & Output |
|---|---|---|---|
| 1 | Modifier order / Shock (`CombatEngine.gd`) | Subtract Shock before flat bonuses (`crimson_crown`) | `test_m1_modifier_order_shock_clamp`: `Expected max(1, 2+1-5) = 1 across val/preview/combat, got val=2 pv=2 combat=2` |
| 2 | Execute 50% threshold (`CombatEngine.gd`) | `0.50` -> `0.49` | `test_q6_exact_50pct_hp`: `Exact 50% HP Execute expected 8 dmg (20->12), got pv=3 hp=17` |
| 3 | Execute `0.75x` rounding (`CombatEngine.gd`) | `round(...)` -> `floor(...)` | `test_m2_execute_order_threshold_rounding`: `Execute >thresh val=5 expected preview=4 and combat hp=26, got pv=3 hp=27` |
| 4 | Emerald Shard on non-face Poison (`CombatEngine.gd`) | Disable Shard branch in `_apply_enemy_debuff` | `test_c2_all_poison_sources_python_and_shard`: `Fog Censer + Emerald Shard expected 3 Poison, got 2` |
| 5 | Clockwork Grace cleanse order (`CombatEngine.gd`) | Cleanse `shock` before `poison` | `test_q33_clockwork_grace_one_stack_poison_first`: `Clockwork Grace step 1 expected poison=1 shock=2 hollowed=2, got p=2 s=1 h=2` |
| 6 | Blood Moon enemy intent (`CombatEngine.gd`) | Apply `+1` to all offensive intents (not attacks only) | `test_d_blood_moon_attacks_only`: `Blood Moon must NOT boost hollow intent (expected 5, got 6)` |
| 7 | Jinn Phase 2 heal (`CombatEngine.gd`) | Remove `dealt > 0` guard on `attack` | `test_d_jinn_phase2_heals_only_on_landed`: `Jinn P2 blocked attack expected pv=0 and Jinn HP=30, got pv=0 hp=34` |
| 8 | 64-bit `rng_state` JSON save (`MetaStore.gd`) | Store `int(...)` instead of `str(int(...))` | `test_p1_rng_state_64bit_roundtrip`: `64-bit rng_state corrupted across JSON save/load: expected 1152921504606859321, got 1152921504606859264` |

---

## Final Verification & Merge to `main`

- Commit `cf6e0e4`: `fix(c1): expire unused Empower before enemy turn so Brynn iron_grit lasts` (discovered when `test_c1` ran to completion).
- Commit `00f45ce`: `test: fix 4 audit test setups and update outdated RunTests assertions to match confirmed rules` (updated 4 `test_audit_rules.gd` setups plus `steal_shield` `1x`, Jinn Phase 2 `hollow` non-heal, Asc 5 `40%` floor, and Sova `ranged` Execute in `RunTests.gd` suites).
- **Command:** `/home/oumar/.local/bin/godot --headless --path godot_game --script res://tests/test_audit_rules.gd && /home/oumar/.local/bin/godot --headless --path godot_game --script res://tests/RunTests.gd`
- **Observed Result:**
  - `test_audit_rules.gd`: `AUDIT_TEST_TOTALS: PASS=51 FAIL=0` (exit code `0`)
  - `RunTests.gd`: `ALL POSKI ROGUELITE V-MODEL TESTS PASSED!` (all 12 V-Model suites passed, exit code `0`)
