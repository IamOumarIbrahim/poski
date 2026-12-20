"""SQLite persistence layer for Poski save slots & world state (full CRUD)."""
from __future__ import annotations
import json
import sqlite3
import time
import uuid
from pathlib import Path
from backend.engine.models import GameState


class SaveStore:
    def __init__(self, db_path: str | Path = "data/poski.db") -> None:
        self.db_path = Path(db_path)
        self.db_path.parent.mkdir(parents=True, exist_ok=True)
        self._init_schema()

    def _connect(self) -> sqlite3.Connection:
        conn = sqlite3.connect(str(self.db_path))
        conn.row_factory = sqlite3.Row
        return conn

    def _init_schema(self) -> None:
        with self._connect() as conn:
            conn.execute(
                """
                CREATE TABLE IF NOT EXISTS saves (
                    save_id TEXT PRIMARY KEY,
                    player_name TEXT NOT NULL,
                    class_id TEXT NOT NULL,
                    mode TEXT NOT NULL,
                    current_act INTEGER NOT NULL,
                    day INTEGER NOT NULL,
                    district TEXT NOT NULL,
                    state_json TEXT NOT NULL,
                    updated_at REAL NOT NULL
                )
                """
            )
            conn.commit()

    def upsert(self, state: GameState) -> GameState:
        now = time.time()
        with self._connect() as conn:
            conn.execute(
                """
                INSERT INTO saves (save_id, player_name, class_id, mode, current_act, day, district, state_json, updated_at)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
                ON CONFLICT(save_id) DO UPDATE SET
                    player_name=excluded.player_name,
                    class_id=excluded.class_id,
                    mode=excluded.mode,
                    current_act=excluded.current_act,
                    day=excluded.day,
                    district=excluded.district,
                    state_json=excluded.state_json,
                    updated_at=excluded.updated_at
                """,
                (
                    state.save_id,
                    state.player.name,
                    state.player.class_id,
                    state.mode,
                    state.current_act,
                    state.day,
                    state.current_district,
                    state.model_dump_json(),
                    now,
                ),
            )
            conn.commit()
        return state

    def get(self, save_id: str) -> GameState | None:
        with self._connect() as conn:
            row = conn.execute("SELECT state_json FROM saves WHERE save_id = ?", (save_id,)).fetchone()
        if not row:
            return None
        return GameState.model_validate_json(row["state_json"])

    def list_all(self) -> list[dict]:
        with self._connect() as conn:
            rows = conn.execute(
                "SELECT save_id, player_name, class_id, mode, current_act, day, district, updated_at, "
                "COALESCE(json_extract(state_json, '$.player.level'), 1) AS level "
                "FROM saves ORDER BY updated_at DESC"
            ).fetchall()
        return [dict(r) for r in rows]

    def delete(self, save_id: str) -> bool:
        with self._connect() as conn:
            cur = conn.execute("DELETE FROM saves WHERE save_id = ?", (save_id,))
            conn.commit()
            return cur.rowcount > 0

    def duplicate(self, save_id: str) -> GameState | None:
        orig = self.get(save_id)
        if not orig:
            return None
        clone = orig.model_copy(deep=True)
        clone.save_id = f"save_{uuid.uuid4().hex[:10]}"
        clone.player.name = f"{orig.player.name} (Copy)"
        return self.upsert(clone)
