"""Layer 2: 100% Offline Combinatorial Procedural Storylet Engine.
Generates non-repeating, world-state-reactive encounters across all 19 characters,
48 1080p backgrounds, 4 factions, 10 D&D skills, and 4 Nightly Twists.
"""
from __future__ import annotations
import random
import uuid
from backend.data.catalog import (
    ALL_BACKGROUNDS,
    CHARACTERS,
    DISTRICTS,
    FACTIONS,
    ITEMS,
    NIGHTLY_TWISTS,
)
from backend.engine.models import DialogueChoice, DialogueNode, GameState

DISTRICT_BACKGROUNDS: dict[str, list[str]] = {
    "hearth_tavern":     ["02_hearth_tavern.png", "04_dusk_market.png", "21_war_room_table.png", "24_apothecary_shop.png", "34_thieves_den.png", "35_blacksmith_forge.png", "36_seers_tent.png", "41_forest_campfire.png"],
    "cathedral_quarter": ["01_cathedral_street.png", "03_rainy_alley.png", "06_lightning_lab.png", "12_stone_bridge.png", "15_dungeon_cell.png", "16_burning_ambush.png", "18_flooded_sewers.png", "22_clocktower_gears.png", "46_gallows_square.png"],
    "arcane_academy":    ["05_arcane_academy.png", "07_sunken_vault.png", "08_mentors_study.png", "19_alchemy_cellar.png", "20_sunken_library.png", "37_star_observatory.png", "38_emerald_sanctum.png", "39_tinkerers_loft.png", "40_astral_rift.png"],
    "dead_cornfield":    ["09_dead_cornfield.png", "10_misty_pine_road.png", "25_moonlit_graveyard.png", "26_cursed_orchard.png", "28_haunted_crossroads.png", "29_crow_rookery.png", "42_will_o_wisp_swamp.png", "44_old_windmill.png"],
    "lake_of_sorrows":   ["11_lake_of_sorrows.png", "13_crimson_throne.png", "14_blood_moon_rampart.png", "17_ancient_crypt.png", "23_cathedral_altar.png", "27_misty_harbor.png", "31_obsidian_corridor.png", "33_grand_ballroom.png", "45_treasury_vault.png", "47_ruined_courtyard.png", "48_eclipse_citadel.png"],
}

