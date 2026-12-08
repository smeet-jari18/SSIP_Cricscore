# Google Play Data Safety Form Guide for CricScore

Use this document to answer the **Data safety** questionnaire in the Google Play Console accurately.

---

## 1. Overview Questions

| Question | Recommended Answer | Details |
| :--- | :--- | :--- |
| **Does your app collect or share any user data?** | **Yes** | App collects account, profile, match scoring, and diagnostic data. |
| **Is all of the user data collected encrypted in transit?** | **Yes** | All network traffic uses HTTPS/TLS. |
| **Do you provide a way for users to request data deletion?** | **Yes** | In-app deletion via Profile $\rightarrow$ Delete Account and web/email path. |
| **Do you have a deletion URL?** | **Yes** | Use your GitHub Pages URL for `ACCOUNT_DELETION.md`. |

---

## 2. Detailed Data Types & Purpose Mapping

### Data Type 1: Personal Info — Name
- **Collected?** Yes
- **Shared?** No (only displayed to other players as your cricketer name)
- **Ephemeral?** No (persisted in Firestore `users/{uid}`)
- **Required or Optional?** Required for account creation
- **Purposes:**
  - App functionality (displays your name on match scorecards and player roster)
  - Account management
- **Deletion:** Deleted upon account deletion request.

---

### Data Type 2: Personal Info — Email address
- **Collected?** Yes
- **Shared?** No (private to the user)
- **Ephemeral?** No (persisted in Firebase Auth & Firestore `users/{uid}`)
- **Required or Optional?** Required for login and account recovery
- **Purposes:**
  - App functionality (authentication, account login, email verification)
  - Account management
- **Deletion:** Deleted upon account deletion request.

---

### Data Type 3: Personal Info — Phone number
- **Collected?** Yes (Optional)
- **Shared?** No (strictly private to owner, protected by Firestore security rules)
- **Ephemeral?** No (stored in user profile document if provided)
- **Required or Optional?** **Optional** (only collected inside Edit Profile, never required for signup or login)
- **Purposes:**
  - Account management
- **Deletion:** Deleted upon profile edit or account deletion.

---

### Data Type 4: Personal Info — User IDs (Player ID / Firebase UID)
- **Collected?** Yes
- **Shared?** No (Player ID is shared publicly by user to join squads)
- **Ephemeral?** No
- **Required or Optional?** Required
- **Purposes:**
  - App functionality (unique player identifier to connect with teams without sharing phone numbers)
  - Account management
- **Deletion:** Deleted upon account deletion request.

---

### Data Type 5: App Info & Performance — Crash logs
- **Collected?** Yes (via Firebase Crashlytics)
- **Shared?** No
- **Ephemeral?** No (retained for 90 days in Firebase Console)
- **Required or Optional?** Required for crash diagnostics
- **Purposes:**
  - Analytics & Diagnostics (fixing app crashes, ANRs, memory leaks)
- **User identifier:** Anonymized hash, no email or personal information attached.

---

### Data Type 6: App Info & Performance — Diagnostics (Telemetry)
- **Collected?** Yes (Optional)
- **Shared?** No
- **Required or Optional?** **Optional** (controlled by Profile switch "Share anonymous usage data", default OFF)
- **Purposes:**
  - Analytics (understanding feature usage and improving app performance)

---

### Data Type 7: Photos & Videos (Camera)
- **Collected?** No (The Camera is accessed strictly on-device to scan QR codes with `mobile_scanner`. Images are NOT uploaded, recorded, or saved to any server).
- **In Play Console:** Mark **"No"** for photo collection since QR camera frames are processed locally in volatile memory and never retained or uploaded.

---

### Data Type 8: Location
- **Collected?** No. CricScore does not request `ACCESS_FINE_LOCATION` or `ACCESS_COARSE_LOCATION`. Ground locations are user-entered plain text strings (e.g. "Shivaji Park").

---

### Data Type 9: Financial Info
- **Collected?** No. Free app, no in-app purchases or payment processing in this build.

---

## 3. Summary Checksheet for Play Console Submission
- [x] Data is encrypted in transit using HTTPS/TLS.
- [x] Account deletion is available both in-app and via external URL.
- [x] No personal data is sold to third parties or data brokers.
- [x] Camera access is on-device only for QR scanning.
- [x] Phone number is strictly optional.

