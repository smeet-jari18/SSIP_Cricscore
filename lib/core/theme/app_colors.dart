import 'package:flutter/material.dart';

class AppColors {
  // Light Palette
  static const Color lightBackground = Color(0xFFFAFBF8);
  static const Color lightForeground = Color(0xFF0F1A14);
  static const Color lightCard = Colors.white;
  static const Color lightPrimary = Color(0xFF1A7A4C);
  static const Color lightPrimaryGlow = Color(0xFF22A06B);
  static const Color lightPitch = Color(0xFF0E5C35);
  static const Color lightSecondary = Color(0xFFF2F4F0);
  static const Color lightMutedForeground = Color(0xFF5B6B62);
  static const Color lightBorder = Color(0xFFE6EAE5);

  // Dark Palette
  static const Color darkBackground = Color(0xFF0A0F0D);
  static const Color darkForeground = Color(0xFFF2F5F1);
  static const Color darkCard = Color(0xFF131A16);
  static const Color darkPrimary = Color(0xFF2DD389);
  static const Color darkPrimaryGlow = Color(0xFF34D399);
  static const Color darkPitch = Color(0xFF0E5C35);
  static const Color darkSecondary = Color(0xFF17221C);
  static const Color darkMutedForeground = Color(0xFF9AA89F);
  static const Color darkBorder = Color(0xFF1F2A24);

  // Universal Semantic Accents
  static const Color primary = lightPrimary;
  static const Color error = destructive;
  static const Color textSecondary = lightMutedForeground;
  static const Color surfaceSubtle = lightSecondary;
  static const Color destructive = Color(0xFFE14B3A);
  static const Color success = Color(0xFF22A06B);
  static const Color warning = Color(0xFFF4B740);
  static const Color info = Color(0xFF3B82F6);

  // Cricket Match Accents
  static const Color dotBall = Color(0xFF6B7280);
  static const Color singleRun = Color(0xFF3B82F6);
  static const Color fourBoundary = Color(0xFF10B981);
  static const Color sixMaximum = Color(0xFF8B5CF6);
  static const Color wicket = Color(0xFFEF4444);
  static const Color extra = Color(0xFFF59E0B);
}

class AppGradients {
  static const LinearGradient pitchLight = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      AppColors.lightPitch,
      AppColors.lightPrimary,
      AppColors.lightPrimaryGlow,
    ],
  );

  static const LinearGradient pitchDark = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF082F1D),
      AppColors.darkPitch,
      AppColors.darkPrimary,
    ],
  );

  static const LinearGradient hero = LinearGradient(
    begin: Alignment(-0.3, -1.0),
    end: Alignment(0.3, 1.0),
    colors: [
      AppColors.lightPrimary,
      AppColors.lightPitch,
    ],
  );
}
