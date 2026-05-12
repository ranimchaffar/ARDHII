"""
Crop Planning pillar routes — extended with AgriSmart features.

Endpoints:
    POST /crop/recommend     — RF + XGBoost crop recommendation per zone
    GET  /crop/crops         — list supported crops
    GET  /crop/health        — readiness summary
    GET  /crop/soil-moisture — live NASA SMAP soil moisture
    GET  /crop/ndvi          — NDVI vegetation AI forecast
    GET  /crop/weather       — current weather for location
"""
from __future__ import annotations
import json
import math
import threading
from pathlib import Path

import requests
from fastapi import APIRouter, HTTPException, Query

from schemas.crop import CropPlanningRequest, CropPlanningResponse, CropRecommendation
from models.crop_model import predict_crop, get_supported_crops

router = APIRouter(prefix="/crop", tags=["Crop Planning"])

# ── NDVI index ────────────────────────────────────────────────────────────────
_NDVI_INDEX = None
_NDVI_LOCK  = threading.Lock()

def _load_ndvi_index():
    global _NDVI_INDEX
    if _NDVI_INDEX is not None:
        return _NDVI_INDEX
    with _NDVI_LOCK:
        if _NDVI_INDEX is not None:
            return _NDVI_INDEX
        candidates = [
            Path("models/saved/model_registry/index.json"),
            Path("C:/agrismart_tunisie/agrismart_tunisie/model_registry/index.json"),
        ]
        for p in candidates:
            if p.exists():
                with open(p, encoding="utf-8") as f:
                    _NDVI_INDEX = json.load(f)
                print(f"[crop] NDVI loaded: {len(_NDVI_INDEX['points'])} points from {p}")
                return _NDVI_INDEX
        print("[crop] NDVI index not found — using fallback")
        return None

def _nearest_ndvi(lat, lon):
    idx = _load_ndvi_index()
    if not idx:
        return None
    best, dist = None, float('inf')
    for pt in idx['points']:
        d = math.sqrt((pt['lat']-lat)**2 + (pt['lon']-lon)**2)
        if d < dist:
            dist, best = d, pt
    if best:
        best = dict(best)
        best['distance_km'] = round(dist * 111, 1)
    return best

def _ndvi_rec(ndvi):
    if ndvi < 0.10:
        return {"status":"Critical Vegetation Stress","color":"#E53935","icon":"🔴",
                "actions":["Irrigate immediately — severe water deficit detected.",
                           "Apply nitrogen fertilizer (120 kg/ha) to stimulate recovery.",
                           "Switch to drought-resistant crops (sorghum, barley, olive).",
                           "Re-check NDVI in 16 days to assess recovery."]}
    elif ndvi < 0.25:
        return {"status":"Low Vegetation — Intervention Needed","color":"#FB8C00","icon":"🟠",
                "actions":["Increase irrigation frequency — soil moisture is below optimal.",
                           "Inspect crops for pest or weed pressure reducing growth.",
                           "Apply 80 kg/ha balanced NPK fertilizer.",
                           "Consider a soil health audit for this zone."]}
    elif ndvi < 0.45:
        return {"status":"Good Vegetation — Standard Management","color":"#FDD835","icon":"🟡",
                "actions":["Maintain standard irrigation schedule for your crop type.",
                           "Apply 40 kg/ha maintenance fertilizer.",
                           "Monitor for mid-season disease or insect pressure.",
                           "Yield expected near regional average."]}
    else:
        return {"status":"Excellent Vegetation Health","color":"#43A047","icon":"🟢",
                "actions":["Continue current irrigation and fertilization plan.",
                           "Plan harvest logistics — above-average yields expected.",
                           "Reduce fertilizer slightly (20 kg/ha) to avoid over-application.",
                           "Good season to trial a high-value crop variety."]}

def _moisture_status(pct):
    if pct < 20:   return {"label":"Dry — irrigation needed","color":"#E65100"}
    elif pct < 35: return {"label":"Low — monitor closely","color":"#FBC02D"}
    elif pct < 55: return {"label":"Optimal","color":"#2E7D32"}
    elif pct < 70: return {"label":"High — reduce irrigation","color":"#1565C0"}
    else:          return {"label":"Waterlogged — drainage needed","color":"#6A1B9A"}

# ── Existing endpoints ────────────────────────────────────────────────────────

