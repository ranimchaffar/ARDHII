import os

# =========================================================
# 📁 PATHS DU PROJET
# =========================================================
BASE_DIR = os.path.dirname(os.path.abspath(__file__))

DATA_DIR = os.path.join(BASE_DIR, "data")

RAW_DIR = os.path.join(DATA_DIR, "raw")
CLEAN_DIR = os.path.join(DATA_DIR, "clean")
MERGED_DIR = os.path.join(DATA_DIR, "merged")
FEATURES_DIR = os.path.join(DATA_DIR, "features")
FINAL_DIR = os.path.join(DATA_DIR, "final")
MODELS_DIR = os.path.join(DATA_DIR, "models")      # ← AJOUTÉ

# Création automatique des dossiers
for path in [RAW_DIR, CLEAN_DIR, MERGED_DIR, FEATURES_DIR, FINAL_DIR, MODELS_DIR]:
    os.makedirs(path, exist_ok=True)

# =========================================================
# 📡 CONFIG API / DATA
# =========================================================
START_DATE = "2023-01-01"
END_DATE = "2026-02-20"

# Nombre de threads pour parallélisation
MAX_WORKERS = 5

# =========================================================
# ⚙️ CONFIG MODEL
# =========================================================
RANDOM_STATE = 42
TEST_SIZE = 0.2

# =========================================================
# 📊 FEATURES & TARGET SETTINGS
# =========================================================
TARGET_COLUMN = "irrigation_need"
DATE_COLUMN = "date"
STATION_COLUMN = "station"

print(f"✅ Configuration chargée avec succès !")
print(f"   BASE_DIR     : {BASE_DIR}")
print(f"   MERGED_DIR   : {MERGED_DIR}")
print(f"   FEATURES_DIR : {FEATURES_DIR}")
print(f"   MODELS_DIR   : {MODELS_DIR}")