import '../../flutter/lib/mobile/native_mouse.dart';

void main() {
  final seen = <String>[];
  final input = NativeMouseEvents(
    move: (x, y) => seen.add('move $x $y'),
    button: (name, down) => seen.add('$name $down'),
    scroll: (steps) => seen.add('wheel $steps'),
  );
  void check(String expected) {
    if (seen.join(', ') != expected) {
      throw StateError('Expected $expected, got $seen');
    }
    seen.clear();
  }

  input.accept(['button', 'left', true]);
  input.accept(['button', 'left', true]);
  input.accept(['move', 3, 4]);
  input.release();
  input.accept(['button', 'left', false]);
  check('left true, move 3.0 -4.0, left false');

  input.speed = 0.5;
  input.accept(['move', -3, -5]);
  input.accept(['button', 'right', true]);
  input.accept(['button', 'right', false]);
  check('move -1.5 2.5, right true, right false');

  input.accept(['scroll', 0, 0.5]);
  input.accept(['scroll', 0, 0.75]);
  input.release();
  input.accept(['scroll', 0, 0.75]);
  input.accept(['scroll', 0, -2.0]);
  check('wheel 1, wheel -1');
  // A second mouse can drive the session but cannot hijack a drag.
  input.speed = 1;
  input.accept(['move', 4, 5, 1]);
  input.accept(['button', 'left', true, 1]);
  input.accept(['move', 80, 90, 0]);
  input.accept(['button', 'left', false, 0]);
  input.accept(['move', 2, 3, 1]);
  input.accept(['button', 'left', false, 1]);
  input.accept(['move', 6, 7, 0]);
  check('move 4.0 -5.0, left true, move 2.0 -3.0, left false, move 6.0 -7.0');

  input.accept(['scroll', 0, 0.75, 0]);
  input.accept(['scroll', 0, 0.75, 1]);
  input.accept(['button', 'right', true, 1]);
  input.release();
  input.accept(['move', 1, 1, 0]);
  check('right true, right false, move 1.0 -1.0');
  print('Native mouse event tests passed.');
}
