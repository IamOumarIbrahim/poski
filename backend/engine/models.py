"""Pydantic v2 domain models for Poski's 3-Layer Infinite Story Engine."""
from __future__ import annotations
from typing import Any, Literal
from pydantic import BaseModel, Field


class PlayerCharacter(BaseModel):
    name: str = "Kaelia"
    dragon_name: str = "Cinder"
    class_id: str = "oathspeaker"
    level: int = 1
    xp: int = 0
    gold: int = 40
    hp: int = 24
    hp_max: int = 24
    resolve: int = 30
    resolve_max: int = 30
    abilities: dict[str, int] = Field(
        default_factory=lambda: {"STR": 10, "DEX": 12, "CON": 13, "INT": 14, "WIS": 15, "CHA": 17}
    )
    proficiencies: list[str] = Field(default_factory=lambda: ["persuasion", "insight"])
    statuses: list[str] = Field(default_factory=lambda: ["status_ember_ward"])


class BossDuelState(BaseModel):
    boss_id: str
    boss_name: str
    resolve: int
    resolve_max: int
    round_num: int = 1
    active: bool = True


class DialogueChoice(BaseModel):
    id: str
    text: str
    skill: str | None = None
    dc: int | None = None
    advantage: bool = False
    disadvantage: bool = False
    requires_item: str | None = None
    next_node: str | None = None
    fail_node: str | None = None
    crit_node: str | None = None
    effects: dict[str, Any] = Field(default_factory=dict)


class DialogueNode(BaseModel):
    id: str
    layer: Literal["campaign", "storylet", "ai_dm"] = "campaign"
    act: int = 0
    district: str = "hearth_tavern"
    background: str = "backgrounds/1080p/02_hearth_tavern.png"
    music_state: str = "03_tavern_camp"
    speaker_id: str = "feathered_armor"
    speaker_name: str = "Morgana"
    expression: str = "calm"
    narration: str | None = None
    text: str
    keywords: list[str] = Field(default_factory=list)
    companion_interjection: dict[str, str] | None = None
    boss_duel: BossDuelState | None = None
    choices: list[DialogueChoice] = Field(default_factory=list)
    twist: dict[str, Any] | None = None


class RollResult(BaseModel):
    skill: str
    ability: str
    rolls: list[int]
    chosen_roll: int
    ability_mod: int
    proficiency_bonus: int
    item_bonus: int
    total: int
    dc: int
    advantage: bool = False
    disadvantage: bool = False
    nat20: bool = False
    nat1: bool = False
    success: bool
    margin: int


class GameState(BaseModel):
    save_id: str
    mode: Literal["campaign", "infinite", "ai_dm"] = "campaign"
    day: int = 1
    is_night: bool = True
    current_act: int = 0
    current_district: str = "hearth_tavern"
    current_node_id: str = "prologue_01"
    player: PlayerCharacter = Field(default_factory=PlayerCharacter)
    party: list[str] = Field(default_factory=lambda: ["feathered_armor"])
    inventory: list[str] = Field(default_factory=lambda: ["item_lantern", "item_health_vial", "item_signet_ring"])
    affinity: dict[str, int] = Field(default_factory=lambda: {"feathered_armor": 2})
    factions: dict[str, int] = Field(
        default_factory=lambda: {"academy": 0, "emerald_empire": 0, "crimson_court": -1, "resistance": 2}
    )
    flags: dict[str, Any] = Field(default_factory=dict)
    quests: list[dict[str, Any]] = Field(default_factory=list)
    history: list[dict[str, str]] = Field(default_factory=list)
    active_boss: BossDuelState | None = None
    current_node: DialogueNode | None = None
    last_roll: RollResult | None = None


class CreateSaveRequest(BaseModel):
    name: str = "Kaelia"
    dragon_name: str = "Cinder"
    class_id: str = "oathspeaker"
    mode: Literal["campaign", "infinite", "ai_dm"] = "campaign"
    abilities: dict[str, int] | None = None


class ChoiceRequest(BaseModel):
    choice_id: str
    custom_input: str | None = None


class TravelRequest(BaseModel):
    district_id: str
    mode: Literal["campaign", "infinite", "ai_dm"] | None = None


class UseItemRequest(BaseModel):
    item_id: str


class VoiceRequest(BaseModel):
    character_id: str
    text: str
    expression: str = "calm"
    engine: Literal["auto", "kokoro", "chatterbox"] = "auto"
