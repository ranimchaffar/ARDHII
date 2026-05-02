from pydantic import BaseModel, Field
from typing import List, Optional


class ZoneInput(BaseModel):
    zone_id: int
    nitrogen: float = Field(..., ge=0, le=140, description="Nitrogen (N) in kg/ha")
    phosphorus: float = Field(..., ge=0, le=145, description="Phosphorus (P) in kg/ha")
    potassium: float = Field(..., ge=0, le=205, description="Potassium (K) in kg/ha")
    temperature: float = Field(..., ge=0, le=50, description="Temperature in °C")
    humidity: float = Field(..., ge=0, le=100, description="Humidity in %")
    ph: float = Field(..., ge=0, le=14, description="Soil pH")
    rainfall: float = Field(..., ge=0, le=300, description="Rainfall in mm")
    area_hectares: Optional[float] = Field(None, ge=0.1, description="Zone area in hectares")


class CropRecommendation(BaseModel):
    zone_id: int
    crop: str
    confidence: float
    probabilities: dict[str, float]
    rationale: str
    top_factors: List[str]


class CropPlanningRequest(BaseModel):
    field_name: Optional[str] = "My Field"
    zones: List[ZoneInput]


class CropPlanningResponse(BaseModel):
    field_name: str
    total_zones: int
    recommendations: List[CropRecommendation]
    summary: str
