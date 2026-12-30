// Keep the native bridge independent of Flutter so it can be tested with
// recorded events even on machines without the iOS SDK.
class NativeMouseEvents {
  NativeMouseEvents({
    required this.move,
    required this.button,
    required this.scroll,
  });

  final void Function(double dx, double dy) move;
  final void Function(String name, bool down) button;
  final void Function(int steps) scroll;
  final _held = <String>{};
  int? _dragSource;
  int? _scrollSource;
  double _wheel = 0;
  double speed = 1;

  void release() {
    for (final name in _held) {
      button(name, false);
    }
    _held.clear();
    _dragSource = null;
    _scrollSource = null;
    _wheel = 0;
  }

  void accept(List<dynamic> event) {
    if (event.length != 3 && event.length != 4) return;
    final source = event.length == 4 ? event[3] as int : 0;
    if (_dragSource != null && source != _dragSource) return;
    switch (event[0]) {
      case 'move':
        // GameController's positive Y points up. Flutter's points down.
        move((event[1] as num).toDouble() * speed,
            -(event[2] as num).toDouble() * speed);
        break;
      case 'button':
        final name = event[1] as String;
        if (!const {'left', 'right', 'middle'}.contains(name)) return;
        final down = event[2] as bool;
        if (down ? _held.add(name) : _held.remove(name)) {
          _dragSource = _held.isEmpty ? null : source;
          button(name, down);
        }
        break;
      case 'scroll':
        if (_scrollSource != source) _wheel = 0;
        _scrollSource = source;
        _wheel += (event[2] as num).toDouble();
        final steps = _wheel.truncate();
        _wheel -= steps;
        if (steps != 0) scroll(steps.clamp(-12, 12).toInt());
        break;
    }
  }
}
