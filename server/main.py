import asyncio
import ipaddress
import json
import os
import shutil
import socket
import tempfile
from pathlib import Path
from urllib.parse import urlparse

import yt_dlp
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import FileResponse
from google import genai
from pydantic import BaseModel, Field

app = FastAPI(title="ALPHA MOVIE RECAP AI API", version="1.0.0")
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=False,
    allow_methods=["GET", "POST"],
    allow_headers=["*"],
)

class RecapRequest(BaseModel):
    video_url: str = Field(min_length=8, max_length=2048)
    duration_minutes: int = Field(default=5, ge=1, le=20)

@app.get("/")
async def root():
    return {"app": "ALPHA MOVIE RECAP AI", "status": "online", "version": "1.0.0"}

@app.get("/health")
async def health():
    return {"ok": True}

def validate_public_url(value: str) -> str:
    parsed = urlparse(value)
    if parsed.scheme not in ("http", "https") or not parsed.hostname:
        raise HTTPException(status_code=400, detail="Masukkan link video HTTP atau HTTPS yang sah.")
    host = parsed.hostname.lower()
    if host in {"localhost", "localhost.localdomain"}:
        raise HTTPException(status_code=400, detail="Alamat lokal tidak diizinkan.")
    try:
        addresses = socket.getaddrinfo(host, parsed.port or (443 if parsed.scheme == "https" else 80))
        for item in addresses:
            ip = ipaddress.ip_address(item[4][0])
            if not ip.is_global:
                raise HTTPException(status_code=400, detail="Link harus mengarah ke sumber video publik.")
    except socket.gaierror:
        raise HTTPException(status_code=400, detail="Domain link video tidak dapat ditemukan.")
    return value

def download_video(url: str, folder: Path) -> Path:
    output = folder / "source.%(ext)s"
    options = {
        "outtmpl": str(output),
        "format": "best[ext=mp4]/best",
        "merge_output_format": "mp4",
        "noplaylist": True,
        "max_filesize": 2_000_000_000,
        "socket_timeout": 30,
        "retries": 2,
        "quiet": True,
        "no_warnings": True,
    }
    try:
        with yt_dlp.YoutubeDL(options) as ydl:
            info = ydl.extract_info(url, download=True)
            if info.get("duration") and info["duration"] > 4 * 60 * 60:
                raise HTTPException(status_code=413, detail="Durasi sumber dibatasi maksimal 4 jam.")
            requested = ydl.prepare_filename(info)
            candidates = [Path(requested), folder / "source.mp4"]
            candidates += list(folder.glob("source.*"))
            for candidate in candidates:
                if candidate.exists() and candidate.is_file() and candidate.stat().st_size:
                    if candidate.stat().st_size > 2_000_000_000:
                        raise HTTPException(status_code=413, detail="Ukuran video melebihi batas 2 GB.")
                    return candidate
    except HTTPException:
        raise
    except Exception as exc:
        raise HTTPException(status_code=422, detail=f"Video tidak dapat diakses dari link ini: {str(exc)[:350]}")
    raise HTTPException(status_code=422, detail="Sumber tidak menghasilkan file video yang dapat diproses.")

