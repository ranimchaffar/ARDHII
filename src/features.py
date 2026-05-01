"""
AGRICULTURE INTELLIGENTE - AgriSmart
Fichier Unique - Version Finale Corrigée (RMSE fixe)
"""

import os
import pandas as pd
import joblib
import matplotlib.pyplot as plt
from datetime import datetime

from sklearn.model_selection import train_test_split
from sklearn.ensemble import RandomForestRegressor, GradientBoostingRegressor
from sklearn.linear_model import Ridge
from xgboost import XGBRegressor
from lightgbm import LGBMRegressor
from sklearn.metrics import mean_absolute_error, mean_squared_error, r2_score
from sklearn.preprocessing import StandardScaler

# ====================== 1. CONFIGURATION ======================
from config import FEATURES_DIR, MODELS_DIR, TARGET_COLUMN

print("🚀 Démarrage du pipeline complet d'entraînement AgriSmart...\n")

REPORTS_DIR = "reports"
os.makedirs(MODELS_DIR, exist_ok=True)
os.makedirs(REPORTS_DIR, exist_ok=True)

# ====================== 2. CHARGEMENT DES DONNÉES ======================
print("📥 Chargement du dataset...")

data_path = os.path.join(FEATURES_DIR, "model_dataset.csv")

if not os.path.exists(data_path):
    raise FileNotFoundError(f"❌ Fichier non trouvé : {data_path}\nLance d'abord create_features() !")

df = pd.read_csv(data_path)
print(f"✅ Dataset chargé : {df.shape[0]:,} lignes × {df.shape[1]} colonnes")
print(f"Taux irrigation_need = 1 : {df[TARGET_COLUMN].mean():.2%}\n")

# ====================== 3. FEATURE SELECTION ======================
print("🔍 Analyse d'importance des features...")

feature_list = [
    'temperature_mean', 'precipitation_mm', 'ET0', 'humidity', 'radiation', 'Kc',
    'month', 'dayofyear', 'is_summer', 'precip_7d', 'ET0_7d', 'cum_water_deficit_7d',
    'humidity_7d_mean', 'temp_mean_3d', 'soil_plant_ratio', 'Kc_lag1', 'precip_lag1',
    'temp_mean_lag1', 'field_capacity', 'wilting_point', 'available_water_capacity',
    'soil_limoneux', 'soil_sableux', 'crop_cereales', 'crop_dattes', 'crop_legumes', 'crop_olives'
]

available_features = [col for col in feature_list if col in df.columns]
X = df[available_features]
y = df[TARGET_COLUMN]

rf = RandomForestRegressor(n_estimators=300, random_state=42, n_jobs=-1)
rf.fit(X, y)

importance_df = pd.DataFrame({
    'Feature': available_features,
    'Importance': rf.feature_importances_
}).sort_values('Importance', ascending=False)

print("🏆 Top 15 Features les plus importantes :")
print(importance_df.head(15))

# Graphique
importance_df.head(15).plot(kind='barh', x='Feature', figsize=(10,8), color='teal')
plt.title("Importance des Features")
plt.tight_layout()
plt.savefig(f"{REPORTS_DIR}/feature_importance.png")
plt.close()

TOP_FEATURES = importance_df.head(12)['Feature'].tolist()
print(f"\n✅ Top 12 features sélectionnées.\n")

# ====================== 4. PRÉPARATION DES DONNÉES ======================
X = df[TOP_FEATURES]
y = df[TARGET_COLUMN]

X_train, X_test, y_train, y_test = train_test_split(X, y, test_size=0.20, random_state=42)

scaler = StandardScaler()
X_train_scaled = scaler.fit_transform(X_train)
X_test_scaled = scaler.transform(X_test)

joblib.dump(scaler, os.path.join(MODELS_DIR, "scaler.pkl"))
print("✅ Scaler sauvegardé.\n")

# ====================== 5. ENTRAÎNEMENT ======================
print("🤖 Entraînement des modèles...\n")

models = {
    "XGBoost": XGBRegressor(n_estimators=600, learning_rate=0.05, max_depth=7, random_state=42, n_jobs=-1),
    "RandomForest": RandomForestRegressor(n_estimators=500, max_depth=8, random_state=42, n_jobs=-1),
    "LightGBM": LGBMRegressor(n_estimators=600, learning_rate=0.05, max_depth=7, random_state=42, verbose=-1),
    "GradientBoosting": GradientBoostingRegressor(n_estimators=500, learning_rate=0.05, max_depth=6, random_state=42),
    "Ridge": Ridge(alpha=1.0)
}

results = []
best_mae = float('inf')
best_name = None
best_model = None

for name, model in models.items():
    print(f"🔄 Entraînement de {name}...")

    if name == "Ridge":
        model.fit(X_train_scaled, y_train)
        pred = model.predict(X_test_scaled)
    else:
        model.fit(X_train, y_train)
        pred = model.predict(X_test)

    # === MÉTRIQUES (version corrigée) ===
    mae = mean_absolute_error(y_test, pred)
    rmse = mean_squared_error(y_test, pred, squared=False)
    r2 = r2_score(y_test, pred)

    results.append({
        "Modèle": name,
        "MAE": round(mae, 3),
        "RMSE": round(rmse, 3),
        "R2": round(r2, 4)
    })

    joblib.dump(model, os.path.join(MODELS_DIR, f"irrigation_model_{name.lower()}.pkl"))

    if mae < best_mae:
        best_mae = mae
        best_name = name
        best_model = model

# ====================== 6. RAPPORT FINAL ======================
print("\n" + "="*80)
print("📊 RAPPORT DE COMPARAISON DES MODÈLES")
print("="*80)

report_df = pd.DataFrame(results).sort_values("MAE")
print(report_df.to_string(index=False))

report_path = f"{REPORTS_DIR}/model_comparison_{datetime.now().strftime('%Y%m%d_%H%M')}.csv"
report_df.to_csv(report_path, index=False)

print(f"\n✅ Rapport sauvegardé → {report_path}")
print(f"\n🏆 MEILLEUR MODÈLE : {best_name} (MAE = {best_mae:.3f} mm)")

joblib.dump(best_model, os.path.join(MODELS_DIR, "best_irrigation_model.pkl"))
print("✅ Meilleur modèle sauvegardé !")

print("\n🎉 Pipeline terminé avec succès !")