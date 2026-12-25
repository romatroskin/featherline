import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../core/reactive.dart';

/// Rebuilds whenever a reactive value read by [builder] changes.
///
/// Screens and resource views already do this, so app code rarely needs
/// [Watch] directly. Use it to limit a rebuild to a small part of a screen.
class Watch extends StatefulWidget {
  const Watch(this.builder, {super.key});

  final Widget Function() builder;

  @override
  State<Watch> createState() => _WatchState();
}

class _WatchState extends State<Watch> {
  static int _building = 0;

  late final Tracker _tracker = Tracker(_changed);

  void _rebuild() {
    if (mounted) {
      setState(() {});
    }
  }

  void _changed() {
    if (!mounted) {
      return;
    }
    // A change can arrive while widgets are being built, for instance when a
    // build reads something that settles synchronously. Flutter forbids
    // setState at that point, so the rebuild waits until it is allowed.
    if (SchedulerBinding.instance.schedulerPhase == SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) => _rebuild());
    } else if (_building > 0) {
      scheduleMicrotask(_rebuild);
    } else {
      _rebuild();
    }
  }

  @override
  Widget build(BuildContext context) {
    _building++;
    try {
      return _tracker.track(widget.builder);
    } finally {
      _building--;
    }
  }

  @override
  void dispose() {
    _tracker.dispose();
    super.dispose();
  }
}
