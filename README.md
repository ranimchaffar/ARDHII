# ARDHI — AI Platform for Sustainable Farming

Flutter mobile app + FastAPI backend.

Two pillars currently shipping:

| Pillar | Path | Status |
|---|---|---|
| Crop & Land Planning | `/crop/*` | Active |
| Livestock — disease detection (symptoms + image) | `/livestock/*` | **New in v1.1** |

Three more pillars are stubbed in the home grid (Irrigation, Crop Disease, …) and disabled until they're wired up.

---

## Repository layout

```
ARDHI-app_mobile/
├── backend/                       FastAPI service
│   ├── main.py                    entry point — mounts all routers
│   ├── requirements.txt
│   ├── .env.example
│   ├── smoke_test.py              run after pip install — verifies models load
│   ├── core/
│   │   ├── config.py              paths, keys, CORS
│   │   └── registry.py            artifact discovery (pluggable)
│   ├── routes/
│   │   ├── crop.py                crop endpoints
│   │   └── livestock.py           livestock endpoints (5 routes)
│   ├── schemas/
│   │   ├── crop.py
│   │   └── livestock.py           pydantic request/response models
│   └── models/
│       ├── crop_model.py          crop service code
│       ├── livestock/             livestock services (one file per concern)
│       │   ├── ml_service.py      symptom-based diagnosis (RF + XGBoost)
│       │   ├── dl_service.py      image diagnosis (EfficientNet, lazy TF)
│       │   ├── whatsapp_service.py wa.me share URL builder
│       │   └── preprocessing.py   LeakFreePipeline (legacy pickle compat shim)
│       └── saved/                 *** PUT YOUR .pkl / .keras FILES HERE ***
│           ├── ml_bundle.pkl              (53 MB — already bundled)
│           └── efficientnet_clean.keras   (52 MB — already bundled)
└── frontend/                      Flutter app
    ├── pubspec.yaml
    ├── android/                   AndroidManifest.xml: INTERNET + cleartext + WhatsApp queries
    ├── ios/                       Info.plist: camera/photo perms + ATS local-net exception
    └── lib/
        ├── main.dart
        ├── theme/app_theme.dart
        ├── models/
        │   ├── crop_models.dart
        │   └── livestock_models.dart      ← new
        ├── providers/
        │   ├── crop_provider.dart
        │   └── livestock_provider.dart    ← new
        ├── services/
        │   ├── api_service.dart           crop API
        │   └── livestock_api_service.dart ← new
        └── screens/
            ├── splash_screen.dart
            ├── home_screen.dart           Livestock tile is now active
            ├── field_setup_screen.dart    crop flow
            ├── zone_input_screen.dart
            ├── result_screen.dart         crop result
            ├── livestock_home_screen.dart ← new — pillar entry
            ├── livestock_symptoms_screen.dart ← new
            ├── livestock_image_screen.dart    ← new
            └── livestock_result_screen.dart   ← new
```

---

## Backend setup

```bash
cd backend
python -m venv venv
source venv/bin/activate          # Windows: venv\Scripts\activate
pip install -r requirements.txt   # SLOW — TensorFlow is ~500 MB
cp .env.example .env              # no API keys needed for v1
python smoke_test.py              # verifies models load, runs sample inferences
uvicorn main:app --reload --port 8000
```

Open http://localhost:8000/docs for the interactive Swagger UI.

### What `smoke_test.py` does

It imports the modules, lists discovered model artifacts, runs a sample symptom inference, and runs a dummy image inference. Expected output on a healthy install:

```
── Importing core modules
  ARDHI API v1.1.0
  models:
    [✓] livestock_ml               ml_bundle.pkl
    [✓] livestock_dl               efficientnet_clean.keras
    [ ] livestock_dl_classes       (missing)
    ...

── Symptom-based ML inference
  → Coccidiosis (Chicken)  (84.7%)

── Image inference
  → ...

── WhatsApp share URL
  ✓ URL built, length=387

✓ All checks passed.
```

If `livestock_dl_classes` is missing the dl_service falls back to a baked-in 9-class list — that's expected. If you have a `efficientnet_classes.txt` from training, drop it into `backend/models/saved/` and it will be picked up automatically.

---

## API reference (Livestock pillar)

Base URL on emulator: `http://10.0.2.2:8000`. On a real device, your machine's LAN IP, e.g. `http://192.168.1.42:8000`.