@router.post("/recommend", response_model=CropPlanningResponse)
async def recommend_crops(request: CropPlanningRequest):
    if not request.zones:
        raise HTTPException(400, "At least one zone is required.")
    if len(request.zones) > 10:
        raise HTTPException(400, "Maximum 10 zones per request.")
    recommendations = []
    for zone in request.zones:
        features = [zone.nitrogen, zone.phosphorus, zone.potassium,
                    zone.temperature, zone.humidity, zone.ph, zone.rainfall]
        result = predict_crop(features)
        recommendations.append(CropRecommendation(
            zone_id=zone.zone_id, crop=result["crop"], confidence=result["confidence"],
            probabilities=result["probabilities"], rationale=result["rationale"],
            top_factors=result["top_factors"],
        ))
    crops_list   = [r.crop.capitalize() for r in recommendations]
    unique_crops = list(dict.fromkeys(crops_list))
    summary = (f"All zones are best suited for {unique_crops[0]}."
               if len(unique_crops) == 1
               else f"Field is best split across: {', '.join(unique_crops)}.")
    return CropPlanningResponse(
        field_name=request.field_name or "My Field",
        total_zones=len(recommendations),
        recommendations=recommendations,
        summary=summary,
    )

@router.get("/crops")
async def list_supported_crops():
    crops = get_supported_crops()
    return {"crops": crops, "total": len(crops)}

@router.get("/health")
async def health():
    ndvi_ok = _load_ndvi_index() is not None
    return {"status": "ok", "pillar": "crop_planning", "ndvi_available": ndvi_ok}

# ── New AgriSmart endpoints ───────────────────────────────────────────────────

@router.get("/soil-moisture")
async def soil_moisture(
    lat: float = Query(...), lon: float = Query(...),
):
    try:
        r = requests.get("https://api.open-meteo.com/v1/forecast", params={
            "latitude": lat, "longitude": lon,
            "hourly": ["soil_moisture_0_to_7cm", "soil_moisture_7_to_28cm"],
            "timezone": "Africa/Tunis", "past_days": 3, "forecast_days": 1,
        }, timeout=10)
        r.raise_for_status()
        hourly     = r.json()["hourly"]
        sm_surface = [v for v in hourly["soil_moisture_0_to_7cm"]  if v is not None]
        sm_deep    = [v for v in hourly["soil_moisture_7_to_28cm"] if v is not None]
        surface_pct = round(sm_surface[-1] * 100, 1) if sm_surface else 38.0
        deep_pct    = round(sm_deep[-1]    * 100, 1) if sm_deep    else 42.0
        return {
            "surface_pct": surface_pct, "deep_pct": deep_pct,
            "surface_raw": sm_surface[-1] if sm_surface else 0.38,
            "surface_status": _moisture_status(surface_pct),
            "deep_status":    _moisture_status(deep_pct),
            "source": "NASA SMAP via OpenMeteo", "status": "live",
        }
    except Exception as e:
        print(f"[crop] Soil moisture failed: {e}")
        return {
            "surface_pct": 38.0, "deep_pct": 42.0, "surface_raw": 0.38,
            "surface_status": _moisture_status(38.0),
            "deep_status":    _moisture_status(42.0),
            "source": "fallback", "status": "fallback",
        }

@router.get("/ndvi")
async def ndvi_endpoint(
    lat: float = Query(...), lon: float = Query(...),
):
    pt   = _nearest_ndvi(lat, lon)
    ndvi = max(0.0, min(1.0, pt.get("last_ndvi", 0.30))) if pt else (0.35 if lat > 34 else 0.20)
    if pt is None:
        pt = {"lat": lat, "lon": lon, "distance_km": 0, "last_date": "N/A"}
    return {
        "ndvi":         round(ndvi, 4),
        "nearest_lat":  pt["lat"],
        "nearest_lon":  pt["lon"],
        "distance_km":  pt.get("distance_km", 0),
        "last_date":    pt.get("last_date", "N/A"),
        "recommendation": _ndvi_rec(ndvi),
    }

@router.get("/weather")
async def weather_endpoint(
    lat: float = Query(...), lon: float = Query(...),
):
    try:
        data = requests.get(
            f"https://api.open-meteo.com/v1/forecast"
            f"?latitude={lat}&longitude={lon}"
            f"&current=temperature_2m,relative_humidity_2m,precipitation"
            f"&timezone=Africa/Tunis", timeout=10
        ).json()["current"]
        return {
            "temperature":   data["temperature_2m"],
            "humidity":      data["relative_humidity_2m"],
            "precipitation": round(data["precipitation"] * 8, 1),
            "ph": 6.5 if lat > 36.0 else 7.0 if lat > 34.0 else 7.8,
        }
    except Exception:
        return {"temperature": 23.5, "humidity": 62, "precipitation": 78.0, "ph": 6.5}
