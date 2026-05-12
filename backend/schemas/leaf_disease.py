"""Pydantic schemas for the Leaf Disease pillar."""
from __future__ import annotations
from typing import List, Literal, Optional
from pydantic import BaseModel, Field


class LeafDiagnosis(BaseModel):
    disease: str
    disease_display: str
    confidence: float
    infection_pct: float
    unet_confidence: float
    triage: str = ""
    inference_time_ms: int


class LeafChatMessage(BaseModel):
    role: Literal["user", "assistant"]
    content: str


class LeafChatRequest(BaseModel):
    messages: List[LeafChatMessage] = Field(
        ..., description="Full conversation history — last entry must be user."
    )


class LeafChatResponse(BaseModel):
    reply: str
    llm_available: bool


class LeafHealth(BaseModel):
    pillar: str
    ml_available: bool
    llm_available: bool
    diseases: List[str] = []
