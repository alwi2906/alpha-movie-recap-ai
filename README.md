# ALPHA MOVIE RECAP AI

Android app and API for creating a short MP4 recap from a user-provided video link.

## Intended flow

1. User pastes a video URL in the Android app.
2. The API retrieves an accessible, non-DRM source using yt-dlp.
3. Gemini analyzes the complete uploaded video and returns chronological story-relevant time ranges.
4. FFmpeg cuts those original sections and joins them into an MP4.
5. The Android app downloads and shares the finished recap.

Use only videos you own or are authorized to edit. The service does not bypass DRM, paywalls, login restrictions, or private access controls. Some platforms block automated downloads; those links will fail.

## API deployment

The `server/` directory contains a Dockerized FastAPI service with FFmpeg, yt-dlp, and Gemini video analysis.

Deploy with the Render Blueprint in `render.yaml`. Set `GEMINI_API_KEY` in the Render service environment before processing videos. The free Render instance may sleep and has limited memory/CPU; long films may require a paid instance. Do not enable paid resources without reviewing the cost first.

API endpoint: `POST /api/recap/from-url`

Request JSON:
```json
{"video_url":"https://example.com/video.mp4","duration_minutes":5}
```

Response: `video/mp4`.

## Android

The app UI accepts a video link and target recap duration. Set the API endpoint at build time with:

```sh
flutter build apk --release --dart-define=ALPHA_RECAP_API_URL=https://YOUR-RENDER-SERVICE.onrender.com
```
