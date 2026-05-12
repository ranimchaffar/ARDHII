"""
Livestock ML inference — symptom-based disease prediction.

Loads a pickled bundle once, caches it, then serves predictions.

The bundle was trained in the original Animal Disease Detection notebook
and contains:
    bundle['pipeline']         — fitted LeakFreePipeline
    bundle['random_forest']    — RandomForestClassifier
    bundle['xgboost']          — XGBClassifier

We DO NOT retrain here. Inference only.

The pickled pipeline references `src.preprocessing.LeakFreePipeline` —
this is handled by the shim at the bottom of `preprocessing.py`.
"""
from __future__ import annotations
import threading
from typing import Optional

import numpy as np
import pandas as pd

# Importing this module installs the `src.preprocessing` shim that lets
# joblib unpickle the legacy bundle. Do not remove this import.
from models.livestock import preprocessing  # noqa: F401
from models.livestock.preprocessing import (
    BINARY_COLS, CAT_COLS, NUM_COLS_RAW,
)

from core.registry import resolve_path


_BUNDLE_CACHE = None
_LOAD_LOCK = threading.Lock()


def _load_bundle():
    """Lazy-load the pickled bundle. Thread-safe."""
    global _BUNDLE_CACHE
    if _BUNDLE_CACHE is not None:
        return _BUNDLE_CACHE
    with _LOAD_LOCK:
        if _BUNDLE_CACHE is not None:
            return _BUNDLE_CACHE
        path = resolve_path("livestock_ml")
        if path is None:
            raise FileNotFoundError(
                "Livestock ML bundle not found. Place ml_bundle.pkl in "
                "backend/models/saved/."
            )
        # Lazy import — only pull joblib in when actually needed
        import joblib
        bundle = joblib.load(path)

        # Sanity check
        required = ("pipeline", "random_forest", "xgboost")
        missing = [k for k in required if k not in bundle]
        if missing:
            raise RuntimeError(
                f"ml_bundle.pkl is missing required keys: {missing}. "
                f"Found keys: {list(bundle.keys())}"
            )

        _BUNDLE_CACHE = bundle
        return _BUNDLE_CACHE


def is_available() -> bool:
    """Cheap check — does the artifact exist on disk?"""
    return resolve_path("livestock_ml") is not None


def list_diseases() -> list[str]:
    """Return all disease classes the model can predict."""
    bundle = _load_bundle()
    return list(bundle["pipeline"].target_encoder.classes_)


def predict(case: dict, model_name: str = "ensemble", top_k: int = 3) -> dict:
    """
    Predict disease from a single case dict.

    Parameters
    ----------
    case : dict
        Keys should match the original CSV columns. Missing keys are
        filled with sensible defaults inside the pipeline.
        e.g. {"Animal Type": "Dog", "Symptom 1": "Vomiting", ...}
    model_name : str
        "random_forest", "xgboost", or "ensemble" (soft-vote average).
    top_k : int
        Number of top predictions to return.

    Returns
    -------
    dict with keys:
        disease         : str — top prediction
        confidence      : float in [0, 1]
        top_k           : list of {disease, confidence}
        model           : str — which model produced it
    """
    if model_name not in ("random_forest", "xgboost", "ensemble"):
        raise ValueError(f"Unknown model: {model_name}")

    bundle = _load_bundle()
    pipe = bundle["pipeline"]

    df_one = pd.DataFrame([case])

    # Fill any missing required columns with defaults so .transform() doesn't choke.
    # The pipeline itself does the same, but we want to be explicit and safe.
    for col in BINARY_COLS:
        if col not in df_one.columns:
            df_one[col] = "No"
    for col in CAT_COLS:
        if col not in df_one.columns:
            df_one[col] = "None"
    for col in NUM_COLS_RAW:
        if col not in df_one.columns:
            df_one[col] = np.nan

    X, _ = pipe.transform(df_one)

    if model_name == "random_forest":
        proba = bundle["random_forest"].predict_proba(X)[0]
    elif model_name == "xgboost":
        proba = bundle["xgboost"].predict_proba(X)[0]
    else:
        rf_p  = bundle["random_forest"].predict_proba(X)[0]
        xgb_p = bundle["xgboost"].predict_proba(X)[0]
        proba = (rf_p + xgb_p) / 2

    classes = pipe.target_encoder.classes_
    order = np.argsort(proba)[::-1][:top_k]

    return {
        "disease":    str(classes[order[0]]),
        "confidence": float(proba[order[0]]),
        "top_k": [
            {"disease": str(classes[i]), "confidence": float(proba[i])}
            for i in order
        ],
        "model": model_name,
    }


def normalise_case(case: dict) -> dict:
    """
    Convert a Flutter-friendly snake_case payload into the column names
    the pipeline expects. Both forms are accepted by predict() — this
    is just a convenience used by the route layer.
    """
    mapping = {
        "animal_type":       "Animal Type",
        "breed":             "Breed",
        "gender":            "Gender",
        "age":               "Age",
        "weight_kg":         "Weight (kg)",
        "body_temperature":  "Body Temperature",
        "heart_rate":        "Heart Rate",
        "duration":          "Duration",
        "symptom_1":         "Symptom 1",
        "symptom_2":         "Symptom 2",
        "symptom_3":         "Symptom 3",
        "symptom_4":         "Symptom 4",
        "appetite_loss":     "Appetite Loss",
        "vomiting":          "Vomiting",
        "diarrhea":          "Diarrhea",
        "coughing":          "Coughing",
        "labored_breathing": "Labored Breathing",
        "lameness":          "Lameness",
        "skin_lesions":      "Skin Lesions",
        "nasal_discharge":   "Nasal Discharge",
        "eye_discharge":     "Eye Discharge",
    }
    out = {}
    for k, v in case.items():
        target = mapping.get(k, k)
        # Normalise booleans to Yes/No (the pipeline accepts either)
        if isinstance(v, bool):
            v = "Yes" if v else "No"
        # Empty strings and None become "None" for categoricals
        if target in CAT_COLS and (v in (None, "")):
            v = "None"
        out[target] = v
    return out
