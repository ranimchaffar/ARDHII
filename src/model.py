import pandas as pd
import numpy as np
import os
from datetime import datetime
import joblib
from sklearn.model_selection import TimeSeriesSplit
from sklearn.metrics import classification_report, confusion_matrix, roc_auc_score, f1_score
from sklearn.preprocessing import StandardScaler
import xgboost as xgb
import warnings

warnings.filterwarnings('ignore')

from config import FEATURES_DIR, MODELS_DIR, TARGET_COLUMN, DATE_COLUMN, STATION_COLUMN

os.makedirs(MODELS_DIR, exist_ok=True)


def train_model():
    print(f"🚀 Entraînement du modèle - {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}\n")

    # Chargement du dataset propre
    input_path = os.path.join(FEATURES_DIR, "model_dataset.csv")
    df = pd.read_csv(input_path, parse_dates=[DATE_COLUMN])
    print(f" Dataset chargé : {df.shape[0]:,} lignes × {df.shape[1]} colonnes")

    # Tri chronologique (très important pour séries temporelles)
    df = df.sort_values(by=[STATION_COLUMN, DATE_COLUMN]).reset_index(drop=True)

    # Features et target
    feature_cols = [col for col in df.columns if col not in
                    [DATE_COLUMN, STATION_COLUMN, TARGET_COLUMN, 'region', 'gouvernorat']]

    X = df[feature_cols]
    y = df[TARGET_COLUMN]

    print(f" Nombre de features : {len(feature_cols)}")
    print(f" Taux de irrigation_need = 1 : {y.mean():.2%}")

    # Standardisation (important pour les modèles neuronaux plus tard)
    scaler = StandardScaler()
    X_scaled = scaler.fit_transform(X)
    X_scaled = pd.DataFrame(X_scaled, columns=feature_cols)

    # Sauvegarde du scaler
    joblib.dump(scaler, os.path.join(MODELS_DIR, "scaler.pkl"))

    # Cross-validation temporelle (respecte l'ordre temporel)
    tscv = TimeSeriesSplit(n_splits=5)

    f1_scores = []
    auc_scores = []

    print("\n🔄 Cross-validation temporelle en cours...")

    for fold, (train_idx, val_idx) in enumerate(tscv.split(X_scaled)):
        X_train, X_val = X_scaled.iloc[train_idx], X_scaled.iloc[val_idx]
        y_train, y_val = y.iloc[train_idx], y.iloc[val_idx]

        # Modèle XGBoost (baseline solide et rapide)
        model = xgb.XGBClassifier(
            n_estimators=300,
            learning_rate=0.05,
            max_depth=6,
            subsample=0.8,
            colsample_bytree=0.8,
            random_state=42,
            eval_metric='auc'
        )

        model.fit(X_train, y_train)

        # Prédictions
        y_pred = model.predict(X_val)
        y_pred_proba = model.predict_proba(X_val)[:, 1]

        # Métriques
        f1 = f1_score(y_val, y_pred)
        auc = roc_auc_score(y_val, y_pred_proba)

        f1_scores.append(f1)
        auc_scores.append(auc)

        print(f" Fold {fold + 1} | F1-score: {f1:.4f} | AUC: {auc:.4f}")

    print(f"\n✅ Cross-validation terminée !")
    print(f" Moyenne F1-score : {np.mean(f1_scores):.4f} (± {np.std(f1_scores):.4f})")
    print(f" Moyenne AUC       : {np.mean(auc_scores):.4f} (± {np.std(auc_scores):.4f})")

    # Entraînement final sur tout le dataset
    print("\n🔥 Entraînement du modèle final sur toutes les données...")
    final_model = xgb.XGBClassifier(
        n_estimators=400,
        learning_rate=0.05,
        max_depth=6,
        subsample=0.85,
        colsample_bytree=0.8,
        random_state=42
    )
    final_model.fit(X_scaled, y)

    # Sauvegarde du modèle final
    model_path = os.path.join(MODELS_DIR, "irrigation_model_xgb.pkl")
    joblib.dump(final_model, model_path)

    print(f"✅ Modèle final sauvegardé → {model_path}")
    print(f" Nombre total de features utilisées : {len(feature_cols)}")

    # Feature importance (top 15)
    importance = pd.DataFrame({
        'feature': feature_cols,
        'importance': final_model.feature_importances_
    }).sort_values('importance', ascending=False)

    print("\n🏆 Top 15 features les plus importantes :")
    print(importance.head(15))

    return final_model, scaler, feature_cols


if __name__ == "__main__":
    train_model()