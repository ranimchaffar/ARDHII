"""
Central configuration for the ARDHI backend.

All paths, API keys, and shared constants live here. Every other module
imports from this file — no hardcoded paths anywhere else.

Env vars (set in .env or your shell):
    GEMINI_API_KEY      Google Gemini key for the triage / summarisation agent
    ELEVENLABS_API_KEY  Optional, for premium TTS voice
    MODELS_DIR          Override the default ./models/saved/ location
    CORS_ORIGINS        Comma-separated list of allowed origins (default: *)
"""
from __future__ import annotations
import os
from pathlib import Path

# ── Auto-load .env if python-dotenv is available ─────────────────────
try:
    from dotenv import load_dotenv
    _env_file = Path(__file__).resolve().parent.parent / ".env"
    if _env_file.exists():
        load_dotenv(_env_file)
except ImportError:
    pass  # not critical — env vars can be set externally

# ── Project paths ────────────────────────────────────────────────────
BACKEND_DIR  = Path(__file__).resolve().parent.parent
PROJECT_ROOT = BACKEND_DIR.parent

# Where saved model artifacts live (.pkl, .keras, .h5).
# Override via env if you keep big model files outside the repo.
MODELS_DIR = Path(os.environ.get("MODELS_DIR", BACKEND_DIR / "models" / "saved"))
MODELS_DIR.mkdir(parents=True, exist_ok=True)

# Temp dir for uploaded audio / generated TTS / image buffers
TEMP_DIR = BACKEND_DIR / "temp"
TEMP_DIR.mkdir(parents=True, exist_ok=True)

# ── API keys ─────────────────────────────────────────────────────────
GEMINI_API_KEY     = os.environ.get("GEMINI_API_KEY", "")
ELEVENLABS_API_KEY = os.environ.get("ELEVENLABS_API_KEY", "")
GROQ_API_KEY       = os.environ.get("GROQ_API_KEY", "")

# ── App settings ─────────────────────────────────────────────────────
APP_TITLE       = "ARDHI API"
APP_DESCRIPTION = "AI platform for sustainable farming — Crop, Livestock, Voice, Agent."
APP_VERSION     = "1.1.0"

# CORS — wide open by default so Flutter on emulator/device can reach it.
# In production set CORS_ORIGINS=https://your-app.com,https://staging.app.com
_cors_raw = os.environ.get("CORS_ORIGINS", "*")
CORS_ORIGINS = [o.strip() for o in _cors_raw.split(",")] if _cors_raw != "*" else ["*"]

# ── Inference defaults ───────────────────────────────────────────────
IMG_SIZE        = 224     # EfficientNet input size
MAX_UPLOAD_MB   = 10      # reject larger files at the route layer
DEFAULT_LANGUAGE = "English"
SUPPORTED_LANGUAGES = ["English", "French", "Arabic"]


def summary() -> dict:
    """Quick health-check style summary used by the / and /health endpoints."""
    return {
        "version": APP_VERSION,
        "models_dir": str(MODELS_DIR),
        "models_dir_exists": MODELS_DIR.exists(),
        "gemini_configured": bool(GEMINI_API_KEY),
        "elevenlabs_configured": bool(ELEVENLABS_API_KEY),
        "groq_configured": bool(GROQ_API_KEY),
        "cors_origins": CORS_ORIGINS,
    }


if __name__ == "__main__":
    import json
    print(json.dumps(summary(), indent=2))
