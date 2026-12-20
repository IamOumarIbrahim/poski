"""19-Character Infinite Voice Synthesis Engine for Poski.
Uses local Kokoro-82M (0 VRAM, ~0.4s) + ffmpeg character acoustics for instant infinite
dialogue voicing, with automatic Chatterbox zero-shot voice cloning when a reference clip
exists in assets/audio/voice_refs/<character_id>.{wav,mp3}.
"""
from __future__ import annotations
import hashlib
import re
import shutil
import subprocess
from pathlib import Path
from backend.data.catalog import CHARACTERS


def normalize_for_tts(text: str | None) -> str:
    """Ensure Kokoro / Chatterbox never spells out abbreviations or interjections letter-by-letter."""
    s = (text or "").strip().replace("*", "").replace("—", "-").replace("–", "-").replace("…", "...")
    s = s.replace("\u201c", '"').replace("\u201d", '"').replace("\u2018", "'").replace("\u2019", "'")
    s = re.sub(r"\bDr\.\s*", "Doctor ", s, flags=re.IGNORECASE)
    s = re.sub(r"\bMr\.\s*", "Mister ", s, flags=re.IGNORECASE)
    s = re.sub(r"\bMrs\.\s*", "Missus ", s, flags=re.IGNORECASE)
    s = re.sub(r"\bMs\.\s*", "Miss ", s, flags=re.IGNORECASE)
    s = re.sub(r"\bSt\.\s*", "Saint ", s, flags=re.IGNORECASE)
    # Remove consonant-heavy or vowel-less interjections that TTS spells out ("H-M-P-H", "K-R-R-K", "T-C-H")
    s = re.sub(r"\b(hmph|mph|tch|pfft|tsk|heh|krrk|kraaaw|grr+|brr+|shh+|ngh|psst)[.,!?]*\s*", "", s, flags=re.IGNORECASE)
    s = re.sub(r"\b[bcdfghjklmnpqrstvwxz]{3,}[.,!?]*\s*", "", s, flags=re.IGNORECASE)
    # Lowercase ALL-CAPS multi-letter words (including possessives like CAMILLE'S) so TTS reads them naturally
    s = re.sub(r"\b[A-Z]{2,}(?:'[A-Z]+)?\b", lambda m: m.group(0).lower().capitalize(), s)
    s = re.sub(r"\s+", " ", s).strip()
    return s[:450] or "..."

KOKORO_BIN = Path("/home/oumar/.local/bin/kokoro-tts")
CHATTERBOX_BIN = Path("/home/oumar/.local/bin/chatterbox-voice")

EXPRESSION_SPEED_DELTA: dict[str, float] = {
    "aggression": 0.08,
    "laughter": 0.06,
    "talking": 0.02,
    "sadness": -0.09,
    "thoughtfulness": -0.06,
    "doubt": -0.04,
    "calm": 0.0,
}

EXPRESSION_EXAGGERATION: dict[str, float] = {
    "aggression": 0.85,
    "laughter": 0.80,
    "disgust": 0.70,
    "sadness": 0.40,
    "calm": 0.45,
}

FX_FILTERS: dict[str, str] = {
    "monstrous_crow": "asetrate=24000*0.84,aresample=24000,aecho=0.8:0.7:45:0.32,bass=g=5",
    "raspy_straw":    "asetrate=24000*0.91,aresample=24000,highpass=f=180,aecho=0.8:0.6:28:0.2",
    "cathedral_echo": "asetrate=24000*0.94,aresample=24000,aecho=0.8:0.85:70:0.35",
    "arcane_shimmer": "asetrate=24000*1.02,aresample=24000,aecho=0.8:0.75:50:0.25",
    "gothic_reverb":  "asetrate=24000*0.96,aresample=24000,aecho=0.8:0.7:40:0.22",
    "workshop":       "asetrate=24000*1.08,aresample=24000",
    "library_warm":   "asetrate=24000*0.93,aresample=24000,bass=g=3",
    "crisp_lab":         "highpass=f=110",
    "warm":              "bass=g=2",
    "celestial_chorus":  "asetrate=24000*1.03,aresample=24000,aecho=0.8:0.88:65:0.35",
    "void_whisper":      "asetrate=24000*0.92,aresample=24000,aecho=0.8:0.82:85:0.38,lowpass=f=4200",
    "cathedral_stone":   "aecho=0.8:0.85:60:0.30,highpass=f=120",
    "abyssal_monolith":  "asetrate=24000*0.79,aresample=24000,aecho=0.8:0.78:55:0.40,bass=g=6",
    "mycelial_haze":     "asetrate=24000*0.95,aresample=24000,aecho=0.8:0.76:75:0.32",
    "smoke_and_steel":   "asetrate=24000*0.94,aresample=24000,bass=g=3,highpass=f=95",
}


