import os
import pandas as pd
import numpy as np
import torch
import torch.nn as nn
import torch.optim as optim
from torch.utils.data import Dataset, DataLoader
from sklearn.model_selection import TimeSeriesSplit
from sklearn.preprocessing import StandardScaler
from sklearn.metrics import f1_score, roc_auc_score
import joblib
from datetime import datetime
from config import FEATURES_DIR, MODELS_DIR, TARGET_COLUMN, DATE_COLUMN, STATION_COLUMN

os.makedirs(MODELS_DIR, exist_ok=True)


class IrrigationDataset(Dataset):
    def __init__(self, X, y):
        self.X = torch.tensor(X, dtype=torch.float32)
        self.y = torch.tensor(y.values, dtype=torch.float32).unsqueeze(1)

    def __len__(self):
        return len(self.y)

    def __getitem__(self, idx):
        return self.X[idx], self.y[idx]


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


def train_mlp():
    print(f"🚀 Entraînement MLP - {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}\n")

    # Chargement des données
    df = pd.read_csv(os.path.join(FEATURES_DIR, "model_dataset.csv"), parse_dates=[DATE_COLUMN])
    df = df.sort_values(by=[STATION_COLUMN, DATE_COLUMN]).reset_index(drop=True)

    feature_cols = [col for col in df.columns if
                    col not in [DATE_COLUMN, STATION_COLUMN, TARGET_COLUMN, 'region', 'gouvernorat']]
    X = df[feature_cols].values
    y = df[TARGET_COLUMN]

    print(f"Features utilisées : {len(feature_cols)} | Taux irrigation=1 : {y.mean():.2%}")

    # Scaler
    scaler = StandardScaler()
    X_scaled = scaler.fit_transform(X)
    joblib.dump(scaler, os.path.join(MODELS_DIR, "scaler.pkl"))

    # TimeSeries Cross Validation
    tscv = TimeSeriesSplit(n_splits=5)
    input_size = X_scaled.shape[1]

    for fold, (train_idx, val_idx) in enumerate(tscv.split(X_scaled)):
        X_train, X_val = X_scaled[train_idx], X_scaled[val_idx]
        y_train, y_val = y.iloc[train_idx], y.iloc[val_idx]

        # DataLoader
        train_dataset = IrrigationDataset(X_train, y_train)
        train_loader = DataLoader(train_dataset, batch_size=64, shuffle=False)

        model = IrrigationMLP(input_size)
        criterion = nn.BCELoss()
        optimizer = optim.Adam(model.parameters(), lr=0.001)

        # Entraînement simple (10 epochs par fold)
        model.train()
        for epoch in range(10):
            for batch_x, batch_y in train_loader:
                optimizer.zero_grad()
                outputs = model(batch_x)
                loss = criterion(outputs, batch_y)
                loss.backward()
                optimizer.step()

        # Évaluation
        model.eval()
        with torch.no_grad():
            val_tensor = torch.tensor(X_val, dtype=torch.float32)
            preds_proba = model(val_tensor).numpy().flatten()
            preds = (preds_proba > 0.5).astype(int)

        f1 = f1_score(y_val, preds)
        auc = roc_auc_score(y_val, preds_proba)
        print(f"Fold {fold + 1} | F1: {f1:.4f} | AUC: {auc:.4f}")

    # Entraînement final sur tout le dataset
    print("\n🔥 Entraînement final du MLP...")
    final_model = IrrigationMLP(input_size)
    # ... (même entraînement que ci-dessus mais sur tout X_scaled)
    # Pour simplifier, on ré-entraîne 20 epochs sur tout
    train_dataset = IrrigationDataset(X_scaled, y)
    train_loader = DataLoader(train_dataset, batch_size=64, shuffle=False)

    criterion = nn.BCELoss()
    optimizer = optim.Adam(final_model.parameters(), lr=0.001)

    for epoch in range(20):
        final_model.train()
        for batch_x, batch_y in train_loader:
            optimizer.zero_grad()
            outputs = final_model(batch_x)
            loss = criterion(outputs, batch_y)
            loss.backward()
            optimizer.step()

    # Sauvegarde
    torch.save(final_model.state_dict(), os.path.join(MODELS_DIR, "irrigation_dl_mlp.pth"))
    print(f"✅ Modèle MLP sauvegardé → {MODELS_DIR}/irrigation_dl_mlp.pth")

    return final_model, scaler


if __name__ == "__main__":
    train_mlp()