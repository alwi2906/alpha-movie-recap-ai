import os
from typing import Optional

import httpx
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field

app = FastAPI(title="ALPHA MOVIE RECAP AI API", version="0.2.0")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=False,
    allow_methods=["GET", "POST"],
    allow_headers=["*"],
)

class RecapRequest(BaseModel):
    title: str = Field(min_length=1, max_length=180)
    notes: Optional[str] = Field(default="", max_length=12000)
    duration: str = Field(default="5 menit", max_length=30)
    language: str = Field(default="Bahasa Indonesia", max_length=40)

@app.get("/")
async def root():
    return {"app": "ALPHA MOVIE RECAP AI", "status": "online", "version": "0.2.0"}

@app.get("/health")
async def health():
    return {"ok": True}

@app.post("/api/recap")
async def create_recap(payload: RecapRequest):
    api_key = os.getenv("GEMINI_API_KEY")
    if not api_key:
        raise HTTPException(status_code=503, detail="Server belum dikonfigurasi dengan GEMINI_API_KEY.")

    prompt = f"""
Kamu adalah penulis naskah video esai dan recap film. Buat naskah dalam {payload.language}.
Judul film: {payload.title}
Durasi target: {payload.duration}
Informasi atau sinopsis yang diberikan pengguna:
{payload.notes or "Belum ada sinopsis. Jangan mengarang detail plot spesifik yang tidak diketahui; minta bahan cerita atau tulis kerangka yang jelas menandai bagian yang perlu dilengkapi."}

Buat hasil yang terstruktur:
1. Judul video dan hook pembuka.
2. Premis singkat dan pengenalan tokoh.
3. Alur cerita dalam beberapa babak, hanya berdasarkan informasi yang tersedia.
4. Momen konflik dan klimaks.
5. Penutup, interpretasi, dan ajakan berdiskusi.
6. Saran visual orisinal per babak (bukan menyalin frame film).
7. Perkiraan durasi tiap bagian.

Gunakan kalimat narasi orisinal, jangan menyalin dialog, subtitle, atau naskah film.
Jangan mengklaim telah menonton atau mengambil file film. Jika informasi kurang, tandai fakta yang perlu diverifikasi.
"""

    url = "https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash:generateContent"
    headers = {"x-goog-api-key": api_key, "Content-Type": "application/json"}
    body = {
        "contents": [{"parts": [{"text": prompt}]}],
        "generationConfig": {"temperature": 0.7, "maxOutputTokens": 6000}
    }
    try:
        async with httpx.AsyncClient(timeout=90) as client:
            response = await client.post(url, headers=headers, json=body)
        if response.status_code >= 400:
            detail = "Gemini API menolak permintaan. Periksa model, kuota, dan API key di Google AI Studio."
            try:
                detail = response.json().get("error", {}).get("message", detail)
            except Exception:
                pass
            raise HTTPException(status_code=502, detail=detail)
        data = response.json()
        candidates = data.get("candidates", [])
        parts = candidates[0].get("content", {}).get("parts", []) if candidates else []
        text = "\n".join(p.get("text", "") for p in parts if p.get("text"))
        if not text:
            raise HTTPException(status_code=502, detail="Gemini tidak mengembalikan naskah. Coba lagi.")
        return {"ok": True, "model": "gemini-3.5-flash", "script": text}
    except httpx.TimeoutException:
        raise HTTPException(status_code=504, detail="Permintaan ke Gemini melewati batas waktu.")
    except httpx.RequestError:
        raise HTTPException(status_code=502, detail="Server tidak dapat menghubungi Gemini API.")
