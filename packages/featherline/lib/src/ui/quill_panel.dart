/// Quill's panel inside the app: what the app did and holds, on the device
/// itself, where no computer is at hand. Debug builds only.
library;

import 'dart:convert';

import 'package:flutter/widgets.dart' show Widget;

import '../core/quill.dart';
import '../core/reactive.dart';
import '../core/storage.dart';
import '../composed/button.dart';
import '../composed/tile.dart';
import 'components.dart';
import 'segments.dart';
import 'tokens.dart';
import 'watch.dart';

enum _Showing { calls, state, screens }

/// The panel. The app opens it over itself with `openQuill()`.
///
/// Its texts are written in place and in English: it is a tool for whoever
/// builds the app, not a part of it.
class QuillPanel extends Component {
  /// A panel for an app that is at [where], and can open the screens at
  /// [paths] through [go].
  const QuillPanel({super.key, required this.where, required this.paths, required this.go});

  /// The path of the screen the panel was opened over.
  final String? where;

  /// The paths of the app's screens.
  final List<String> paths;

  /// Opens the screen at a path, closing the panel.
  final void Function(String path) go;

  @override
  Widget build() {
    final Cell<_Showing> showing = keep('showing', () => state(_Showing.calls));
    return Page(title: 'Quill', [
      Segments(
        showing,
        label: 'Show',
        options: const {_Showing.calls: 'Calls', _Showing.state: 'State', _Showing.screens: 'Screens'},
      ),
      ...switch (showing()) {
        _Showing.calls => _calls(),
        _Showing.state => _state(),
        _Showing.screens => _screens(),
      },
    ]);
  }

  List<Widget> _calls() {
    // Follows the list as calls are made and answered.
    quillCallsChanged();
    final List<QuillCall> calls = quillCallList.reversed.toList();
    if (calls.isEmpty) {
      return const [Text('No calls to a server yet.', kind: TextKind.caption)];
    }
    return [
      for (final QuillCall call in calls) _CallRow(call),
      Button('Forget these', kind: ButtonKind.secondary, onTap: quillClearCalls),
    ];
  }

  List<Widget> _state() {
    // Without what the panel itself keeps, and without the framework's own
    // bookkeeping, whose keys start with an underscore.
    final List<Object?> all = quillKept();
    final List<Object?> kept = <Object?>[
      for (var i = 0; i + 2 < all.length; i += 3)
        if (all[i + 1] != '/quill') ...all.sublist(i, i + 3),
    ];
    final List<Stored<Object?>> saved = savedForQuill()
        .where((Stored<Object?> one) => !one.key.startsWith('_'))
        .toList();
    return [
      const Text('Kept by open screens', kind: TextKind.heading),
      if (kept.isEmpty) const Text('Nothing is kept right now.', kind: TextKind.caption),
      for (var i = 0; i + 2 < kept.length; i += 3)
        Tile('${kept[i]}', subtitle: '${kept[i + 1]} · ${_summary('${kept[i]}', kept[i + 2])}'),
      const Text('Saved on the device', kind: TextKind.heading),
      if (saved.isEmpty) const Text('Nothing is saved.', kind: TextKind.caption),
      for (final Stored<Object?> one in saved) Tile(one.key, subtitle: _summary(one.key, one)),
      const Text(
        'State declared at the top of a file has no name inside the app. '
        'The quill command on a computer lists it by name.',
        kind: TextKind.caption,
      ),
    ];
  }

  List<Widget> _screens() => [
    Text('Opened over ${where ?? 'the first screen'}'),
    for (final String path in paths)
      path.contains(':')
          ? Tile(path, subtitle: 'Opens with a value, so not from here')
          : Tile(path, onTap: () => go(path)),
  ];
}

/// What one thing holds, in a line. A value with a private-looking name is
/// not written out, and a secret never is.
String _summary(String name, Object? thing) {
  // Reading it here keeps the line up to date while the panel is open.
  if (thing case final Cell<Object?> cell) {
    cell();
  }
  final Map<String, Object?>? known = quillInspect(thing);
  if (known == null) {
    return '${thing.runtimeType}';
  }
  final String kind = '${known['kind']}';
  if (kind == 'secret') {
    return known['set'] == true ? 'secret, set' : 'secret, not set';
  }
  if (known.containsKey('status')) {
    final String data = known.containsKey('data') ? ' · ${_written(known['data'])}' : '';
    return '$kind, ${known['status']}${known['error'] == null ? '' : ' · ${known['error']}'}$data';
  }
  if (!known.containsKey('value')) {
    return kind;
  }
  final Object? value = known['value'];
  if (quillIsPrivate(name) && value is String && value.isNotEmpty) {
    return '$kind · (hidden)';
  }
  return '$kind · ${_written(value)}';
}

String _written(Object? value) {
  final String text = jsonEncode(value);
  return text.length <= 120 ? text : '${text.substring(0, 120)}…';
}

class _CallRow extends Component {
  const _CallRow(this.call);

  final QuillCall call;

  @override
  Widget build() {
    final Uri address = Uri.parse(call.url);
    final int? status = call.status;
    final String? error = call.error;
    final bool waiting = status == null && error == null;
    final bool failed = error != null || (status != null && status >= 400);
    final String outcome = waiting ? 'waiting' : (status == null ? 'failed' : '$status');
    final Duration? took = call.took;
    return Tile(
      '${call.method} ${address.path}${address.hasQuery ? '?${address.query}' : ''}',
      subtitle: [address.host, if (took != null) '${took.inMilliseconds} ms', ?error].join(' · '),
      trailing: Text(outcome, kind: TextKind.caption, color: failed ? tokens.danger : null),
    );
  }
}
