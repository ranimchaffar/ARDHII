import pandas as pd
import requests
import os
import time
from datetime import datetime
from concurrent.futures import ThreadPoolExecutor, as_completed

from config import RAW_DIR

# =========================================================
# ⚙️ CONFIGURATION
# =========================================================
START_DATE = "2023-01-01"
END_DATE = "2026-02-20"
MAX_WORKERS = 8

STATIONS = [
    # Nord-Ouest
    {"name": "Ain_Drahem", "lat": 36.7749, "lon": 8.6831, "gouvernorat": "Jendouba", "region": "Nord-Ouest"},
    {"name": "Tabarka", "lat": 36.9139, "lon": 8.7472, "gouvernorat": "Jendouba", "region": "Nord-Ouest"},
    {"name": "Jendouba", "lat": 36.5012, "lon": 8.7757, "gouvernorat": "Jendouba", "region": "Nord-Ouest"},
    {"name": "Beja", "lat": 36.7260, "lon": 9.1817, "gouvernorat": "Béja", "region": "Nord-Ouest"},
    {"name": "Nefza", "lat": 36.9760, "lon": 9.0827, "gouvernorat": "Béja", "region": "Nord-Ouest"},
    {"name": "Siliana", "lat": 36.0849, "lon": 9.3706, "gouvernorat": "Siliana", "region": "Nord-Ouest"},
    {"name": "Le_Kef", "lat": 36.1820, "lon": 8.7145, "gouvernorat": "Le Kef", "region": "Nord-Ouest"},
    {"name": "Bousalem", "lat": 36.6357, "lon": 8.9753, "gouvernorat": "Jendouba", "region": "Nord-Ouest"},

    # Nord-Est
    {"name": "Tunis", "lat": 36.8065, "lon": 10.1815, "gouvernorat": "Tunis", "region": "Nord-Est"},
    {"name": "Bizerte", "lat": 37.2744, "lon": 9.8739, "gouvernorat": "Bizerte", "region": "Nord-Est"},
    {"name": "Sejenane", "lat": 37.0597, "lon": 9.2461, "gouvernorat": "Bizerte", "region": "Nord-Est"},
    {"name": "Nabeul", "lat": 36.4561, "lon": 10.7376, "gouvernorat": "Nabeul", "region": "Nord-Est"},
    {"name": "Haouaria", "lat": 37.0359, "lon": 11.0128, "gouvernorat": "Nabeul", "region": "Nord-Est"},
    {"name": "Zaghouan", "lat": 36.4027, "lon": 10.1429, "gouvernorat": "Zaghouan", "region": "Nord-Est"},
    {"name": "Manouba", "lat": 36.8095, "lon": 10.0934, "gouvernorat": "Manouba", "region": "Nord-Est"},
    {"name": "Ariana", "lat": 36.8625, "lon": 10.1956, "gouvernorat": "Ariana", "region": "Nord-Est"},

    # Centre & Sud (extrait pour brièveté - garde ta liste complète)
    {"name": "Sousse", "lat": 35.8254, "lon": 10.6360, "gouvernorat": "Sousse", "region": "Centre-Est"},
    {"name": "Monastir", "lat": 35.7643, "lon": 10.8113, "gouvernorat": "Monastir", "region": "Centre-Est"},
    {"name": "Mahdia", "lat": 35.5047, "lon": 11.0622, "gouvernorat": "Mahdia", "region": "Centre-Est"},
    {"name": "Sfax", "lat": 34.7406, "lon": 10.7603, "gouvernorat": "Sfax", "region": "Centre-Est"},
    {"name": "Kairouan", "lat": 35.6781, "lon": 10.0963, "gouvernorat": "Kairouan", "region": "Centre"},
    {"name": "Kasserine", "lat": 35.1676, "lon": 8.8365, "gouvernorat": "Kasserine", "region": "Centre-Ouest"},
    {"name": "Sidi_Bouzid", "lat": 35.0382, "lon": 9.4844, "gouvernorat": "Sidi Bouzid", "region": "Centre"},

    {"name": "Gabes", "lat": 33.8815, "lon": 10.0982, "gouvernorat": "Gabès", "region": "Sud-Est"},
    {"name": "Medenine", "lat": 33.3549, "lon": 10.5055, "gouvernorat": "Médenine", "region": "Sud-Est"},
    {"name": "Tataouine", "lat": 32.9211, "lon": 10.4510, "gouvernorat": "Tataouine", "region": "Sud-Est"},
    {"name": "Gafsa", "lat": 34.4250, "lon": 8.7842, "gouvernorat": "Gafsa", "region": "Sud-Ouest"},
    # ... (ajoute le reste de ta liste STATIONS ici)
]


