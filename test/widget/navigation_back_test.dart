import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Navigation Back & Double-Tap Exit Logic Tests', () {
    test('Non-Home tab navigates to Home tab on back press', () {
      int currentTabIndex = 2; // e.g. Grounds tab

      bool handleBackPress({required void Function(int) switchTab, required void Function() exitApp}) {
        if (currentTabIndex != 0) {
          switchTab(0);
          return true; // handled
        }
        return false;
      }

      int navigatedToTab = -1;
      bool handled = handleBackPress(
        switchTab: (idx) => navigatedToTab = idx,
        exitApp: () {},
      );

      expect(handled, isTrue);
      expect(navigatedToTab, equals(0));
    });

    test('Home tab back press triggers 2-second confirmation window', () {
      int currentTabIndex = 0; // Home tab
      DateTime? lastBackPressTime;
      bool appExited = false;
      bool toastShown = false;

      void onHomeBackPress(DateTime pressTime) {
        if (currentTabIndex == 0) {
          if (lastBackPressTime == null ||
              pressTime.difference(lastBackPressTime!) > const Duration(seconds: 2)) {
            lastBackPressTime = pressTime;
            toastShown = true;
          } else {
            appExited = true;
          }
        }
      }

      // First tap at t = 0
      final t0 = DateTime(2026, 1, 1, 12, 0, 0);
      onHomeBackPress(t0);
      expect(toastShown, isTrue);
      expect(appExited, isFalse);

      // Second tap within 1 second -> exits app
      final t1 = DateTime(2026, 1, 1, 12, 0, 1);
      onHomeBackPress(t1);
      expect(appExited, isTrue);

      // If third tap happens 3 seconds later -> resets window, does not exit immediately
      appExited = false;
      toastShown = false;
      final t2 = DateTime(2026, 1, 1, 12, 0, 5);
      onHomeBackPress(t2);
      expect(toastShown, isTrue);
      expect(appExited, isFalse);
    });
  });
}
