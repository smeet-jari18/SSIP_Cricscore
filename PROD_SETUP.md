# Production Environment Setup Guide: CricScore

This guide documents the exact step-by-step procedure for provisioning, configuring, and deploying the production environment for CricScore using Firebase (`crickscore-prod`) on the Spark (free) plan.

---

## 1. Create Production Firebase Project

1. Navigate to the [Firebase Console](https://console.firebase.google.com/).
2. Click **Add project**.
3. Enter Project name: `crickscore-prod`.
4. (Optional) Enable Google Analytics for the project and select or create an Analytics account.
5. Click **Create project** and wait for provisioning to finish.

---

## 2. Provision Cloud Firestore

1. In the Firebase Console left navigation, select **Build > Firestore Database**.
2. Click **Create database**.
3. **Database ID**: Leave as `(default)`.
4. **Location**: Select `asia-south1` (Mumbai).
   > *Note*: Low latency for cricket tournaments and matches in the Indian subcontinent. Note that Firestore locations cannot be changed after creation.
5. **Security rules**: Select **Start in production mode** (all read/write access denied by default).
6. Click **Enable**.

---

## 3. Configure Firebase Authentication

1. In the Firebase Console, navigate to **Build > Authentication**.
2. Click **Get started**.
3. **Sign-in method > Email/Password**:
   - Enable **Email/Password**.
   - Leave **Email link (passwordless sign-in)** disabled.
   - Click **Save**.
4. **Sign-in method > Google**:
   - Enable **Google**.
   - Enter Support email for project.
   - Click **Save**.
5. **Settings > User actions**:
   - Ensure **Email enumeration protection** is **Enabled** (protects user privacy by standardizing error codes).
   - Verify Authorized Domains includes your app domain and `localhost`.

---

## 4. Register Android Production Application

1. In Project Overview, click the **Android** icon (`+ Add app`).
2. **Android package name**: `com.cricscore.app` (must match prod flavor without suffix).
3. **App nickname**: `CricScore Prod`.
4. **Debug signing certificate SHA-1**:
   - Run in terminal:
     ```powershell
     keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android -keypass android
     ```
   - Copy the `SHA-1` and `SHA-256` fingerprints into Firebase Console.
5. **Production Release Certificate**:
   - When generating your production release keystore:
     ```powershell
     keytool -list -v -keystore /path/to/upload-keystore.jks -alias upload
     ```
   - Add both the upload key SHA-1 and the Google Play App Signing key SHA-1 (found in Play Console under **Setup > App Integrity**).
6. Click **Register app**.
7. Download `google-services.json` and save it directly to:
   `cricscore_flutter/android/app/src/prod/google-services.json`.

---

## 5. Deploy Production Firestore Security Rules & Indexes

1. Ensure the Firebase CLI is logged in:
   ```powershell
   firebase login
   ```
2. Confirm `.firebaserc` maps `prod` to `crickscore-prod`:
   ```json
   {
     "projects": {
       "default": "crickscore-dev",
       "dev": "crickscore-dev",
       "prod": "crickscore-prod"
     }
   }
   ```
3. Run the automated deployment script:
   ```powershell
   .\scripts\deploy_rules.ps1 -Env prod
   ```
4. When prompted, type `DEPLOY-PROD` to confirm.
5. The script deploys `firebase/firestore.rules` and `firebase/firestore.indexes.json` to `crickscore-prod`.

---

## 6. Seed Super-Admin User

1. Create your administrator account using the app or Firebase Console Authentication tab.
2. Note your user UID (e.g., `abc123YourUidHere`).
3. In the Firestore Database tab, click **Start collection**:
   - Collection ID: `admins`
   - Document ID: `<YourUidHere>`
   - Fields:
     - `is_admin`: `boolean` -> `true`
     - `created_at`: `timestamp` -> Current timestamp
4. Save the document. Your UID now has system administrator permissions according to Firestore rules.

---

## 7. Budget Alerts & Quota Monitoring

1. Open the [Google Cloud Console Billing](https://console.cloud.google.com/billing).
2. Select the billing account associated with `crickscore-prod`.
3. Navigate to **Budgets & alerts** > **Create budget**.
4. Name: `CricScore Monthly Alert`.
5. Scope: Select project `crickscore-prod`.
6. Target amount: e.g. `$10.00` (or `₹800.00`).
7. Alert thresholds: Set notifications at **50%**, **80%**, and **100%**.
8. Email recipients: Specify project administrator email addresses.