### `GET /livestock/health`

```json
{
  "pillar": "livestock",
  "ml_available": true,
  "dl_available": true,
  "diseases": ["Coccidiosis (Chicken)", "Bloat (Cow)", ...],
  "image_groups": ["Dental Disease", "Digestive Disease", ...]
}
```

### `POST /livestock/predict/symptoms`

Request:
```bash
curl -X POST http://localhost:8000/livestock/predict/symptoms \
  -H "Content-Type: application/json" \
  -d '{
    "animal_type": "Chicken",
    "breed": "Broiler",
    "gender": "Female",
    "age": 0.5,
    "weight_kg": 1.5,
    "body_temperature": 40.7,
    "heart_rate": 394,
    "duration": "Chronic",
    "symptom_1": "Bloody Stool",
    "symptom_2": "Loss of Appetite",
    "symptom_3": "Dehydration",
    "symptom_4": "Ruffled Feathers",
    "diarrhea": true,
    "appetite_loss": true,
    "language": "English",
    "model": "ensemble"
  }'
```

Response:
```json
{
  "disease": "Coccidiosis (Chicken)",
  "confidence": 0.847,
  "top_k": [
    {"disease": "Coccidiosis (Chicken)",  "confidence": 0.847},
    {"disease": "Salmonellosis (Chicken)","confidence": 0.092},
    {"disease": "Healthy (Chicken)",      "confidence": 0.041}
  ],
  "model": "ensemble",
  "whatsapp_url": "https://wa.me/?text=...",
  "inference_time_ms": 38
}
```

The `model` field accepts `"random_forest"`, `"xgboost"`, or `"ensemble"` (default). Booleans are normalised to Yes/No internally — Flutter sends real booleans.

### `POST /livestock/predict/image`

Multipart, single field `image`:

```bash
curl -X POST http://localhost:8000/livestock/predict/image \
  -F "image=@/path/to/animal.jpg" \
  -F "language=English"
```

Response:
```json
{
  "disease_group": "Skin Disease",
  "confidence": 0.762,
  "top_k": [
    {"disease_group": "Skin Disease",     "confidence": 0.762},
    {"disease_group": "Parasitic Disease","confidence": 0.131},
    {"disease_group": "Healthy",          "confidence": 0.058}
  ],
  "whatsapp_url": "https://wa.me/?text=...",
  "inference_time_ms": 412
}
```

10 MB file size cap, returns 413 if larger. Returns 503 if the `.keras` file or TensorFlow is missing.

### `POST /livestock/share/whatsapp`

Build a share URL for an existing diagnosis (e.g. to re-share a saved one):
```json
{
  "disease": "Coccidiosis (Chicken)",
  "confidence": 0.85,
  "top_k": [{"disease":"X","confidence":0.1}],
  "triage": "Severity: Moderate.",
  "phone": "21612345678",
  "language": "English"
}
```
Returns `{"url": "https://wa.me/21612345678?text=..."}`.

### `GET /livestock/diseases` and `GET /livestock/groups`

Discovery endpoints — list all classes the symptom and image models can predict.

---

## Postman quick start

1. Import this URL: `http://localhost:8000/openapi.json`
2. All endpoints appear with their schemas. Hit **Send** on `/livestock/health` to verify the server is up.
3. For `/livestock/predict/image`, use the Body → form-data tab, key `image`, type `File`.

---

## Frontend setup

```bash
cd frontend
flutter pub get
flutter run
```

### Pointing the app at your backend

Edit `lib/services/api_service.dart` AND `lib/services/livestock_api_service.dart`:

| Device | URL |
|---|---|
| Android emulator | `http://10.0.2.2:8000` (default) |
| iOS simulator | `http://localhost:8000` |
| Physical phone on same Wi-Fi | `http://<YOUR_LAPTOP_LAN_IP>:8000` (e.g. `http://192.168.1.42:8000`) |

To find your LAN IP:
- macOS / Linux: `ipconfig getifaddr en0` or `ip addr show`
- Windows: `ipconfig`

Make sure the backend is bound to all interfaces (it is, by default — `uvicorn main:app --host 0.0.0.0`), and that your firewall lets port 8000 through.

### Native permissions

Already configured in this repo:

- **Android** (`android/app/src/main/AndroidManifest.xml`):
  - `<uses-permission android:name="android.permission.INTERNET"/>`
  - `android:usesCleartextTraffic="true"` on `<application>`
  - `<queries>` entries for WhatsApp + http/https schemes
- **iOS** (`ios/Runner/Info.plist`):
  - `NSCameraUsageDescription`, `NSPhotoLibraryUsageDescription`, `NSMicrophoneUsageDescription`
  - `LSApplicationQueriesSchemes`: `whatsapp`, `http`, `https`
  - `NSAppTransportSecurity` → `NSAllowsLocalNetworking: true` for local dev

If you ship to production over HTTPS, drop the cleartext flags.

---

## App flow (Livestock)

```
Home → tap "Livestock" tile
     → Livestock pillar home (Symptoms or Image)
     → Form / Image picker
     → Result screen (top-K, WhatsApp share, new scan)
```

The Crop pillar is unchanged: Home → Field Setup → Zone Inputs → Results.

---

## Adding a new model

The system is designed so a teammate can drop in a new model without editing service code:

1. Place the artifact in `backend/models/saved/`.
2. Register it in `backend/core/registry.py`:
   ```python
   _REGISTERED_ARTIFACTS.append(
       ("my_model", ["my_model.pkl"], "What it does"),
   )
   ```
3. In your service module, look it up:
   ```python
   from core.registry import resolve_path
   path = resolve_path("my_model")  # None if missing → return 503
   ```
4. Add a route under `routes/`, register it in `main.py`.

Missing artifacts return **HTTP 503 with a clear message** instead of crashing the server. Hit `GET /health` for the full inventory.

---

## Things that are deferred to v2 (not in this build)

- **LLM triage** with Gemini — was in the original Gradio app. Re-add as `/livestock/triage` once your `GEMINI_API_KEY` is in `.env`.
- **Voice consultation** (Whisper STT + gTTS / ElevenLabs TTS) — heavyweight, adds ~2 GB of deps. Add as a separate optional package.
- **Text summarisation** — easy LLM call, will sit beside triage.
- **Grad-CAM heatmaps** — need to plumb the visualisation through the image endpoint. Doable as `POST /livestock/predict/image?explain=true`.

The architecture supports all of these — they're just not wired up yet.

---

## Troubleshooting

| Symptom | Likely cause |
|---|---|
| `ImportError: No module named 'src.preprocessing'` when loading `ml_bundle.pkl` | The compatibility shim wasn't imported. Make sure you're running with CWD = `backend/`. The shim lives at the bottom of `models/livestock/preprocessing.py` and gets installed when `ml_service` is imported. |
| `__setstate__() argument 1 must be sequence of length N, not M` | scikit-learn version mismatch. Pin tighter — try `scikit-learn==1.5.2` (the version used to train the bundle). |
| Keras model fails to load | Keras 3.x version drift. Try `tensorflow>=2.16,<2.18`. The model file `efficientnet_clean.keras` was trained on Keras 3.x. |
| HTTP 503 on `/livestock/predict/image` | TensorFlow not installed, or the `.keras` file is missing. Check `GET /health`. |
| Flutter can reach the backend on emulator but not on a physical phone | Phone is on a different network, or your router blocks LAN traffic, or the firewall doesn't expose port 8000. Run `uvicorn main:app --host 0.0.0.0 --port 8000` and use your laptop's LAN IP. |
| WhatsApp doesn't open from the result screen | On Android 11+, the share intent needs the `<queries>` block (already added). On iOS, the `whatsapp` scheme needs to be in `LSApplicationQueriesSchemes` (already added). If WhatsApp isn't installed, the URL falls back to web. |

---

## Tech stack

| Layer | Tool |
|---|---|
| Frontend | Flutter 3.3+, Provider, http, image_picker, url_launcher, google_fonts (DM Sans / DM Serif Display) |
| Backend  | FastAPI, Pydantic v2, Uvicorn |
| ML | scikit-learn (Random Forest), XGBoost, joblib |
| DL | TensorFlow / Keras 3.x, EfficientNet, Pillow |
| Share | WhatsApp `wa.me` deep links |

---

## Credits

Animal Disease Detection model bundle: 5-person team project. Crop & Land Planning model: ARDHI Pillar 2.

Decision support only — final diagnoses must come from a licensed veterinarian.