STORYLET_TEMPLATES = [
    {
        "archetype": "faction_heist",
        "music": "05_mystery_tension",
        "expression": "doubt",
        "narration": "Lanternlight flickers across {district_name} as {speaker} steps quietly from an archway to intercept you.",
        "prompt": "Keep your voice down, {mc}. The {rival_faction_name} stashed a sealed ledger here in {district_name} under tonight's {twist_name}. Help me lift it before their patrol loops back, and we split whatever gold is inside.",
        "keywords": ["{rival_faction_name}", "{twist_name}"],
        "choices": [
            {"text": "Slip past the warded lock quietly", "skill": "stealth", "dc": 12, "reward_gold": 35, "reward_xp": 30},
            {"text": "Convince {speaker} to hand over the key upfront", "skill": "persuasion", "dc": 13, "reward_gold": 25, "reward_xp": 30},
            {"text": "Read their eyes to see if this job is a trap", "skill": "insight", "dc": 12, "reward_gold": 20, "reward_xp": 35},
            {"text": "Decline and patrol deeper into {district_name}", "skill": None, "dc": None, "reward_gold": 10, "reward_xp": 15},
        ],
    },
    {
        "archetype": "hollowed_mystery",
        "music": "04_gothic_exploration",
        "expression": "thoughtfulness",
        "narration": "Pale mist coils through {district_name} where {speaker} kneels beside a fresh rune glowing in the stone.",
        "prompt": "Hold still, {mc}, and look at the stonework beneath your boots. This rune pulses with the exact same taint as the Lake of Sorrows. One careless step under tonight's {twist_name} and the whole ward will snap.",
        "keywords": ["Lake of Sorrows", "{twist_name}"],
        "choices": [
            {"text": "Decode the arcane seal before it destabilizes", "skill": "arcana", "dc": 13, "reward_gold": 20, "reward_xp": 40},
            {"text": "Search the shadows for who carved this cipher", "skill": "investigation", "dc": 12, "reward_gold": 30, "reward_xp": 35},
            {"text": "Have {dragon} sear the rune with Ember-Kin flame", "skill": "survival", "dc": 11, "reward_gold": 15, "reward_xp": 30},
            {"text": "Back away slowly and mark the site on your map", "skill": None, "dc": None, "reward_gold": 5, "reward_xp": 15},
        ],
    },
    {
        "archetype": "ambush_standoff",
        "music": "06_boss_showdown",
        "expression": "aggression",
        "narration": "Steel rings out in {district_name} as {speaker} blocks the narrow road ahead, eyes fixed on your satchel.",
        "prompt": "Not another step, {mc}! The {faction_name} has a long memory, and tonight's {twist_name} leaves no witnesses in {district_name}. Hand over your satchel, or let steel settle the debt right here.",
        "keywords": ["{faction_name}", "{twist_name}"],
        "choices": [
            {"text": "Stand your ground and stare {speaker} down", "skill": "intimidation", "dc": 13, "reward_gold": 30, "reward_xp": 40},
            {"text": "Bluff about armed allies waiting behind the archway", "skill": "deception", "dc": 13, "reward_gold": 25, "reward_xp": 35},
            {"text": "Snatch their talisman mid-taunt and vault clear", "skill": "sleight_of_hand", "dc": 14, "reward_gold": 40, "reward_xp": 45},
            {"text": "Toss 15 gold to defuse the standoff peacefully", "skill": None, "dc": None, "reward_gold": -15, "reward_xp": 20},
        ],
    },
    {
        "archetype": "camp_banter",
        "music": "03_tavern_camp",
        "expression": "smile",
        "narration": "For one quiet moment in {district_name}, {speaker} pours two mugs of warm spiced cider beside the fire.",
        "prompt": "Sit by the lantern for a breath, {mc}. Watching {dragon} curl up near the embers almost makes me forget the mist outside. After {memory_hook}, do you truly think Ashenspire can still be saved?",
        "keywords": ["{memory_hook}"],
        "choices": [
            {"text": "Share an honest toast and strengthen your bond", "skill": "persuasion", "dc": 10, "reward_gold": 10, "reward_xp": 30},
            {"text": "Ask what rumors {speaker} heard along the road", "skill": "perception", "dc": 11, "reward_gold": 20, "reward_xp": 35},
            {"text": "Ask {speaker} to travel with your party", "skill": "persuasion", "dc": 14, "reward_gold": 0, "reward_xp": 40, "recruit_speaker": True},
            {"text": "Rest briefly (+5 HP & +5 Resolve) and move on", "skill": None, "dc": None, "reward_gold": 0, "reward_xp": 15, "heal": True},
        ],
    },
]


def _world_memory_hook(state: GameState) -> str:
    if state.flags.get("ending") == "dawn":
        return "breaking the Hollowing at dawn"
    if state.flags.get("ending") == "emerald":
        return "Empress Python taking the throne"
    if "alchemist_boss" in state.party:
        return "turning Doctor Voss into an ally"
    if "jinn" in state.party:
        return "redeeming Jinn at the Crow Rookery"
    return "the whispers from the Lake of Sorrows"


