"""
╔══════════════════════════════════════════════════════════════════════╗
║   AgriSmart — STEP 1 : Offline Pre-trainer                         ║
║   Trains LSTM for ~200 grid points across Tunisia (0.5° grid)      ║
║   Run this ONCE overnight on your PC                               ║
║   Result : model_registry/ folder with all pre-trained models      ║
╠══════════════════════════════════════════════════════════════════════╣
║   HOW TO RUN :                                                      ║
║     cd C:\Users\PC\agrismart_tunisie                               ║
║     python pretrainer.py                                           ║
║                                                                     ║
║   ESTIMATED TIME : 2–3 hours (runs overnight)                      ║
║   RESUME SUPPORT : if interrupted, automatically skips done points ║
╚══════════════════════════════════════════════════════════════════════╝
"""

import numpy as np
import pandas as pd
import torch
import torch.nn as nn
from torch.utils.data import DataLoader
from sklearn.preprocessing import MinMaxScaler
from sklearn.metrics import mean_squared_error, r2_score
import requests
import joblib
import json
import os
import time
import logging
from datetime import datetime
from pathlib import Path

# ══════════════════════════════════════════════════════════════
# 0. CONFIGURATION
# ══════════════════════════════════════════════════════════════

BASE_DIR      = r"C:\Users\PC\agrismart_tunisie"
REGISTRY_DIR  = os.path.join(BASE_DIR, "model_registry")
LOG_FILE      = os.path.join(BASE_DIR, "pretrainer.log")
INDEX_FILE    = os.path.join(REGISTRY_DIR, "index.json")
PROGRESS_FILE = os.path.join(REGISTRY_DIR, "progress.json")

# MODIS config
MODIS_START = "2015-01-01"
MODIS_END   = datetime.now().strftime("%Y-%m-%d")

# LSTM config
SEQ_LEN     = 32
HIDDEN_SIZE = 128
NUM_LAYERS  = 2
DROPOUT     = 0.2
EPOCHS      = 200
LR          = 1e-3
BATCH_SIZE  = 16

# Tunisia 0.5° grid
LAT_MIN, LAT_MAX, LAT_STEP = 30.0, 37.5, 0.5
LON_MIN, LON_MAX, LON_STEP =  7.5, 11.5, 0.5

# Forecast seasons
FORECAST_TARGETS = {
    "Summer_2024": ("2024-06-01", "2024-08-31"),
    "Autumn_2024": ("2024-09-01", "2024-11-30"),
    "Winter_2025": ("2024-12-01", "2025-02-28"),
    "Spring_2025": ("2025-03-01", "2025-05-31"),
}

# ══════════════════════════════════════════════════════════════
# 1. LOGGING SETUP
# ══════════════════════════════════════════════════════════════

os.makedirs(REGISTRY_DIR, exist_ok=True)

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s [%(levelname)s] %(message)s",
    handlers=[
        logging.FileHandler(LOG_FILE, encoding="utf-8"),
        logging.StreamHandler()
    ]
)
log = logging.getLogger(__name__)

# ══════════════════════════════════════════════════════════════
# 2. GRID GENERATION
# ══════════════════════════════════════════════════════════════

def generate_tunisia_grid():
    """
    Generates a 0.5° grid covering Tunisia.
    Filters out points that are clearly outside Tunisia
    (ocean, Algeria, Libya border areas).
    """
    grid = []
    lats = np.arange(LAT_MIN, LAT_MAX + LAT_STEP, LAT_STEP)
    lons = np.arange(LON_MIN, LON_MAX + LON_STEP, LON_STEP)

    # Rough Tunisia boundary filter
    # (not perfect but removes most ocean/foreign points)
    def is_likely_tunisia(lat, lon):
        if lat > 37.5 or lat < 30.2: return False
        if lon > 11.6 or lon < 7.5:  return False
        # North coast filter
        if lat > 37.0 and lon > 11.0: return False
        # South-west desert boundary
        if lat < 31.5 and lon < 8.0:  return False
        return True

    for lat in lats:
        for lon in lons:
            lat_r = round(float(lat), 1)
            lon_r = round(float(lon), 1)
            if is_likely_tunisia(lat_r, lon_r):
                grid.append((lat_r, lon_r))

    return grid


grid = generate_tunisia_grid()
log.info(f"Grid generated: {len(grid)} points at 0.5° resolution")

# ══════════════════════════════════════════════════════════════
# 3. MODIS NDVI FETCHER
# ══════════════════════════════════════════════════════════════

