"""
Smoke test — verify the backend can boot, find its models, and answer
both endpoints with a sample case.

Run after `pip install -r requirements.txt`:
    python smoke_test.py
"""
from __future__ import annotations
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))


def step(msg: str):
    print(f"\n── {msg}")


def check_import():
    step("Importing core modules")
    from core.config import APP_VERSION, summary
    from core.registry import status
    print(f"  ARDHI API v{APP_VERSION}")
    cfg = summary()
    print(f"  config: gemini_configured={cfg['gemini_configured']}")
    print("  models:")
    for s in status():
        flag = "✓" if s["available"] else " "
        print(f"    [{flag}] {s['name']:25} {s['file'] or '(missing)'}")


def check_ml():
    step("Symptom-based ML inference")
    from models.livestock import ml_service
    if not ml_service.is_available():
        print("  SKIP — ml_bundle.pkl not present")
        return False
    case = {
        "Animal Type": "Chicken",
        "Breed": "Broiler",
        "Gender": "Female",
        "Age": 0.5,
        "Weight (kg)": 1.5,
        "Heart Rate": 394,
        "Body Temperature": 40.7,
        "Duration": "Chronic",
        "Symptom 1": "Bloody Stool",
        "Symptom 2": "Loss of Appetite",
        "Symptom 3": "Dehydration",
        "Symptom 4": "Ruffled Feathers",
        "Diarrhea": "Yes",
        "Appetite Loss": "Yes",
    }
    result = ml_service.predict(case, model_name="ensemble", top_k=3)
    print(f"  → {result['disease']}  ({result['confidence']*100:.1f}%)")
    return True


def check_dl():
    step("Image inference")
    from models.livestock import dl_service
    if not dl_service.is_available():
        print("  SKIP — efficientnet weights not present")
        return False
    try:
        groups = dl_service.list_groups()
        print(f"  ✓ {len(groups)} groups loaded: {', '.join(groups[:3])}...")
    except Exception as e:
        print(f"  FAIL — could not load model: {type(e).__name__}: {e}")
        return False

    try:
        from PIL import Image
        import numpy as np
        rng = np.random.default_rng(42)
        arr = rng.integers(0, 255, size=(64, 64, 3), dtype=np.uint8)
        img = Image.fromarray(arr)
        result = dl_service.predict(img, top_k=3)
        print(f"  → {result['disease_group']}  ({result['confidence']*100:.1f}%)")
    except Exception as e:
        print(f"  FAIL during inference: {type(e).__name__}: {e}")
        return False
    return True


def check_heatmap():
    step("Heatmap generation (Grad-CAM)")
    from models.livestock import heatmap_service
    if not heatmap_service.is_available():
        print("  SKIP — image model missing")
        return False
    try:
        from PIL import Image
        import numpy as np
        rng = np.random.default_rng(42)
        arr = rng.integers(0, 255, size=(224, 224, 3), dtype=np.uint8)
        img = Image.fromarray(arr)
        jpeg, info = heatmap_service.generate(img)
        print(f"  ✓ JPEG {len(jpeg)/1024:.0f} KB · {info['disease_group']} ({info['confidence']*100:.1f}%)")
    except Exception as e:
        print(f"  FAIL: {type(e).__name__}: {e}")
        return False
    return True


def check_llm():
    step("LLM triage (Gemini)")
    from models.livestock import llm_service
    available = llm_service.is_available()
    print(f"  Gemini configured: {available}")

    case = {
        "disease": "Coccidiosis (Chicken)",
        "confidence": 0.96,
        "animal_type": "Chicken",
        "symptoms": ["Bloody Stool", "Diarrhea", "Loss of Appetite"],
        "body_temperature": 40.7,
        "heart_rate": 394,
    }
    text = llm_service.triage(case, language="English")
    if not text or len(text) < 30:
        print(f"  FAIL — empty triage response")
        return False
    print(f"  ✓ Triage produced ({len(text)} chars)")
    print(f"  First 150 chars: {text[:150]}...")
    if not available:
        print("  (Used the deterministic fallback — set GEMINI_API_KEY for real responses.)")
    return True


def check_whatsapp():
    step("WhatsApp share URL")
    from models.livestock import whatsapp_service
    url = whatsapp_service.share_url(
        {"disease": "Coccidiosis", "confidence": 0.85, "top_k": []},
        triage="Severity: Moderate.",
        language="English",
    )
    assert url.startswith("https://wa.me/")
    print(f"  ✓ URL built, length={len(url)}")


def main():
    failures = []
    for name, fn in (
        ("import",    check_import),
        ("ml",        check_ml),
        ("dl",        check_dl),
        ("heatmap",   check_heatmap),
        ("llm",       check_llm),
        ("whatsapp",  check_whatsapp),
    ):
        try:
            ok = fn()
            if ok is False:
                failures.append((name, "skipped or returned False"))
        except Exception as e:
            failures.append((name, f"{type(e).__name__}: {e}"))

    print("\n" + "═" * 60)
    if failures:
        print(f"⚠ {len(failures)} step(s) had issues:")
        for n, err in failures:
            print(f"  • {n}: {err}")
        print("\nThe backend can still boot; missing capabilities will return HTTP 503.")
        return 1 if any(n == "import" for n, _ in failures) else 0
    print("✓ All checks passed.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
