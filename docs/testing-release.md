# Testing release — 2026-11-18

- iOS latest local working tree archived with Xcode, version 1.0 build 1, bundle com.congolingo.loba, team BR3M97LSTW (Edoka Minoko).
- Uploaded to App Store Connect successfully. Xcode Organizer status: Uploaded with warnings. The warning concerns a future April 2027 SDK requirement; no upload rejection.
- App record created by Xcode as `Loba: Lingala & Swahili` because `Loba` was already in use. Device app name unchanged.
- App Store Connect browser session expired. Processing, tester groups, external beta review and country availability are NOT yet verified/configured.
- User requests every supported country, explicitly including DRC. Do not report worldwide availability as complete until settings are saved and verified.
- Google Play app creation form prepared in Webynn account 5062008803003862618: Loba, com.congolingo.loba (availability confirmed), English US, App, Free. Policy and US export declarations remain unchecked, requiring account-holder confirmation.
- Android release bundle built successfully in Android Studio from ios-heritage/android, version 1.0 code 1. Signed and jarsigner-verified at `ios-heritage/android/app/build/outputs/bundle/release/loba-1.0-1-signed.aab` relative to workspace. NOT uploaded yet.
- Android upload signing material is stored in the private workspace-level `release-signing` folder outside Git (directory mode 700, files 600). Never commit, print or upload the private key/password; preserve and back up securely for future uploads.
- Native source changes from prior work remain preserved; no native source commits were made in this release turn.
