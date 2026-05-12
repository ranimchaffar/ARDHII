from pydantic import BaseModel

class IrrigationRequest(BaseModel):
    station: str
    temperature_mean: float
    precip_7d: float
    ET0_7d: float
    humidity: float
    available_water_capacity: float
    cum_water_deficit_7d: float
    Kc: float = 0.75
    radiation: float = 12.0
    dayofyear: int = 180
    soil_plant_ratio: float = 0.42
    temp_mean_lag1: float = 0.0
    precip_lag1: float = 0.0
    Kc_lag1: float = 0.75
    crop_olives: int = 1
    month: int = 6

class IrrigationMLResult(BaseModel):
    prob: float
    deficit: float
    awc: float
    precip: float
    consensus_irrigate: bool
    consensus_urgency: str
    consensus_liters: str

class IrrigationResponse(BaseModel):
    status: str
    station: str
    timestamp: str
    ml: IrrigationMLResult
    decision: str
