# Google Play Release & Deployment Guide

This guide details the exact steps to build, sign, configure, and publish **CricScore** to the Google Play Store on Android.

---

## 1. Keystore Generation (One-Time)

Generate an upload key using the Java `keytool` utility:

```bash
keytool -genkey -v -keystore android/app/upload-keystore.jks -storetype JKS -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

Keep your keystore file and passwords safe. **Do not commit `upload-keystore.jks` to source control.**

---

## 2. Configure `android/key.properties`

Create a file named `android/key.properties` in the project root with the following structure:

```properties
storePassword=YOUR_STORE_PASSWORD
keyPassword=YOUR_KEY_PASSWORD
keyAlias=upload
storeFile=upload-keystore.jks
```

> **Note**: `android/app/build.gradle.kts` has a built-in fallback: if `key.properties` is missing, it will use debug keys for development and test builds.

---

## 3. Register SHA-1 & SHA-256 with Firebase & Google Cloud

### Step A: Extract Fingerprints from Upload Keystore
```bash
keytool -list -v -keystore android/app/upload-keystore.jks -alias upload
```

### Step B: Add Fingerprints to Firebase Console
1. Go to [Firebase Console](https://console.firebase.google.com/) -> **Project Settings** -> **General**.
2. Scroll to **Your apps** -> Select `com.cricscore.app` (Android).
3. Click **Add fingerprint** and add:
   - Upload Keystore **SHA-1**
   - Upload Keystore **SHA-256**
4. (Optional) Re-download `google-services.json` and replace `android/app/google-services.json`.

### Step C: Google Play App Signing (Post-Upload)
When you upload your first AAB to Google Play Console:
1. Navigate to **Google Play Console** -> **Setup** -> **App Integrity** -> **App signing**.
2. Copy the **App signing key certificate SHA-1** fingerprint.
3. Paste this SHA-1 into Firebase Console under the same Android app. This enables Google Sign-In and Firebase Phone/Auth verification on production installs downloaded from Play Store.

---

## 4. Firebase App Check (Play Integrity Provider)

To protect Firestore from unauthorized API clients:
1. Go to **Firebase Console** -> **App Check**.
2. Under **Apps**, select your Android app (`com.cricscore.app`).
3. Select **Play Integrity** as the attestation provider.
4. Input your Google Play package name and link with Google Play Console.
5. Set token TTL (default 1 hour).
6. Enable enforcement on Cloud Firestore.

---

## 5. Build the Release Android App Bundle (AAB)

Run the following commands in `cricscore_flutter/`:

```bash
flutter clean
flutter pub get
flutter build appbundle --release
```

- **Output Path**: `build/app/outputs/bundle/release/app-release.aab`
- **Optimizations**: R8 shrinking and minification (`isMinifyEnabled = true`, `isShrinkResources = true`) are configured automatically using `android/app/proguard-rules.pro`.

---

## 6. Google Play Store Console Setup

### App Identity
- **App Name**: `CricScore`
- **Default Language**: `en-US` (English)
- **Secondary Language**: `hi-IN` (Hindi)
- **Category**: `Sports`
- **Tags**: Cricket, Scorecard, Tournament, Live Score, Cricket Scorer

### Store Listing Copy
Refer to [STORE_LISTING.md](./STORE_LISTING.md) for full English and Hindi title, short description, long description, feature bullets, and keyword lists.

### Legal & Policy Compliance
- **Privacy Policy URL**: Provide hosted link from `docs/legal/privacy_policy.md` or Firebase Hosting.
- **Account Deletion URL**: Provide hosted link from `ACCOUNT_DELETION.md`.
- **Data Safety Form**: Fill using declarations specified in [DATA_SAFETY.md](./DATA_SAFETY.md).

### Testing Tracks
1. Upload `app-release.aab` to **Internal testing** or **Closed testing**.
2. Test on physical device:
   - App install and splash screen
   - Google Sign-In and Email/Password sign up
   - Offline match scoring and background sync
   - Language switching between English and Hindi
   - Account deletion cascade
3. Promote from Closed testing to **Production**.

