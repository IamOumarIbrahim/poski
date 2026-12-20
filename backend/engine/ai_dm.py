"""Layer 3: Local/OpenAI-Compatible AI Dungeon Master with strict JSON validation
and automatic fallback to Layer 2 Procedural Storylets if no LLM server is running.
"""
from __future__ import annotations
import json
import os
import urllib.request
import uuid
from pathlib import Path
from backend.data.catalog import (
    ALL_BACKGROUNDS,
    CHARACTERS,
    DISTRICTS,
    EXPRESSIONS,
    MUSIC_TRACKS,
    SKILLS,
)
from backend.engine.models import DialogueChoice, DialogueNode, GameState
from backend.engine.storylets import generate_storylet

DEFAULT_LLAMA_URL = "http://127.0.0.1:8088/v1/chat/completions"
LLAMA_KEY_FILE = Path("/home/oumar/.hermes/runtimes/llamacpp/.api_key")


def _get_llm_endpoint() -> tuple[str, str, str]:
    url = os.environ.get("POSKI_LLM_URL", DEFAULT_LLAMA_URL)
    api_key = os.environ.get("POSKI_LLM_KEY", "")
    if not api_key and LLAMA_KEY_FILE.exists():
        try:
            api_key = LLAMA_KEY_FILE.read_text(encoding="utf-8").strip()
        except Exception:
            pass
    model = os.environ.get("POSKI_LLM_MODEL", "local-model")
    return url, api_key, model


def validate_and_sanitize_dm_json(raw: dict, state: GameState) -> DialogueNode:
    """Strictly clamps every LLM-produced field to valid Poski catalog IDs."""
    speaker_id = raw.get("speaker_id", "feathered_armor")
    if not isinstance(speaker_id, str) or speaker_id not in CHARACTERS or speaker_id == "mc_default":
        speaker_id = "feathered_armor"
    speaker_name = CHARACTERS[speaker_id]["name"]

    expression = str(raw.get("expression", "calm")).lower()
    if expression not in EXPRESSIONS:
        expression = "calm"

    bg = str(raw.get("background", "01_cathedral_street.png"))
    bg_file = bg.split("/")[-1]
    if bg_file not in ALL_BACKGROUNDS:
        bg_file = DISTRICTS.get(state.current_district, DISTRICTS["hearth_tavern"])["bg"].split("/")[-1]

    music = str(raw.get("music_state", "05_mystery_tension"))
    if music not in MUSIC_TRACKS:
        music = "05_mystery_tension"

    text = str(raw.get("text", "")).strip()
    if not text:
        raise ValueError("Empty dialogue text from AI DM")

    raw_keywords = raw.get("keywords")
    keywords = [str(k)[:32] for k in raw_keywords if isinstance(k, str)][:4] if isinstance(raw_keywords, list) else []

    raw_choices = raw.get("choices")
    if not isinstance(raw_choices, list):
        raw_choices = []
    choices: list[DialogueChoice] = []
    for idx, rc in enumerate(raw_choices[:4]):
        if not isinstance(rc, dict) or not rc.get("text"):
            continue
        sk = rc.get("skill")
        if sk is not None and (not isinstance(sk, str) or sk not in SKILLS):
            sk = None
        dc = rc.get("dc")
        if sk is not None:
            dc = max(8, min(20, int(dc))) if isinstance(dc, (int, float)) and not isinstance(dc, bool) else 13
        else:
            dc = None
        choices.append(
            DialogueChoice(
                id=f"dm_{uuid.uuid4().hex[:6]}_{idx}",
                text=str(rc["text"])[:120],
                skill=sk,
                dc=dc,
                next_node="__NEXT_AI_DM__",
                fail_node="__NEXT_AI_DM_FAIL__",
                effects={"xp": 25 if sk else 10, "gold": 15 if sk else 0, "advance_day": True},
            )
        )

    if len(choices) < 2:
        choices.append(DialogueChoice(id=f"dm_{uuid.uuid4().hex[:6]}_fb1", text="Press deeper into the shadows", skill="perception", dc=12, next_node="__NEXT_AI_DM__", fail_node="__NEXT_AI_DM_FAIL__", effects={"xp": 20}))
        choices.append(DialogueChoice(id=f"dm_{uuid.uuid4().hex[:6]}_fb2", text="Step back and reassess with your party", next_node="__NEXT_AI_DM__", effects={"xp": 10}))

    return DialogueNode(
        id=f"aidm_{uuid.uuid4().hex[:8]}",
        layer="ai_dm",
        act=state.current_act,
        district=state.current_district,
        background=f"backgrounds/1080p/{bg_file}",
        music_state=music,
        speaker_id=speaker_id,
        speaker_name=speaker_name,
        expression=expression,
        text=text[:420],
        keywords=keywords,
        choices=choices,
    )


def generate_ai_dm_node(state: GameState, player_action: str = "Explore the district") -> DialogueNode:
    """Queries local llama-server (if active) for an improvised D&D scene;
    transparently falls back to Layer 2 Storylets when offline.
    """
    url, api_key, model = _get_llm_endpoint()
    valid_speakers = [c for c in CHARACTERS.keys() if c != "mc_default"]
    system_prompt = (
        "You are the Dark Gothic Dungeon Master for POSKI, a D&D 2D dialogue RPG. "
        "Respond ONLY with a single JSON object (no markdown fences) having keys: "
        "speaker_id, expression, background, music_state, text, keywords, choices. "
        f"Valid speaker_id: {valid_speakers}. "
        f"Valid expression: {EXPRESSIONS}. "
        f"Valid music_state: {list(MUSIC_TRACKS.keys())}. "
        f"Valid choice skill (or null): {list(SKILLS.keys())}. "
        "Keep dialogue punchy (2-3 sentences, dark gothic fantasy tone) and provide 3-4 meaningful choices."
    )
    user_prompt = json.dumps({
        "player": state.player.name,
        "dragon": state.player.dragon_name,
        "class": state.player.class_id,
        "district": state.current_district,
        "party": state.party,
        "factions": state.factions,
        "last_action": player_action,
        "last_roll": state.last_roll.model_dump() if state.last_roll else None,
    })

    payload = {
        "model": model,
        "messages": [
            {"role": "system", "content": system_prompt},
            {"role": "user", "content": user_prompt},
        ],
        "temperature": 0.8,
        "max_tokens": 420,
    }
    headers = {"Content-Type": "application/json"}
    if api_key:
        headers["Authorization"] = f"Bearer {api_key}"

    try:
        req = urllib.request.Request(url, data=json.dumps(payload).encode("utf-8"), headers=headers, method="POST")
        with urllib.request.urlopen(req, timeout=4.5) as resp:
            body = json.loads(resp.read().decode("utf-8"))
        content = body["choices"][0]["message"]["content"].strip()
        if content.startswith("```"):
            content = content.split("```")[1]
            if content.startswith("json"):
                content = content[4:]
        parsed = json.loads(content)
        return validate_and_sanitize_dm_json(parsed, state)
    except Exception:
        # Seamless fallback to Layer 2 Combinatorial Storylet Engine!
        return generate_storylet(state)
