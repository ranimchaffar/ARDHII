"""
Livestock pillar routes.

Endpoints:
    POST  /livestock/predict/symptoms        — tabular ML diagnosis
    POST  /livestock/predict/image           — image-based diagnosis (multipart)
    POST  /livestock/predict/image/heatmap   — same, plus Grad-CAM overlay (returns JPEG)
    POST  /livestock/triage                  — natural-language vet advice
    POST  /livestock/chat                    — multi-turn chatbot
    POST  /livestock/summarize               — condense long text to bullets
    POST  /livestock/share/whatsapp          — wa.me share URL for any diagnosis
    GET   /livestock/diseases                — ML disease classes
    GET   /livestock/groups                  — image disease groups
    GET   /livestock/health                  — readiness + capability summary
"""
from __future__ import annotations
import io
import time
from typing import List

from fastapi import APIRouter, HTTPException, UploadFile, File, Form
from fastapi.responses import Response
from PIL import Image, UnidentifiedImageError

from core.config import MAX_UPLOAD_MB, DEFAULT_LANGUAGE, SUPPORTED_LANGUAGES
from models.livestock import (
    ml_service, dl_service, whatsapp_service,
    llm_service, heatmap_service,
)
from schemas.livestock import (
    SymptomCase, SymptomDiagnosis, TopKItem,
    ImageDiagnosis, ImageTopKItem,
    ShareRequest, ShareResponse,
    TriageRequest, TriageResponse,
    ChatRequest, ChatResponse,
    SummariseRequest, SummariseResponse,
    LivestockHealth,
)


router = APIRouter(prefix="/livestock", tags=["Livestock"])
_MAX_BYTES = MAX_UPLOAD_MB * 1024 * 1024


# ──────────────────────────────────────────────────────────────────
# Health / discovery
# ──────────────────────────────────────────────────────────────────
@router.get("/health", response_model=LivestockHealth)
def health():
    ml_ok = ml_service.is_available()
    dl_ok = dl_service.is_available()
    llm_ok = llm_service.is_available()
    heat_ok = heatmap_service.is_available()

    diseases: List[str] = []
    if ml_ok:
        try:
            diseases = ml_service.list_diseases()
        except Exception as e:
            print(f"[livestock] failed to list diseases: {e}")
            ml_ok = False

    groups: List[str] = []
    if dl_ok:
        try:
            groups = dl_service.list_groups()
        except Exception as e:
            print(f"[livestock] failed to list groups: {e}")
            groups = []

    return LivestockHealth(
        pillar="livestock",
        ml_available=ml_ok,
        dl_available=dl_ok,
        llm_available=llm_ok,
        heatmap_available=heat_ok,
        diseases=diseases,
        image_groups=groups,
    )


@router.get("/diseases")
def list_diseases():
    if not ml_service.is_available():
        raise HTTPException(503, "ML model bundle not loaded.")
    return {"diseases": ml_service.list_diseases()}


@router.get("/groups")
def list_groups():
    if not dl_service.is_available():
        raise HTTPException(503, "EfficientNet weights not present.")
    try:
        return {"groups": dl_service.list_groups()}
    except Exception as e:
        raise HTTPException(503, f"Image model is not loadable: {e}")


# ──────────────────────────────────────────────────────────────────
# Symptom-based diagnosis
# ──────────────────────────────────────────────────────────────────
@router.post("/predict/symptoms", response_model=SymptomDiagnosis)
def predict_symptoms(case: SymptomCase):
    if not ml_service.is_available():
        raise HTTPException(503, "ML model bundle not present.")

    if case.language not in SUPPORTED_LANGUAGES:
        case.language = DEFAULT_LANGUAGE

    t0 = time.time()
    payload = case.model_dump(exclude_none=False)
    payload.pop("language", None)
    payload.pop("model", None)
    case_dict = ml_service.normalise_case(payload)

    try:
        prediction = ml_service.predict(case_dict, model_name=case.model or "ensemble")
    except FileNotFoundError as e:
        raise HTTPException(503, str(e))
    except Exception as e:
        raise HTTPException(500, f"Inference failed: {type(e).__name__}: {e}")

    wa_url = whatsapp_service.share_url(
        prediction,
        triage="",
        case_info={"Animal": case.animal_type, "Symptoms": ", ".join(
            s for s in [case.symptom_1, case.symptom_2, case.symptom_3, case.symptom_4] if s
        )},
        language=case.language,
    )

    return SymptomDiagnosis(
        disease=prediction["disease"],
        confidence=prediction["confidence"],
        top_k=[TopKItem(**t) for t in prediction["top_k"]],
        model=prediction["model"],
        whatsapp_url=wa_url,
        inference_time_ms=int((time.time() - t0) * 1000),
    )