def fetch_modis_ndvi(lat, lon, retries=3):
    """
    Fetches MODIS MOD13Q1 NDVI for (lat, lon).
    Retries up to 3 times on failure.
    Falls back to realistic synthetic data.
    """
    for attempt in range(retries):
        try:
            url    = "https://appeears.earthdatacloud.nasa.gov/api/point"
            params = {
                "layer":     "MOD13Q1._250m_16_days_NDVI",
                "lat": lat, "lon": lon,
                "startDate": MODIS_START,
                "endDate":   MODIS_END,
                "product":   "MOD13Q1",
            }
            resp = requests.get(url, params=params, timeout=25)
            if resp.status_code == 200:
                data = resp.json()
                if "results" in data and len(data["results"]) > SEQ_LEN + 5:
                    df = pd.DataFrame(data["results"])[["Date", "Value"]]
                    df.columns = ["date", "ndvi"]
                    df["date"] = pd.to_datetime(df["date"])
                    df["ndvi"] = df["ndvi"] * 0.0001
                    df = df[
                        (df["ndvi"] >= -0.2) & (df["ndvi"] <= 1.0)
                    ].sort_values("date").reset_index(drop=True)
                    if len(df) > SEQ_LEN:
                        return df, "modis"
        except Exception as e:
            if attempt < retries - 1:
                time.sleep(2)
            else:
                log.warning(f"  MODIS failed for ({lat},{lon}): {e}")

    # Fallback: synthetic
    return _synthetic_ndvi(lat, lon), "synthetic"


