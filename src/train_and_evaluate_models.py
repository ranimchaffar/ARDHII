"""
AGRICULTURE INTELLIGENTE - AgriSmart
Version Anti-Overfitting + Régularisation + Meilleure Évaluation
"""

import os
import pandas as pd
import joblib
import matplotlib.pyplot as plt
from datetime import datetime

from sklearn.model_selection import train_test_split, cross_val_score
from sklearn.ensemble import RandomForestRegressor, GradientBoostingRegressor
from sklearn.linear_model import Ridge
from xgboost import XGBRegressor
from lightgbm import LGBMRegressor
from sklearn.metrics import mean_absolute_error, mean_squared_error, r2_score
from sklearn.preprocessing import StandardScaler

# ====================== 1. CONFIGURATION ======================
print("🚀 Démarrage du pipeline ANTI-OVERFITTING...\n")

FEATURES_DIR = "data/features"
MODELS_DIR = "models"
REPORTS_DIR = "reports"
TARGET_COLUMN = "irrigation_need"

os.makedirs(MODELS_DIR, exist_ok=True)
os.makedirs(REPORTS_DIR, exist_ok=True)

# ====================== 2. CHARGEMENT ======================
data_path = os.path.join(FEATURES_DIR, "model_dataset.csv")
if not os.path.exists(data_path):
    data_path = "data/final/model_dataset.csv"

df = pd.read_csv(data_path)
print(f"✅ Dataset chargé : {df.shape[0]:,} lignes")
print(f"Taux irrigation_need = 1 : {df[TARGET_COLUMN].mean():.2%}\n")

# ====================== 3. FEATURES (sans data leakage) ======================
feature_list = [
    'temperature_mean', 'ET0', 'humidity', 'radiation', 'Kc',
    'month', 'dayofyear', 'is_summer',
    'soil_plant_ratio', 'Kc_lag1', 'precip_lag1', 'temp_mean_lag1',
    'field_capacity', 'wilting_point', 'available_water_capacity',
    'soil_limoneux', 'soil_sableux', 'crop_cereales', 'crop_dattes',
    'crop_legumes', 'crop_olives'
]

available_features = [col for col in feature_list if col in df.columns]
X = df[available_features]
y = df[TARGET_COLUMN]

print(f"Features utilisées : {len(available_features)}\n")

# Feature Importance
rf = RandomForestRegressor(n_estimators=200, random_state=42, n_jobs=-1)
rf.fit(X, y)

importance_df = pd.DataFrame({
    'Feature': available_features,
    'Importance': rf.feature_importances_
}).sort_values('Importance', ascending=False)

print("🏆 Top 12 Features :")
print(importance_df.head(12))

importance_df.head(12).plot(kind='barh', x='Feature', figsize=(10,8), color='teal')
plt.title("Feature Importance (Anti-Leakage)")
plt.tight_layout()
plt.savefig(f"{REPORTS_DIR}/feature_importance.png")
plt.close()

TOP_FEATURES = importance_df.head(12)['Feature'].tolist()

# ====================== 4. PRÉPARATION ======================
X = df[TOP_FEATURES]
y = df[TARGET_COLUMN]

X_train, X_test, y_train, y_test = train_test_split(X, y, test_size=0.20, random_state=42)

scaler = StandardScaler()
X_train_scaled = scaler.fit_transform(X_train)
X_test_scaled = scaler.transform(X_test)

joblib.dump(scaler, os.path.join(MODELS_DIR, "scaler.pkl"))
print("✅ Scaler sauvegardé.\n")

# ====================== 5. MODÈLES AVEC ANTI-OVERFITTING ======================
print("🤖 Entraînement des modèles avec régularisation...\n")

models = {
    "XGBoost": XGBRegressor(
        n_estimators=400,
        learning_rate=0.03,
        max_depth=5,
        min_child_weight=3,
        subsample=0.8,
        colsample_bytree=0.8,
        random_state=42,
        n_jobs=-1
    ),
    "RandomForest": RandomForestRegressor(
        n_estimators=400,
        max_depth=6,
        min_samples_leaf=4,
        min_samples_split=10,
        max_features=0.7,
        random_state=42,
        n_jobs=-1
    ),
    "LightGBM": LGBMRegressor(
        n_estimators=400,
        learning_rate=0.03,
        max_depth=5,
        num_leaves=31,
        min_child_samples=20,
        subsample=0.8,
        colsample_bytree=0.8,
        random_state=42,
        verbose=-1
    ),
    "GradientBoosting": GradientBoostingRegressor(
        n_estimators=400,
        learning_rate=0.03,
        max_depth=5,
        min_samples_leaf=4,
        subsample=0.8,
        random_state=42
    ),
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

    mae = mean_absolute_error(y_test, pred)
    rmse = mean_squared_error(y_test, pred) ** 0.5
    r2 = r2_score(y_test, pred)

    # Cross-validation score (plus fiable)
    cv_score = cross_val_score(model, X_train, y_train, cv=5, scoring='neg_mean_absolute_error')
    cv_mae = -cv_score.mean()

    results.append({
        "Modèle": name,
        "MAE_Test": round(mae, 4),
        "RMSE": round(rmse, 4),
        "R2": round(r2, 4),
        "CV_MAE": round(cv_mae, 4)
    })

    joblib.dump(model, os.path.join(MODELS_DIR, f"irrigation_model_{name.lower()}.pkl"))

    if mae < best_mae:
        best_mae = mae
        best_name = name
        best_model = model

# ====================== 6. RAPPORT FINAL ======================
print("\n" + "="*85)
print("📊 RAPPORT FINAL ANTI-OVERFITTING")
print("="*85)

report_df = pd.DataFrame(results).sort_values("MAE_Test")
print(report_df.to_string(index=False))

report_path = f"{REPORTS_DIR}/model_comparison_anti_overfit_{datetime.now().strftime('%Y%m%d_%H%M')}.csv"
report_df.to_csv(report_path, index=False)

print(f"\n✅ Rapport sauvegardé → {report_path}")
print(f"\n🏆 MEILLEUR MODÈLE : {best_name} (MAE = {best_mae:.4f})")

joblib.dump(best_model, os.path.join(MODELS_DIR, "best_irrigation_model.pkl"))
print("✅ Meilleur modèle sauvegardé !")

print("\n🎉 Entraînement terminé avec anti-overfitting.")