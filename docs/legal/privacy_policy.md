# Privacy Policy for CricScore

**Last Updated:** November 13, 2026  
**Effective Date:** November 13, 2026  
**Entity Name:** [LEGAL_ENTITY_NAME_PLACEHOLDER] ("we", "our", or "us")  
**Contact Email:** [CONTACT_EMAIL_PLACEHOLDER] (e.g., support@cricscore.app)

---

## 1. Introduction
Welcome to **CricScore**. This Privacy Policy explains how we collect, use, store, and protect your personal information when you use the CricScore mobile application and associated services.

By using CricScore, you agree to the collection and use of information in accordance with this policy. If you do not agree with any part of this policy, please do not use our application.

---

## 2. Information We Collect

### A. Personal Information You Provide
- **Account Registration & Authentication:** When you create an account using Email/Password or Google Sign-In, we collect your display name, email address, and authentication user ID (UID).
- **Optional Contact Information:** You may optionally provide a phone number inside your cricketer profile. This phone number is strictly optional, stored privately in your user profile, never used for login, and never exposed in public search or to other players.
- **Unique Player ID:** Every user is assigned a unique, random alphanumeric Player ID (e.g., `CS-XXXXXX`). This ID is used by team captains and scorers to invite you to rosters without exposing your email or phone number.
- **Cricketer Profile Attributes:** Preferred batting style (right/left hand), bowling style, playing role (batsman, bowler, all-rounder, wicket-keeper).

### B. Cricket Activity & User-Generated Content
- **Match Scoring & Ball-by-Ball Data:** Runs, wickets, balls faced, overs bowled, dismissal types, extras (wides, no balls, byes, leg byes), fielding actions (catches, stumpings, run outs).
- **Teams & Tournaments:** Team names, squad rosters, tournament fixtures, and points standings.
- **Ground Bookings (where enabled):** Booking dates, time slots, and ground preferences.

### C. Technical & Diagnostic Information
- **Device & App Diagnostics:** Device model, operating system version, app version (`1.0.0+1`), and anonymized crash stack traces collected via Firebase Crashlytics to resolve crashes and stability issues.
- **Anonymous Usage Telemetry:** If enabled by the user in Profile settings (default is OFF), non-identifying telemetry to measure feature usage and performance.

---

## 3. How We Use Your Information
We use your information strictly for:
1. Authenticating your identity and preventing unauthorized access.
2. Managing your cricket matches, teams, tournaments, and career statistics.
3. Facilitating team invitations and player additions via Player ID or QR code without sharing contact details.
4. Synchronizing match scores locally and to Firestore for live spectator viewing.
5. Diagnosing app crashes and improving overall performance.

---

## 4. Third-Party Services
We use reputable service providers that adhere to industry security standards:
- **Firebase Authentication (Google LLC):** Manages user sign-in securely.
- **Cloud Firestore (Google LLC):** Stores match scores, player stats, team rosters, and tournaments.
- **Google Sign-In:** Allows one-tap sign-in with your Google account.
- **Firebase Crashlytics (Google LLC):** Captures anonymized crash reports. No personal data or emails are sent with crash logs.
- **Firebase App Check:** Validates legitimate app requests via Google Play Integrity.

---

## 5. Data Sharing & Disclosure
- **Public / Spectator Information:** Match scores, player stats, team names, and tournament standings are viewable by other players and spectators of your matches. Your Player ID is visible on your shared profile.
- **Private Information:** Your email address, password hash, and optional phone number are **never** shared with third parties or other players.
- **Legal Compliance:** We do not sell your personal data. We only disclose information if required by law or a valid legal process.

---

## 6. Data Security & Encryption
- All data in transit between your mobile device and our cloud servers is encrypted using standard **Transport Layer Security (TLS/HTTPS)**.
- Firestore Security Rules enforce strict access controls: only match scorers can record ball-by-ball actions, and private user profile fields are readable only by the authenticated owner.

---

## 7. Account & Data Deletion
You have the absolute right to delete your account and associated personal data at any time.

- **In-App Deletion:** Navigate to **Profile** $\rightarrow$ **Delete Account**. After confirming your identity (re-authentication), your profile (`users/{uid}`), unique player code (`player_codes/{code}`), team memberships, and join requests are permanently and irreversibly deleted.
- **Historical Match Records:** For the integrity of cricket scorecards played with other people, ball-by-ball match records survive, but your personal profile is replaced with a generic "Deleted user" reference.
- **Web Deletion Request:** If you cannot access the app, you may request deletion by following the instructions at `ACCOUNT_DELETION.md` or emailing `[CONTACT_EMAIL_PLACEHOLDER]`.

---

## 8. Children's Privacy
CricScore does not knowingly collect personal identifiable information from children under the age of 13. If you believe a child has provided us with personal information, please contact us immediately.

---

## 9. Changes to This Privacy Policy
We may update our Privacy Policy periodically. Any updates will be posted on this page with a revised "Last Updated" date.

---

## 10. Contact Us
For any privacy questions or data requests, contact us at:  
**Entity:** [LEGAL_ENTITY_NAME_PLACEHOLDER]  
**Email:** [CONTACT_EMAIL_PLACEHOLDER]

