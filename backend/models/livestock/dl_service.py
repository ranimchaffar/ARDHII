"""
Livestock DL inference — EfficientNet image classifier.

Loads the Keras model once, caches it, then serves image predictions.
TensorFlow is a heavy dependency, so the import is deferred until
the first call. If TF is not installed or the .keras file is missing,
`is_available()` returns False and the route layer can degrade gracefully.
"""
from __future__ import annotations
import io
import threading
from pathlib import Path
from typing import Union

import numpy as np
from PIL import Image

from core.config import IMG_SIZE, MODELS_DIR
from core.registry import resolve_path


# Default disease group ordering — matches the training class_indices
# order used by the original notebook. If a `efficientnet_classes.txt`
# file exists in the models dir, that wins.
_DEFAULT_CLASSES = [
    "Dental Disease",
    "Digestive Disease",
    "Eye Disease",
    "Healthy",
    "Parasitic Disease",
    "Respiratory Disease",
    "Skin Disease",
    "Urinary Disease",
    "Viral Disease",
]


_MODEL_CACHE = None
_CLASSES_CACHE: list[str] | None = None
_LOAD_LOCK = threading.Lock()


def _load() -> tuple:
    """Lazy-load the model + classes. Thread-safe."""
    global _MODEL_CACHE, _CLASSES_CACHE
    if _MODEL_CACHE is not None:
        return _MODEL_CACHE, _CLASSES_CACHE

    with _LOAD_LOCK:
        if _MODEL_CACHE is not None:
            return _MODEL_CACHE, _CLASSES_CACHE

        path = resolve_path("livestock_dl")
        if path is None:
            raise FileNotFoundError(
                "EfficientNet weights not found. Place "
                "efficientnet_clean.keras in backend/models/saved/."
            )

        # Heavy import only when actually needed
        import tensorflow as tf  # noqa: F401  (used implicitly through keras)
        from tensorflow.keras.models import load_model

        _MODEL_CACHE = load_model(path, compile=False)

        # Class labels — file overrides the default
        cls_path = resolve_path("livestock_dl_classes")
        if cls_path is not None:
            _CLASSES_CACHE = cls_path.read_text(encoding="utf-8").strip().split("\n")
        else:
            _CLASSES_CACHE = list(_DEFAULT_CLASSES)

        # Sanity check: model output dims should match classes count
        out_dim = _MODEL_CACHE.output_shape[-1]
        if out_dim != len(_CLASSES_CACHE):
            print(
                f"[livestock.dl] WARNING: model has {out_dim} outputs but "
                f"{len(_CLASSES_CACHE)} class labels. Predictions may be misaligned."
            )

        return _MODEL_CACHE, _CLASSES_CACHE


def is_available() -> bool:
    """Does the .keras artifact exist on disk?"""
    return resolve_path("livestock_dl") is not None


def list_groups() -> list[str]:
    """Class labels (lazy-loads the model on first call)."""
    _, classes = _load()
    return list(classes)


def _to_pil(image: Union[bytes, "Image.Image", np.ndarray, str, Path]) -> Image.Image:
    """Coerce any reasonable input into a PIL RGB image."""
    if isinstance(image, Image.Image):
        return image.convert("RGB")
    if isinstance(image, (str, Path)):
        return Image.open(image).convert("RGB")
    if isinstance(image, bytes):
        return Image.open(io.BytesIO(image)).convert("RGB")
    if isinstance(image, np.ndarray):
        return Image.fromarray(image).convert("RGB")
    raise TypeError(f"Unsupported image type: {type(image).__name__}")


def predict(image, top_k: int = 3) -> dict:
    """
    Predict disease group from an image.

    Parameters
    ----------
    image : PIL.Image | bytes | np.ndarray | str | pathlib.Path
    top_k : int

    Returns
    -------
    dict with keys:
        disease_group : str — top prediction
        confidence    : float in [0, 1]
        top_k         : list of {disease_group, confidence}
    """
    model, classes = _load()

    # Lazy-import TF preprocess function (avoid eager TF import at module load)
    from tensorflow.keras.applications.efficientnet import preprocess_input

    pil = _to_pil(image).resize((IMG_SIZE, IMG_SIZE))
    arr = np.asarray(pil, dtype=np.float32)
    arr = preprocess_input(arr)
    arr = np.expand_dims(arr, axis=0)

    proba = model.predict(arr, verbose=0)[0]
    order = np.argsort(proba)[::-1][:top_k]

    return {
        "disease_group": str(classes[order[0]]),
        "confidence":    float(proba[order[0]]),
        "top_k": [
            {"disease_group": str(classes[i]), "confidence": float(proba[i])}
            for i in order
        ],
    }
