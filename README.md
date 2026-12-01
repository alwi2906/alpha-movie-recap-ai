# ALPHA MOVIE RECAP AI

A Flutter Android app foundation for creating original movie-recap scripts and videos.

## Current status

This is the first app scaffold. The current build provides the Indonesian interface and a local demo storyboard flow. It does **not** yet connect to a real AI model, fetch movie files, or render finished videos.

## Planned workflow

1. Enter a movie title and optional notes or a source URL.
2. Generate an original recap script and scene plan.
3. Review and edit narration and scene descriptions.
4. Generate original visuals and narration through configured providers.
5. Render and export the finished video.

The app is designed for transformative commentary and original visuals. Only use film material that you have the rights or permission to use; a URL is treated as reference information, not permission to download or reproduce a film.

## Build Android APK

GitHub Actions workflow: **Build ALPHA MOVIE RECAP AI APK**.

Open the repository's **Actions** tab, select the workflow, and run it. When the run succeeds, download the APK from the workflow artifact named `alpha-movie-recap-ai-apk`.

## Development

- Flutter stable
- Dart SDK >=3.4.0 <4.0.0
- Android APK build via GitHub Actions
