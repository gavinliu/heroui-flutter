import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui/src/android_scroll.dart';

void main() {
  testWidgets('Android touch uses the last position at each timestamp', (
    tester,
  ) async {
    final tracker = AndroidScrollVelocityTracker(PointerDeviceKind.touch);
    tracker.addPosition(Duration.zero, Offset.zero);
    for (var y = 0; y <= 24; y++) {
      tracker.addPosition(
        const Duration(milliseconds: 16),
        Offset(0, y.toDouble()),
      );
    }

    expect(tracker.getVelocity().pixelsPerSecond.dy, closeTo(1500, .001));

    tracker.addPosition(const Duration(milliseconds: 32), const Offset(0, 64));
    expect(tracker.getVelocity().pixelsPerSecond.dy, closeTo(3000, .001));
  });

  testWidgets(
    'Android touch estimates velocity from two fresh positions after a pause',
    (tester) async {
      final tracker = AndroidScrollVelocityTracker(PointerDeviceKind.touch)
        ..addPosition(Duration.zero, Offset.zero)
        ..addPosition(const Duration(milliseconds: 16), const Offset(0, 20))
        ..addPosition(const Duration(milliseconds: 85), const Offset(0, 30));
      expect(tracker.getVelocity().pixelsPerSecond, Offset.zero);

      tracker.addPosition(
        const Duration(milliseconds: 105),
        const Offset(0, 60),
      );
      expect(tracker.getVelocity().pixelsPerSecond.dy, closeTo(1500, .001));

      tracker.addRelease(const Duration(milliseconds: 155));
      expect(tracker.getVelocity().pixelsPerSecond, Offset.zero);
    },
  );
}