# ──────────────────────────────────────────────────────────────────
# Image-based diagnosis
# ──────────────────────────────────────────────────────────────────
@router.post("/predict/image", response_model=ImageDiagnosis)
async def predict_image(
    image: UploadFile = File(..., description="JPEG/PNG of the animal"),
    language: str = Form(DEFAULT_LANGUAGE),
):
    if not dl_service.is_available():
        raise HTTPException(503, "EfficientNet weights not present.")

    if language not in SUPPORTED_LANGUAGES:
        language = DEFAULT_LANGUAGE

    raw = await image.read()
    if len(raw) > _MAX_BYTES:
        raise HTTPException(413, f"File too large. Max {MAX_UPLOAD_MB} MB.")

    try:
        pil = Image.open(io.BytesIO(raw))
    except UnidentifiedImageError:
        raise HTTPException(400, "File is not a valid image.")

    t0 = time.time()
    try:
        result = dl_service.predict(pil)
    except FileNotFoundError as e:
        raise HTTPException(503, str(e))
    except Exception as e:
        raise HTTPException(500, f"Image inference failed: {type(e).__name__}: {e}")

    diagnosis_for_share = {
        "disease": result["disease_group"],
        "confidence": result["confidence"],
        "top_k": [
            {"disease": p["disease_group"], "confidence": p["confidence"]}
            for p in result["top_k"]
        ],
    }
    wa_url = whatsapp_service.share_url(diagnosis_for_share, language=language)

    return ImageDiagnosis(
        disease_group=result["disease_group"],
        confidence=result["confidence"],
        top_k=[ImageTopKItem(**p) for p in result["top_k"]],
        whatsapp_url=wa_url,
        inference_time_ms=int((time.time() - t0) * 1000),
    )


# ──────────────────────────────────────────────────────────────────
# Heatmap (Grad-CAM JPEG)
# ──────────────────────────────────────────────────────────────────
@router.post("/predict/image/heatmap")
async def predict_image_heatmap(
    image: UploadFile = File(..., description="JPEG/PNG of the animal"),
):
    """
    Returns a JPEG with the Grad-CAM heatmap overlaid on the input image.
    Headers carry the predicted disease group and confidence:
        X-Disease-Group, X-Confidence
    """
    if not heatmap_service.is_available():
        raise HTTPException(503, "Image model not available.")

    raw = await image.read()
    if len(raw) > _MAX_BYTES:
        raise HTTPException(413, f"File too large. Max {MAX_UPLOAD_MB} MB.")

    try:
        pil = Image.open(io.BytesIO(raw))
    except UnidentifiedImageError:
        raise HTTPException(400, "File is not a valid image.")

    try:
        jpeg, info = heatmap_service.generate(pil)
    except Exception as e:
        raise HTTPException(500, f"Heatmap generation failed: {type(e).__name__}: {e}")

    return Response(
        content=jpeg,
        media_type="image/jpeg",
        headers={
            "X-Disease-Group": info["disease_group"],
            "X-Confidence": f"{info['confidence']:.4f}",
            # Tell the browser/Flutter which headers it can read
            "Access-Control-Expose-Headers": "X-Disease-Group, X-Confidence",
        },
    )


# ──────────────────────────────────────────────────────────────────
# LLM triage
# ──────────────────────────────────────────────────────────────────
@router.post("/triage", response_model=TriageResponse)
def triage(req: TriageRequest):
    case = req.model_dump()
    text = llm_service.triage(case, language=req.language or DEFAULT_LANGUAGE)
    return TriageResponse(triage=text, llm_available=llm_service.is_available())


# ──────────────────────────────────────────────────────────────────
# Chatbot
# ──────────────────────────────────────────────────────────────────
@router.post("/chat", response_model=ChatResponse)
def chat(req: ChatRequest):
    if not req.messages:
        raise HTTPException(400, "messages must contain at least one entry.")
    if req.messages[-1].role != "user":
        raise HTTPException(400, "Last message must come from the user.")

    history = [m.model_dump() for m in req.messages]
    reply = llm_service.chat(history, language=req.language or DEFAULT_LANGUAGE)
    return ChatResponse(reply=reply, llm_available=llm_service.is_available())


# ──────────────────────────────────────────────────────────────────
# Summarisation
# ──────────────────────────────────────────────────────────────────
@router.post("/summarize", response_model=SummariseResponse)
def summarize(req: SummariseRequest):
    summary = llm_service.summarise(
        req.text,
        language=req.language or DEFAULT_LANGUAGE,
        max_bullets=req.max_bullets or 3,
    )
    return SummariseResponse(summary=summary, llm_available=llm_service.is_available())


# ──────────────────────────────────────────────────────────────────
# WhatsApp share
# ──────────────────────────────────────────────────────────────────
@router.post("/share/whatsapp", response_model=ShareResponse)
def share_whatsapp(req: ShareRequest):
    diagnosis = {
        "disease": req.disease,
        "confidence": req.confidence,
        "top_k": [t.model_dump() for t in req.top_k],
    }
    url = whatsapp_service.share_url(
        diagnosis,
        triage=req.triage,
        phone=req.phone,
        language=req.language or DEFAULT_LANGUAGE,
    )
    return ShareResponse(url=url)
