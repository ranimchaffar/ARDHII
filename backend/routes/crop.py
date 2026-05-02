from fastapi import APIRouter, HTTPException
from schemas.crop import CropPlanningRequest, CropPlanningResponse, CropRecommendation
from models.crop_model import predict_crop, get_supported_crops, FEATURE_NAMES

router = APIRouter(prefix="/crop", tags=["Crop Planning"])


@router.post("/recommend", response_model=CropPlanningResponse)
async def recommend_crops(request: CropPlanningRequest):
    """
    Receive zone-level soil and climate features,
    return an ensemble RF + XGBoost crop recommendation per zone.
    """
    if not request.zones:
        raise HTTPException(status_code=400, detail="At least one zone is required.")
    if len(request.zones) > 10:
        raise HTTPException(status_code=400, detail="Maximum 10 zones per request.")

    recommendations = []
    for zone in request.zones:
        features = [
            zone.nitrogen,
            zone.phosphorus,
            zone.potassium,
            zone.temperature,
            zone.humidity,
            zone.ph,
            zone.rainfall,
        ]
        result = predict_crop(features)
        recommendations.append(
            CropRecommendation(
                zone_id=zone.zone_id,
                crop=result["crop"],
                confidence=result["confidence"],
                probabilities=result["probabilities"],
                rationale=result["rationale"],
                top_factors=result["top_factors"],
            )
        )

    crops_list = [r.crop.capitalize() for r in recommendations]
    unique_crops = list(dict.fromkeys(crops_list))
    if len(unique_crops) == 1:
        summary = f"All zones are best suited for {unique_crops[0]}."
    else:
        summary = f"Field is best split across: {', '.join(unique_crops)}."

    return CropPlanningResponse(
        field_name=request.field_name or "My Field",
        total_zones=len(recommendations),
        recommendations=recommendations,
        summary=summary,
    )


@router.get("/crops", tags=["Crop Planning"])
async def list_supported_crops():
    """Return the list of crops the model can recommend."""
    crops = get_supported_crops()
    return {"crops": crops, "total": len(crops)}


@router.get("/health", tags=["Crop Planning"])
async def health():
    return {"status": "ok", "pillar": "crop_planning"}