def analyze_video(video_path: Path, duration_minutes: int) -> list[dict]:
    api_key = os.getenv("GEMINI_API_KEY")
    if not api_key:
        raise HTTPException(status_code=503, detail="Server belum memiliki GEMINI_API_KEY.")
    client = genai.Client(api_key=api_key)
    uploaded = None
    try:
        uploaded = client.files.upload(file=str(video_path))
        for _ in range(90):
            state = getattr(uploaded.state, "name", str(uploaded.state))
            if state == "ACTIVE":
                break
            if state == "FAILED":
                raise HTTPException(status_code=502, detail="Gemini gagal memproses video sumber.")
            import time
            time.sleep(2)
            uploaded = client.files.get(name=uploaded.name)
        else:
            raise HTTPException(status_code=504, detail="Analisis video melewati batas waktu.")
        prompt = f"""
Tonton dan pahami VIDEO LENGKAP yang dilampirkan, termasuk urutan visual, dialog/audio, karakter, konflik, dan perkembangan cerita.
Bertindak sebagai editor film profesional yang membuat recap menggunakan CUplikan ASLI dari video sumber.
Target durasi hasil: sekitar {duration_minutes} menit.
Keluarkan HANYA JSON valid dengan bentuk:
{{"segments":[{{"start":12.5,"end":24.0,"title":"...","reason":"..."}}]}}
Pilih banyak rentang pendek yang secara bersama menceritakan alur film secara koheren dari awal sampai akhir, termasuk pengenalan, pemicu konflik, perkembangan, titik balik, klimaks, dan penyelesaian.
Pertahankan urutan kronologis. Rentang harus benar-benar berada dalam video dan tidak tumpang tindih. Hindari kredit pembuka/penutup, layar kosong, dan adegan berulang. Pilih rentang yang memuat aksi atau informasi cerita, bukan hanya satu frame.
Jangan mengarang adegan atau timestamp. Jumlah total durasi rentang mendekati target {duration_minutes * 60} detik; toleransi ±15 persen. Setiap segmen minimal 3 detik.
"""
        response = client.models.generate_content(
            model="gemini-2.5-flash",
            contents=[uploaded, prompt],
            config={"response_mime_type": "application/json", "temperature": 0.2},
        )
        payload = json.loads(response.text or "{}")
        segments = payload.get("segments", [])
        cleaned = []
        for item in segments:
            start, end = float(item["start"]), float(item["end"])
            if start >= 0 and end > start + 2 and end <= 4 * 60 * 60:
                cleaned.append({"start": start, "end": end})
        cleaned.sort(key=lambda item: item["start"])
        if len(cleaned) < 3:
            raise HTTPException(status_code=502, detail="AI belum menemukan cukup cuplikan cerita yang valid. Coba link video lain.")
        return cleaned
    finally:
        if uploaded is not None:
            try:
                client.files.delete(name=uploaded.name)
            except Exception:
                pass

def render_recap(source: Path, segments: list[dict], folder: Path) -> Path:
    import subprocess
    clips = []
    for index, segment in enumerate(segments):
        clip = folder / f"clip_{index:03d}.mp4"
        duration = segment["end"] - segment["start"]
        command = [
            "ffmpeg", "-hide_banner", "-loglevel", "error", "-y",
            "-ss", str(segment["start"]), "-i", str(source), "-t", str(duration),
            "-map", "0:v:0", "-map", "0:a:0?",
            "-vf", "scale=1280:720:force_original_aspect_ratio=decrease,pad=1280:720:(ow-iw)/2:(oh-ih)/2,setsar=1",
            "-c:v", "libx264", "-preset", "veryfast", "-crf", "23",
            "-c:a", "aac", "-b:a", "128k", "-ar", "44100",
            "-avoid_negative_ts", "make_zero", "-movflags", "+faststart", str(clip),
        ]
        result = subprocess.run(command, capture_output=True, text=True, timeout=300)
        if result.returncode != 0 or not clip.exists() or clip.stat().st_size == 0:
            raise HTTPException(status_code=502, detail=f"Gagal memotong adegan {index + 1}: {result.stderr[-300:]}")
        clips.append(clip)
    listing = folder / "concat.txt"
    listing.write_text("\n".join(f"file '{clip.as_posix()}'" for clip in clips), encoding="utf-8")
    output = folder / "ALPHA_MOVIE_RECAP.mp4"
    result = subprocess.run(
        ["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-f", "concat", "-safe", "0",
         "-i", str(listing), "-c", "copy", "-movflags", "+faststart", str(output)],
        capture_output=True, text=True, timeout=300,
    )
    if result.returncode != 0 or not output.exists() or output.stat().st_size == 0:
        raise HTTPException(status_code=502, detail=f"Gagal menggabungkan cuplikan: {result.stderr[-300:]}")
    return output

@app.post("/api/recap/from-url")
async def recap_from_url(payload: RecapRequest):
    url = validate_public_url(payload.video_url)
    workdir = Path(tempfile.mkdtemp(prefix="alpha-recap-"))
    try:
        source = await asyncio.to_thread(download_video, url, workdir)
        segments = await asyncio.to_thread(analyze_video, source, payload.duration_minutes)
        output = await asyncio.to_thread(render_recap, source, segments, workdir)
        return FileResponse(
            output,
            media_type="video/mp4",
            filename="ALPHA_MOVIE_RECAP.mp4",
            background=None,
        )
    except HTTPException:
        shutil.rmtree(workdir, ignore_errors=True)
        raise
    except Exception as exc:
        shutil.rmtree(workdir, ignore_errors=True)
        raise HTTPException(status_code=500, detail=f"Pemrosesan recap gagal: {str(exc)[:400]}")
