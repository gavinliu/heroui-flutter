part of 'select.dart';

class _SelectPopoverAnimation {
  _SelectPopoverAnimation(TickerProvider vsync, AnimationStatusListener onExit)
    : entrance = AnimationController(vsync: vsync),
      exit = AnimationController(vsync: vsync, value: 1)
        ..addStatusListener(onExit);

  final AnimationController entrance, exit;
  late final frames = Listenable.merge([entrance, exit]);

  void prepare(
    Duration? enterDuration,
    Duration? exitDuration, {
    required bool reopening,
  }) {
    entrance.duration = enterDuration ?? heroPopoverEnterDuration;
    exit.duration = exitDuration ?? heroPopoverExitDuration;
    if (reopening && exit.value < 1) {
      exit.stop();
    } else if (reopening) {
      // Reopening before the first exit tick clears the reverse status even
      // though there is no visibility to animate back.
      exit.value = 1;
    } else {
      entrance.value = 0;
      exit.value = 1;
    }
  }

  void open({required bool animate}) {
    if (animate) {
      exit.forward();
      entrance.forward();
    } else {
      exit.value = 1;
      entrance.value = 1;
    }
  }

  void close({bool fromFullyEntered = false}) {
    if (fromFullyEntered) entrance.value = 1;
    exit.reverse();
  }

  void stop() {
    entrance.stop();
    exit.stop();
  }

  void dispose() {
    entrance.dispose();
    exit.dispose();
  }
}
