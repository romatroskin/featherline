/// Path matching for screens. Pure Dart: no Flutter imports.
library;

/// A path such as `/todos/:id`, where `:id` is a parameter.
class RoutePattern {
  /// A pattern for [pattern], which must start with `/`.
  RoutePattern(this.pattern)
    : assert(pattern.startsWith('/'), 'A screen path must start with "/": $pattern'),
      _segments = _split(pattern);

  /// The path as written, such as `/todos/:id`.
  final String pattern;
  final List<String> _segments;

  static List<String> _split(String path) => path.split('/').where((String s) => s.isNotEmpty).toList(growable: false);

  /// Names of the parameters, in order.
  List<String> get parameters => <String>[
    for (final String segment in _segments)
      if (segment.startsWith(':')) segment.substring(1),
  ];

  /// Returns the parameter values when [path] fits this pattern, else null.
  /// A query string or fragment in [path] is ignored.
  Map<String, String>? match(String path) {
    final Uri uri = Uri.parse(path);
    final List<String> parts = uri.pathSegments.where((String s) => s.isNotEmpty).toList();
    if (parts.length != _segments.length) {
      return null;
    }
    final values = <String, String>{};
    for (var i = 0; i < parts.length; i++) {
      final String segment = _segments[i];
      if (segment.startsWith(':')) {
        values[segment.substring(1)] = parts[i];
      } else if (segment != parts[i]) {
        return null;
      }
    }
    return values;
  }

  /// Builds a concrete path by putting [values] in place of the parameters.
  String fill(Map<String, String> values) {
    if (_segments.isEmpty) {
      return '/';
    }
    final buffer = StringBuffer();
    for (final String segment in _segments) {
      buffer.write('/');
      if (segment.startsWith(':')) {
        final String? value = values[segment.substring(1)];
        if (value == null) {
          throw ArgumentError('No value for "$segment" in "$pattern".');
        }
        buffer.write(Uri.encodeComponent(value));
      } else {
        buffer.write(segment);
      }
    }
    return buffer.toString();
  }
}

/// Turns the text of a path parameter into a [T]. Supports [String], [int],
/// [double] and [bool]; other types need an explicit parser.
T parseArgument<T>(String text) {
  final Object? value = switch (T) {
    const (String) => text,
    const (int) => int.tryParse(text),
    const (double) => double.tryParse(text),
    const (bool) => switch (text) {
      'true' => true,
      'false' => false,
      _ => null,
    },
    _ => throw ArgumentError('No built-in parser for $T. Pass parse: to the screen so links can open it.'),
  };
  if (value == null) {
    throw FormatException('"$text" is not a valid $T.');
  }
  return value as T;
}
