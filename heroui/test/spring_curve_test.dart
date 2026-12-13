import 'package:flutter/physics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui/src/spring_curve.dart';

const _gentle = SpringDescription(mass: 4, stiffness: 900, damping: 120);

void main() {
  test('retargeting to the current position stops the inherited motion', () {
    final moving = HeroNativeSpringSimulation(_gentle, 0, 100, 0);
    final position = moving.x(.064);
    final velocity = moving.dx(.064);
    expect(velocity, greaterThan(500));

    final retargeted = HeroNativeSpringSimulation(
      _gentle,
      position,
      position,
      velocity,
    );
    expect(retargeted.isDone(.016667), isTrue);
    expect(retargeted.x(.016667), position);
    expect(retargeted.dx(.016667), 0);
  });

  test('inherited velocity moves the spring without raising its cutoff', () {
    final motion = HeroNativeSpringSimulation(_gentle, 75, 76, 900);
    expect(motion.x(.064), closeTo(97.304160176, 1e-8));
    expect(motion.isDone(.85), isFalse);
    expect(motion.x(.85), closeTo(76.002180368, 1e-8));
    expect(motion.isDone(1.1), isFalse);
    expect(motion.isDone(1.2), isTrue);
    expect(motion.x(1.2), 76);
    expect(motion.dx(1.2), 0);
  });

  test('overdamped switch parameters use the exact critical solution', () {
    const spring = SpringDescription(mass: 2, stiffness: 1600, damping: 120);
    final motion = HeroNativeSpringSimulation(spring, 1.5, 50, 31);
    expect(motion.x(.064), closeTo(28.023800757766, 1e-10));
    expect(motion.dx(.064), closeTo(402.197839736967, 1e-10));
  });

  test('an invalid spring configuration completes at the target', () {
    const undamped = SpringDescription(mass: 4, stiffness: 900, damping: 0);
    final motion = HeroNativeSpringSimulation(undamped, 0, 1, 0);
    expect(motion.isDone(.016667), isTrue);
    expect(motion.x(.016667), 1);
    expect(motion.dx(.016667), 0);
  });
}
