"""V-Model 1-to-1 automated test suite for Poski's 3-Layer Infinite Story Engine,
D&D d20 rules, SQLite save CRUD, AI DM sanitizer, and 19-character Voice Engine.
"""
from __future__ import annotations
import random
from pathlib import Path
from fastapi.testclient import TestClient

from backend.data.catalog import (
    ALL_BACKGROUNDS,
    CHARACTERS,
    CLASSES,
    DISTRICTS,
    EXPRESSIONS,
    FACTIONS,
    ITEMS,
    LOADING_SCREENS,
    MUSIC_TRACKS,
    NIGHTLY_TWISTS,
    SKILLS,
)
from backend.engine.ai_dm import validate_and_sanitize_dm_json
from backend.engine.campaign import get_campaign_node
from backend.engine.db import SaveStore
from backend.engine.dice import ability_modifier, perform_skill_check, roll_4d6_drop_lowest
from backend.engine.game import PoskiGameEngine
from backend.engine.models import CreateSaveRequest, GameState, PlayerCharacter
from backend.engine.storylets import generate_storylet
from backend.engine.voices import VoiceEngine, normalize_for_tts
from backend.main import create_app


def test_catalog_has_19_unique_voices_and_6_classes():
    assert len(CHARACTERS) == 25
    assert len(CLASSES) == 6
    kokoro_ids = [c["voice"]["kokoro"] for c in CHARACTERS.values()]
    assert len(set(kokoro_ids)) == 25, "Every character must have a unique Kokoro voice ID!"


def test_dice_modifiers_and_advantage_rules():
    assert ability_modifier(10) == 0
    assert ability_modifier(16) == 3
    assert ability_modifier(8) == -1
    scores = roll_4d6_drop_lowest(random.Random(7))
    assert len(scores) == 6 and all(3 <= s <= 18 for s in scores)

    player = PlayerCharacter(abilities={"STR": 10, "DEX": 10, "CON": 10, "INT": 10, "WIS": 14, "CHA": 16}, proficiencies=["persuasion"])
    r_adv = perform_skill_check(player, ["item_signet_ring"], "persuasion", dc=12, advantage=True, rng=random.Random(42))
    assert len(r_adv.rolls) == 2
    assert r_adv.chosen_roll == max(r_adv.rolls)
    assert r_adv.ability_mod == 3 and r_adv.proficiency_bonus == 2 and r_adv.item_bonus == 1


def test_sqlite_save_full_crud(tmp_path: Path):
    store = SaveStore(tmp_path / "test.db")
    eng = PoskiGameEngine(store)
    s1 = eng.create_new_game(CreateSaveRequest(name="Kaelia", class_id="oathspeaker", mode="campaign"))
    assert len(store.list_all()) == 1

    loaded = store.get(s1.save_id)
    assert loaded is not None and loaded.player.name == "Kaelia"

    clone = store.duplicate(s1.save_id)
    assert clone is not None and clone.save_id != s1.save_id
    assert len(store.list_all()) == 2

    assert store.delete(clone.save_id) is True
    assert len(store.list_all()) == 1


def test_layer1_campaign_full_arc_and_boss_duel(tmp_path: Path):
    store = SaveStore(tmp_path / "camp.db")
    eng = PoskiGameEngine(store)
    st = eng.create_new_game(CreateSaveRequest(name="Kaelia", class_id="oathspeaker", mode="campaign"))
    assert st.current_node_id == "prologue_01"

    # Progress through Prologue -> Act 1 Dr. Voss boss duel
    st = eng.choose(st.save_id, "p1_c", rng=random.Random(1))
    assert st.current_node_id == "prologue_02"
    st = eng.choose(st.save_id, "p2_bribe", rng=random.Random(1))
    assert st.current_node_id == "act1_01"
    assert st.active_boss is not None and st.active_boss.boss_id == "alchemist_boss"

    # Verify all endings exist and transition to Infinite Mode
    for end_id in ("ending_dawn", "ending_emerald", "ending_crimson", "ending_hollow"):
        node = get_campaign_node(end_id, st)
        assert node.choices[0].next_node == "__ENTER_INFINITE__"


