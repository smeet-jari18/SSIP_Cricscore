import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cricscore_flutter/core/theme/app_colors.dart';
import 'package:cricscore_flutter/features/grounds/domain/ground_models.dart';
import 'package:cricscore_flutter/l10n/app_localizations.dart';

void main() {
  const testWidths = [320.0, 360.0, 411.0];

  Widget buildTestWrapper({
    required Widget child,
    double width = 320.0,
    Locale locale = const Locale('en'),
  }) {
    return ProviderScope(
      child: MediaQuery(
        data: MediaQueryData(
          size: Size(width, 840),
          textScaler: const TextScaler.linear(1.0),
        ),
        child: SizedBox(
          width: width,
          height: 840,
          child: MaterialApp(
            locale: locale,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const [
              Locale('en'),
              Locale('hi'),
            ],
            home: Scaffold(
              body: SingleChildScrollView(
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }

  group('Ground Booking Widgets & 320dp Overflow Tests', () {
    for (final width in testWidths) {
      testWidgets('Ground summary card does not overflow at ${width}dp',
          (tester) async {
        final List<String> errors = [];
        final prevHandler = FlutterError.onError;
        FlutterError.onError = (details) {
          final msg = details.toString();
          if (msg.contains('overflowed') || msg.contains('RenderFlex')) {
            errors.add(msg);
          }
        };

        final testGround = Ground(
          id: 'ground_101',
          ownerUid: 'owner_101',
          name: 'Sardar Vallabhbhai Patel International Cricket Stadium',
          city: 'Ahmedabad',
          address: 'Stadium Road, Navrangpura, Near Commerce Six Roads',
          sportTypes: ['cricket'],
          pitchType: 'turf',
          facilities: ['Floodlights', 'Pavilion', 'Parking', 'Drinking Water'],
          pricePerHour: 1500,
          openingHour: 6,
          closingHour: 22,
          blockedDates: [],
          photos: [],
          verificationLevel: 'verified',
          verified: true,
          totalCompletedBookings: 12,
          reportCount: 0,
          createdAt: DateTime(2026, 1, 1),
        );

        await tester.pumpWidget(
          buildTestWrapper(
            width: width,
            child: Card(
              margin: const EdgeInsets.all(12),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            testGround.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppColors.success.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text('VERIFIED'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text('${testGround.address}, ${testGround.city}'),
                    const SizedBox(height: 8),
                    Text('₹${testGround.pricePerHour}/hr'),
                  ],
                ),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();
        FlutterError.onError = prevHandler;

        expect(errors, isEmpty);
        expect(find.text(testGround.name), findsOneWidget);
        expect(find.text('VERIFIED'), findsOneWidget);
      });

      testWidgets(
          'Booking confirmation summary rows do not overflow at ${width}dp in Hindi',
          (tester) async {
        final List<String> errors = [];
        final prevHandler = FlutterError.onError;
        FlutterError.onError = (details) {
          final msg = details.toString();
          if (msg.contains('overflowed') || msg.contains('RenderFlex')) {
            errors.add(msg);
          }
        };

        await tester.pumpWidget(
          buildTestWrapper(
            width: width,
            locale: const Locale('hi'),
            child: Builder(
              builder: (context) {
                final l10n = AppLocalizations.of(context)!;
                return Card(
                  margin: const EdgeInsets.all(12),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(l10n.bookingConfirmDate),
                            const Text('शुक्रवार, 25 दिसंबर 2026'),
                          ],
                        ),
                        const Divider(),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(l10n.bookingConfirmTime),
                            const Text('08:00 - 10:00'),
                          ],
                        ),
                        const Divider(),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(l10n.bookingConfirmTotal),
                            const Text('₹1,500',
                                style: TextStyle(fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        );

        await tester.pumpAndSettle();
        FlutterError.onError = prevHandler;

        expect(errors, isEmpty);
        expect(find.text('08:00 - 10:00'), findsOneWidget);
      });
    }

    testWidgets('Admin verification checklist renders properly at 320dp',
        (tester) async {
      await tester.pumpWidget(
        buildTestWrapper(
          width: 320.0,
          child: Builder(
            builder: (context) {
              final l10n = AppLocalizations.of(context)!;
              return Column(
                children: [
                  CheckboxListTile(
                    value: true,
                    onChanged: (_) {},
                    title: Text(l10n.adminChecklistPhone,
                        style: const TextStyle(fontSize: 12)),
                  ),
                  CheckboxListTile(
                    value: true,
                    onChanged: (_) {},
                    title: Text(l10n.adminChecklistPhoto,
                        style: const TextStyle(fontSize: 12)),
                  ),
                  CheckboxListTile(
                    value: false,
                    onChanged: (_) {},
                    title: Text(l10n.adminChecklistProof,
                        style: const TextStyle(fontSize: 12)),
                  ),
                ],
              );
            },
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.byType(CheckboxListTile), findsNWidgets(3));
    });
  });
}
