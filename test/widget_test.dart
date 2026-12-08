import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cricscore_flutter/app.dart';
import 'package:cricscore_flutter/core/router/app_router.dart';
import 'package:cricscore_flutter/core/theme/theme_provider.dart';

void main() {
  testWidgets('App loads smoke test', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          appRouterProvider.overrideWithValue(
            GoRouter(
              initialLocation: '/splash',
              routes: [
                GoRoute(path: '/splash', builder: (_, __) => const SizedBox()),
              ],
            ),
          ),
        ],
        child: const CricScoreApp(),
      ),
    );
    await tester.pump();

    expect(find.byType(CricScoreApp), findsOneWidget);
  });
}
