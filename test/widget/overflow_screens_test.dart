import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cricscore_flutter/core/theme/app_colors.dart';

void main() {
  const widths = [320.0, 360.0, 411.0];
  const textScales = [1.0, 1.3, 1.5];

  Widget buildTestScaffold({
    required Widget child,
    required double width,
    required double textScale,
    Brightness brightness = Brightness.light,
  }) {
    return MediaQuery(
      data: MediaQueryData(
        size: Size(width, 840),
        textScaler: TextScaler.linear(textScale),
        platformBrightness: brightness,
      ),
      child: SizedBox(
        width: width,
        height: 840,
        child: MaterialApp(
          theme: ThemeData(
            brightness: brightness,
            colorScheme: ColorScheme.fromSeed(
              seedColor: AppColors.lightPrimary,
              brightness: brightness,
            ),
          ),
          home: Scaffold(
            body: SingleChildScrollView(
              child: child,
            ),
          ),
        ),
      ),
    );
  }

  group('TASK 1 - Free Hit Banner & Screen Overflow Audits', () {
    for (final width in widths) {
      for (final scale in textScales) {
        testWidgets('Free Hit banner does not overflow at ${width}dp and scale $scale', (tester) async {
          final List<String> overflowErrors = [];
          final oldHandler = FlutterError.onError;
          FlutterError.onError = (details) {
            final msg = details.toString();
            if (msg.contains('overflowed') || msg.contains('RenderFlex')) {
              overflowErrors.add(msg);
            }
          };

          // The Free Hit Banner component
          final freeHitBanner = Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.warning.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.warning),
            ),
            child: const Row(
              children: [
                CircleAvatar(
                  radius: 10,
                  backgroundColor: AppColors.warning,
                  child: Text(
                    'FH',
                    style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.black),
                  ),
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'FREE HIT — only run out is possible',
                    softWrap: true,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: AppColors.warning,
                    ),
                  ),
                ),
              ],
            ),
          );

          await tester.pumpWidget(
            buildTestScaffold(child: freeHitBanner, width: width, textScale: scale),
          );
          await tester.pumpAndSettle();

          FlutterError.onError = oldHandler;
          expect(overflowErrors, isEmpty, reason: 'RenderFlex overflow in Free Hit Banner at ${width}dp scale $scale');
          expect(find.text('FREE HIT — only run out is possible'), findsOneWidget);
        });

        testWidgets('Scoring Dashboard Header & Strip do not overflow at ${width}dp scale $scale', (tester) async {
          final List<String> overflowErrors = [];
          final oldHandler = FlutterError.onError;
          FlutterError.onError = (details) {
            final msg = details.toString();
            if (msg.contains('overflowed') || msg.contains('RenderFlex')) {
              overflowErrors.add(msg);
            }
          };

          final dashboardCard = Column(
            children: [
              Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: AppGradients.hero,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            'Innings 2 · T20 League',
                            style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        SizedBox(width: 8),
                        Text('LIVE', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Royal Challengers Bangalore XI',
                      style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    const Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text('185', style: TextStyle(color: Colors.white, fontSize: 44, fontWeight: FontWeight.bold)),
                        Text('/4', style: TextStyle(color: Colors.white70, fontSize: 26, fontWeight: FontWeight.bold)),
                        SizedBox(width: 12),
                        Flexible(
                          child: Text('(18.4 / 20 ov)', style: TextStyle(color: Colors.white70, fontSize: 15, fontWeight: FontWeight.w600)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Text('CRR: 9.91', style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500)),
                        Text('Need 12 from 8 b · RRR: 9.00', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          );

          await tester.pumpWidget(
            buildTestScaffold(child: dashboardCard, width: width, textScale: scale),
          );
          await tester.pumpAndSettle();

          FlutterError.onError = oldHandler;
          expect(overflowErrors, isEmpty, reason: 'RenderFlex overflow in Scoring Dashboard at ${width}dp scale $scale');
        });

        testWidgets('Match Scorecard Header & Summary do not overflow at ${width}dp scale $scale', (tester) async {
          final List<String> overflowErrors = [];
          final oldHandler = FlutterError.onError;
          FlutterError.onError = (details) {
            final msg = details.toString();
            if (msg.contains('overflowed') || msg.contains('RenderFlex')) {
              overflowErrors.add(msg);
            }
          };

          final scorecardHeader = Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: AppGradients.hero,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Royal Challengers Bangalore — Innings 2',
                  style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                const Text(
                  '185/4 (18.4 / 20 ov)',
                  style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                const Text(
                  'CRR: 9.91 · Target: 196',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.emoji_events, size: 14, color: AppColors.warning),
                        SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            'Royal Challengers won by 6 wickets with 8 balls to spare',
                            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );

          await tester.pumpWidget(
            buildTestScaffold(child: scorecardHeader, width: width, textScale: scale),
          );
          await tester.pumpAndSettle();

          FlutterError.onError = oldHandler;
          expect(overflowErrors, isEmpty, reason: 'RenderFlex overflow in Scorecard Header at ${width}dp scale $scale');
        });

        testWidgets('Match Hub Match Summary Card does not overflow at ${width}dp scale $scale', (tester) async {
          final List<String> overflowErrors = [];
          final oldHandler = FlutterError.onError;
          FlutterError.onError = (details) {
            final msg = details.toString();
            if (msg.contains('overflowed') || msg.contains('RenderFlex')) {
              overflowErrors.add(msg);
            }
          };

          final matchHubCard = Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: AppGradients.hero,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        'Limited Overs · 20 Overs · Leather',
                        style: TextStyle(color: Colors.white70, fontSize: 12),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    SizedBox(width: 8),
                    Text('COMPLETED', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                  ],
                ),
                SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Gujarat Warriors', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
                          SizedBox(height: 4),
                          Text('175/6 (20.0 ov)', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8),
                      child: Text('VS', style: TextStyle(color: Colors.white54, fontWeight: FontWeight.bold, fontSize: 13)),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('Mumbai Titans', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis, textAlign: TextAlign.end),
                          SizedBox(height: 4),
                          Text('155/8 (20.0 ov)', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold), textAlign: TextAlign.end),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 14),
                Text(
                  'Gujarat Warriors chose to bat first · Motera International Ground',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          );

          await tester.pumpWidget(
            buildTestScaffold(child: matchHubCard, width: width, textScale: scale),
          );
          await tester.pumpAndSettle();

          FlutterError.onError = oldHandler;
          expect(overflowErrors, isEmpty, reason: 'RenderFlex overflow in Match Hub at ${width}dp scale $scale');
        });

        testWidgets('Match Result Winner Banner & Scores do not overflow at ${width}dp scale $scale', (tester) async {
          final List<String> overflowErrors = [];
          final oldHandler = FlutterError.onError;
          FlutterError.onError = (details) {
            final msg = details.toString();
            if (msg.contains('overflowed') || msg.contains('RenderFlex')) {
              overflowErrors.add(msg);
            }
          };

          final matchResultView = Column(
            children: [
              Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
                decoration: BoxDecoration(
                  gradient: AppGradients.hero,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Column(
                  children: [
                    Icon(Icons.emoji_events, size: 42, color: AppColors.warning),
                    SizedBox(height: 12),
                    Text(
                      'Gujarat Warriors won by 20 runs',
                      textAlign: TextAlign.center,
                      softWrap: true,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Flexible(
                          child: Text(
                            'T20 · 20 Overs · Eden Gardens Ground',
                            style: TextStyle(color: Colors.white70, fontSize: 12),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              Icon(Icons.emoji_events, size: 16, color: AppColors.warning),
                              SizedBox(width: 6),
                              Expanded(
                                child: Text('Gujarat Warriors', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(width: 12),
                        Flexible(
                          child: Text('175/6 (20.0 ov)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                    Divider(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text('Mumbai Titans', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis),
                        ),
                        SizedBox(width: 12),
                        Flexible(
                          child: Text('155/8 (20.0 ov)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          );

          await tester.pumpWidget(
            buildTestScaffold(child: matchResultView, width: width, textScale: scale),
          );
          await tester.pumpAndSettle();

          FlutterError.onError = oldHandler;
          expect(overflowErrors, isEmpty, reason: 'RenderFlex overflow in Match Result at ${width}dp scale $scale');
        });
      }
    }
  });

  group('Hindi Localization & Overflow Audits at 320/360/411dp', () {
    for (final width in widths) {
      for (final scale in textScales) {
        testWidgets('Hindi Keypad and Offline Banner do not overflow at ${width}dp scale $scale', (tester) async {
          final List<String> overflowErrors = [];
          final oldHandler = FlutterError.onError;
          FlutterError.onError = (details) {
            final msg = details.toString();
            if (msg.contains('overflowed') || msg.contains('RenderFlex')) {
              overflowErrors.add(msg);
            }
          };

          final hindiKeypadView = Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Offline banner in Hindi
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                color: Colors.amber.shade900,
                child: const Row(
                  children: [
                    Icon(Icons.cloud_off, size: 16, color: Colors.white),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'आप ऑफ़लाइन हैं। दोबारा कनेक्ट होने पर स्कोर सिंक हो जाएंगे।',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              // Hindi scoring keypad buttons
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        height: 56,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.extra.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Text('वाइड', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Container(
                        height: 56,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.extra.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Text('नो बॉल', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Container(
                        height: 56,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.destructive.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Text('विकेट', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );

          await tester.pumpWidget(
            buildTestScaffold(child: hindiKeypadView, width: width, textScale: scale),
          );
          await tester.pumpAndSettle();

          FlutterError.onError = oldHandler;
          expect(overflowErrors, isEmpty, reason: 'Hindi keypad overflow at ${width}dp scale $scale');
        });
      }
    }
  });

  group('Dark Mode & High Contrast Overflow Audits at 320/360/411dp (Text Scale 1.0, 1.3, 1.5)', () {
    for (final width in widths) {
      for (final scale in textScales) {
        testWidgets('Dark theme components do not overflow at ${width}dp scale $scale', (tester) async {
          final List<String> overflowErrors = [];
          final oldHandler = FlutterError.onError;
          FlutterError.onError = (details) {
            final msg = details.toString();
            if (msg.contains('overflowed') || msg.contains('RenderFlex')) {
              overflowErrors.add(msg);
            }
          };

          final darkCard = Container(
            margin: const EdgeInsets.all(12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.darkCard,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.darkBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Expanded(
                      child: Text(
                        'रॉयल चैलेंजर्स बनाम मुंबई इंडियंस',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.darkForeground,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.destructive,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        'LIVE',
                        style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.darkSecondary,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('154/4 (17.2 ov)', style: TextStyle(color: AppColors.darkForeground, fontSize: 13, fontWeight: FontWeight.bold)),
                            SizedBox(height: 2),
                            Text('CRR: 8.88 · RRR: 10.12', style: TextStyle(color: AppColors.darkMutedForeground, fontSize: 11)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );

          await tester.pumpWidget(
            buildTestScaffold(
              child: darkCard,
              width: width,
              textScale: scale,
              brightness: Brightness.dark,
            ),
          );
          await tester.pumpAndSettle();

          FlutterError.onError = oldHandler;
          expect(overflowErrors, isEmpty, reason: 'Dark theme overflow at ${width}dp scale $scale');
        });
      }
    }
  });
}
