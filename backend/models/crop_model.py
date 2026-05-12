"""
Crop recommendation model — matches the AgriSmart_Advanced.ipynb pipeline exactly.

Expected model files in backend/models/saved/:
    rf_final.pkl        — RandomForestClassifier (350 trees, max_depth=12)
    xgb_final.pkl       — XGBClassifier (350 estimators, max_depth=8)
    scaler_final.pkl    — StandardScaler (fitted on augmented data)
    encoder_final.pkl   — LabelEncoder (fitted on crop labels)

If the files are not present, a lightweight demo model is trained on startup
using the same architecture and augmentation strategy from the notebook.
"""

import numpy as np
import joblib
from pathlib import Path
from sklearn.ensemble import RandomForestClassifier
from sklearn.preprocessing import StandardScaler, LabelEncoder
from sklearn.model_selection import train_test_split
import xgboost as xgb

# ── Paths ──────────────────────────────────────────────────────────────────────
SAVED_DIR    = Path(__file__).parent / "saved"
RF_PATH      = SAVED_DIR / "rf_final.pkl"
XGB_PATH     = SAVED_DIR / "xgb_final.pkl"
SCALER_PATH  = SAVED_DIR / "scaler_final.pkl"
ENCODER_PATH = SAVED_DIR / "encoder_final.pkl"

FEATURE_NAMES = ["N", "P", "K", "temperature", "humidity", "ph", "rainfall"]

_CROP_PROFILES = {
    "rice":        [80,  40,  40,  23, 82, 6.4, 236],
    "maize":       [78,  48,  20,  22, 65, 6.3,  65],
    "chickpea":    [40,  67,  79,  18, 16, 7.3,  80],
    "kidneybeans": [20,  67,  20,  20, 21, 5.7, 105],
    "pigeonpeas":  [20,  67,  20,  27, 48, 5.8, 149],
    "mothbeans":   [21,  48,  20,  28, 53, 6.9,  51],
    "mungbean":    [20,  47,  20,  29, 86, 6.7,  50],
    "blackgram":   [40,  67,  19,  30, 65, 7.0,  68],
    "lentil":      [19,  67,  19,  24, 65, 6.9,  46],
    "pomegranate": [18,  18,  40,  22, 90, 6.4, 107],
    "banana":      [100, 82,  50,  27, 80, 6.0, 105],
    "mango":       [20,  27,  30,  31, 50, 5.8,  95],
}


def _strong_augment(X, y, n_aug=9, noise_level=0.12):
    rng = np.random.RandomState(42)
    X_aug, y_aug = [], []
    stds = np.std(X, axis=0)
    for i in range(len(X)):
        X_aug.append(X[i]); y_aug.append(y[i])
        for _ in range(n_aug):
            x_new = X[i].copy()
            x_new += rng.normal(0, noise_level * stds, X[i].shape)
            x_new *= rng.uniform(0.85, 1.15, X[i].shape)
            if rng.rand() < 0.4:
                idx1, idx2 = rng.choice([0, 1, 2, 6], 2, replace=False)
                x_new[[idx1, idx2]] = x_new[[idx2, idx1]]
            X_aug.append(np.clip(x_new, 0, None)); y_aug.append(y[i])
    return np.array(X_aug), np.array(y_aug)


def _build_demo_model():
    print("[ARDHI] Model files not found — building demo model...")
    crops = list(_CROP_PROFILES.keys())
    encoder = LabelEncoder()
    encoder.fit(crops)
    X_raw, y_raw = [], []
    rng = np.random.RandomState(0)
    for crop, profile in _CROP_PROFILES.items():
        for _ in range(120):
            noise = rng.normal(0, [5, 5, 5, 1.5, 5, 0.3, 15])
            X_raw.append(np.clip(np.array(profile, dtype=float) + noise, 0, None))
            y_raw.append(encoder.transform([crop])[0])
    X_raw = np.array(X_raw); y_raw = np.array(y_raw)
    X_aug, y_aug = _strong_augment(X_raw, y_raw)
    scaler = StandardScaler()
    X_scaled = scaler.fit_transform(X_aug)
    X_train, _, y_train, _ = train_test_split(
        X_scaled, y_aug, test_size=0.15, random_state=42, stratify=y_aug)
    rf = RandomForestClassifier(
        n_estimators=350, max_depth=12, min_samples_split=8,
        min_samples_leaf=3, random_state=42, n_jobs=-1)
    rf.fit(X_train, y_train)
    xgb_model = xgb.XGBClassifier(
        n_estimators=350, max_depth=8, learning_rate=0.08,
        subsample=0.9, colsample_bytree=0.8, random_state=42,
        n_jobs=-1, verbosity=0, eval_metric="mlogloss")
    xgb_model.fit(X_train, y_train)
    SAVED_DIR.mkdir(parents=True, exist_ok=True)
    joblib.dump(rf, RF_PATH); joblib.dump(xgb_model, XGB_PATH)
    joblib.dump(scaler, SCALER_PATH); joblib.dump(encoder, ENCODER_PATH)
    print("[ARDHI] Demo model saved.")
    return rf, xgb_model, scaler, encoder