# =========================================================
# 🌱 SOIL - SoilGrids (version robuste avec fallback)
# =========================================================
def get_soil_fallback(station):
    """Valeurs moyennes réalistes selon la région en Tunisie (lorsque l'API est en panne)"""
    region = station.get("region", "").lower()

    if "nord-ouest" in region or "nord-est" in region or "centre-nord" in region:
        # Zones semi-humides du Nord
        return {
            "clay_pct": 28.5, "sand_pct": 34.0, "silt_pct": 37.5,
            "organic_carbon": 1.75, "bulk_density": 1.38
        }
    elif "centre" in region or "centre-est" in region or "centre-ouest" in region:
        # Zones intermédiaires
        return {
            "clay_pct": 24.0, "sand_pct": 42.0, "silt_pct": 34.0,
            "organic_carbon": 1.25, "bulk_density": 1.42
        }
    else:
        # Sud et zones arides
        return {
            "clay_pct": 17.0, "sand_pct": 58.0, "silt_pct": 25.0,
            "organic_carbon": 0.65, "bulk_density": 1.52
        }


def fetch_soil_station(station, retries=3):
    url = "https://rest.isric.org/soilgrids/v2.0/properties/query"
    params = {
        "lat": station["lat"],
        "lon": station["lon"],
        "property": ["clay", "sand", "silt", "soc", "bdod"],
        "depth": ["0-5cm"],
        "value": ["mean"]
    }

    for attempt in range(retries):
        try:
            response = requests.get(url, params=params, timeout=30)
            response.raise_for_status()
            data = response.json()

            layers = data.get("properties", {}).get("layers", [])

            def get_mean(prop_name):
                for layer in layers:
                    if layer.get("name") == prop_name:
                        depths = layer.get("depths", [])
                        if depths:
                            return depths[0].get("values", {}).get("mean")
                return None

            clay = get_mean("clay")
            sand = get_mean("sand")
            silt = get_mean("silt")
            soc = get_mean("soc")
            bdod = get_mean("bdod")

            # Si on a les données essentielles
            if clay is not None and sand is not None:
                fc = 0.003 * clay + 0.001 * (silt or 0) + 0.158 * (soc or 0) + 0.1
                wp = 0.002 * clay + 0.001 * (silt or 0) + 0.05

                return {
                    "station": station["name"],
                    "lat": station["lat"],
                    "lon": station["lon"],
                    "region": station["region"],
                    "gouvernorat": station["gouvernorat"],
                    "clay_pct": round(clay, 2),
                    "sand_pct": round(sand, 2),
                    "silt_pct": round(silt, 2) if silt is not None else None,
                    "organic_carbon": round(soc, 3) if soc is not None else None,
                    "bulk_density": round(bdod, 3) if bdod is not None else None,
                    "field_capacity": round(fc, 4),
                    "wilting_point": round(wp, 4),
                    "available_water_capacity": round(fc - wp, 4),
                    "soil_type": "argileux" if clay > 30 else "sableux" if sand > 50 else "limoneux",
                    "soil_salinity": round((soc or 0) * 0.1, 3)
                }

        except Exception as e:
            print(f"⚠️ Soil retry {attempt + 1}/{retries} → {station['name']} | {type(e).__name__}")
            time.sleep(2 ** attempt)

    # === FALLBACK si l'API échoue (cas actuel : API suspendue) ===
    print(f"⚠️ Utilisation du fallback sol pour {station['name']}")
    fb = get_soil_fallback(station)
    fc = 0.003 * fb["clay_pct"] + 0.001 * fb["silt_pct"] + 0.158 * fb["organic_carbon"] + 0.1
    wp = 0.002 * fb["clay_pct"] + 0.001 * fb["silt_pct"] + 0.05

    return {
        "station": station["name"],
        "lat": station["lat"],
        "lon": station["lon"],
        "region": station["region"],
        "gouvernorat": station["gouvernorat"],
        "clay_pct": fb["clay_pct"],
        "sand_pct": fb["sand_pct"],
        "silt_pct": fb["silt_pct"],
        "organic_carbon": fb["organic_carbon"],
        "bulk_density": fb["bulk_density"],
        "field_capacity": round(fc, 4),
        "wilting_point": round(wp, 4),
        "available_water_capacity": round(fc - wp, 4),
        "soil_type": "argileux" if fb["clay_pct"] > 30 else "sableux" if fb["sand_pct"] > 50 else "limoneux",
        "soil_salinity": round(fb["organic_carbon"] * 0.1, 3)
    }


