import os
import warnings
import joblib
import pandas as pd

warnings.filterwarnings("ignore")

SAVED_DIR = os.path.join(os.path.dirname(__file__), "..", "saved")

_model = None
_scaler = None

def _load():
    global _model, _scaler
    if _model is not None:
        return
    model_path  = os.path.join(SAVED_DIR, "best_irrigation_model.pkl")
    scaler_path = os.path.join(SAVED_DIR, "irrigation_scaler.pkl")
    try:
        _model  = joblib.load(model_path)
        _scaler = joblib.load(scaler_path)
        print(f"✓ Irrigation model loaded")
    except Exception as e:
        print(f"⚠ Irrigation model not found: {e}")

_load()

TOP_FEATURES = [
    'humidity', 'ET0', 'radiation', 'soil_plant_ratio', 'dayofyear',
    'temp_mean_lag1', 'temperature_mean', 'precip_lag1', 'Kc_lag1',
    'month', 'Kc', 'crop_olives'
]

def get_ml_prediction(d: dict) -> float:
    if _model is None or _scaler is None:
        return 0.0
    try:
        row = {
            'humidity':         d.get('humidity', 50.0),
            'ET0':              d.get('ET0_7d', 0.0),
            'radiation':        d.get('radiation', 12.0),
            'soil_plant_ratio': d.get('soil_plant_ratio', 0.42),
            'dayofyear':        d.get('dayofyear', 180),
            'temp_mean_lag1':   d.get('temp_mean_lag1', d.get('temperature_mean', 20.0)),
            'temperature_mean': d.get('temperature_mean', 20.0),
            'precip_lag1':      d.get('precip_lag1', 0.0),
            'Kc_lag1':          d.get('Kc_lag1', d.get('Kc', 0.75)),
            'month':            d.get('month', 6),
            'Kc':               d.get('Kc', 0.75),
            'crop_olives':      d.get('crop_olives', 1),
        }
        X = pd.DataFrame([row], columns=TOP_FEATURES)
        return round(float(_model.predict(_scaler.transform(X))[0]), 3)
    except Exception as e:
        print(f"⚠ Irrigation ML error: {e}")
        return 0.0

def get_consensus(ml_prob: float, deficit: float, awc: float,
                  precip_7d: float, humidity: float) -> dict:
    no_irr = (
        (deficit <= 5 and awc >= 0.45) or
        (precip_7d >= 20 and awc >= 0.35) or
        (ml_prob <= 0.25 and deficit <= 8)
    )
    if no_irr:
        return {"irrigate": False, "urgency": "none", "liters": ""}
    if deficit > 18 and awc < 0.25 and humidity < 60:
        return {"irrigate": True,  "urgency": "critical",
                "liters": "3 la 4 satel lel shajra (30-40 litre)"}
    if deficit > 12 and awc < 0.35:
        return {"irrigate": True,  "urgency": "moderate",
                "liters": "2 la 3 satel lel shajra (20-30 litre)"}
    if deficit > 6 and awc < 0.45:
        return {"irrigate": True,  "urgency": "light",
                "liters": "1 la 2 satel lel shajra (10-20 litre)"}
    if ml_prob > 0.6:
        return {"irrigate": True,  "urgency": "light",
                "liters": "satel w nos lel shajra (15 litre)"}
    return {"irrigate": False, "urgency": "none", "liters": ""}
