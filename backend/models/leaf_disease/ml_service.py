"""
Leaf Disease Detection — inference service.

Three-stage pipeline (mirrors the colleague's original code):
    1. MobileNetV2  → classify disease (15 classes)
    2. Grad-CAM     → localise the infected area
    3. U-Net        → segment infected pixels + compute %

All heavy imports are lazy so the server boots fast.
"""
from __future__ import annotations
import io
import threading
from pathlib import Path
from typing import Optional

import numpy as np
from PIL import Image

from core.registry import resolve_path

IMG_SIZE = 128

CLASS_NAMES = [
    'Pepper__bell___Bacterial_spot',
    'Pepper__bell___healthy',
    'Potato___Early_blight',
    'Potato___Late_blight',
    'Potato___healthy',
    'Tomato_Bacterial_spot',
    'Tomato_Early_blight',
    'Tomato_Late_blight',
    'Tomato_Leaf_Mold',
    'Tomato_Septoria_leaf_spot',
    'Tomato_Spider_mites_Two_spotted_spider_mite',
    'Tomato__Target_Spot',
    'Tomato__Tomato_YellowLeaf__Curl_Virus',
    'Tomato__Tomato_mosaic_virus',
    'Tomato_healthy',
]

# Friendly display names (snake_case → readable)
DISPLAY_NAMES = {c: c.replace('_', ' ').replace('  ', ' ') for c in CLASS_NAMES}

_MODEL_CACHE = None
_UNET_CACHE  = None
_LOAD_LOCK   = threading.Lock()


def is_available() -> bool:
    return (resolve_path("leaf_mobilenet") is not None and
            resolve_path("leaf_unet") is not None)


def _load():
    global _MODEL_CACHE, _UNET_CACHE
    if _MODEL_CACHE is not None:
        return _MODEL_CACHE, _UNET_CACHE
    with _LOAD_LOCK:
        if _MODEL_CACHE is not None:
            return _MODEL_CACHE, _UNET_CACHE
        import keras
        import warnings
        warnings.filterwarnings('ignore')

        mob_path  = resolve_path("leaf_mobilenet")
        unet_path = resolve_path("leaf_unet")

        _MODEL_CACHE = keras.models.load_model(str(mob_path))
        # Auto-detect layer names for Grad-CAM
        layer_names = [l.name for l in _MODEL_CACHE.layers]
        print(f"[leaf] Model layers: {layer_names[:8]}")
        _UNET_CACHE  = keras.models.load_model(str(unet_path), compile=False)
        return _MODEL_CACHE, _UNET_CACHE


def _to_array(image) -> np.ndarray:
    """Convert any image input to a uint8 HxWx3 numpy array."""
    if isinstance(image, bytes):
        image = Image.open(io.BytesIO(image)).convert('RGB')
    elif isinstance(image, np.ndarray):
        image = Image.fromarray(image).convert('RGB')
    elif isinstance(image, Image.Image):
        image = image.convert('RGB')
    return np.array(image)


def _make_gradcam(img_input, model):
    import tensorflow as tf
    import keras

    # Find pooling layer name dynamically
    pool_layer = None
    for l in model.layers:
        if 'global_average_pooling' in l.name:
            pool_layer = l.name
            break

    try:
        # Original architecture: MobileNetV2 wrapped in a sub-model
        base_model = model.get_layer('mobilenetv2_1.00_128')
        grad_model = keras.Model(
            inputs=base_model.input,
            outputs=[base_model.get_layer('Conv1').output, base_model.output]
        )
        with tf.GradientTape() as tape:
            conv_outputs, features = grad_model(img_input)
            x = model.get_layer(pool_layer)(features)
            # Find remaining layer names dynamically
            bn_layer = next(l.name for l in model.layers if 'batch_normalization' in l.name)
            dense_layers = [l.name for l in model.layers if l.name.startswith('dense')]
            dropout_layers = [l.name for l in model.layers if 'dropout' in l.name]
            x = model.get_layer(bn_layer)(x)
            x = model.get_layer(dense_layers[0])(x)
            x = model.get_layer(dropout_layers[0])(x)
            x = model.get_layer(dense_layers[1])(x)
            x = model.get_layer(dropout_layers[1])(x)
            predictions = model.get_layer(dense_layers[2])(x)
            pred_index = tf.argmax(predictions[0])
            class_channel = predictions[:, pred_index]
        grads = tape.gradient(class_channel, conv_outputs)
    except ValueError:
        # Rebuilt architecture: Conv1 is directly on model
        grad_model = keras.Model(
            inputs=model.input,
            outputs=[model.get_layer('Conv1').output,
                     model.get_layer(pool_layer).input]
        )
        with tf.GradientTape() as tape:
            conv_outputs, features = grad_model(img_input)
            predictions = model(img_input, training=False)
            pred_index = tf.argmax(predictions[0])
            class_channel = predictions[:, pred_index]
        grads = tape.gradient(class_channel, conv_outputs)

    pooled = tf.reduce_mean(grads, axis=(0, 1, 2))
    heatmap = conv_outputs[0] @ pooled[..., tf.newaxis]
    heatmap = tf.squeeze(heatmap)
    heatmap = tf.maximum(heatmap, 0)
    heatmap = heatmap / (tf.math.reduce_max(heatmap) + 1e-8)
    heatmap = heatmap.numpy()
    if heatmap.ndim == 0:
        heatmap = np.ones((4, 4)) * float(heatmap)
    elif heatmap.ndim == 1:
        n = int(len(heatmap) ** 0.5)
        heatmap = heatmap[:n*n].reshape(n, n)
    return heatmap


