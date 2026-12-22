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
