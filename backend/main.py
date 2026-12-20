"""FastAPI Backend for POSKI — 3-Layer Infinite D&D Dialogue RPG."""
from __future__ import annotations
from pathlib import Path
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import FileResponse
from fastapi.staticfiles import StaticFiles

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
    STANDARD_ARRAY,
)
from backend.engine.db import SaveStore
from backend.engine.dice import roll_4d6_drop_lowest
from backend.engine.game import PoskiGameEngine
from backend.engine.models import (
    ChoiceRequest,
    CreateSaveRequest,
    TravelRequest,
    UseItemRequest,
    VoiceRequest,
)
from backend.engine.voices import VoiceEngine

PROJECT_ROOT = Path(__file__).resolve().parent.parent
ASSETS_DIR = PROJECT_ROOT / "assets"
DIST_DIR = PROJECT_ROOT / "frontend" / "dist"


def create_app(db_path: str | Path | None = None, voice_cache_dir: str | Path | None = None) -> FastAPI:
    app = FastAPI(title="POSKI — 3-Layer Infinite Story Engine", version="1.0.0")
    app.add_middleware(
        CORSMiddleware,
        allow_origins=["*"],
        allow_methods=["*"],
        allow_headers=["*"],
    )

    store = SaveStore(db_path or (PROJECT_ROOT / "data" / "poski.db"))
    engine = PoskiGameEngine(store)
    voice_engine = VoiceEngine(
        cache_dir=voice_cache_dir or (PROJECT_ROOT / "data" / "voice_cache"),
        refs_dir=ASSETS_DIR / "audio" / "voice_refs",
    )

    @app.get("/api/health")
    def health() -> dict:
        return {"status": "ok", "characters": len(CHARACTERS), "backgrounds": len(ALL_BACKGROUNDS)}

    @app.get("/api/catalog")
    def get_catalog() -> dict:
        return {
            "characters": CHARACTERS,
            "classes": CLASSES,
            "skills": SKILLS,
            "items": ITEMS,
            "districts": DISTRICTS,
            "factions": FACTIONS,
            "twists": NIGHTLY_TWISTS,
            "music": MUSIC_TRACKS,
            "loading_screens": LOADING_SCREENS,
            "expressions": EXPRESSIONS,
            "standard_array": STANDARD_ARRAY,
        }

    @app.get("/api/roll-stats")
    def roll_stats() -> dict:
        return {"scores": roll_4d6_drop_lowest()}

    @app.get("/api/saves")
    def list_saves() -> dict:
        return {"saves": store.list_all()}

    @app.post("/api/saves")
    def create_save(req: CreateSaveRequest) -> dict:
        state = engine.create_new_game(req)
        return state.model_dump()

    @app.get("/api/saves/{save_id}")
    def load_save(save_id: str) -> dict:
        state = store.get(save_id)
        if not state:
            raise HTTPException(status_code=404, detail="Save not found")
        return state.model_dump()

    @app.post("/api/saves/{save_id}/duplicate")
    def duplicate_save(save_id: str) -> dict:
        clone = store.duplicate(save_id)
        if not clone:
            raise HTTPException(status_code=404, detail="Save not found")
        return clone.model_dump()

    @app.delete("/api/saves/{save_id}")
    def delete_save(save_id: str) -> dict:
        if not store.delete(save_id):
            raise HTTPException(status_code=404, detail="Save not found")
        return {"deleted": save_id}

    @app.post("/api/saves/{save_id}/choose")
    def make_choice(save_id: str, req: ChoiceRequest) -> dict:
        try:
            state = engine.choose(save_id, req.choice_id, custom_input=req.custom_input)
            return state.model_dump()
        except KeyError as e:
            raise HTTPException(status_code=404, detail=str(e))
        except ValueError as e:
            raise HTTPException(status_code=400, detail=str(e))

    @app.post("/api/saves/{save_id}/travel")
    def travel(save_id: str, req: TravelRequest) -> dict:
        try:
            state = engine.travel(save_id, req.district_id, mode=req.mode)
            return state.model_dump()
        except KeyError as e:
            raise HTTPException(status_code=404, detail=str(e))
        except ValueError as e:
            raise HTTPException(status_code=400, detail=str(e))

    @app.post("/api/saves/{save_id}/use-item")
    def use_item(save_id: str, req: UseItemRequest) -> dict:
        try:
            state = engine.use_item(save_id, req.item_id)
            return state.model_dump()
        except KeyError as e:
            raise HTTPException(status_code=404, detail=str(e))
        except ValueError as e:
            raise HTTPException(status_code=400, detail=str(e))

    @app.post("/api/voice/synthesize")
    def synthesize_voice(req: VoiceRequest):
        try:
            wav_path = voice_engine.synthesize(
                character_id=req.character_id,
                text=req.text,
                expression=req.expression,
                engine=req.engine,
            )
            return FileResponse(str(wav_path), media_type="audio/wav", filename=wav_path.name)
        except Exception as e:
            raise HTTPException(status_code=500, detail=f"Voice synthesis failed: {e}")

    if ASSETS_DIR.exists():
        app.mount("/assets", StaticFiles(directory=str(ASSETS_DIR)), name="assets")

    if DIST_DIR.exists():
        app.mount("/", StaticFiles(directory=str(DIST_DIR), html=True), name="frontend")

    return app


app = create_app()
