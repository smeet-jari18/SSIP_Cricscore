import 'package:flutter/material.dart';
import 'package:cricscore_flutter/core/theme/app_colors.dart';
import 'package:cricscore_flutter/l10n/app_localizations.dart';

class TermsScreen extends StatelessWidget {
  const TermsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n?.profileTerms ?? 'Terms of Service'),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        children: [
          _buildCard(
            context,
            isDark: isDark,
            title: '1. Acceptance of Terms',
            content:
                'By downloading, accessing, or scoring matches on CricScore, you agree to be bound by these Terms of Service. If you disagree with any portion, do not use the application.',
          ),
          _buildCard(
            context,
            isDark: isDark,
            title: '2. Fair Scoring & Match Conduct',
            content:
                '• Scorers agree to record cricket events honestly and accurately.\n'
                '• Tampering with tournament fixtures, submitting fake statistics, or harassing other players is strictly prohibited.\n'
                '• Abusive or offensive team names or player nicknames are subject to immediate suspension.',
          ),
          _buildCard(
            context,
            isDark: isDark,
            title: '3. Offline Synchronization',
            content:
                'CricScore operates offline-first. Scorers are responsible for connecting their device to the internet after matches to ensure scores and tournament standings sync to cloud storage.',
          ),
          _buildCard(
            context,
            isDark: isDark,
            title: '4. Limitation of Liability',
            content:
                'CricScore is provided on an "as is" and "as available" basis. We are not liable for accidental data loss caused by clearing app storage before cloud synchronization completes.',
          ),
          _buildCard(
            context,
            isDark: isDark,
            title: '5. Account Termination',
            content:
                'You may delete your account at any time through the in-app delete flow. We reserve the right to terminate accounts that violate community safety or match integrity.',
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

