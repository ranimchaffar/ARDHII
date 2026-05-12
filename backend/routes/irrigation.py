from fastapi import APIRouter
from datetime import datetime

from schemas.irrigation import IrrigationRequest, IrrigationResponse, IrrigationMLResult
from models.irrigation.ml_service import get_ml_prediction, get_consensus
from models.irrigation.groq_service import build_prompt, call_groq

router = APIRouter(prefix="/irrigation", tags=["irrigation"])

@router.get("/health")
async def health():
    return {"status": "ok", "pillar": "irrigation",
            "timestamp": datetime.now().isoformat()}

@router.post("/predict", response_model=IrrigationResponse)
async def predict(data: IrrigationRequest):
    d       = data.dict()
    ml_prob = get_ml_prediction(d)
    deficit = d.get("cum_water_deficit_7d", d["ET0_7d"] - d["precip_7d"])
    consensus = get_consensus(
        ml_prob, deficit,
        d["available_water_capacity"],
        d["precip_7d"], d["humidity"]
    )
    prompt   = build_prompt(d, consensus)
    decision = await call_groq(prompt)

    return IrrigationResponse(
        status="success",
        station=d["station"],
        timestamp=datetime.now().isoformat(),
        ml=IrrigationMLResult(
            prob=round(ml_prob, 3),
            deficit=round(deficit, 1),
            awc=round(d["available_water_capacity"], 2),
            precip=round(d["precip_7d"], 1),
            consensus_irrigate=consensus["irrigate"],
            consensus_urgency=consensus["urgency"],
            consensus_liters=consensus["liters"],
        ),
        decision=decision,
    )
