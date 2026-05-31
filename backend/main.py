from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from features.free_text.router import router as free_text_router
from features.guided_selection.router import router as guided_router

app = FastAPI(title="Cybercrime Legal Assistant API")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(free_text_router)
app.include_router(guided_router)


@app.get("/")
def root():
    return {"message": "Backend is running"}