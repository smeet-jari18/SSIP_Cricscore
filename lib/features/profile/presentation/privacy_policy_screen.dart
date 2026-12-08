import 'package:flutter/material.dart';
import 'package:cricscore_flutter/core/theme/app_colors.dart';
import 'package:cricscore_flutter/l10n/app_localizations.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n?.profilePrivacyPolicy ?? 'Privacy Policy'),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        children: [
          _buildCard(
            context,
            isDark: isDark,
            title: '1. Introduction & Overview',
            content:
                'CricScore values your privacy. We are committed to protecting your personal information and cricket statistics. This policy explains what information is collected, how it is secured, and your rights.',
          ),
          _buildCard(
            context,
            isDark: isDark,
            title: '2. Information We Collect',
            content:
                '• Account Data: Name, email address, authentication UID via Email/Password or Google Sign-In.\n'
                '• Unique Player ID: A randomized alphanumeric code (e.g., CS-XXXXXX) assigned to you for roster additions without sharing contact details.\n'
                '• Optional Phone: Collected ONLY inside Edit Profile. Never used for login or shared publicly.\n'
                '• Cricket Activity: Match scores, runs, wickets, overs, teams, and tournament fixtures.\n'
                '• Diagnostics: Anonymized crash reports via Firebase Crashlytics with hashed user IDs.',
          ),
          _buildCard(
            context,
            isDark: isDark,
            title: '3. Third-Party Services',
            content:
                '• Firebase Authentication & Cloud Firestore (Google LLC) for account security and cloud data sync.\n'
                '• Google Sign-In for seamless authentication.\n'
                '• Firebase Crashlytics for app stability and crash diagnostics.\n'
                '• Firebase App Check with Play Integrity for API request verification.',
          ),
          _buildCard(
            context,
            isDark: isDark,
            title: '4. Camera Access',
            content:
                'The camera is accessed exclusively on-device to scan Team and Player ID QR codes. No photos or video frames are ever recorded, uploaded, or transmitted.',
          ),
          _buildCard(
            context,
            isDark: isDark,
            title: '5. Account & Data Deletion',
            content:
                'You may delete your account at any time via Profile → Delete Account. All profile records, unique player codes, and memberships are permanently removed from our servers.',
          ),
          _buildCard(
            context,
            isDark: isDark,
            title: '6. Contact Us',
            content:
                'For privacy inquiries or data requests, contact our privacy team:\nEmail: support@cricscore.app\nEntity: CricScore Team',
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildCard(
    BuildContext context, {
    required bool isDark,
    required String title,
    required String content,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : AppColors.lightCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 8),
          Text(
            content,
            style: TextStyle(
              fontSize: 13,
              height: 1.5,
              color: isDark
                  ? AppColors.darkMutedForeground
                  : AppColors.lightMutedForeground,
            ),
          ),
        ],
      ),
    );
  }
}