def test_layer2_procedural_storylet_variety(tmp_path: Path):
    store = SaveStore(tmp_path / "inf.db")
    eng = PoskiGameEngine(store)
    st = eng.create_new_game(CreateSaveRequest(name="Kaelia", class_id="shadowblade", mode="infinite"))
    speakers = set()
    bgs = set()
    for i in range(12):
        node = generate_storylet(st, rng=random.Random(100 + i))
        assert node.speaker_id in CHARACTERS and node.expression in EXPRESSIONS
        assert len(node.choices) >= 3
        speakers.add(node.speaker_id)
        bgs.add(node.background)
    assert len(speakers) >= 5 and len(bgs) >= 4


def test_layer3_ai_dm_sanitizer_clamps_invalid_fields():
    st = GameState(save_id="s_test")
    dirty = {
        "speaker_id": "nonexistent_npc",
        "expression": "super_duper_angry",
        "background": "fake_bg.png",
        "music_state": "invalid_song",
        "text": "The mist parts before the cathedral gates.",
        "keywords": ["cathedral"],
        "choices": [
            {"text": "Inspect the lock", "skill": "fake_skill", "dc": 99},
            {"text": "Persuade the guard", "skill": "persuasion", "dc": 14},
        ],
    }
    clean = validate_and_sanitize_dm_json(dirty, st)
    assert clean.speaker_id in CHARACTERS
    assert clean.expression in EXPRESSIONS
    assert clean.choices[0].skill is None
    assert clean.choices[1].skill == "persuasion" and clean.choices[1].dc == 14


def test_voice_engine_real_synthesis_and_cache(tmp_path: Path):
    ve = VoiceEngine(cache_dir=tmp_path / "voices")
    w1 = ve.synthesize("jinn", "Empress Camille gave me the sky!", expression="aggression", engine="kokoro")
    assert w1.exists() and w1.stat().st_size > 2000
    # Second call hits disk cache immediately
    w2 = ve.synthesize("jinn", "Empress Camille gave me the sky!", expression="aggression", engine="kokoro")
    assert w1 == w2


def test_fastapi_endpoints_end_to_end(tmp_path: Path):
    app = create_app(db_path=tmp_path / "api.db", voice_cache_dir=tmp_path / "vcache")
    client = TestClient(app)

    assert client.get("/api/health").json()["characters"] == 25
    assert len(client.get("/api/catalog").json()["classes"]) == 6

    created = client.post("/api/saves", json={"name": "Kaelia", "class_id": "arcanist", "mode": "campaign"}).json()
    sid = created["save_id"]
    assert created["current_node"]["id"] == "prologue_01"

    stepped = client.post(f"/api/saves/{sid}/choose", json={"choice_id": "p1_c"}).json()
    assert stepped["current_node"]["id"] == "prologue_02"

    traveled = client.post(f"/api/saves/{sid}/travel", json={"district_id": "dead_cornfield", "mode": "infinite"}).json()
    assert traveled["current_district"] == "dead_cornfield"
    assert traveled["current_node"]["layer"] == "storylet"

    voice_resp = client.post("/api/voice/synthesize", json={"character_id": "feathered_armor", "text": "Keep your hood low.", "expression": "calm"})
    assert voice_resp.status_code == 200
    assert voice_resp.headers["content-type"] == "audio/wav"
    assert len(voice_resp.content) > 2000


