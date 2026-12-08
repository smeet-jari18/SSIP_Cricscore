# Google Sign-In Setup & Verification Checklist

This checklist documents the exact steps required to ensure Google Sign-In operates reliably across both **Development** (`dev`) and **Production** (`prod`) flavors on Android.

---

## 1. Flavors & Package Identifiers

| Flavor | Package Name (`applicationId`) | Keystore | SHA-1 Fingerprint Location | Target Firebase Project |
| :--- | :--- | :--- | :--- | :--- |
| **Dev** | `com.cricscore.app.dev` | Android Debug Keystore | Local `~/.android/debug.keystore` | `cricscore-dev` |
| **Prod** | `com.cricscore.app` | Release / Upload Keystore + Google Play App Signing | Local release keystore + Google Play Console | `cricscore-prod` |

---

## 2. Generating SHA-1 Fingerprints on Windows

Run Gradle `signingReport` directly from the `android` folder in PowerShell:

```powershell
cd C:\cricscores\cricscore_flutter\android
.\gradlew signingReport
```

Look for:
- **`Variant: devDebug` / `Variant: prodDebug`**:
  ```
  SHA1: 5E:8F:16:06:2E:A3:CD:2C:4A:0D:54:78:76:BA:A6:F3:8C:AB:F6:25
  ```
- **`Variant: prodRelease`**:
  Extract the SHA-1 from your release upload keystore using Java `keytool`:
  ```powershell
  keytool -list -v -keystore path\to\upload-keystore.jks -alias your-key-alias
  ```

---

## 3. Adding SHA-1 Fingerprints in Firebase Console

1. Open [Firebase Console](https://console.firebase.google.com/).
2. Select your project (`cricscore-dev` for development, `cricscore-prod` for production).
3. Navigate to **Project Settings** (Gear icon) > **General** > **Your apps** > **Android app**.
4. Check the package name:
   - For dev: must match `com.cricscore.app.dev` exactly.
   - For prod: must match `com.cricscore.app` exactly.
5. Click **Add fingerprint**:
   - Paste the `SHA-1` fingerprint.
   - Paste the `SHA-256` fingerprint (recommended).
6. **For Google Play Store Releases (Prod only)**:
   - In [Google Play Console](https://play.google.com/console), go to **Release** > **Setup** > **App integrity** > **App signing**.
   - Copy the **App signing key certificate SHA-1 fingerprint**.
   - Add this SHA-1 to the Firebase Android app in addition to your upload key SHA-1!

---

## 4. Web Client ID (`serverClientId`) Configuration

Firebase Authentication uses a **Web Client ID** to exchange the Google OAuth ID token with Firebase Auth.

1. In Firebase Console, go to **Authentication** > **Sign-in method** > **Google**.
2. Expand the **Web SDK configuration** section.
3. Copy the **Web client ID** (format: `1234567890-abcdefg.apps.googleusercontent.com`).
4. In the Flutter project, ensure this value is set in:
   - `lib/core/config/app_config.dart` (`googleServerClientId`)
5. On app initialization in `lib/main.dart`:
   ```dart
   await GoogleSignIn.instance.initialize(
     serverClientId: AppConfig.googleServerClientId,
   );
   ```

---

## 5. `google-services.json` Placement

Download the updated `google-services.json` from Firebase Console whenever you add a new SHA-1:
- For dev: `android/app/src/dev/google-services.json`
- For prod: `android/app/src/prod/google-services.json` (or root `android/app/google-services.json`)

---

## 6. Error Codes & Diagnostics Quick Reference

When debugging Google Sign-In issues in debug mode (`flutter run --flavor dev`):

| Error Code / Message | Root Cause | Solution |
| :--- | :--- | :--- |
| **ApiException 10 (`DEVELOPER_ERROR`)** | SHA-1 fingerprint missing or mismatched in Firebase Console / Google Cloud Console. | Run `signingReport`, add the debug SHA-1 to the Android app in Firebase Console, redownload `google-services.json`. |
| **ApiException 12500 (`SIGN_IN_FAILED`)** | Google Play Services outdated or Google Cloud OAuth consent screen misconfigured. | Update Google Play Services on emulator/device; verify Support Email is set in OAuth Consent Screen. |
| **ApiException 12501 (`SIGN_IN_CANCELLED`)** | User dismissed or closed the Google Sign-In account chooser dialog. | Normal user interaction. Handled gracefully; no error message shown. |
| **`network_error`** | Device lost internet or Firebase Auth endpoints unreachable. | Verify WiFi / mobile data connection and retry. |
| **`account-exists-with-different-credential`** | Email is already registered with Email/Password. | Prompt user to sign in with password first. |
