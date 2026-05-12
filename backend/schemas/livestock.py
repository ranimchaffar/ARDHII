"""
Pydantic schemas for the Livestock pillar.

These define the JSON shape the Flutter app sends and receives.
Keep field names snake_case (Flutter convention) — the service layer
maps them to the underlying CSV column names.
"""
from __future__ import annotations
from typing import List, Optional, Literal
from pydantic import BaseModel, Field


# ── Symptom diagnosis ───────────────────────────────────────────────

class SymptomCase(BaseModel):
    """A single animal case for symptom-based ML diagnosis."""

    animal_type: str = Field(..., description="Dog | Cat | Cow | Chicken")
    breed: Optional[str] = ""
    gender: Optional[str] = "Unknown"
    age: Optional[float] = Field(2.0, ge=0, le=50, description="Age in years")
    weight_kg: Optional[float] = Field(10.0, ge=0, le=2000)
    body_temperature: Optional[float] = Field(38.5, ge=20, le=50, description="°C")
    heart_rate: Optional[int] = Field(100, ge=0, le=600, description="bpm")
    duration: Optional[str] = "1-3 days"

    symptom_1: Optional[str] = ""
    symptom_2: Optional[str] = ""
    symptom_3: Optional[str] = ""
    symptom_4: Optional[str] = ""

    appetite_loss: Optional[bool] = False
    vomiting: Optional[bool] = False
    diarrhea: Optional[bool] = False
    coughing: Optional[bool] = False
    labored_breathing: Optional[bool] = False
    lameness: Optional[bool] = False
    skin_lesions: Optional[bool] = False
    nasal_discharge: Optional[bool] = False
    eye_discharge: Optional[bool] = False

    language: Optional[str] = Field("English", description="English | French | Arabic")
    model: Optional[str] = Field(
        "ensemble",
        description="random_forest | xgboost | ensemble",
    )


class TopKItem(BaseModel):
    disease: str
    confidence: float


class SymptomDiagnosis(BaseModel):
    disease: str
    confidence: float
    top_k: List[TopKItem]
    model: str
    whatsapp_url: str
    inference_time_ms: int


# ── Image diagnosis ─────────────────────────────────────────────────

class ImageTopKItem(BaseModel):
    disease_group: str
    confidence: float


class ImageDiagnosis(BaseModel):
    disease_group: str
    confidence: float
    top_k: List[ImageTopKItem]
    whatsapp_url: str
    inference_time_ms: int


# ── WhatsApp share ──────────────────────────────────────────────────

class ShareRequest(BaseModel):
    """Build a WhatsApp share URL for an existing diagnosis."""

    disease: str
    confidence: float
    top_k: List[TopKItem] = []
    triage: str = ""
    phone: Optional[str] = None
    language: Optional[str] = "English"


class ShareResponse(BaseModel):
    url: str


# ── Triage (single-shot LLM advice) ─────────────────────────────────

class TriageRequest(BaseModel):
    """Generate vet advice from an existing diagnosis."""
    disease: str
    confidence: float
    animal_type: Optional[str] = None
    symptoms: List[str] = []
    body_temperature: Optional[float] = None
    heart_rate: Optional[int] = None
    language: Optional[str] = "English"


class TriageResponse(BaseModel):
    triage: str
    llm_available: bool


# ── Chatbot (multi-turn) ────────────────────────────────────────────

class ChatMessage(BaseModel):
    role: Literal["user", "assistant"]
    content: str


class ChatRequest(BaseModel):
    messages: List[ChatMessage] = Field(
        ...,
        description="Full conversation history; the last message is the new user turn.",
    )
    language: Optional[str] = "English"


class ChatResponse(BaseModel):
    reply: str
    llm_available: bool


# ── Summarisation ───────────────────────────────────────────────────

class SummariseRequest(BaseModel):
    text: str
    language: Optional[str] = "English"
    max_bullets: Optional[int] = Field(3, ge=1, le=10)


class SummariseResponse(BaseModel):
    summary: str
    llm_available: bool


# ── Health / discovery ──────────────────────────────────────────────

class LivestockHealth(BaseModel):
    pillar: str
    ml_available: bool
    dl_available: bool
    llm_available: bool
    heatmap_available: bool
    diseases: List[str] = []
    image_groups: List[str] = []
