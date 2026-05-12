"""
Grad-CAM heatmap generation for the EfficientNet image classifier.

Given an input image, returns a JPEG (bytes) showing the original image
with a red-tinted heatmap overlaid where the model focused.

This module imports TF lazily — the regular image_service path doesn't
incur the cost.
"""
from __future__ import annotations
import io
import threading
from typing import Union

import numpy as np
from PIL import Image

from core.config import IMG_SIZE
from models.livestock import dl_service


_LAST_CONV_LAYER = "top_conv"   # EfficientNetB0's final conv block


def is_available() -> bool:
    """Heatmap is available iff the underlying DL model is."""
    return dl_service.is_available()


def _to_pil(image: Union[bytes, "Image.Image", np.ndarray]) -> Image.Image:
    if isinstance(image, Image.Image):
        return image.convert("RGB")
    if isinstance(image, bytes):
        return Image.open(io.BytesIO(image)).convert("RGB")
    if isinstance(image, np.ndarray):
        return Image.fromarray(image).convert("RGB")
    raise TypeError(f"Unsupported image type: {type(image).__name__}")


def generate(image, alpha: float = 0.45) -> tuple[bytes, dict]:
    """
    Generate a heatmap-overlay JPEG and return (jpeg_bytes, prediction_info).

    `prediction_info` mirrors `dl_service.predict()` output so the caller
    has everything in one call.
    """
    # Force-load the DL model (this also loads tensorflow)
    model, classes = dl_service._load()

    import tensorflow as tf
    from tensorflow.keras.applications.efficientnet import preprocess_input
    import matplotlib.cm as cm

    # ── Prepare input ──
    pil = _to_pil(image).resize((IMG_SIZE, IMG_SIZE))
    img_arr = np.asarray(pil, dtype=np.float32)
    img_pre = preprocess_input(img_arr.copy())
    img_tensor = tf.expand_dims(img_pre, 0)

    # ── Build a sub-model that returns (last_conv_output, predictions) ──
    last_conv_layer = model.get_layer(_LAST_CONV_LAYER)
    grad_model = tf.keras.models.Model(
        inputs=model.inputs,
        outputs=[last_conv_layer.output, model.output],
    )

    # ── Compute gradients ──
    with tf.GradientTape() as tape:
        conv_out, preds = grad_model(img_tensor)
        pred_class = tf.argmax(preds[0])
        class_channel = preds[:, pred_class]

    grads = tape.gradient(class_channel, conv_out)
    pooled = tf.reduce_mean(grads, axis=(0, 1, 2))
    conv_out = conv_out[0]
    heatmap = conv_out @ pooled[..., tf.newaxis]
    heatmap = tf.squeeze(heatmap)
    heatmap = tf.maximum(heatmap, 0) / (tf.math.reduce_max(heatmap) + 1e-8)
    heatmap = heatmap.numpy()

    # ── Resize and colorize the heatmap ──
    heatmap_img = Image.fromarray(np.uint8(heatmap * 255)).resize((IMG_SIZE, IMG_SIZE))
    heatmap_arr = np.asarray(heatmap_img, dtype=np.float32) / 255.0
    heatmap_colored = cm.jet(heatmap_arr)[:, :, :3]   # drop alpha

    # ── Overlay onto original ──
    base = img_arr / 255.0
    superimposed = heatmap_colored * alpha + base * (1.0 - alpha)
    superimposed = np.clip(superimposed * 255, 0, 255).astype(np.uint8)

    # ── Encode JPEG ──
    out_pil = Image.fromarray(superimposed)
    buf = io.BytesIO()
    out_pil.save(buf, format="JPEG", quality=88)
    jpeg_bytes = buf.getvalue()

    # ── Build prediction info ──
    proba = preds[0].numpy()
    order = np.argsort(proba)[::-1][:3]
    info = {
        "disease_group": str(classes[order[0]]),
        "confidence": float(proba[order[0]]),
        "top_k": [
            {"disease_group": str(classes[i]), "confidence": float(proba[i])}
            for i in order
        ],
    }
    return jpeg_bytes, info
