import 'package:flutter/widgets.dart';

/// Rebuilds only when what [pick] reads has changed, so one turning knob
/// doesn't redraw the rest of the panel.
class Watch<T> extends StatefulWidget {
  const Watch({
    super.key,
    required this.on,
    required this.pick,
    required this.builder,
  });

  final Listenable on;
  final T Function() pick;
  final Widget Function(BuildContext context, T value) builder;

  @override
  State<Watch<T>> createState() => _WatchState<T>();
}

class _WatchState<T> extends State<Watch<T>> {
  late T _value = widget.pick();

  @override
  void initState() {
    super.initState();
    widget.on.addListener(_look);
  }

  @override
  void didUpdateWidget(Watch<T> old) {
    super.didUpdateWidget(old);
    if (old.on != widget.on) {
      old.on.removeListener(_look);
      widget.on.addListener(_look);
    }
    _value = widget.pick();
  }

  @override
  void dispose() {
    widget.on.removeListener(_look);
    super.dispose();
  }

  void _look() {
    final now = widget.pick();
    if (now != _value) setState(() => _value = now);
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _value);
}
