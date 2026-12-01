# ALPHA MOVIE RECAP AI

Flutter Android app for creating original movie-recap scripts with Gemini through Firebase AI Logic.

## Current functionality

- Indonesian movie recap script generator.
- Android text-to-speech narration and MP4 export prototype using FFmpeg.
- Original CGI visual generation through Gemini Nano Banana 2.1 (requires Firebase Blaze billing).
- User-provided movie title, synopsis, and target duration.
- Direct Gemini access through the Firebase AI Logic Flutter SDK.
- Firebase configuration is entered in the app and stored locally on the device.
- Firebase App Check debug-token support for private testing.

## Firebase setup

1. Create a Firebase project at https://console.firebase.google.com/.
2. In the Firebase console, open **AI > AI Logic** and select **Get started**.
3. Choose **Gemini Developer API** for the no-cost getting-started option. Follow the guided setup to enable Firebase AI Logic.
4. Register an Android app with this package name:

   `com.alphacgiai.alpha_movie_recap_ai`

5. The registered Firebase Android app configuration is prefilled in the app (API key, App ID, Project ID, and Messaging Sender ID).
6. In **App Check > Apps**, open the Android app's debug-token management.
7. In ALPHA MOVIE RECAP AI, open Settings, generate an App Check debug token, copy it, and register it in Firebase Console.
8. Save the registered debug token in the app settings.
9. Generate a recap script.

The app uses the Gemini Flash model configured in `lib/main.dart` through Firebase AI Logic. The Firebase configuration is not a Gemini API key. Do not commit App Check debug tokens or other secrets to the repository. Debug tokens are for private testing only; before public distribution, switch to Play Integrity App Check and remove debug-token support.

## Build Android APK

GitHub Actions workflow: **Build ALPHA MOVIE RECAP AI APK**.

Open the repository's **Actions** tab. When a run succeeds, download the artifact named `alpha-movie-recap-ai-apk`.

## Current limitations

The first MP4 renderer currently combines one generated or supplied still image with Android text-to-speech narration and a slow zoom effect. It is not yet a full multi-scene film recap: storyboard generation, multiple scene visuals, transitions, captions, and end-to-end device testing remain in development. Gemini Nano Banana image generation requires the Firebase Blaze pay-as-you-go plan and may incur charges; do not enable billing unless you accept those costs. Android text-to-speech and local FFmpeg rendering are designed to run on-device. The app does not download movie files or reproduce copyrighted film footage.