def generate_storylet(state: GameState, rng: random.Random | None = None) -> DialogueNode:
    r = rng or random.Random()
    district_id = state.current_district if state.current_district in DISTRICTS else "hearth_tavern"
    district = DISTRICTS[district_id]

    bg_pool = DISTRICT_BACKGROUNDS.get(district_id, ALL_BACKGROUNDS)
    bg_file = r.choice(bg_pool)
    place = bg_file.split("_", 1)[1].replace(".png", "").replace("_", " ").title()

    # Pick a speaker other than MC, avoiding immediate repeat if possible
    last_speaker = state.current_node.speaker_id if state.current_node else None
    candidates = [cid for cid in CHARACTERS.keys() if cid != "mc_default" and cid != last_speaker]
    speaker_id = r.choice(candidates)
    speaker = CHARACTERS[speaker_id]

    twist = r.choice(NIGHTLY_TWISTS)
    faction_id = speaker["faction"]
    faction_name = FACTIONS[faction_id]["name"]
    rival_ids = [fid for fid in FACTIONS.keys() if fid != faction_id]
    rival_faction_name = FACTIONS[r.choice(rival_ids)]["name"]
    tmpl = r.choice(STORYLET_TEMPLATES)
    memory_hook = _world_memory_hook(state)

    fmt = {
        "speaker": speaker["name"],
        "place": district["name"],
        "mc": state.player.name,
        "dragon": state.player.dragon_name,
        "faction_name": faction_name,
        "rival_faction_name": rival_faction_name,
        "twist_name": twist["name"],
        "district_name": district["name"],
        "memory_hook": memory_hook,
    }

    text = tmpl["prompt"].format(**fmt)
    narration = tmpl["narration"].format(**fmt) if tmpl.get("narration") else None
    keywords = [k.format(**fmt) for k in tmpl["keywords"]]

    # Companion interjection if player has a recruited ally other than current speaker
    allies = [a for a in state.party if a != speaker_id and a in CHARACTERS]
    interjection = None
    if allies:
        ally_id = r.choice(allies)
        ally = CHARACTERS[ally_id]
        line = f"Stay sharp, {state.player.name} - tonight's {twist['name']} changes the odds."
        interjection = {
            "character_id": ally_id,
            "name": ally["name"],
            "line": line,
            "speaker": ally["name"],
            "text": line,
        }

    # Random loot drop chance on skilled choices
    loot_pool = [iid for iid in ITEMS.keys() if iid not in state.inventory]

    choices: list[DialogueChoice] = []
    for idx, ch in enumerate(tmpl["choices"]):
        dc = (ch["dc"] + twist["dc_delta"]) if ch["dc"] is not None else None
        adv = (twist["id"] == "alchemical_fog" and ch["skill"] in ("stealth", "arcana"))
        eff: dict = {
            "gold": ch["reward_gold"] * (2 if twist["id"] == "ticking_clock" and ch["reward_gold"] > 0 else 1),
            "xp": ch["reward_xp"] + (10 if twist["id"] == "blood_moon" else 0),
            "affinity": {speaker_id: 1 if ch["skill"] != "intimidation" else -1},
            "factions": {faction_id: 1 if ch["skill"] in ("persuasion", "insight", None) else -1},
            "advance_day": True,
        }
        if ch.get("recruit_speaker") and speaker_id not in state.party:
            eff["recruit"] = speaker_id
        if ch.get("heal"):
            eff["hp"] = 5
            eff["resolve"] = 5
        if ch["skill"] is not None and loot_pool and idx == 0:
            eff["add_item"] = r.choice(loot_pool)

        choices.append(
            DialogueChoice(
                id=f"st_{uuid.uuid4().hex[:6]}_{idx}",
                text=ch["text"].format(**fmt),
                skill=ch["skill"],
                dc=dc,
                advantage=adv,
                next_node="__NEXT_INFINITE__",
                fail_node="__NEXT_INFINITE_FAIL__",
                effects=eff,
            )
        )

    return DialogueNode(
        id=f"storylet_{uuid.uuid4().hex[:8]}",
        layer="storylet",
        act=state.current_act,
        district=district_id,
        background=f"backgrounds/1080p/{bg_file}",
        music_state=tmpl["music"],
        speaker_id=speaker_id,
        speaker_name=speaker["name"],
        expression=tmpl["expression"],
        narration=narration,
        text=text,
        keywords=keywords,
        companion_interjection=interjection,
        choices=choices,
        twist=twist,
    )
