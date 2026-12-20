"""Unified 3-Layer Game Orchestrator connecting D&D d20 rules, SQLite saves,
Layer 1 Campaign, Layer 2 Storylets, and Layer 3 AI Dungeon Master.
"""
from __future__ import annotations
import random
import uuid
from backend.data.catalog import CLASSES, DISTRICTS, ITEMS, STANDARD_ARRAY
from backend.engine.ai_dm import generate_ai_dm_node
from backend.engine.campaign import get_campaign_node
from backend.engine.db import SaveStore
from backend.engine.dice import perform_skill_check
from backend.engine.models import CreateSaveRequest, DialogueNode, GameState, PlayerCharacter
from backend.engine.storylets import generate_storylet


class PoskiGameEngine:
    def __init__(self, store: SaveStore) -> None:
        self.store = store

    def create_new_game(self, req: CreateSaveRequest) -> GameState:
        cls = CLASSES.get(req.class_id, CLASSES["oathspeaker"])
        base_ab = req.abilities or {
            "STR": STANDARD_ARRAY[5],
            "DEX": STANDARD_ARRAY[3],
            "CON": STANDARD_ARRAY[4],
            "INT": STANDARD_ARRAY[2],
            "WIS": STANDARD_ARRAY[1],
            "CHA": STANDARD_ARRAY[0],
        }
        abilities = dict(base_ab)
        for ab, bonus in cls["bonuses"].items():
            abilities[ab] = abilities.get(ab, 10) + bonus

        player = PlayerCharacter(
            name=req.name.strip() or "Kaelia",
            dragon_name=req.dragon_name.strip() or "Cinder",
            class_id=cls["id"],
            hp=cls["hp_max"],
            hp_max=cls["hp_max"],
            resolve=cls["resolve_max"],
            resolve_max=cls["resolve_max"],
            abilities=abilities,
            proficiencies=list(cls["proficiencies"]),
        )
        inv = ["item_lantern", "item_health_vial"]
        if cls["starting_item"] not in inv:
            inv.append(cls["starting_item"])

        state = GameState(
            save_id=f"save_{uuid.uuid4().hex[:10]}",
            mode=req.mode,
            current_act=0,
            current_district="hearth_tavern",
            current_node_id="prologue_01",
            player=player,
            inventory=inv,
            quests=[{"id": "q_main", "title": "The Hollowing of the Lake", "status": "active"}],
        )

        if req.mode == "campaign":
            state.current_node = get_campaign_node("prologue_01", state)
        elif req.mode == "ai_dm":
            state.current_node = generate_ai_dm_node(state, "Begin a new dark gothic adventure in the Hearth Tavern")
        else:
            state.current_node = generate_storylet(state)

        state.current_node_id = state.current_node.id
        state.history.append({"speaker": state.current_node.speaker_name, "text": state.current_node.text})
        return self.store.upsert(state)

    def _apply_effects(self, state: GameState, effects: dict, succeeded: bool) -> None:
        if not effects:
            return
        if "gold" in effects:
            delta = int(effects["gold"])
            if succeeded or delta < 0:
                state.player.gold = max(0, state.player.gold + delta)
        if "xp" in effects:
            xp_gain = int(effects["xp"]) if succeeded else max(5, int(effects["xp"]) // 3)
            state.player.xp += xp_gain
            while state.player.xp >= state.player.level * 100:
                state.player.xp -= state.player.level * 100
                state.player.level += 1
                state.player.hp_max += 4
                state.player.hp = state.player.hp_max
                state.player.resolve_max += 2
                state.player.resolve = state.player.resolve_max
        if "hp" in effects:
            state.player.hp = max(1, min(state.player.hp_max, state.player.hp + int(effects["hp"])))
        if "resolve" in effects:
            state.player.resolve = max(1, min(state.player.resolve_max, state.player.resolve + int(effects["resolve"])))
        if "add_item" in effects and succeeded:
            iid = effects["add_item"]
            if iid in ITEMS and iid not in state.inventory:
                state.inventory.append(iid)
        if "recruit" in effects and succeeded:
            cid = effects["recruit"]
            if cid not in state.party:
                state.party.append(cid)
        if "affinity" in effects and isinstance(effects["affinity"], dict):
            for cid, d in effects["affinity"].items():
                state.affinity[cid] = state.affinity.get(cid, 0) + (int(d) if succeeded else -1)
        if "factions" in effects and isinstance(effects["factions"], dict):
            for fid, d in effects["factions"].items():
                if fid in state.factions:
                    state.factions[fid] += int(d) if succeeded else -1
        if "flag" in effects and isinstance(effects["flag"], dict) and succeeded:
            state.flags.update(effects["flag"])
        if "act" in effects:
            state.current_act = max(state.current_act, int(effects["act"]))
        if "district" in effects and effects["district"] in DISTRICTS:
            state.current_district = effects["district"]
        if "quest_add" in effects:
            q = effects["quest_add"]
            if not any(existing["id"] == q["id"] for existing in state.quests):
                state.quests.append(dict(q))
        if "quest_done" in effects:
            qid = effects["quest_done"]
            for q in state.quests:
                if q["id"] == qid:
                    q["status"] = "done"
        if effects.get("boss_clear"):
            state.active_boss = None
        if "boss_dmg" in effects and state.active_boss is not None and succeeded:
            state.active_boss.resolve = max(0, state.active_boss.resolve - int(effects["boss_dmg"]))
            state.active_boss.round_num += 1
        if effects.get("advance_day"):
            state.day += 1
            state.is_night = not state.is_night

    def choose(
        self,
        save_id: str,
        choice_id: str,
        custom_input: str | None = None,
        rng: random.Random | None = None,
    ) -> GameState:
        state = self.store.get(save_id)
        if not state or not state.current_node:
            raise KeyError(f"Save not found: {save_id}")

        # Custom free-text AI DM prompt support!
        if choice_id in ("__CUSTOM_ACTION__", "custom") and custom_input:
            state.history.append({"speaker": state.player.name, "text": custom_input.strip()})
            state.last_roll = None
            next_node = generate_ai_dm_node(state, custom_input.strip())
            state.current_node = next_node
            state.current_node_id = next_node.id
            state.history.append({"speaker": next_node.speaker_name, "text": next_node.text})
            return self.store.upsert(state)

        choice = next((c for c in state.current_node.choices if c.id == choice_id), None)
        if not choice:
            raise ValueError(f"Invalid choice_id: {choice_id}")

        state.history.append({"speaker": state.player.name, "text": choice.text})

        succeeded = True
        if choice.skill and choice.dc is not None:
            roll = perform_skill_check(
                player=state.player,
                inventory=state.inventory,
                skill=choice.skill,
                dc=choice.dc,
                advantage=choice.advantage,
                disadvantage=choice.disadvantage,
                rng=rng,
            )
            state.last_roll = roll
            succeeded = roll.success
            if roll.nat20:
                state.player.xp += 15
                state.player.resolve = min(state.player.resolve_max, state.player.resolve + 2)
            elif roll.nat1:
                state.player.resolve = max(1, state.player.resolve - 3)
        else:
            state.last_roll = None

        self._apply_effects(state, choice.effects, succeeded)

        if state.last_roll and state.last_roll.nat20 and choice.crit_node:
            target = choice.crit_node
        else:
            target = choice.next_node if succeeded else (choice.fail_node or choice.next_node)
        if target == "__ENTER_INFINITE__":
            state.mode = "infinite"
            next_node = generate_storylet(state, rng=rng)
        elif target in ("__NEXT_INFINITE__", "__NEXT_INFINITE_FAIL__"):
            next_node = generate_storylet(state, rng=rng)
        elif target in ("__NEXT_AI_DM__", "__NEXT_AI_DM_FAIL__"):
            outcome = "succeeded" if succeeded else "failed"
            next_node = generate_ai_dm_node(state, f"Player chose '{choice.text}' and {outcome}.")
        elif target:
            next_node = get_campaign_node(target, state)
        else:
            next_node = generate_storylet(state, rng=rng)

        state.current_node = next_node
        state.current_node_id = next_node.id
        state.active_boss = next_node.boss_duel
        state.history.append({"speaker": next_node.speaker_name, "text": next_node.text})
        if len(state.history) > 60:
            state.history = state.history[-60:]

        return self.store.upsert(state)

    def travel(self, save_id: str, district_id: str, mode: str | None = None) -> GameState:
        state = self.store.get(save_id)
        if not state:
            raise KeyError(f"Save not found: {save_id}")
        if district_id not in DISTRICTS:
            raise ValueError(f"Unknown district: {district_id}")

        if state.mode == "campaign" and state.current_node_id and not state.current_node_id.startswith("storylet_"):
            state.flags["campaign_checkpoint"] = state.current_node_id
        state.current_district = district_id
        if mode in ("campaign", "infinite", "ai_dm"):
            state.mode = mode  # type: ignore[assignment]
        state.last_roll = None

        if mode == "campaign" and state.flags.get("campaign_checkpoint"):
            next_node = get_campaign_node(str(state.flags["campaign_checkpoint"]), state)
        elif state.mode == "ai_dm":
            next_node = generate_ai_dm_node(state, f"Travel to {DISTRICTS[district_id]['name']}")
        else:
            next_node = generate_storylet(state)

        state.current_node = next_node
        state.current_node_id = next_node.id
        state.active_boss = next_node.boss_duel
        state.history.append({"speaker": next_node.speaker_name, "text": next_node.text})
        return self.store.upsert(state)

    def use_item(self, save_id: str, item_id: str) -> GameState:
        state = self.store.get(save_id)
        if not state:
            raise KeyError(f"Save not found: {save_id}")
        if item_id not in state.inventory:
            raise ValueError(f"Item not in inventory: {item_id}")
        item = ITEMS.get(item_id)
        if not item:
            raise ValueError(f"Unknown item: {item_id}")
        eff = item.get("effect", {})
        if "hp" in eff:
            state.player.hp = min(state.player.hp_max, state.player.hp + int(eff["hp"]))
        if "resolve" in eff:
            state.player.resolve = min(state.player.resolve_max, state.player.resolve + int(eff["resolve"]))
            if "status_hollowed" in state.player.statuses:
                state.player.statuses.remove("status_hollowed")
        if "gold" in eff:
            state.player.gold += int(eff["gold"])
        if item["category"] == "consumable":
            state.inventory.remove(item_id)
        return self.store.upsert(state)
