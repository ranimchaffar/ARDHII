# ARDHI — AI Platform for Sustainable Farming
### Pillar 2: Crop & Land Planning

Built with **Flutter** (frontend) + **FastAPI** (backend)

---

## Project Structure

```
ardhi/
├── backend/
│   ├── main.py                  # FastAPI app entry point
│   ├── requirements.txt
│   ├── models/
│   │   └── crop_model.py        # RF + XGBoost ensemble
│   ├── routes/
│   │   └── crop.py              # /crop/recommend endpoint
│   └── schemas/
│       └── crop.py              # Pydantic request/response models
└── frontend/
    ├── pubspec.yaml
    └── lib/
        ├── main.dart
        ├── theme/
        │   └── app_theme.dart   # ARDHI green design system
        ├── models/
        │   └── crop_models.dart
        ├── providers/
        │   └── crop_provider.dart
        ├── services/
        │   └── api_service.dart
        └── screens/
            ├── splash_screen.dart
            ├── home_screen.dart
            ├── field_setup_screen.dart
            ├── zone_input_screen.dart
            └── result_screen.dart
```

---

## App Flow

```
Splash → Home → Field Setup (name + zone count)
      → Zone Inputs (sliders per zone)
      → Results (crop + confidence + rationale)
```

---

## Backend Setup

```bash
cd ardhi/backend
python -m venv venv
source venv/bin/activate        # Windows: venv\Scripts\activate
pip install -r requirements.txt
uvicorn main:app --reload --port 8000
```

API docs available at: http://localhost:8000/docs

### Key Endpoint

```
POST /crop/recommend
Content-Type: application/json

{
  "field_name": "North Field",
  "zones": [
    {
      "zone_id": 1,
      "nitrogen": 80,
      "phosphorus": 40,
      "potassium": 40,
      "temperature": 23,
      "humidity": 82,
      "ph": 6.4,
      "rainfall": 236
    }
  ]
}
```

---

## Frontend Setup

```bash
cd ardhi/frontend
flutter pub get
flutter run
```

### Device URL Configuration

Edit `lib/services/api_service.dart`:

| Device             | URL                          |
|--------------------|------------------------------|
| Android Emulator   | `http://10.0.2.2:8000`       |
| iOS Simulator      | `http://localhost:8000`      |
| Physical Device    | `http://<your-local-ip>:8000`|

---

## Replacing the Demo Model

The backend ships with a built-in demo model trained on representative
crop ranges. To swap in your real trained model:

```python
# In backend/models/crop_model.py, replace _build_demo_model() with:
import joblib
bundle = joblib.load("models/saved/crop_ensemble.pkl")
# bundle must contain: { "rf": rf_model, "xgb": xgb_model, "classes": list_of_crop_names }
```

---

## Screens

| Screen           | Description                                      |
|------------------|--------------------------------------------------|
| Splash           | Animated ARDHI logo, transitions to Home         |
| Home             | Pillar cards, stats, quick-launch active pillar  |
| Field Setup      | Field name input + zone count selector (1–5)     |
| Zone Inputs      | Tab per zone, sliders for N/P/K/temp/humidity/pH/rainfall |
| Results          | Crop recommendation, confidence bar, "Why?" rationale, alternatives |

---

## Tech Stack

| Layer     | Technology                     |
|-----------|-------------------------------|
| Frontend  | Flutter 3.x, Provider, DM Sans/Serif fonts |
| Backend   | FastAPI, Pydantic v2, Uvicorn  |
| ML        | scikit-learn RF + XGBoost ensemble |
| Data      | Open-Meteo, SoilGrids, SMAP   |