def _get_leaf_mask(img_uint8: np.ndarray) -> np.ndarray:
    import cv2
    hsv = cv2.cvtColor(img_uint8, cv2.COLOR_RGB2HSV)
    mask_green = cv2.inRange(hsv, np.array([30, 20, 30]),  np.array([90, 255, 255]))
    mask_sick  = cv2.inRange(hsv, np.array([0,  25, 30]),  np.array([40, 255, 230]))
    leaf_mask  = cv2.bitwise_or(mask_green, mask_sick)
    k_large = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (15, 15))
    k_small = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (5, 5))
    leaf_mask = cv2.morphologyEx(leaf_mask, cv2.MORPH_CLOSE, k_large, iterations=3)
    leaf_mask = cv2.morphologyEx(leaf_mask, cv2.MORPH_OPEN,  k_small, iterations=2)
    contours, _ = cv2.findContours(leaf_mask, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
    if contours:
        largest  = max(contours, key=cv2.contourArea)
        leaf_only = np.zeros_like(leaf_mask)
        cv2.drawContours(leaf_only, [largest], -1, 255, thickness=cv2.FILLED)
        leaf_only = cv2.dilate(leaf_only, k_small, iterations=2)
        return leaf_only
    return leaf_mask


def _unet_segment(img_array, heatmap_r, unet_model):
    import cv2
    img_uint8 = np.uint8(img_array * 255)
    leaf_mask = _get_leaf_mask(img_uint8)
    unet_conf = 0.0
    mask_unet = None

    if unet_model is not None:
        try:
            heatmap_exp = np.expand_dims(heatmap_r, axis=-1)
            unet_input  = np.concatenate([img_array, heatmap_exp], axis=-1)
            unet_input  = np.expand_dims(unet_input, axis=0).astype(np.float32)
            mask_pred   = unet_model.predict(unet_input, verbose=0)[0, :, :, 0]
            unet_conf   = float(mask_pred.max())
            threshold   = 0.5
            mask_unet   = (mask_pred > threshold).astype(np.uint8) * 255
            mask_unet   = cv2.bitwise_and(mask_unet, leaf_mask)
        except Exception as e:
            print(f"[leaf] U-Net error: {e}")

    hsv = cv2.cvtColor(img_uint8, cv2.COLOR_RGB2HSV)
    mask_yellow = cv2.inRange(hsv, np.array([15, 50,  80]), np.array([35, 255, 255]))
    mask_brown  = cv2.inRange(hsv, np.array([5,  40,  30]), np.array([20, 200, 160]))
    mask_orange = cv2.inRange(hsv, np.array([5,  80,  80]), np.array([18, 255, 220]))
    mask_dark   = cv2.inRange(hsv, np.array([0,  0,   0]),  np.array([180, 60,  80]))
    mask_hsv = cv2.bitwise_or(mask_yellow, mask_brown)
    mask_hsv = cv2.bitwise_or(mask_hsv,    mask_orange)
    mask_hsv = cv2.bitwise_or(mask_hsv,    mask_dark)
    mask_hsv = cv2.bitwise_and(mask_hsv,   leaf_mask)

    if mask_unet is not None and mask_unet.sum() > 500:
        if unet_conf > 0.6:
            mask_final = cv2.addWeighted(mask_unet, 0.75, mask_hsv, 0.25, 0)
        else:
            mask_final = cv2.bitwise_or(mask_unet, mask_hsv)
    else:
        mask_final = mask_hsv

    k_small = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (3, 3))
    k_med   = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (5, 5))
    mask_final = cv2.morphologyEx(mask_final, cv2.MORPH_CLOSE, k_med,   iterations=2)
    mask_final = cv2.morphologyEx(mask_final, cv2.MORPH_OPEN,  k_small, iterations=1)
    contours, _ = cv2.findContours(mask_final, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
    contours_valid = [c for c in contours if cv2.contourArea(c) > 50]

    img_contours = img_uint8.copy()
    cv2.drawContours(img_contours, contours_valid, -1, (0, 255, 0), 2)

    leaf_pixels = float(leaf_mask.sum() / 255)
    if leaf_pixels > 0:
        infected = float(mask_final.sum() / 255)
        infection_pct = min((infected / leaf_pixels) * 100, 100.0)
    else:
        infection_pct = float(mask_final.sum() / 255) / float(IMG_SIZE * IMG_SIZE) * 100

    return img_contours, mask_final.astype(np.float32) / 255.0, infection_pct, unet_conf


def predict(image) -> dict:
    """
    Full 3-stage pipeline.

    Returns dict with:
        disease         : str — raw class name
        disease_display : str — readable name
        confidence      : float in [0,1]
        infection_pct   : float — percentage of leaf infected
        unet_confidence : float
        result_jpeg     : bytes — 4-panel result image as JPEG
        gradcam_jpeg    : bytes — overlay image as JPEG
    """
    import cv2
    import tensorflow as tf
    import matplotlib
    matplotlib.use('Agg')
    import matplotlib.pyplot as plt
    import matplotlib.patches as mpatches

    model, unet_model = _load()

    img_uint8 = _to_array(image)
    img_resized = cv2.resize(img_uint8, (IMG_SIZE, IMG_SIZE))
    img_array   = img_resized.astype(np.float32) / 255.0
    img_input   = np.expand_dims(img_array, axis=0)

    # Stage 1: classify
    preds       = model.predict(img_input, verbose=0)
    pred_idx    = int(tf.argmax(preds[0]))
    confidence  = float(tf.reduce_max(tf.nn.softmax(preds[0])))
    disease     = CLASS_NAMES[pred_idx]

    # Stage 2: Grad-CAM
    heatmap   = _make_gradcam(img_input, model)
    heatmap_r = cv2.resize(heatmap.astype(np.float32), (IMG_SIZE, IMG_SIZE))
    hm_uint8  = np.uint8(255 * heatmap_r)
    hm_color  = cv2.applyColorMap(hm_uint8, cv2.COLORMAP_JET)
    hm_color  = cv2.cvtColor(hm_color, cv2.COLOR_BGR2RGB)
    gradcam_arr = np.uint8(img_array * 255 * 0.55 + hm_color * 0.45)

    # Stage 3: segment
    img_contours, mask_pred, infection_pct, unet_conf = _unet_segment(
        img_array, heatmap_r, unet_model
    )

    # Build 4-panel figure
    fig, axes = plt.subplots(1, 4, figsize=(20, 5))
    fig.patch.set_facecolor('#f5f0e8')
    axes[0].imshow(img_array);     axes[0].set_title('1 — Original',         fontweight='bold'); axes[0].axis('off')
    axes[1].imshow(gradcam_arr);   axes[1].set_title('2 — Grad-CAM');         axes[1].axis('off')
    axes[2].imshow(mask_pred, cmap='Reds'); axes[2].set_title('3 — U-Net mask'); axes[2].axis('off')
    axes[3].imshow(img_contours);  axes[3].set_title('4 — Result');           axes[3].axis('off')
    patches = [
        mpatches.Patch(color='green',  label='Infected contour'),
        mpatches.Patch(color='red',    label='Highly infected'),
        mpatches.Patch(color='yellow', label='Moderately infected'),
    ]
    axes[3].legend(handles=patches, loc='lower right', fontsize=7)
    plt.suptitle(
        f'{disease}  |  Confidence: {confidence*100:.1f}%  |  Infected: {infection_pct:.1f}%',
        fontsize=11, fontweight='bold', color='darkred'
    )
    plt.tight_layout()

    buf = io.BytesIO()
    fig.savefig(buf, format='jpeg', dpi=90, bbox_inches='tight')
    buf.seek(0)
    result_jpeg = buf.read()
    plt.close(fig)

    # Grad-CAM JPEG alone
    buf2 = io.BytesIO()
    Image.fromarray(gradcam_arr).save(buf2, format='JPEG', quality=85)
    gradcam_jpeg = buf2.getvalue()

    return {
        'disease':         disease,
        'disease_display': DISPLAY_NAMES[disease],
        'confidence':      confidence,
        'infection_pct':   infection_pct,
        'unet_confidence': unet_conf,
        'result_jpeg':     result_jpeg,
        'gradcam_jpeg':    gradcam_jpeg,
    }