def test_all_catalog_and_campaign_assets_exist_on_disk():
    assets = Path(__file__).resolve().parent.parent / "assets"
    for sk in SKILLS.values():
        assert (assets / sk["icon"]).exists(), f"Missing skill icon: {sk['icon']}"
    for cls in CLASSES.values():
        assert (assets / cls["icon"]).exists(), f"Missing class icon: {cls['icon']}"
    for cid, ch in CHARACTERS.items():
        for expr in EXPRESSIONS:
            p = assets / f"{ch['portrait_dir']}/framed/{expr}.png"
            assert p.exists(), f"Missing framed portrait for {cid}/{expr}: {p}"
    for it in ITEMS.values():
        assert (assets / it["icon"]).exists(), f"Missing item icon: {it['icon']}"
    for dist in DISTRICTS.values():
        assert (assets / dist["bg"]).exists(), f"Missing district bg: {dist['bg']}"
        assert (assets / dist["pin"]).exists(), f"Missing district pin: {dist['pin']}"
    for fac in FACTIONS.values():
        assert (assets / fac["icon"]).exists(), f"Missing faction icon: {fac['icon']}"
    for tw in NIGHTLY_TWISTS:
        assert (assets / tw["icon"]).exists(), f"Missing twist icon: {tw['icon']}"
    for track in MUSIC_TRACKS.values():
        assert (assets / track).exists(), f"Missing music track: {track}"
    for ls in LOADING_SCREENS:
        assert (assets / ls["file"]).exists(), f"Missing loading screen: {ls['file']}"
    for bg in ALL_BACKGROUNDS:
        assert (assets / "backgrounds/1080p" / bg).exists(), f"Missing 1080p bg: {bg}"


def test_storylets_and_campaign_companion_interjections_and_25_cast():
    st = GameState(save_id="cast25", party=["feathered_armor", "eclipse_light", "shadow_duelist"])
    seen = set()
    for i in range(120):
        node = generate_storylet(st, rng=random.Random(500 + i))
        seen.add(node.speaker_id)
        if node.companion_interjection is not None:
            ij = node.companion_interjection
            assert ij["character_id"] in CHARACTERS
            assert ij["name"] and ij["line"]
    assert len(seen) >= 20, f"Expected broad 25-cast coverage, got {len(seen)}"

    p2 = get_campaign_node("prologue_02", st)
    assert p2.companion_interjection is not None
    assert p2.companion_interjection["character_id"] == "vex"
    assert p2.companion_interjection["name"] == "Vex"
    assert p2.companion_interjection["line"]


def test_ai_dm_sanitizer_handles_malformed_and_expansion_cast():
    st = GameState(save_id="s_dm")
    malformed = {
        "speaker_id": ["unhashable"],
        "expression": None,
        "background": None,
        "music_state": 123,
        "text": "Shadows gather over Ashenspire.",
        "keywords": None,
        "choices": [
            {"text": "Consult Solenne", "skill": "arcana", "dc": True},
            {"text": "Ignore", "skill": ["bad"], "dc": "nan"},
        ],
    }
    clean = validate_and_sanitize_dm_json(malformed, st)
    assert clean.speaker_id == "feathered_armor"
    assert clean.choices[0].dc == 13
    assert clean.choices[1].skill is None

    exp = validate_and_sanitize_dm_json(
        {"speaker_id": "eye_tyrant", "expression": "aggression", "text": "Vorgath watches from the sunken vault.", "choices": None},
        st,
    )
    assert exp.speaker_id == "eye_tyrant"
    assert len(exp.choices) >= 2


def test_normalize_for_tts_edge_cases():
    assert normalize_for_tts("") == "..."
    assert normalize_for_tts("   ") == "..."
    assert normalize_for_tts(None) == "..."
    assert normalize_for_tts("Hmph! Dr. Voss and Ms. Kora face EMPRESS CAMILLE'S curse — terrible…") == "Doctor Voss and Miss Kora face Empress Camille's curse - terrible..."
    assert normalize_for_tts("Krrk! Tsk!") == "..."


def test_save_store_list_all_includes_level(tmp_path: Path):
    store = SaveStore(tmp_path / "lvl.db")
    st = GameState(save_id="save_lvl")
    st.player.level = 5
    store.upsert(st)
    rows = store.list_all()
    assert len(rows) == 1 and rows[0]["level"] == 5
