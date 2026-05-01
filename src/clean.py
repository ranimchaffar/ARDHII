import pandas as pd
import os
from datetime import datetime

from config import RAW_DIR, CLEAN_DIR

os.makedirs(CLEAN_DIR, exist_ok=True)


# =========================================================
# 1. CLEAN SOIL
# =========================================================
def clean_soil():
    print("🧼 Nettoyage Soil...")
    input_path = os.path.join(RAW_DIR, "soil_raw.csv")

    if not os.path.exists(input_path):
        print(f"❌ Fichier soil_raw.csv non trouvé dans {RAW_DIR}")
        return None

    df = pd.read_csv(input_path)

    # Uniformisation des noms
    df = df.rename(columns={
        "lat": "latitude",
        "lon": "longitude"
    })

    # Conversion numérique
    numeric_cols = ["latitude", "longitude", "clay_pct", "sand_pct", "silt_pct",
                    "organic_carbon", "bulk_density", "field_capacity",
                    "wilting_point", "available_water_capacity", "soil_salinity"]

    for col in numeric_cols:
        if col in df.columns:
            df[col] = pd.to_numeric(df[col], errors='coerce')

    # Remplissage des valeurs manquantes (fallback déjà fait, mais on sécurise)
    df["soil_type"] = df["soil_type"].fillna("limoneux")

    # Suppression doublons station
    df = df.drop_duplicates(subset=["station"], keep="first")

    # Filtre cohérence physique
    df = df[df["available_water_capacity"] > 0.05]  # minimum réaliste
    df = df[df["clay_pct"] + df["sand_pct"] + df["silt_pct"] <= 105]  # tolérance

    # Réorganisation colonnes
    cols_order = [
        "station", "latitude", "longitude", "region", "gouvernorat",
        "soil_type", "clay_pct", "sand_pct", "silt_pct", "organic_carbon",
        "bulk_density", "field_capacity", "wilting_point",
        "available_water_capacity", "soil_salinity"
    ]
    df = df[[c for c in cols_order if c in df.columns]]

    output_path = os.path.join(CLEAN_DIR, "soil_clean.csv")
    df.to_csv(output_path, index=False)

    print(f"✅ Soil nettoyé → {df.shape[0]} stations | {output_path}")
    return df


# =========================================================
# 2. CLEAN METEO (plus robuste)
# =========================================================
def clean_meteo():
    print("🧼 Nettoyage Météo...")
    input_path = os.path.join(RAW_DIR, "meteo_raw_full.csv")

    if not os.path.exists(input_path):
        print(f"❌ Fichier meteo_raw_full.csv non trouvé")
        return None

    df = pd.read_csv(input_path, parse_dates=['date'], low_memory=False)

    # Uniformisation noms
    rename_map = {
        "lat": "latitude",
        "lon": "longitude",
        "temp_max": "temperature_max",
        "temp_min": "temperature_min",
        "temp_mean": "temperature_mean",
        "rain_mm": "precipitation_mm",
        "wind_speed": "wind_speed_max"
    }
    df = df.rename(columns=rename_map)

    # Date
    df["date"] = pd.to_datetime(df["date"], errors='coerce').dt.date

    # Conversion numérique
    num_cols = ["temperature_max", "temperature_min", "temperature_mean",
                "precipitation_mm", "humidity", "wind_speed_max", "radiation"]

    for col in num_cols:
        if col in df.columns:
            df[col] = pd.to_numeric(df[col], errors='coerce')

    # === Traitement NaN ===
    # 1. Interpolation linéaire par station (si peu de trous)
    for col in num_cols:
        if col in df.columns:
            df[col] = df.groupby("station")[col].transform(lambda x: x.interpolate(limit=7))

    # 2. Remplissage restant par moyenne mensuelle par station
    for col in num_cols:
        if col in df.columns:
            df[col] = df.groupby(["station", df["date"].map(lambda d: (d.year, d.month))])[col] \
                .transform(lambda x: x.fillna(x.mean()))

    # Suppression doublons (date + station)
    df = df.drop_duplicates(subset=["date", "station"])

    # === Nettoyage outliers / valeurs absurdes ===
    df = df[(df["temperature_max"] < 55) & (df["temperature_min"] > -25)]
    df = df[df["precipitation_mm"] >= 0]
    df = df[df["humidity"].between(5, 105)]  # tolérance
    df = df[df["wind_speed_max"] >= 0]

    # Réorganisation
    cols_order = [
        "date", "station", "latitude", "longitude", "region", "gouvernorat",
        "temperature_max", "temperature_min", "temperature_mean",
        "precipitation_mm", "humidity", "wind_speed_max", "radiation"
    ]
    df = df[[c for c in cols_order if c in df.columns]]

    df = df.sort_values(by=["station", "date"]).reset_index(drop=True)

    output_path = os.path.join(CLEAN_DIR, "meteo_clean.csv")
    df.to_csv(output_path, index=False)

    stations_ok = df["station"].nunique()
    print(f"✅ Météo nettoyée → {df.shape[0]:,} lignes | {stations_ok} stations → {output_path}")
    return df


# =========================================================
# 3. CLEAN CROP
# =========================================================
def clean_crop():
    print("🧼 Nettoyage Crop...")
    input_path = os.path.join(RAW_DIR, "crop_raw.csv")

    if not os.path.exists(input_path):
        print(f"❌ Fichier crop_raw.csv non trouvé")
        return None

    df = pd.read_csv(input_path)

    df["date"] = pd.to_datetime(df["date"], errors='coerce').dt.date

    # Kc en numérique
    df["Kc"] = pd.to_numeric(df["Kc"], errors='coerce')

    # Remplissage Kc par station (si trous)
    df["Kc"] = df.groupby("station")["Kc"].transform(lambda x: x.fillna(x.mean()))

    # Suppression doublons
    df = df.drop_duplicates(subset=["date", "station"])

    # Colonnes finales
    cols_order = ["date", "station", "crop_type", "Kc", "region", "gouvernorat"]
    df = df[[c for c in cols_order if c in df.columns]]

    df = df.sort_values(by=["station", "date"]).reset_index(drop=True)

    output_path = os.path.join(CLEAN_DIR, "crop_clean.csv")
    df.to_csv(output_path, index=False)

    print(f"✅ Crop nettoyé → {df.shape[0]:,} lignes → {output_path}")
    return df


# =========================================================
# MAIN
# =========================================================
def main():
    print(f"🧼 === DÉBUT NETTOYAGE DES DONNÉES === {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}\n")

    soil = clean_soil()
    meteo = clean_meteo()
    crop = clean_crop()

    print("\n🎉 Nettoyage terminé !")
    print(f"   Dossier clean → {CLEAN_DIR}")
    print("   Fichiers créés : soil_clean.csv | meteo_clean.csv | crop_clean.csv")


if __name__ == "__main__":
    main()