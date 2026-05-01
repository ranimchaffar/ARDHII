import pandas as pd
import os
from datetime import datetime

from config import CLEAN_DIR, MERGED_DIR, TARGET_COLUMN


# =========================================================
# FUSION DES DATASETS NETTOYÉS
# =========================================================
def load_clean_data():
    print("📂 Chargement des données clean...")

    soil_path = os.path.join(CLEAN_DIR, "soil_clean.csv")
    meteo_path = os.path.join(CLEAN_DIR, "meteo_clean.csv")
    crop_path = os.path.join(CLEAN_DIR, "crop_clean.csv")

    soil = pd.read_csv(soil_path)
    meteo = pd.read_csv(meteo_path)
    crop = pd.read_csv(crop_path)

    # Conversion des dates
    meteo["date"] = pd.to_datetime(meteo["date"], errors='coerce').dt.date
    crop["date"] = pd.to_datetime(crop["date"], errors='coerce').dt.date

    print(f"   • Soil  → {soil.shape[0]} stations")
    print(f"   • Météo → {meteo.shape[0]:,} lignes | {meteo['station'].nunique()} stations")
    print(f"   • Crop  → {crop.shape[0]:,} lignes")

    return soil, meteo, crop


def calculate_et0(df):
    """Calcul simplifié de ET0"""
    df = df.copy()
    df["temp_range"] = df["temperature_max"] - df["temperature_min"].fillna(df["temperature_mean"])

    df["ET0"] = 0.0023 * df.get("radiation", 0) * (df["temperature_mean"] + 17.8) * (df["temp_range"] ** 0.5)
    df["ET0"] = df["ET0"].clip(lower=0, upper=15)
    return df


def merge_datasets():
    print(f"\n🔄 Lancement de la fusion - {datetime.now().strftime('%H:%M:%S')}\n")

    soil, meteo, crop = load_clean_data()

    # Fusion Météo + Crop
    print("   🔗 Fusion Météo + Crop...")
    merged = pd.merge(
        meteo,
        crop[["date", "station", "crop_type", "Kc"]],
        on=["date", "station"],
        how="left"
    )

    # Ajout des données sol
    print("   🔗 Ajout des informations sol...")
    merged = pd.merge(
        merged,
        soil[["station", "soil_type", "field_capacity", "wilting_point", "available_water_capacity"]],
        on="station",
        how="left"
    )

    # Calcul ET0
    print("   ☀️ Calcul de l'ET0...")
    merged = calculate_et0(merged)

    # Création de la variable cible
    print("   🎯 Création de irrigation_need...")
    merged["water_deficit"] = merged["ET0"] * merged["Kc"].fillna(0.75) - merged["precipitation_mm"].fillna(0)

    merged[TARGET_COLUMN] = ((merged["water_deficit"] > 3.5) &
                             (merged["precipitation_mm"] < 5.0)).astype(int)

    # Colonnes finales
    final_columns = [
        "date", "station", "latitude", "longitude", "region", "gouvernorat",
        "temperature_mean", "precipitation_mm", "ET0", "humidity", "radiation",
        "soil_type", "Kc", TARGET_COLUMN, "crop_type",
        "field_capacity", "wilting_point", "available_water_capacity"
    ]

    final_df = merged[[col for col in final_columns if col in merged.columns]].copy()

    # Tri
    final_df = final_df.sort_values(by=["station", "date"]).reset_index(drop=True)

    # Sauvegarde
    output_path = os.path.join(MERGED_DIR, "merged_dataset.csv")
    final_df.to_csv(output_path, index=False)

    print(f"\n✅ Fusion terminée !")
    print(f"   → {final_df.shape[0]:,} lignes × {final_df.shape[1]} colonnes")
    print(f"   Fichier sauvegardé → {output_path}")
    print(f"   Taux de irrigation_need = 1 : {final_df[TARGET_COLUMN].mean():.2%}")

    return final_df


if __name__ == "__main__":
    merge_datasets()