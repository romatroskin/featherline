/// Turning values into JSON and back from one description. Pure Dart.
library;

import 'dart:convert';

/// How a value of type [T] becomes JSON and comes back. Make one for your
/// own types with [shape]; pass it as `shape:` to `stored`, `resource` and
/// `queued`.
class Shape<T> {
  const Shape({required this.toJson, required this.fromJson});

  /// Turns a value into something `jsonEncode` accepts.
  final Object? Function(T value) toJson;

  /// Builds a value from decoded JSON. Throws [FormatException] when the
  /// JSON does not fit.
  final T Function(Object? json) fromJson;

  /// The shape of a list of these.
  Shape<List<T>> get list => listOf<T>(this);

  /// The shape of one of these or null.
  Shape<T?> get orNull => Shape<T?>(
    toJson: (T? value) => value == null ? null : toJson(value),
    fromJson: (Object? json) => json == null ? null : fromJson(json),
  );

  /// Pairs this shape with a value to try it on, for the check tool:
  /// `checkScreens(screens, shapes: [todoShape.sample(aTodo)])`.
  ShapeSample sample(T value) => ShapeSample('$T', () => problemWith(value));

  /// Turns [sample] into JSON text and back, and says what went wrong, or
  /// null when the value survived. The check tool runs this for every
  /// sample it is given, because a shape's fields and its constructor are
  /// matched when the app runs, not when it compiles.
  ///
  /// It catches fields in the wrong order, of the wrong type, and missing
  /// required ones. It cannot catch an optional field that the shape leaves
  /// out, because nothing fails: the value is simply not saved.
  String? problemWith(T sample) {
    final String before;
    final String after;
    try {
      before = jsonEncode(toJson(sample));
      after = jsonEncode(toJson(fromJson(jsonDecode(before))));
    } catch (error) {
      return '$error';
    }
    return before == after ? null : 'Came back different. Wrote $before, read back $after.';
  }
}

/// A shape together with a value to try it on. See [Shape.sample].
class ShapeSample {
  const ShapeSample(this.name, this.problem);

  /// The name of the type.
  final String name;

  /// Says what went wrong, or null.
  final String? Function() problem;
}

/// Describes a type once, for both directions.
///
/// ```dart
/// class const Todo(final int id, final String title, final bool done, [final String notes = '']);
///
/// final todoShape = shape<Todo>(Todo.new, {
///   'id': (t) => t.id,
///   'title': (t) => t.title,
///   'done': (t) => t.done,
///   'notes': (t) => t.notes,
/// });
///
/// final saved = stored('todos', <Todo>[], shape: todoShape.list);
/// ```
///
/// [fields] lists every constructor argument in the constructor's order,
/// each with how to read it from a value. Text, numbers, booleans and null
/// need nothing more. Any other field names its own shape in [using]:
///
/// ```dart
/// final todoShape = shape<Todo>(Todo.new, {
///   'title': (t) => t.title,
///   'due': (t) => t.due,
///   'tags': (t) => t.tags,
///   'owner': (t) => t.owner,
/// }, using: {'due': date, 'tags': listOf<String>(), 'owner': userShape});
/// ```
///
/// A field missing from the JSON is passed as null, or left out when it and
/// everything after it are missing, so optional arguments at the end keep
/// their defaults and older saved data still loads.
Shape<T> shape<T>(
  Function constructor,
  Map<String, Object? Function(T value)> fields, {
  Map<String, Shape<Object?>> using = const <String, Shape<Object?>>{},
}) {
  for (final String name in using.keys) {
    if (!fields.containsKey(name)) {
      throw ArgumentError('shape<$T>: "using" names "$name", which is not one of the fields.');
    }
  }
  final List<String> names = fields.keys.toList(growable: false);
  return Shape<T>(
    toJson: (T value) => <String, Object?>{
      for (final MapEntry<String, Object? Function(T)> field in fields.entries)
        field.key: _write(using[field.key], field.value(value)),
    },
    fromJson: (Object? json) {
      if (json is! Map) {
        throw FormatException('$T: expected an object, got ${json.runtimeType}.');
      }
      // Arguments missing at the end are left out so defaults apply.
      var count = names.length;
      while (count > 0 && !json.containsKey(names[count - 1])) {
        count--;
      }
      final arguments = <Object?>[
        for (var i = 0; i < count; i++) _read<T>(names[i], using[names[i]], json[names[i]]),
      ];
      final Object? built;
      try {
        built = Function.apply(constructor, arguments);
      } catch (error) {
        throw FormatException(
          '$T: the constructor did not accept the fields ${names.take(count).join(', ')}, in that '
          'order. Check that the shape lists the constructor arguments in order and that each '
          'has the right type. ($error)',
        );
      }
      if (built is! T) {
        throw FormatException('$T: the constructor returned ${built.runtimeType}.');
      }
      return built;
    },
  );
}