class VoiceEngine:
    def __init__(
        self,
        cache_dir: str | Path = "data/voice_cache",
        refs_dir: str | Path = "assets/audio/voice_refs",
    ) -> None:
        self.cache_dir = Path(cache_dir)
        self.cache_dir.mkdir(parents=True, exist_ok=True)
        self.refs_dir = Path(refs_dir)

    def _find_ref_clip(self, character_id: str) -> Path | None:
        for ext in (".wav", ".mp3", ".ogg", ".flac"):
            p = self.refs_dir / f"{character_id}{ext}"
            if p.exists():
                return p
        return None

    def _cache_key(self, character_id: str, text: str, expression: str, engine: str) -> str:
        raw = f"{character_id}|{expression}|{engine}|{text.strip()}".encode("utf-8")
        return hashlib.sha256(raw).hexdigest()[:24]

    def synthesize(
        self,
        character_id: str,
        text: str,
        expression: str = "calm",
        engine: str = "auto",
    ) -> Path:
        if character_id == "narrator":
            # Clean, natural, expressive British narrator (NO robotic aecho / pitch-shift!)
            vcfg = {"kokoro": "bf_emma", "speed": 0.96, "pitch": 1.0, "fx": "warm", "exaggeration": 0.55}
        else:
            char = CHARACTERS.get(character_id, CHARACTERS["feathered_armor"])
            vcfg = char["voice"]
        clean_text = normalize_for_tts(text)

        ref_clip = self._find_ref_clip(character_id)
        use_chatterbox = (
            (engine == "chatterbox" or (engine == "auto" and ref_clip is not None))
            and CHATTERBOX_BIN.exists()
        )
        chosen_engine = "chatterbox" if use_chatterbox else "kokoro"

        key = self._cache_key(character_id, clean_text, expression, chosen_engine)
        final_wav = self.cache_dir / f"{character_id}_{key}.wav"
        if final_wav.exists() and final_wav.stat().st_size > 1000:
            return final_wav

        raw_wav = self.cache_dir / f"_raw_{key}.wav"

        if chosen_engine == "chatterbox":
            exag = EXPRESSION_EXAGGERATION.get(expression, vcfg.get("exaggeration", 0.55))
            cmd = [str(CHATTERBOX_BIN), clean_text, "--out", str(raw_wav), "--exaggeration", str(exag)]
            if ref_clip:
                cmd += ["--ref", str(ref_clip)]
            subprocess.run(cmd, check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=90)
        elif KOKORO_BIN.exists():
            speed = max(0.72, min(1.35, float(vcfg["speed"]) + EXPRESSION_SPEED_DELTA.get(expression, 0.0)))
            cmd = [
                str(KOKORO_BIN),
                clean_text,
                "--voice", str(vcfg["kokoro"]),
                "--speed", f"{speed:.2f}",
                "--out", str(raw_wav),
            ]
            subprocess.run(cmd, check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=45)
        else:
            raise RuntimeError("No local TTS engine found (kokoro-tts / chatterbox-voice)")

        # Apply unique character acoustic filter via ffmpeg for unmistakable dark-gothic character identity
        fx_str = FX_FILTERS.get(vcfg.get("fx", ""), "")
        if fx_str and shutil.which("ffmpeg"):
            res = subprocess.run(
                ["ffmpeg", "-y", "-i", str(raw_wav), "-af", fx_str, "-ar", "24000", str(final_wav)],
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
                timeout=20,
            )
            if res.returncode == 0 and final_wav.exists():
                raw_wav.unlink(missing_ok=True)
                return final_wav

        raw_wav.replace(final_wav)
        return final_wav
