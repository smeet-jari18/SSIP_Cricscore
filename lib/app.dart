import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cricscore_flutter/core/theme/app_theme.dart';
import 'package:cricscore_flutter/core/theme/theme_provider.dart';
import 'package:cricscore_flutter/core/localization/locale_provider.dart';
import 'package:cricscore_flutter/core/router/app_router.dart';
import 'package:cricscore_flutter/core/constants/app_constants.dart';
import 'package:cricscore_flutter/l10n/app_localizations.dart';

class CricScoreApp extends ConsumerWidget {
  const CricScoreApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final themeMode = ref.watch(themeModeProvider);
    final locale = ref.watch(localeProvider);

    return MaterialApp.router(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: router,
    );
  }
}