Object? _write(Shape<Object?>? via, Object? value) {
  if (via == null || value == null) {
    return value;
  }
  // The field's own shape was declared for its exact type.
  return (via as dynamic).toJson(value) as Object?;
}

Object? _read<T>(String name, Shape<Object?>? via, Object? json) {
  if (via == null || json == null) {
    return json;
  }
  try {
    return via.fromJson(json);
  } on FormatException catch (error) {
    throw FormatException('$T.$name: ${error.message}');
  } catch (error) {
    throw FormatException('$T.$name: $error');
  }
}

/// The shape of a list. With no [item], the items are plain JSON values:
/// `listOf<String>()`.
Shape<List<T>> listOf<T>([Shape<T>? item]) => Shape<List<T>>(
  toJson: (List<T> all) => <Object?>[for (final T value in all) item == null ? value : item.toJson(value)],
  fromJson: (Object? json) {
    if (json is! List) {
      throw FormatException('Expected a list, got ${json.runtimeType}.');
    }
    return <T>[
      for (final Object? value in json)
        if (item != null) item.fromJson(value) else if (value is T) value else throw FormatException('Expected $T in the list, got ${value.runtimeType}.'),
    ];
  },
);

/// The shape of a map from text to values. With no [item], the values are
/// plain JSON values.
Shape<Map<String, T>> mapOf<T>([Shape<T>? item]) => Shape<Map<String, T>>(
  toJson: (Map<String, T> all) => <String, Object?>{
    for (final MapEntry<String, T> e in all.entries) e.key: item == null ? e.value : item.toJson(e.value),
  },
  fromJson: (Object? json) {
    if (json is! Map) {
      throw FormatException('Expected an object, got ${json.runtimeType}.');
    }
    return <String, T>{
      for (final MapEntry<Object?, Object?> e in json.entries)
        e.key! as String: item != null
            ? item.fromJson(e.value)
            : e.value is T
            ? e.value as T
            : throw FormatException('Expected $T for "${e.key}", got ${e.value.runtimeType}.'),
    };
  },
);

/// The shape of a moment in time, written as ISO 8601 text in UTC and read
/// back as local time.
final Shape<DateTime> date = Shape<DateTime>(
  toJson: (DateTime value) => value.toUtc().toIso8601String(),
  fromJson: (Object? json) {
    final DateTime? parsed = json is String ? DateTime.tryParse(json) : null;
    if (parsed == null) {
      throw FormatException('Expected a date as text, got $json.');
    }
    return parsed.toLocal();
  },
);

/// The shape of a number that may arrive without a decimal point. JSON
/// writes 3.0 as 3, which is not a `double` when read back.
final Shape<double> decimal = Shape<double>(
  toJson: (double value) => value,
  fromJson: (Object? json) => json is num ? json.toDouble() : throw FormatException('Expected a number, got $json.'),
);

/// The shape of an enum, written by name: `oneOf(Status.values)`.
Shape<E> oneOf<E extends Enum>(List<E> values) => Shape<E>(
  toJson: (E value) => value.name,
  fromJson: (Object? json) {
    for (final E value in values) {
      if (value.name == json) {
        return value;
      }
    }
    throw FormatException('Expected one of ${values.map((E v) => v.name).join(', ')}, got $json.');
  },
);
