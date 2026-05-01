"""
AgriSmart — API Groq Only
Place dans : irrigation_project/src/api.py
Lance avec : uvicorn src.api:app --reload --port 8000
"""

import os, sys, asyncio, warnings
import pandas as pd
import joblib

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel
from datetime import datetime
from dotenv import load_dotenv
from langchain_groq import ChatGroq

warnings.filterwarnings("ignore")
load_dotenv()

BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, BASE_DIR)

# ══════════════════════════════════════════════
# MODÈLE ML
# ══════════════════════════════════════════════
MODEL_PATHS = [
    os.path.join(BASE_DIR, "data", "models", "best_irrigation_model.pkl"),
    os.path.join(BASE_DIR, "models", "best_irrigation_model.pkl"),
]
model, scaler = None, None
for p in MODEL_PATHS:
    try:
        model  = joblib.load(p)
        scaler = joblib.load(p.replace("best_irrigation_model.pkl", "scaler.pkl"))
        print(f"✅ Modèle chargé : {p}"); break
    except Exception:
        continue
if model is None:
    print("⚠️  Modèle ML non trouvé — ML prob = 0.0")

TOP_FEATURES = [
    'humidity','ET0','radiation','soil_plant_ratio','dayofyear',
    'temp_mean_lag1','temperature_mean','precip_lag1','Kc_lag1',
    'month','Kc','crop_olives'
]

def get_ml_prediction(d: dict) -> float:
    if model is None or scaler is None: return 0.0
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
        return round(float(model.predict(scaler.transform(X))[0]), 3)
    except Exception as e:
        print(f"⚠️  ML error: {e}"); return 0.0

# ══════════════════════════════════════════════
# CONSENSUS
# ══════════════════════════════════════════════
def get_consensus(ml_prob, deficit, awc, precip_7d, humidity) -> dict:
    no_irr = (
        (deficit <= 5 and awc >= 0.45) or
        (precip_7d >= 20 and awc >= 0.35) or
        (ml_prob <= 0.25 and deficit <= 8)
    )
    if no_irr:
        return {"irrigate": False, "urgency": "none", "liters": ""}
    if deficit > 18 and awc < 0.25 and humidity < 60:
        return {"irrigate": True, "urgency": "critical",
                "liters": "3 la 4 satel lel shajra (30-40 litre)"}
    if deficit > 12 and awc < 0.35:
        return {"irrigate": True, "urgency": "moderate",
                "liters": "2 la 3 satel lel shajra (20-30 litre)"}
    if deficit > 6 and awc < 0.45:
        return {"irrigate": True, "urgency": "light",
                "liters": "1 la 2 satel lel shajra (10-20 litre)"}
    if ml_prob > 0.6:
        return {"irrigate": True, "urgency": "light",
                "liters": "satel w nos lel shajra (15 litre)"}
    return {"irrigate": False, "urgency": "none", "liters": ""}

# ══════════════════════════════════════════════
# DESCRIPTIONS TOUNSI
# ══════════════════════════════════════════════
def describe_weather(temp, humidity):
    if temp > 35 and humidity < 30: return "el jaw 7ar barsha w el hawa jaf — el shems tekteh"
    if temp > 30 and humidity < 40: return "el jaw 7ar w el hawa nashef — el shems 7arga"
    if temp > 25 and humidity < 55: return "el jaw fared w chams, chwaya 7ar"
    if temp < 15:                   return "el jaw bared, mich 7ar barsha"
    if humidity > 75:               return "el jaw réteb, fi shwiya berd fi el hawa"
    return f"el jaw m3addel, {temp:.0f} daraja"

def describe_rain(precip):
    if precip == 0:  return "am6ar: ma jach 7ata 9tar wahd — sama safi"
    if precip < 5:   return "am6ar: chwaya 9tar bas, mich kifaya lel ard"
    if precip < 15:  return "am6ar: chwaya am6ar ja, amma el ard tekhdem akther"
    if precip < 30:  return "am6ar: am6ar behi — el ard chrebet chwaya"
    return "am6ar: am6ar kathir — el ard mabloulha behi"

def describe_soil(awc):
    if awc < 0.15: return "el ard jafa jiddan — el trab yetfarrak w el shajra fi kh6ar"
    if awc < 0.25: return "el ard jafa barsha — el trab yetfarrak"
    if awc < 0.35: return "el ard chwaya jafa, el 9a3 yekhed maya"
    if awc < 0.50: return "el ard m3addla, mich jafa wala mabloulha"
    return "el ard fiha maya wafra — mabloulha behi"

