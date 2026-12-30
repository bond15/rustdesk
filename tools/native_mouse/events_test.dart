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
  print('Native mouse event tests passed.');
}
