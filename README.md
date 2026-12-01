# ALPHA MOVIE RECAP AI

Flutter Android app for shortening a user-provided movie file into a recap video.

## Current movie-processing flow

1. Select a video file stored on the Android device.
2. FFmpeg scans the source for visual scene changes.
3. The app samples detected cut points and extracts short clips from the original movie, retaining the source audio where available.
4. FFmpeg joins the selected clips into an MP4 recap that can be shared from the device.

The movie file is processed locally. The app does not download movies from third-party sites.

## Current limitations

- Scene selection currently uses FFmpeg scene-change detection and even sampling, not semantic AI understanding of plot importance.
- The AI plot-understanding and best-scene ranking stage is not implemented yet.
- Clip duration is currently fixed at five seconds per selected scene; the duration selector determines the target clip count.
- This is an initial working editing pipeline, not a final intelligent recap system. Test with a short MP4 first; large movie files require sufficient device storage and processing time.

## Optional script tools

The existing Gemini script generator remains available for text-based recap drafting. It is separate from the local movie trimming pipeline.

## Build

GitHub Actions workflow: Build ALPHA MOVIE RECAP AI APK. Download the alpha-movie-recap-ai-apk artifact after a successful run.
