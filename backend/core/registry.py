"""
Model registry — auto-discovers model artifacts in /backend/models/saved/.

This is the file that makes the system "pluggable":
    Drop a new file into models/saved/ → /health/models reports it.
    Add a service module under models/<pillar>/ → register it here.

The registry does NOT load models eagerly. Each service module is in
charge of lazy-loading its own artifact via .resolve_path() so that
TensorFlow, joblib, etc. are only imported when actually needed.
"""
from __future__ import annotations
from pathlib import Path
from typing import Optional

from core.config import MODELS_DIR


# Each entry: (logical_name, [candidate filenames in priority order], description)
_REGISTERED_ARTIFACTS: list[tuple[str, list[str], str]] = [
    # Livestock pillar
    ("livestock_ml",
     ["ml_bundle.pkl"],
     "Random-Forest + XGBoost ensemble for symptom-based diagnosis"),

    ("livestock_dl",
     ["efficientnet_stable.keras", "efficientnet_clean.keras", "efficientnet_final.keras", "efficientnet_final.h5"],
     "EfficientNet image classifier — 9 disease groups"),

    ("livestock_dl_classes",
     ["efficientnet_classes.txt"],
     "Class label list for the EfficientNet model"),

    # Crop pillar (existing)
    ("crop_rf",       ["rf_final.pkl"],      "Crop recommendation Random Forest"),
    ("crop_xgb",      ["xgb_final.pkl"],     "Crop recommendation XGBoost"),
    ("crop_scaler",   ["scaler_final.pkl"],  "Crop feature StandardScaler"),
    ("crop_encoder",  ["encoder_final.pkl"], "Crop label encoder"),

    # Irrigation pillar
    ("irrigation_ml",
     ["best_irrigation_model.pkl"],
     "Irrigation need prediction — best ML model"),
    ("irrigation_scaler",
     ["scaler.pkl"],
     "Irrigation feature scaler"),
    ("irrigation_xgb",
     ["irrigation_model_xgb.pkl", "irrigation_model_xgboost.pkl"],
     "Irrigation XGBoost model"),
    ("irrigation_dl",
     ["irrigation_dl_mlp.pth"],
     "Irrigation deep learning MLP (PyTorch)"),

    # Leaf Disease pillar
    ("leaf_mobilenet",
     ["mobilenet_stable_final.keras", "mobilenet_stable3.keras", "mobilenet_stable.keras", "mobilenet_finetuned.keras"],
     "MobileNetV2 — 15-class plant disease classifier"),
    ("leaf_unet",
     ["unet_correct.keras"],
     "U-Net — infected area segmentation"),
]


def resolve_path(name: str) -> Optional[Path]:
    """
    Return the first existing path for a registered artifact, or None.
    Services call this to find their model file.
    """
    for logical, candidates, _ in _REGISTERED_ARTIFACTS:
        if logical != name:
            continue
        for fname in candidates:
            p = MODELS_DIR / fname
            if p.exists():
                return p
        return None
    raise ValueError(f"Unknown artifact name: {name}")


def status() -> list[dict]:
    """Inventory of every registered artifact and whether it's present on disk."""
    out = []
    for logical, candidates, desc in _REGISTERED_ARTIFACTS:
        found = next((MODELS_DIR / c for c in candidates if (MODELS_DIR / c).exists()), None)
        out.append({
            "name": logical,
            "description": desc,
            "available": found is not None,
            "file": found.name if found else None,
            "candidates": candidates,
        })
    return out


def register_artifact(name: str, candidates: list[str], description: str) -> None:
    """
    Register a new model artifact at runtime.
    Useful for teammates adding their model without editing this file.
    """
    if any(n == name for n, _, _ in _REGISTERED_ARTIFACTS):
        raise ValueError(f"Artifact '{name}' is already registered.")
    _REGISTERED_ARTIFACTS.append((name, candidates, description))


if __name__ == "__main__":
    import json
    print(json.dumps(status(), indent=2))