# ══════════════════════════════════════════════
# PROMPT — ordre strict gravé dans le béton
# ══════════════════════════════════════════════
def build_prompt(d: dict, consensus: dict) -> str:
    if consensus["irrigate"]:
        first_word  = "ARROS"
        liters_txt  = consensus["liters"]
        urgency_txt = {
            "critical": "el ard fi kh6ar 3adhem — lazem tarros LYOM bla ta2khir",
            "moderate": "el ard 3atshana — lazem tarros",
            "light":    "el ard tekhdem maya — arros chwaya",
        }.get(consensus["urgency"], "arros")
        order = f"ARROS — {liters_txt}"
    else:
        first_word  = "MA TARROSCH"
        urgency_txt = "el ard fiha maya kifaya — ma3andekch lazem tarros"
        order = "MA TARROSCH — el maya kifaya lyom"

    return f"""Inti AgriSmart, expert fel fallaha tunisiya.
Haki Tounsi BASIT — bhal jar ma3ak fel 7ouma.

===== ORDRE ABSOLU =====
El 9arrar el 3ilmi el nha2i: {order}
AWWAL KELMA fi jawbek LAZEM tkoun: "{first_word}"
HARAM 3lik tbadel hada el 9arrar. HARAM.
========================

QAWA3ED SARI7A:
1. KELMA LULA = "{first_word}" — mchi ghirha
2. Behi il ya de la pluie: "{urgency_txt}"
3. MA TSTA3MILCH: déficit / ET0 / AWC / ML / mm / chiffres
4. 2 jumel BASS — mchi akther
5. Khattem bi: "Rabbi ywaffaq el 7arth!" wella "Rabbi ybarek!"

WD3IYA FEL 7A9I9A:
- Blad: {d.get('station','?')}
- El jaw: {describe_weather(d.get('temperature_mean',20), d.get('humidity',50))}
- {describe_rain(d.get('precip_7d',0))}
- El ard: {describe_soil(d.get('available_water_capacity',0.3))}

JAWBEK (KELMA LULA = "{first_word}" — LAZEM):"""

# ══════════════════════════════════════════════
# GROQ CLIENT
# ══════════════════════════════════════════════
groq_llm = ChatGroq(model="llama-3.3-70b-versatile", temperature=0.2, max_tokens=200)

async def call_groq(prompt: str) -> str:
    loop = asyncio.get_event_loop()
    try:
        resp = await loop.run_in_executor(None, lambda: groq_llm.invoke(prompt))
        return resp.content
    except Exception as e:
        return f"[Erreur Groq]: {e}"

# ══════════════════════════════════════════════
# FASTAPI
# ══════════════════════════════════════════════
app = FastAPI(title="AgriSmart API — Groq", version="3.0")
app.add_middleware(CORSMiddleware, allow_origins=["*"], allow_methods=["*"], allow_headers=["*"])

class IrrigationRequest(BaseModel):
    station: str
    temperature_mean: float
    precip_7d: float
    ET0_7d: float
    humidity: float
    available_water_capacity: float
    cum_water_deficit_7d: float
    Kc: float = 0.75
    radiation: float = 12.0
    dayofyear: int = 180
    soil_plant_ratio: float = 0.42
    temp_mean_lag1: float = 0.0
    precip_lag1: float = 0.0
    Kc_lag1: float = 0.75
    crop_olives: int = 1
    month: int = 6

@app.get("/health")
async def health():
    return {"status": "ok", "model_loaded": model is not None,
            "timestamp": datetime.now().isoformat()}

@app.post("/irrigate")
async def irrigate(data: IrrigationRequest):
    d = data.dict()
    ml_prob   = get_ml_prediction(d)
    deficit   = d.get("cum_water_deficit_7d", d["ET0_7d"] - d["precip_7d"])
    consensus = get_consensus(ml_prob, deficit,
                              d["available_water_capacity"],
                              d["precip_7d"], d["humidity"])
    prompt    = build_prompt(d, consensus)
    response  = await call_groq(prompt)

    tag = "✅ IRRIGUER" if consensus["irrigate"] else "🚫 PAS BESOIN"
    print(f"\n{'='*55}")
    print(f"  {d['station']} | ML:{ml_prob:.3f} | Déficit:{deficit:.1f}mm | AWC:{d['available_water_capacity']}")
    print(f"  Précip:{d['precip_7d']}mm | Hum:{d['humidity']}% | {tag} ({consensus['urgency']})")
    print(f"  → {response[:120]}")

    return {
        "status": "success",
        "station": d["station"],
        "timestamp": datetime.now().isoformat(),
        "ml": {
            "prob": round(ml_prob, 3),
            "deficit": round(deficit, 1),
            "awc": round(d["available_water_capacity"], 2),
            "precip": round(d["precip_7d"], 1),
            "consensus_irrigate": consensus["irrigate"],
            "consensus_urgency": consensus["urgency"],
            "consensus_liters": consensus["liters"],
        },
        "decision": response,
    }

if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8000, reload=True)