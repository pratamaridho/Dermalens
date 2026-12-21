from fastapi import FastAPI, UploadFile, File, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel
import os
from acne_pipeline import AcnePipeline

app = FastAPI(title="DermaLens GAGS Skin Analysis API")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Inisialisasi pipeline
# Pastikan model best_v11.pt dan face_landmarker.task tersedia
pipeline = AcnePipeline(
    yolo_model_path="best_v11.pt",
    landmarker_path="face_landmarker.task"
)

@app.get("/")
def read_root():
    return {"status": "ok", "message": "DermaLens GAGS AI API aktif"}

@app.post("/analyze")
def analyze_skin(file: UploadFile = File(...)):
    # Hapus validasi content_type, karena Flutter terkadang mengirim application/octet-stream
        
    try:
        contents = file.file.read()
        result = pipeline.analyze(contents)
        
        if "error" in result:
            raise HTTPException(status_code=400, detail=result["error"])
            
        return result
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Terjadi kesalahan server: {str(e)}")


