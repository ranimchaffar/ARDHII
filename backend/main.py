from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from routes.crop import router as crop_router

app = FastAPI(
    title="ARDHI API",
    description="AI-powered agricultural decision platform — Crop & Land Planning",
    version="1.0.0",
)

# Allow all origins so Flutter Web (Chrome) can call the API
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=False,   # must be False when allow_origins=["*"]
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(crop_router)


@app.get("/", tags=["Root"])
async def root():
    return {
        "platform": "ARDHI",
        "version": "1.0.0",
        "pillars": ["crop_planning"],
        "docs": "/docs",
    }


if __name__ == "__main__":
    import uvicorn
    uvicorn.run("main:app", host="0.0.0.0", port=8000, reload=True)