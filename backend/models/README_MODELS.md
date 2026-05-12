# Backend Models

This directory contains BOTH **service code** and **saved artifacts**:

```
models/
├── crop_model.py          ← code: crop pillar inference (existing)
├── livestock/             ← code: livestock pillar (one file per concern)
│   ├── ml_service.py        symptom-based ML diagnosis
│   ├── dl_service.py        image-based diagnosis (EfficientNet)
│   ├── whatsapp_service.py  wa.me share URLs
│   └── preprocessing.py     LeakFreePipeline (needed for ML inference)
└── saved/                 ← artifacts: .pkl, .keras, .h5, .txt
    ├── ml_bundle.pkl
    └── efficientnet_clean.keras
```

## Adding a new model

1. Drop your artifact file into `saved/`.
2. Register it in `core/registry.py` so `/health` reports it:
   ```python
   _REGISTERED_ARTIFACTS.append(
       ("my_new_model", ["my_file.pkl"], "Description"),
   )
   ```
3. Create a service module under `models/<your_pillar>/` that calls
   `core.registry.resolve_path("my_new_model")` to get the file path.
4. Add a route under `routes/` and include it in `main.py`.

The system is designed so that missing artifacts cause the relevant
endpoints to return **HTTP 503** with a clear message instead of
crashing the whole server.

## Why split code/artifact?

* `git` should not track 50 MB+ binaries — keep `saved/*.pkl` and
  `saved/*.keras` out of the repo. Each teammate copies them from a
  shared Drive folder.
* Service code is small and stable, so it tracks cleanly.
* The `core/registry.py` listing makes it easy to see in one place
  which files the system expects.