_rf = _xgb = _scaler = _encoder = None


def _load():
    global _rf, _xgb, _scaler, _encoder
    if _rf is not None:
        return
    if all(p.exists() for p in [RF_PATH, XGB_PATH, SCALER_PATH, ENCODER_PATH]):
        print("[ARDHI] Loading saved models...")
        _rf      = joblib.load(RF_PATH)
        _xgb     = joblib.load(XGB_PATH)
        _scaler  = joblib.load(SCALER_PATH)
        _encoder = joblib.load(ENCODER_PATH)
        print(f"[ARDHI] Ready. Crops: {list(_encoder.classes_)}")
    else:
        _rf, _xgb, _scaler, _encoder = _build_demo_model()


def get_supported_crops() -> list:
    _load()
    return list(_encoder.classes_)


def predict_crop(zone_features: list) -> dict:
    """
    Input:  [N, P, K, temperature, humidity, ph, rainfall]
    Output: { crop, confidence, probabilities, rationale, top_factors }
    """
    _load()
    x = np.array(zone_features, dtype=float).reshape(1, -1)
    x_scaled  = _scaler.transform(x)
    rf_proba  = _rf.predict_proba(x_scaled)[0]
    xgb_proba = _xgb.predict_proba(x_scaled)[0]
    ensemble  = (rf_proba + xgb_proba) / 2

    top_idx    = int(np.argmax(ensemble))
    crop       = _encoder.inverse_transform([top_idx])[0]
    confidence = float(ensemble[top_idx])
    classes    = list(_encoder.classes_)
    prob_dict  = dict(sorted(
        {classes[i]: round(float(p), 4) for i, p in enumerate(ensemble)}.items(),
        key=lambda kv: -kv[1])[:5])

    return {
        "crop":          crop,
        "confidence":    round(confidence, 4),
        "probabilities": prob_dict,
        "rationale":     _build_rationale(crop, zone_features, confidence),
        "top_factors":   _top_factors(zone_features),
    }


def _top_factors(features: list) -> list:
    N, P, K, temp, humidity, ph, rainfall = features
    factors = []
    if rainfall > 150:
        factors.append(f"High rainfall ({rainfall:.0f} mm) — favours water-intensive crops")
    elif rainfall < 60:
        factors.append(f"Low rainfall ({rainfall:.0f} mm) — drought-tolerant crops preferred")
    else:
        factors.append(f"Moderate rainfall ({rainfall:.0f} mm)")
    if temp > 28:
        factors.append(f"High temperature ({temp:.1f}°C) — warm-season crop window")
    elif temp < 18:
        factors.append(f"Low temperature ({temp:.1f}°C) — cool-season crop window")
    else:
        factors.append(f"Optimal temperature ({temp:.1f}°C)")
    if humidity > 70:
        factors.append(f"High humidity ({humidity:.0f}%) — moisture-loving varieties suit this zone")
    else:
        factors.append(f"Moderate humidity ({humidity:.0f}%)")
    if ph < 6.0:
        factors.append(f"Acidic soil (pH {ph:.1f})")
    elif ph > 7.5:
        factors.append(f"Alkaline soil (pH {ph:.1f})")
    else:
        factors.append(f"Neutral pH ({ph:.1f}) — wide crop suitability")
    if K > 60:
        factors.append(f"High potassium ({K:.0f} kg/ha) — boosts fruit quality")
    if N > 80:
        factors.append(f"Nitrogen-rich soil ({N:.0f} kg/ha)")
    return factors[:3]


def _build_rationale(crop: str, features: list, confidence: float) -> str:
    N, P, K, temp, humidity, ph, rainfall = features
    pct = round(confidence * 100, 1)
    return (
        f"{crop.capitalize()} is recommended with {pct}% confidence. "
        f"Soil profile — N={N:.0f}, P={P:.0f}, K={K:.0f} kg/ha, pH={ph:.1f} — "
        f"combined with {temp:.1f}°C, {humidity:.0f}% humidity, and {rainfall:.0f} mm rainfall "
        f"closely matches optimal growing conditions for this crop."
    )
