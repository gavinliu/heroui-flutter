import 'dart:js_interop';

@JS('navigator.maxTouchPoints')
external int get _maxTouchPoints;

@JS('matchMedia')
external _MediaMatch _matchMedia(String query);

extension type _MediaMatch(JSObject _) implements JSObject {
  external bool get matches;
}

/// Also works when an assistive semantic action activates the trigger without
/// forwarding a Flutter pointer event.
bool get hasTouchInput =>
    _maxTouchPoints > 0 || _matchMedia('(any-pointer: coarse)').matches;
