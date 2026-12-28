import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../core/reactive.dart';
import '../core/resource.dart';
import 'tokens.dart';

/// Rebuilds whenever a reactive value read by [builder] changes.
///
/// Screens and resource views already do this, so app code rarely needs
/// [Watch] directly. Use it to limit a rebuild to a small part of a screen.
class Watch extends _Tracked {
  /// Draws what [builder] returns, and again when state it read changes.
  const Watch(this.builder, {super.key});

  /// Builds the content. State it reads by calling is followed.
  final Widget Function() builder;

  @override
  Widget _render() => builder();
}

/// A widget whose content is built by a tracked function.
abstract class _Tracked extends StatefulWidget {
  const _Tracked({super.key});

  Widget _render();

  @override
  State<_Tracked> createState() => _TrackedState();
}

/// The base class for a component you write yourself.
///
/// ```dart
/// class Counter extends Component {
///   const Counter(this.label, {super.key});
///
///   final String label;
///
///   @override
///   Widget build() {
///     final count = keep('count', () => state(0));
///     return Button('$label: ${count()}', onTap: () => count.update((n) => n + 1));
///   }
/// }
/// ```
///
/// It is a Flutter widget, so it has what Flutter gives a widget: it rebuilds
/// on its own without its parent, it can be `const`, it takes a `key`, it
/// shows under its own name in the inspector, and an edit to [build] appears
/// on hot reload. On top of that:
///
/// * [build] takes no `BuildContext`.
/// * State read in [build] is tracked: when it changes, only this component
///   rebuilds.
/// * [keep] gives it state of its own that lasts as long as it is on screen.
/// * [tokens] gives the design tokens in effect.
abstract class Component extends _Tracked {
  /// A component. Subclasses say what it shows in `build`.
  const Component({super.key});

  /// Describes the component. Runs again whenever state it read changes.
  Widget build();

  @override
  Widget _render() => build();
}

/// The design tokens in effect where the screen body, [Component] or [Watch]
/// being built sits. Use it for spacing, colours and text styles in your own
/// components: `tokens.size(.md)`, `tokens.primary`.
Tokens get tokens => TokenTheme.of(buildContext);

/// The Flutter `BuildContext` of what is being built, for the rare call into
/// plain Flutter that needs one. Only valid while a screen body, a
/// [Component] or a [Watch] is building.
BuildContext get buildContext {
  final _TrackedState? host = _TrackedState._current;
  if (host == null) {
    throw StateError(
      'There is nothing being built. `tokens`, `buildContext` and `keep` work inside a screen '
      'body, a Component.build or a Watch, not in a callback that runs later.',
    );
  }
  return host.context;
}

/// Something that belongs to the screen or component being built and lasts
/// as long as it is shown.
///
/// ```dart
/// Widget searchView() {
///   final query = keep('query', () => state(''));
///   final results = keep('results', () => resource(() => api.search(query())));
///   return Page(title: 'Search', [Input(query, label: 'Search'), results.view(...)]);
/// }
/// ```
///
/// The first build calls [create]; later builds get the same object back.
/// When the screen is closed or the component leaves the tree it is let go,
/// and anything [Disposable] (an effect, a resource, a paged list, or a class
/// of your own) is disposed. So state made this way starts
/// fresh every time the screen opens, unlike a top-level `final`, which
/// lives as long as the app.
///
/// [name] tells kept things apart, so they may be asked for in any order
/// and under a condition. Kept things survive a hot reload; one whose type
/// was changed by the edit is made again.
T keep<T>(String name, T Function() create) {
  final _TrackedState? host = _TrackedState._current;
  if (host == null) {
    // Reports the same explanation.
    buildContext;
  }
  final Map<String, Object?> kept = host!._kept;
  if (kept.containsKey(name)) {
    final Object? existing = kept[name];
    if (existing is T) {
      return existing;
    }
    _letGo(existing);
  }
  // Making it must not subscribe the build to what the maker reads.
  final T made = untracked(create);
  kept[name] = made;
  // In a debug build Quill, the inspector, can list what is kept.
  assert(_TrackedState._keepers.add(host) || true);
  // An example may want this one in a state of its choosing.
  _keptOverrides[name]?.call(made);
  return made;
}

final Map<String, void Function(Object? made)> _keptOverrides = <String, void Function(Object? made)>{};

/// For an example: puts something a screen makes for itself with [keep]
/// into a state of the example's choosing.
///
/// A screen's own state does not exist until the screen is shown, so an
/// example cannot reach it the way it reaches a top-level `final`. This
/// names it instead, and says what to override once it has been made:
///
/// ```dart
/// example('still finding out', [
///   kept<RepoStar>('star', (star) => [star.starred.pending()]),
/// ])
/// ```
///
/// [name] is the name the screen gives to `keep`.
Override kept<T>(String name, List<Override> Function(T made) overrides) {
  final List<Override> applied = <Override>[];
  return Override(
    apply: () => _keptOverrides[name] = (Object? made) {
      if (made is! T) {
        return;
      }
      for (final Override override in overrides(made)) {
        override.apply();
        applied.add(override);
      }
    },
    restore: () {
      _keptOverrides.remove(name);
      for (final Override override in applied.reversed) {
        override.restore();
      }
      applied.clear();
    },
  );
}

void _letGo(Object? kept) {
  if (kept is Disposable) {
    kept.dispose();
  }
}

class _TrackedState extends State<_Tracked> {
  static int _building = 0;
  static _TrackedState? _current;

  /// Everything on screen that keeps something, for Quill. Debug builds only.
  static final Set<_TrackedState> _keepers = <_TrackedState>{};

  final Map<String, Object?> _kept = <String, Object?>{};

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
    final _TrackedState? outer = _current;
    _current = this;
    try {
      return _tracker.track(widget._render);
    } finally {
      _current = outer;
      _building--;
    }
  }

  @override
  void dispose() {
    _keepers.remove(this);
    _kept.values.forEach(_letGo);
    _kept.clear();
    _tracker.dispose();
    super.dispose();
  }
}

/// For Quill, the inspector: everything kept with [keep] by what is on
/// screen now, three entries for each: its name, the path of the screen it
/// is on (or the component that keeps it), and the thing itself.
List<Object?> quillKept() => <Object?>[
  for (final _TrackedState host in _TrackedState._keepers)
    if (host.mounted)
      for (final MapEntry<String, Object?> entry in host._kept.entries) ...<Object?>[
        entry.key,
        ModalRoute.of(host.context)?.settings.name ?? '${host.widget.runtimeType}',
        entry.value,
      ],
];
