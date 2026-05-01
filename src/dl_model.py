# src/dl_model.py
import torch
import torch.nn as nn
import os
import joblib
import pandas as pd
from langchain_core.tools import tool
from config import MODELS_DIR, TARGET_COLUMN


# ====================== MODÈLE DEEP LEARNING ======================
class IrrigationMLP(nn.Module):
    def __init__(self, input_size):
        super().__init__()
        self.model = nn.Sequential(
            nn.Linear(input_size, 128),
            nn.ReLU(),
            nn.Dropout(0.3),
            nn.Linear(128, 64),
            nn.ReLU(),
            nn.Dropout(0.2),
            nn.Linear(64, 32),
            nn.ReLU(),
            nn.Linear(32, 1)
        )

    def forward(self, x):
        return torch.sigmoid(self.model(x))


# ====================== CHARGEMENT DU MODÈLE ======================
def load_dl_model():
    scaler_path = os.path.join(MODELS_DIR, "scaler.pkl")
    model_path = os.path.join(MODELS_DIR, "irrigation_dl_mlp.pth")

    if not os.path.exists(scaler_path):
        print("⚠️ scaler.pkl non trouvé dans models/")
        return None, None

    if not os.path.exists(model_path):
        print(f"⚠️ Modèle Deep Learning non trouvé : {model_path}")
        print("   → Lance d'abord : python -m src.train_dl_mlp")
        return None, None

    scaler = joblib.load(scaler_path)

    # IMPORTANT : Change ce nombre selon ton dataset (regarde le nombre de features dans train_dl_mlp.py)
    input_size = 12  # ← À MODIFIER SI TU AS PLUS OU MOINS DE FEATURES

    model = IrrigationMLP(input_size)
    model.load_state_dict(torch.load(model_path, map_location=torch.device('cpu')))
    model.eval()

    print("✅ Modèle Deep Learning (MLP) chargé avec succès")
    return model, scaler


# ====================== TOOL POUR L'AGENT ======================
@tool
def predict_irrigation_dl(current_data: dict) -> str:
    """Prédit le besoin d'irrigation avec le modèle Deep Learning MLP."""
    model, scaler = load_dl_model()

    if model is None or scaler is None:
        return "Modèle Deep Learning non disponible. Utilisation des règles simples à la place."

    try:
        df = pd.DataFrame([current_data])
        feature_cols = [col for col in df.columns
                        if col not in ['date', 'station', TARGET_COLUMN, 'region', 'gouvernorat']]

        X = df[feature_cols].values
        X_scaled = scaler.transform(X)
        X_tensor = torch.tensor(X_scaled, dtype=torch.float32)

        with torch.no_grad():
            proba = model(X_tensor).item()

        decision = "OUI" if proba > 0.5 else "NON"
        return f"Deep Learning MLP → Probabilité d'irrigation : {proba:.1%} → {decision}"

    except Exception as e:
        return f"Erreur dans predict_irrigation_dl: {str(e)}"