def collect_soil():
    print("🌱 Collecte SoilGrids en cours (API actuellement suspendue → fallback activé)...")

    results = []
    with ThreadPoolExecutor(max_workers=MAX_WORKERS) as executor:
        futures = {executor.submit(fetch_soil_station, s): s for s in STATIONS}
        for future in as_completed(futures):
            row = future.result()
            if row:
                results.append(row)

    df_soil = pd.DataFrame(results)

    # Sauvegarde
    os.makedirs(RAW_DIR, exist_ok=True)
    path = os.path.join(RAW_DIR, "soil_raw.csv")
    df_soil.to_csv(path, index=False)

    # Statistiques
    success_api = (df_soil['soil_type'] != "unknown").sum() if 'soil_type' in df_soil.columns else 0
    print(f"✅ Soil collecté : {len(df_soil)}/{len(STATIONS)} stations → {path}")
    print(
        "   ℹ️  L'API SoilGrids est temporairement suspendue par ISRIC. Mode fallback utilisé (valeurs régionales réalistes).")

    return df_soil


# =========================================================
# 🌤 METEO - Open-Meteo Historical (version robuste avec retry)
# =========================================================
def fetch_meteo_station(station, max_retries=3):
    url = "https://archive-api.open-meteo.com/v1/archive"
    params = {
        "latitude": station["lat"],
        "longitude": station["lon"],
        "start_date": START_DATE,
        "end_date": END_DATE,
        "daily": "temperature_2m_max,temperature_2m_min,temperature_2m_mean,precipitation_sum,wind_speed_10m_max,shortwave_radiation_sum",
        "hourly": "relative_humidity_2m",
        "timezone": "Africa/Tunis"
    }

    for attempt in range(max_retries):
        try:
            response = requests.get(url, params=params, timeout=45)
            response.raise_for_status()  # Lève une exception si statut != 200
            data = response.json()

            # === DAILY ===
            daily = data.get("daily", {})
            df_daily = pd.DataFrame({
                "date": daily.get("time"),
                "temp_max": daily.get("temperature_2m_max"),
                "temp_min": daily.get("temperature_2m_min"),
                "temp_mean": daily.get("temperature_2m_mean"),
                "rain_mm": daily.get("precipitation_sum"),
                "wind_speed": daily.get("wind_speed_10m_max"),
                "radiation": daily.get("shortwave_radiation_sum")
            })

            # === HOURLY → moyenne journalière humidité ===
            hourly = data.get("hourly", {})
            if "time" in hourly and "relative_humidity_2m" in hourly:
                df_hourly = pd.DataFrame({
                    "time": hourly["time"],
                    "humidity": hourly["relative_humidity_2m"]
                })
                df_hourly["date"] = pd.to_datetime(df_hourly["time"]).dt.date
                humidity_daily = df_hourly.groupby("date")["humidity"].mean().reset_index()
            else:
                humidity_daily = pd.DataFrame({"date": df_daily["date"], "humidity": None})

            df_daily["date"] = pd.to_datetime(df_daily["date"]).dt.date
            df = df_daily.merge(humidity_daily, on="date", how="left")

            # Ajout des infos station
            df["station"] = station["name"]
            df["lat"] = station["lat"]
            df["lon"] = station["lon"]
            df["region"] = station["region"]
            df["gouvernorat"] = station["gouvernorat"]

            return df

        except Exception as e:
            print(f"⚠️ Météo retry {attempt + 1}/{max_retries} → {station['name']} | {type(e).__name__}")
            time.sleep(2 ** attempt * 1.5)  # backoff : 1.5s → 3s → 6s

    print(f"❌ Météo FAILED après {max_retries} tentatives → {station['name']}")
    return None