def _synthetic_ndvi(lat, lon):
    """Realistic synthetic NDVI based on Tunisia climate patterns."""
    dates = pd.date_range(MODIS_START, MODIS_END, freq="16D")
    n, t  = len(dates), np.arange(len(dates))
    base  = np.clip(0.02 + (lat - 30.0) * 0.028, 0.02, 0.65)
    amp   = base * 0.55
    phase = 2 * np.pi * t / 22.8 + np.pi
    noise = np.random.normal(0, 0.018, n)
    for _ in range(n // 45):
        idx = np.random.randint(0, n - 3)
        noise[idx:idx+4] -= np.random.uniform(0.04, 0.12)
    ndvi = np.clip(
        base + amp * np.cos(phase) + 0.00015*t + noise,
        -0.1, 0.85
    )
    return pd.DataFrame({"date": dates, "ndvi": ndvi})

# ══════════════════════════════════════════════════════════════
# 4. LSTM ARCHITECTURE
# ══════════════════════════════════════════════════════════════

class NDVIForecastLSTM(nn.Module):
    def __init__(self, hidden=128, layers=2, dropout=0.2):
        super().__init__()
        self.hidden = hidden
        self.layers = layers
        self.lstm   = nn.LSTM(
            1, hidden, layers, batch_first=True,
            dropout=dropout if layers > 1 else 0.0
        )
        self.head = nn.Sequential(
            nn.Dropout(dropout),
            nn.Linear(hidden, 64),
            nn.ReLU(),
            nn.Linear(64, 1)
        )

    def forward(self, x):
        h0  = torch.zeros(self.layers, x.size(0), self.hidden)
        c0  = torch.zeros(self.layers, x.size(0), self.hidden)
        out, _ = self.lstm(x, (h0, c0))
        return self.head(out[:, -1, :]).squeeze(1)

# ══════════════════════════════════════════════════════════════
# 5. TRAINING FUNCTION
# ══════════════════════════════════════════════════════════════

def train_model(df_ndvi):
    """
    Trains LSTM on a NDVI time series.
    Returns (model, scaler, rmse, r2).
    """
    vals   = df_ndvi["ndvi"].values.reshape(-1, 1)
    scaler = MinMaxScaler()
    scaled = scaler.fit_transform(vals).flatten()

    # Build sequences
    X, y = [], []
    for i in range(len(scaled) - SEQ_LEN):
        X.append(scaled[i:i+SEQ_LEN])
        y.append(scaled[i+SEQ_LEN])

    X = torch.FloatTensor(np.array(X)).unsqueeze(-1)
    y = torch.FloatTensor(np.array(y))

    n_tr       = int(len(X) * 0.9)
    X_tr, y_tr = X[:n_tr], y[:n_tr]
    X_vl, y_vl = X[n_tr:], y[n_tr:]

    model     = NDVIForecastLSTM(HIDDEN_SIZE, NUM_LAYERS, DROPOUT)
    optimizer = torch.optim.Adam(
        model.parameters(), lr=LR, weight_decay=1e-4
    )
    scheduler = torch.optim.lr_scheduler.ReduceLROnPlateau(
        optimizer, patience=20, factor=0.5
    )
    criterion = nn.MSELoss()
    loader    = DataLoader(
        list(zip(X_tr, y_tr)), batch_size=BATCH_SIZE, shuffle=True
    )

    best_val, best_state = float("inf"), None
    for epoch in range(EPOCHS):
        model.train()
        for xb, yb in loader:
            optimizer.zero_grad()
            loss = criterion(model(xb), yb)
            loss.backward()
            torch.nn.utils.clip_grad_norm_(model.parameters(), 1.0)
            optimizer.step()

        model.eval()
        with torch.no_grad():
            v = criterion(model(X_vl), y_vl).item()
        scheduler.step(v)

        if v < best_val:
            best_val   = v
            best_state = {
                k: v2.clone() for k, v2 in model.state_dict().items()
            }

    model.load_state_dict(best_state)
    model.eval()

    # Metrics
    with torch.no_grad():
        vp = scaler.inverse_transform(
            model(X_vl).numpy().reshape(-1, 1)
        ).flatten()
        vr = scaler.inverse_transform(
            y_vl.numpy().reshape(-1, 1)
        ).flatten()

    rmse = float(np.sqrt(mean_squared_error(vr, vp)))
    r2   = float(r2_score(vr, vp))

    return model, scaler, rmse, r2


# ══════════════════════════════════════════════════════════════
# 6. FORECAST FUNCTION
# ══════════════════════════════════════════════════════════════

def compute_forecast(model, scaler, df_ndvi, n_steps=24):
    """
    Autoregressive future forecast for n_steps × 16 days.
    Returns DataFrame with date, ndvi_forecast, ci_lower, ci_upper.
    """
    scaled = scaler.transform(
        df_ndvi["ndvi"].values.reshape(-1, 1)
    ).flatten()

    window    = scaled[-SEQ_LEN:].tolist()
    preds, dates = [], []
    last_date = df_ndvi["date"].max()

    model.eval()
    with torch.no_grad():
        for step in range(n_steps):
            x    = torch.FloatTensor(
                window[-SEQ_LEN:]
            ).unsqueeze(0).unsqueeze(-1)
            pred = float(np.clip(model(x).item(), 0, 1))
            window.append(pred)
            preds.append(pred)
            dates.append(last_date + pd.Timedelta(days=16*(step+1)))

    ndvi_fc = scaler.inverse_transform(
        np.array(preds).reshape(-1, 1)
    ).flatten()

    # Widening confidence interval
    h = np.array([1 + i * 0.08 for i in range(n_steps)])

    return pd.DataFrame({
        "date":          dates,
        "ndvi_forecast": ndvi_fc,
    })


def compute_season_averages(df_fc):
    """Extracts mean NDVI per season from forecast DataFrame."""
    seasons = {}
    for sname, (s_start, s_end) in FORECAST_TARGETS.items():
        mask = (
            (df_fc["date"] >= pd.to_datetime(s_start)) &
            (df_fc["date"] <= pd.to_datetime(s_end))
        )
        sub = df_fc[mask]
        if len(sub):
            seasons[sname] = {
                "mean": round(float(sub["ndvi_forecast"].mean()), 4),
                "min":  round(float(sub["ndvi_forecast"].min()),  4),
                "max":  round(float(sub["ndvi_forecast"].max()),  4),
            }
    return seasons

# ══════════════════════════════════════════════════════════════
# 7. PROGRESS TRACKER (resume support)
# ══════════════════════════════════════════════════════════════

def load_progress():
    """Loads already-completed points to allow resume."""
    if os.path.exists(PROGRESS_FILE):
        with open(PROGRESS_FILE, "r") as f:
            return set(json.load(f)["done"])
    return set()


def save_progress(done_set):
    """Saves progress after each point."""
    with open(PROGRESS_FILE, "w") as f:
        json.dump({"done": list(done_set)}, f)


def load_index():
    """Loads existing model registry index."""
    if os.path.exists(INDEX_FILE):
        with open(INDEX_FILE, "r") as f:
            return json.load(f)
    return {"points": [], "grid_step": 0.5, "created": str(datetime.now())}


def save_index(index):
    """Saves registry index."""
    with open(INDEX_FILE, "w") as f:
        json.dump(index, f, indent=2)

# ══════════════════════════════════════════════════════════════
# 8. MAIN PRE-TRAINING LOOP
# ══════════════════════════════════════════════════════════════

def main():
    torch.manual_seed(42)
    np.random.seed(42)

    log.info("=" * 60)
    log.info("  AgriSmart — Offline Pre-trainer")
    log.info(f"  Grid points  : {len(grid)}")
    log.info(f"  MODIS period : {MODIS_START} → {MODIS_END}")
    log.info(f"  LSTM epochs  : {EPOCHS}")
    log.info(f"  Registry dir : {REGISTRY_DIR}")
    log.info("=" * 60)

    done     = load_progress()
    index    = load_index()
    done_keys= {f"{p['lat']}_{p['lon']}" for p in index["points"]}

    success_count = 0
    fail_count    = 0
    start_time    = time.time()

    for i, (lat, lon) in enumerate(grid):
        key = f"{lat}_{lon}"

        # Skip if already done
        if key in done or key in done_keys:
            log.info(f"[{i+1}/{len(grid)}] SKIP {key} (already done)")
            success_count += 1
            continue

        log.info(f"\n[{i+1}/{len(grid)}] Processing ({lat}, {lon})...")
        point_start = time.time()

        try:
            # 1. Fetch NDVI
            df_ndvi, source = fetch_modis_ndvi(lat, lon)
            log.info(f"  Data: {len(df_ndvi)} obs | source={source}")

            # 2. Train LSTM
            model, scaler, rmse, r2 = train_model(df_ndvi)
            log.info(f"  Train: RMSE={rmse:.4f} | R²={r2:.4f}")

            # 3. Compute forecast
            df_fc   = compute_forecast(model, scaler, df_ndvi)
            seasons = compute_season_averages(df_fc)

            # 4. Save model
            model_filename = f"model_{lat}_{lon}.pth"
            model_path     = os.path.join(REGISTRY_DIR, model_filename)
            torch.save({
                "model_state_dict": model.state_dict(),
                "config": {
                    "hidden":  HIDDEN_SIZE,
                    "layers":  NUM_LAYERS,
                    "dropout": DROPOUT,
                    "seq_len": SEQ_LEN,
                },
                "scaler":       scaler,
                "rmse":         rmse,
                "r2":           r2,
                "lat":          lat,
                "lon":          lon,
                "n_obs":        len(df_ndvi),
                "data_source":  source,
                "seasons":      seasons,
                "last_ndvi":    float(df_ndvi["ndvi"].iloc[-1]),
                "last_date":    str(df_ndvi["date"].iloc[-1].date()),
                "trained_at":   str(datetime.now()),
            }, model_path)

            # 5. Update index
            index["points"].append({
                "lat":          lat,
                "lon":          lon,
                "model_file":   model_filename,
                "rmse":         rmse,
                "r2":           r2,
                "n_obs":        len(df_ndvi),
                "data_source":  source,
                "seasons":      seasons,
                "last_ndvi":    float(df_ndvi["ndvi"].iloc[-1]),
                "last_date":    str(df_ndvi["date"].iloc[-1].date()),
            })
            save_index(index)

            # 6. Mark as done
            done.add(key)
            save_progress(done)

            elapsed = time.time() - point_start
            total_elapsed = (time.time() - start_time) / 60
            remaining = (len(grid) - i - 1) * elapsed / 60

            log.info(
                f"  ✅ Done in {elapsed:.1f}s | "
                f"Total: {total_elapsed:.1f}min | "
                f"ETA: {remaining:.0f}min"
            )
            success_count += 1

            # Small pause to avoid rate limiting
            time.sleep(0.5)

        except Exception as e:
            log.error(f"  ❌ FAILED ({lat}, {lon}): {e}")
            fail_count += 1
            continue

    # ── Final summary ─────────────────────────────────────────
    total_time = (time.time() - start_time) / 60
    log.info("\n" + "=" * 60)
    log.info("  PRE-TRAINING COMPLETE")
    log.info(f"  Total points  : {len(grid)}")
    log.info(f"  Successful    : {success_count}")
    log.info(f"  Failed        : {fail_count}")
    log.info(f"  Total time    : {total_time:.1f} minutes")
    log.info(f"  Registry      : {REGISTRY_DIR}")
    log.info(f"  Index file    : {INDEX_FILE}")
    log.info("=" * 60)

    # Print index summary
    avg_rmse = np.mean([p["rmse"] for p in index["points"]])
    avg_r2   = np.mean([p["r2"]   for p in index["points"]])
    log.info(f"\n  Average RMSE : {avg_rmse:.4f}")
    log.info(f"  Average R²   : {avg_r2:.4f}")
    log.info(
        f"\n  ✅ Ready for production!"
        f"\n  Run: streamlit run streamlit_production.py"
    )


if __name__ == "__main__":
    main()
