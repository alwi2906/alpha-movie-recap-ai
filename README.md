# ALPHA MOVIE RECAP AI

Flutter Android app for turning a user-provided movie file into a shorter recap video.

## Movie recap pipeline

1. Select a video file stored on the Android device.
2. FFmpeg detects scene changes and extracts a set of representative frames across the movie.
3. Gemini Flash analyzes those frames and ranks the most important moments for a recap.
4. FFmpeg cuts the selected moments from the original movie, retains source audio where available, and joins the clips into an MP4.
5. Share the exported MP4 from the device.

The original movie is processed locally for scene detection and editing. Only sampled still frames are sent to Firebase AI Logic / Gemini for scene ranking. Configure Firebase AI Logic and App Check in the app before using AI ranking. Model usage may be subject to Google AI quotas or charges depending on the Firebase/Google AI account; do not enable paid billing without reviewing costs.

## Current limitations

- AI ranks sampled frames, not every frame or the complete soundtrack; it can miss plot details that are not visible in sampled images.
- Output duration is approximate because the editor uses a fixed number of selected scenes and distributes the target duration across those clips.
- Test with a short MP4 first. Long source videos need device storage and processing time.
- The app does not download films from third-party sites. Use video files you are authorized to edit.

## Optional text tools

The Gemini script generator remains available as a separate text-based feature.

## Build

GitHub Actions workflow: Build ALPHA MOVIE RECAP AI APK. Download the alpha-movie-recap-ai-apk artifact after a successful run.