def collect_meteo_parallel():
    print("☀️ Collecte Météo Open-Meteo en parallèle (avec retry)...")

    results = []
    with ThreadPoolExecutor(max_workers=4) as executor:  # Réduit à 4 pour éviter le rate limit
        futures = [executor.submit(fetch_meteo_station, s) for s in STATIONS]
        for future in as_completed(futures):
            df = future.result()
            if df is not None and not df.empty:
                results.append(df)
            time.sleep(0.3)  # Petit délai entre les stations pour soulager l'API

    if not results:
        print("❌ Aucune donnée météo collectée")
        return pd.DataFrame()

    final_df = pd.concat(results, ignore_index=True)

    os.makedirs(RAW_DIR, exist_ok=True)
    path = os.path.join(RAW_DIR, "meteo_raw_full.csv")
    final_df.to_csv(path, index=False)

    stations_ok = final_df['station'].nunique()
    print(f"✅ Météo collectée : {final_df.shape} lignes | {stations_ok}/{len(STATIONS)} stations → {path}")
    if stations_ok < len(STATIONS):
        print("   ⚠️ Certaines stations ont échoué (rate limit probable). Relance le script plus tard si besoin.")

    return final_df
# =========================================================
# 🌾 CROP (placeholder)
# =========================================================
def collect_crop():
    print("🌾 Collecte données culturales (placeholder)...")
    dates = pd.date_range(START_DATE, END_DATE)
    data = []

    for s in STATIONS:
        for d in dates:
            month = d.month
            if s["region"] in ["Nord-Ouest", "Nord-Est"]:
                crop = "cereales" if month <= 5 or month >= 11 else "legumes"
                kc = 0.45 if month in [11, 12] else 1.20 if 3 <= month <= 5 else 0.35
            elif "Sud" in s["region"]:
                crop = "olives" if month in [1, 2, 3, 10, 11, 12] else "dattes"
                kc = 0.70
            else:
                crop = "cereales"
                kc = 0.85

            data.append({
                "date": d.date(),
                "station": s["name"],
                "crop_type": crop,
                "Kc": round(kc, 2),
                "region": s["region"],
                "gouvernorat": s["gouvernorat"]
            })

    df = pd.DataFrame(data)
    os.makedirs(RAW_DIR, exist_ok=True)
    path = os.path.join(RAW_DIR, "crop_raw.csv")
    df.to_csv(path, index=False)
    print(f"✅ Crop collecté : {df.shape} → {path}")
    return df


# =========================================================
# 🚀 MAIN
# =========================================================
def main():
    print(f"🚀 Lancement collecte - {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}\n")
    soil = collect_soil()
    meteo = collect_meteo_parallel()
    crop = collect_crop()

    print("\n🎉 Collecte terminée !")
    print(f"   • soil_raw.csv     → {soil.shape}")
    print(f"   • meteo_raw_full.csv → {meteo.shape}")
    print(f"   • crop_raw.csv     → {crop.shape}")


if __name__ == "__main__":
    main()