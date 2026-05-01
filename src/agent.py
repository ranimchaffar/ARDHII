"""
AGRICULTURE INTELLIGENTE - AgriSmart
Agent IA Final - Version Corrigée
"""

import os
import sys
import pandas as pd
import joblib
import warnings
from datetime import datetime
from dotenv import load_dotenv

warnings.filterwarnings("ignore")

sys.path.append(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

# ====================== IMPORT DL (SAFE) ======================
def predict_irrigation_dl(data):
    """Fallback DL prediction - returns 0.0 if model unavailable."""
    return 0.0

try:
    from src.dl_model import predict_irrigation_dl as _dl_func
    _dl_func.__wrapped__ if hasattr(_dl_func, '__wrapped__') else None
    predict_irrigation_dl = _dl_func
    print("✅ Fonction DL chargée")
except Exception as e:
    print(f"⚠️ DL non disponible : {e}")
    print("   → Fallback DL activé (retourne 0.0)")

from langchain_groq import ChatGroq
from langchain_core.tools import tool

load_dotenv()

# ====================== CHARGEMENT MODÈLE ML ======================
print("🤖 Chargement du meilleur modèle...")

model_paths = [
    "data/models/best_irrigation_model.pkl",
    "models/best_irrigation_model.pkl"
]

model = None
scaler = None

for path in model_paths:
    try:
        model = joblib.load(path)
        scaler_path = path.replace("best_irrigation_model.pkl", "scaler.pkl")
        scaler = joblib.load(scaler_path)
        print(f"✅ Modèle chargé depuis : {path}")
        print(f"✅ Scaler chargé depuis : {scaler_path}\n")
        break
    except Exception:
        continue

if model is None or scaler is None:
    print("❌ Impossible de charger le modèle ou le scaler")
else:
    print("✅ Modèle et scaler prêts\n")

# ====================== FEATURES ======================
TOP_FEATURES = [
    'humidity', 'ET0', 'radiation', 'soil_plant_ratio', 'dayofyear',
    'temp_mean_lag1', 'temperature_mean', 'precip_lag1', 'Kc_lag1',
    'month', 'Kc', 'crop_olives'
]

# ====================== ML PREDICTION ======================
def get_ml_prediction(station_data: dict) -> float:
    """Prédiction ML classique."""
    if model is None or scaler is None:
        return 0.0
    try:
        features = [station_data.get(col, 0.0) for col in TOP_FEATURES]
        X_df = pd.DataFrame([features], columns=TOP_FEATURES)
        X_scaled = scaler.transform(X_df)
        pred = float(model.predict(X_scaled)[0])
        return round(pred, 3)
    except Exception as e:
        print(f"⚠️ Erreur ML: {e}")
        return 0.0

# ====================== TOOLS ======================
@tool
def calculate_water_balance(precip_7d: float, ET0_7d: float, awc: float, humidity: float) -> str:
    """Calcule le bilan hydrique sur 7 jours et recommande une irrigation.

    Args:
        precip_7d: Précipitations cumulées sur 7 jours (mm)
        ET0_7d: Evapotranspiration cumulée sur 7 jours (mm)
        awc: Available Water Capacity (0 à 1)
        humidity: Humidité relative (%)
    Returns:
        str: Recommandation d'irrigation
    """
    deficit = ET0_7d - precip_7d

    if deficit > 18 and awc < 0.30 and humidity < 65:
        return "CRITIQUE"
    elif deficit > 12 and awc < 0.35:
        return "MODERE"
    elif deficit > 8 and awc < 0.40:
        return "LEGER"
    return "BEHI"


# ====================== CONSENSUS SIGNAL ======================
def _get_consensus(ml_prob: float, deficit: float, awc: float, precip_7d: float, humidity: float) -> dict:
    """
    Fusionne ML + bilan hydrique en un seul signal clair.
    Retourne : { "irrigate": bool, "urgency": "none"|"light"|"moderate"|"critical", "liters": str }
    """
    # Conditions qui INTERDISENT l'irrigation
    no_irrigate = (
        (deficit <= 5 and awc >= 0.45) or
        (precip_7d >= 20 and awc >= 0.35) or
        (ml_prob <= 0.25 and deficit <= 8)
    )

    if no_irrigate:
        return {"irrigate": False, "urgency": "none", "liters": ""}

    # Conditions d'irrigation avec niveaux
    if deficit > 18 and awc < 0.25 and humidity < 60:
        return {"irrigate": True, "urgency": "critical", "liters": "3 la 4 satel lel shajra (30-40 litre)"}
    elif deficit > 12 and awc < 0.35:
        return {"irrigate": True, "urgency": "moderate", "liters": "2 la 3 satel lel shajra (20-30 litre)"}
    elif deficit > 6 and awc < 0.45:
        return {"irrigate": True, "urgency": "light", "liters": "1 la 2 satel lel shajra (10-20 litre)"}
    elif ml_prob > 0.6:
        return {"irrigate": True, "urgency": "light", "liters": "satel w nos lel shajra (15 litre)"}
    else:
        return {"irrigate": False, "urgency": "none", "liters": ""}


# ====================== TRADUCTEURS TOUNSI NATUREL ======================
def _describe_weather(temp: float, humidity: float) -> str:
    """Traduit temp+humidité en image concrète."""
    if temp > 30 and humidity < 40:
        return "el jaw 7ar w el hawa nashef — el shems 7arga"
    elif temp > 25 and humidity < 55:
        return "el jaw fared w chams, chwaya 7ar"
    elif temp < 15:
        return "el jaw bared, mich 7ar barsha"
    elif humidity > 75:
        return "el jaw réteb, fi shwiya berd fi el hawa"
    else:
        return f"el jaw m3addel, {temp:.0f} daraja"


def _describe_rain(precip_7d: float) -> str:
    """Traduit les précipitations en image naturelle."""
    if precip_7d < 2:
        return "am6ar: ma jach 7ata shi — iyyem behi bla 9tar"
    elif precip_7d < 8:
        return "am6ar: chwaya 9tar bas, mich kifaya"
    elif precip_7d < 20:
        return "am6ar: chwaya am6ar ja, amma el ard tekhdem akther"
    else:
        return "am6ar: am6ar behi — el ard chrebet"


def _describe_soil(awc: float) -> str:
    """Traduit AWC en état du sol."""
    if awc < 0.20:
        return "el ard jafa barsha — el trab yetfarrak"
    elif awc < 0.30:
        return "el ard chwaya jafa, el 9a3 yekhed maya"
    elif awc < 0.45:
        return "el ard m3addla, mich jafa wala mabloulha"
    else:
        return "el ard fiha maya — mabloulha behi"


# ====================== LLM ======================
llm = ChatGroq(
    model="llama-3.3-70b-versatile",
    temperature=0.4,
    max_tokens=400
)


# ====================== AGENT ======================
def run_autonomous_agent(station_data: dict):
    print(f"🚀 Lancement AgriSmart Agent - {datetime.now().strftime('%H:%M:%S')}\n")

    # --- ML prediction ---
    ml_prob = get_ml_prediction(station_data)

    # --- DL prediction (safe) ---
    try:
        dl_pred = predict_irrigation_dl(station_data)
        if not isinstance(dl_pred, (int, float)):
            dl_pred = 0.0
    except Exception as e:
        print(f"⚠️ DL prediction failed at runtime: {e}")
        dl_pred = 0.0

    # --- Extraire les valeurs clés ---
    precip   = station_data.get('precip_7d', 0.0)
    ET0_7d   = station_data.get('ET0_7d', 0.0)
    awc      = station_data.get('available_water_capacity', 0.3)
    humidity = station_data.get('humidity', 50.0)
    temp     = station_data.get('temperature_mean', 20.0)
    station  = station_data.get('station', 'Inconnue')

    # Calcul du déficit (supporte les deux clés possibles)
    deficit = station_data.get(
        'cum_water_deficit_7d',
        ET0_7d - precip
    )

    # --- Bilan hydrique brut (pour logs) ---
    water_advice = calculate_water_balance.func(
        precip_7d=precip,
        ET0_7d=ET0_7d,
        awc=awc,
        humidity=humidity
    )

    # --- ✅ Signal consensus unifié ---
    consensus = _get_consensus(ml_prob, deficit, awc, precip, humidity)

    # --- ✅ Descriptions naturelles en Tounsi ---
    weather_desc = _describe_weather(temp, humidity)
    rain_desc    = _describe_rain(precip)
    soil_desc    = _describe_soil(awc)

    # --- Ordre explicite pour le LLM ---
    if consensus["irrigate"]:
        decision_order = f"IRRIGUER — {consensus['liters']}"
        tone = "clair et légèrement urgent selon le niveau"
    else:
        decision_order = "NE PAS IRRIGUER — l'eau est suffisante aujourd'hui"
        tone = "rassurant et positif, dis-lui que tout va bien"

    # --- Log de debug ---
    print(f"📊 ML prob     : {ml_prob:.3f}")
    print(f"📊 DL pred     : {dl_pred:.3f}")
    print(f"📊 Déficit     : {deficit:.1f} mm")
    print(f"📊 AWC         : {awc:.2f}")
    print(f"📊 Précip 7j   : {precip:.1f} mm")
    print(f"📊 Bilan brut  : {water_advice}")
    print(f"📊 Consensus   : {'✅ IRRIGUER' if consensus['irrigate'] else '🚫 NE PAS IRRIGUER'} ({consensus['urgency']})")
    print()

    prompt = f"""Inti AgriSmart, khabir fel fallaha tunisiya.
Tkellim Tounsi BASIT w WDEH — bhal ma tkellim jar ma3ak.

ORDRE STRICT: El 9arrar el 3ilmi howa: {decision_order}
Tu DOIS respecter cet ordre dans ta réponse. Ne l'ignore JAMAIS.

QAWA3ED (mouhimma barsha):
- KELMA LULA fi jawbek lazem tkoun: "Arros" wella "Ma tarrosch" — 7asb el 9arrar el 3ilmi.
- MA TSTA3MILCH ABADAN: "déficit", "ET0", "AWC", "ML", "mm", chiffres techniques.
- JUMLETEN W NOS BASS — mchi khitba 6wila, mchi ro7ba.
- El lah6a: {tone}.
- Khattem bi kelma warmante (dua wella mche3).

EXEMPLE SAHIH lamma lazem yarros:
"Arros sidi — el ard 3atshana w el shems 7arget el maya mte3ha 7 iyyem. Roh 3ala 3 satel lel shajra lyom. Rabbi ywaffaq el 7arth!"

EXEMPLE SAHIH lamma ma lazemch yarros:
"Ma tarrosch lyom sidi — el ard fiha baraka mel am6ar w el jaw m3addel. Stanna 3 iyyem okhrin. Rabbi ybarek!"

WD3IYA mtel ma hiya fel 7a9i9a:
- Blad: {station}
- El jaw: {weather_desc}
- {rain_desc}
- El ard: {soil_desc}

Jawbek TOUNSI BASIT (jumleten w nos BASS — ma3andekch 7a9 tkellim bi 7ata kelma teknika):"""

    try:
        response = llm.invoke(prompt)
        final_decision = response.content
    except Exception as e:
        final_decision = f"Erreur LLM : {e}"

    print("=" * 90)
    print("✅ DÉCISION FINALE DE L'AGENT (Tounsi)")
    print("=" * 90)
    print(final_decision)
    print("=" * 90)

    return final_decision


# ====================== TEST ======================
if __name__ == "__main__":
    print("\n" + "="*40 + " TEST 1 : IRRIGUER " + "="*40)
    test_irrigate = {
        "station": "Ain_Drahem",
        "temperature_mean": 28.5,
        "humidity": 38,
        "precip_7d": 1.2,
        "ET0_7d": 32.0,
        "available_water_capacity": 0.18,
        "cum_water_deficit_7d": 25.0,
        "dayofyear": 185,
        "soil_plant_ratio": 0.42,
        "temp_mean_lag1": 27.8,
        "precip_lag1": 0.0,
        "Kc_lag1": 0.75,
        "Kc": 0.75,
        "radiation": 18.5,
        "crop_olives": 1,
        "month": 7
    }
    run_autonomous_agent(test_irrigate)

    print("\n" + "="*40 + " TEST 2 : NE PAS IRRIGUER " + "="*40)
    test_no_irrigate = {
        "station": "Bizerte",
        "temperature_mean": 16.0,
        "humidity": 82,
        "precip_7d": 28.5,
        "ET0_7d": 10.0,
        "available_water_capacity": 0.68,
        "cum_water_deficit_7d": 0.0,
        "dayofyear": 45,
        "soil_plant_ratio": 0.55,
        "temp_mean_lag1": 15.5,
        "precip_lag1": 12.0,
        "Kc_lag1": 0.60,
        "Kc": 0.60,
        "radiation": 6.0,
        "crop_olives": 1,
        "month": 2
    }
    run_autonomous_agent(test_no_irrigate)