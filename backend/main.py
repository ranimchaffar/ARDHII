"""
ARDHI API — entry point.

Two pillars currently exposed:
    /crop/...        Crop & Land Planning (existing)
    /livestock/...   Livestock disease detection (new)

Run locally:
    uvicorn main:app --reload --port 8000

Or use the launcher:
    python main.py
"""
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from core.config import (
    APP_TITLE, APP_DESCRIPTION, APP_VERSION,
    CORS_ORIGINS, summary as config_summary,
)
from core.registry import status as registry_status

from routes.crop import router as crop_router
from routes.livestock import router as livestock_router
from routes.leaf_disease import router as leaf_router
from routes.irrigation import router as irrigation_router


app = FastAPI(
    title=APP_TITLE,
    description=APP_DESCRIPTION,
    version=APP_VERSION,
)

# CORS — must be permissive for Flutter on emulator/device.
# Override via the CORS_ORIGINS env var in production.
_allow_creds = "*" not in CORS_ORIGINS  # credentials require explicit origins
app.add_middleware(
    CORSMiddleware,
    allow_origins=CORS_ORIGINS,
    allow_credentials=_allow_creds,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(crop_router)
app.include_router(livestock_router)
app.include_router(leaf_router)
app.include_router(irrigation_router)


@app.get("/", tags=["Root"])
def root():
    return {
        "platform": "ARDHI",
        "version": APP_VERSION,
        "pillars": ["crop_planning", "livestock", "leaf_disease"],
        "docs": "/docs",
        "health": "/health",
    }


@app.get("/health", tags=["Root"])
def health():
    """Aggregated health: config + model registry inventory."""
    return {
        "status": "ok",
        "config": config_summary(),
        "models": registry_status(),
    }


if __name__ == "__main__":
    import uvicorn
    uvicorn.run("main:app", host="0.0.0.0", port=8000, reload=True)
