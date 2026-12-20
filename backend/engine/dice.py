"""Deterministic & seedable D&D 5e d20 rules engine for Poski."""
from __future__ import annotations
import random
from backend.data.catalog import ITEMS, SKILLS
from backend.engine.models import PlayerCharacter, RollResult


def ability_modifier(score: int) -> int:
    return (score - 10) // 2


def proficiency_bonus(level: int) -> int:
    return 2 + max(0, (level - 1) // 4)


def roll_4d6_drop_lowest(rng: random.Random | None = None) -> list[int]:
    r = rng or random.Random()
    scores = []
    for _ in range(6):
        dice = sorted(r.randint(1, 6) for _ in range(4))
        scores.append(sum(dice[1:]))
    scores.sort(reverse=True)
    return scores


def compute_item_skill_bonus(inventory: list[str], skill: str) -> tuple[int, bool]:
    """Returns (flat_bonus, grants_advantage) from equipped/carried items."""
    bonus = 0
    adv = False
    for item_id in inventory:
        item = ITEMS.get(item_id)
        if not item:
            continue
        eff = item.get("effect", {})
        if isinstance(eff.get("skill_bonus"), dict):
            bonus += int(eff["skill_bonus"].get(skill, 0))
        if eff.get("advantage_skill") == skill:
            adv = True
        if eff.get("passive_bonus") == skill:
            bonus += 1
    return bonus, adv


def perform_skill_check(
    player: PlayerCharacter,
    inventory: list[str],
    skill: str,
    dc: int,
    advantage: bool = False,
    disadvantage: bool = False,
    rng: random.Random | None = None,
) -> RollResult:
    r = rng or random.Random()
    skill_info = SKILLS.get(skill, {"ability": "CHA"})
    ability = skill_info["ability"]
    ab_mod = ability_modifier(player.abilities.get(ability, 10))
    prof = proficiency_bonus(player.level) if skill in player.proficiencies else 0
    item_bonus, item_adv = compute_item_skill_bonus(inventory, skill)

    eff_adv = advantage or item_adv
    eff_dis = disadvantage or ("status_hollowed" in player.statuses and "status_ember_ward" not in player.statuses)

    # D&D 5e rule: advantage and disadvantage cancel each other out
    if eff_adv and eff_dis:
        eff_adv = False
        eff_dis = False

    if eff_adv:
        rolls = [r.randint(1, 20), r.randint(1, 20)]
        chosen = max(rolls)
    elif eff_dis:
        rolls = [r.randint(1, 20), r.randint(1, 20)]
        chosen = min(rolls)
    else:
        chosen = r.randint(1, 20)
        rolls = [chosen]

    total = chosen + ab_mod + prof + item_bonus
    nat20 = chosen == 20
    nat1 = chosen == 1
    success = True if nat20 else (False if nat1 else total >= dc)

    return RollResult(
        skill=skill,
        ability=ability,
        rolls=rolls,
        chosen_roll=chosen,
        ability_mod=ab_mod,
        proficiency_bonus=prof,
        item_bonus=item_bonus,
        total=total,
        dc=dc,
        advantage=eff_adv,
        disadvantage=eff_dis,
        nat20=nat20,
        nat1=nat1,
        success=success,
        margin=total - dc,
    )
