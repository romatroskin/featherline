/// Form fields and validation. Pure Dart: no Flutter imports.
library;

import 'locale.dart';
import 'reactive.dart';
import 'resource.dart';

/// A validation rule: returns a message when [value] is not acceptable, or
/// null when it is fine.
typedef Rule<T> = String? Function(T value);

/// The default messages of the built-in rules, in one language.
class RuleTexts {
  /// The messages of the built-in rules in one language.
  const RuleTexts({required this.required, required this.atLeast, required this.atMost, required this.email});

  /// Shown by `required()` for an empty field.
  final String required;

  /// Shown by `minLength(n)`, given the length asked for.
  final String Function(int length) atLeast;

  /// Shown by `maxLength(n)`, given the length allowed.
  final String Function(int length) atMost;

  /// Shown by `validEmail()`.
  final String email;
}

String _atLeastEn(int n) => 'Use at least $n characters';
String _atMostEn(int n) => 'Use at most $n characters';
String _atLeastEs(int n) => 'Usa al menos $n caracteres';
String _atMostEs(int n) => 'Usa como máximo $n caracteres';
String _atLeastFr(int n) => 'Utilisez au moins $n caractères';
String _atMostFr(int n) => 'Utilisez au plus $n caractères';
String _atLeastDe(int n) => 'Mindestens $n Zeichen';
String _atMostDe(int n) => 'Höchstens $n Zeichen';
String _atLeastPt(int n) => 'Use pelo menos $n caracteres';
String _atMostPt(int n) => 'Use no máximo $n caracteres';
String _atLeastIt(int n) => 'Usa almeno $n caratteri';
String _atMostIt(int n) => 'Usa al massimo $n caratteri';

/// The default rule messages by language tag. English, Spanish, French,
/// German, Portuguese and Italian are built in; add an entry to cover
/// another language.
final Map<String, RuleTexts> ruleTexts = <String, RuleTexts>{
  'en': const RuleTexts(
    required: 'Required',
    atLeast: _atLeastEn,
    atMost: _atMostEn,
    email: 'Enter a valid email address',
  ),
  'es': const RuleTexts(
    required: 'Obligatorio',
    atLeast: _atLeastEs,
    atMost: _atMostEs,
    email: 'Escribe un correo válido',
  ),
  'fr': const RuleTexts(
    required: 'Obligatoire',
    atLeast: _atLeastFr,
    atMost: _atMostFr,
    email: 'Saisissez une adresse e-mail valide',
  ),
  'de': const RuleTexts(
    required: 'Erforderlich',
    atLeast: _atLeastDe,
    atMost: _atMostDe,
    email: 'Gib eine gültige E-Mail-Adresse ein',
  ),
  'pt': const RuleTexts(
    required: 'Obrigatório',
    atLeast: _atLeastPt,
    atMost: _atMostPt,
    email: 'Digite um e-mail válido',
  ),
  'it': const RuleTexts(
    required: 'Obbligatorio',
    atLeast: _atLeastIt,
    atMost: _atMostIt,
    email: 'Inserisci un indirizzo email valido',
  ),
};

// Read when a rule runs, so messages follow the language in effect.
RuleTexts _texts() => Localized<RuleTexts>(ruleTexts).resolve(currentLocale());

/// Fails when the text is empty or only spaces.
///
/// A [message] given here is fixed. For a translated one, write the rule as
/// a function: `(v) => v.trim().isEmpty ? texts().nameIt : null`.
Rule<String> required([String? message]) =>
    (String value) => value.trim().isEmpty ? message ?? _texts().required : null;

/// Fails when the text is shorter than [length]. Empty text passes, so
/// combine with [required] when the field must be filled in.
Rule<String> minLength(int length, [String? message]) =>
    (String value) => value.isNotEmpty && value.length < length ? message ?? _texts().atLeast(length) : null;

/// Fails when the text is longer than [length].
Rule<String> maxLength(int length, [String? message]) =>
    (String value) => value.length > length ? message ?? _texts().atMost(length) : null;

final RegExp _emailShape = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

/// Fails when the text does not look like an email address. Empty text
/// passes, so combine with [required] when the field must be filled in.
Rule<String> validEmail([String? message]) =>
    (String value) => value.isEmpty || _emailShape.hasMatch(value.trim()) ? null : message ?? _texts().email;

/// Fails when the text does not match [shape]. Empty text passes.
Rule<String> pattern(RegExp shape, String message) =>
    (String value) => value.isEmpty || shape.hasMatch(value) ? null : message;

/// A rule from any condition: fails with [message] when [ok] returns false.
Rule<T> rule<T>(bool Function(T value) ok, String message) =>
    (T value) => ok(value) ? null : message;

/// A piece of state that knows whether its value is acceptable. Create one
/// with [field].
///
/// A field is a [Cell], so it works anywhere state does: `Input(title, ...)`.
class Field<T> extends Cell<T> {
  /// A field that starts at [initial] and is held to [rules]. Usually made
  /// with `field`.
  Field(this.initial, [this.rules = const <Never>[]]) : super(initial);

  /// The value the field starts with and returns to on [reset].
  final T initial;

  /// The rules, checked in order. The first failure is the [problem].
  final List<Rule<T>> rules;

  final Cell<bool> _touched = Cell<bool>(false);

  late final Computed<String?> _problem = Computed<String?>(() {
    final T current = this();
    for (final Rule<T> check in rules) {
      final String? message = check(current);
      if (message != null) {
        return message;
      }
    }
    return null;
  });

  /// What is wrong with the current value, or null when it is fine. This is
  /// known from the start, before the user has done anything.
  String? get problem => _problem();

  /// What to show the user: the [problem], but only once the field has been
  /// [touch]ed, so an empty form does not open covered in errors.
  String? get error => _touched() ? _problem() : null;

  /// Whether every rule passes for the value as it is now.
  bool get isValid => _problem() == null;

  /// Whether the value differs from [initial].
  bool get isDirty => this() != initial;

  /// Whether the user has left the field or tried to submit.
  bool get isTouched => _touched();

  /// Marks the field as visited, so its [error] shows. Inputs call this when
  /// they lose focus, and forms call it for every field on submit.
  void touch() => _touched.set(true);

  /// Puts the field back to [initial] and hides its error.
  void reset() {
    batch(() {
      set(initial);
      _touched.set(false);
    });
  }

  /// Shows [value] with its error visible while an example or test is
  /// active.
  Override touchedWith(T value) {
    late T savedValue;
    late bool savedTouched;
    return Override(
      apply: () {
        savedValue = peek();
        savedTouched = _touched.peek();
        batch(() {
          set(value);
          _touched.set(true);
        });
      },
      restore: () => batch(() {
        set(savedValue);
        _touched.set(savedTouched);
      }),
    );
  }
}

/// Creates a form field.
///
/// ```dart
/// final title = field('', [required(), maxLength(80)]);
/// Input(title, label: 'Title');   // shows the error under the field
/// ```
Field<T> field<T>(T initial, [List<Rule<T>> rules = const <Never>[]]) => Field<T>(initial, rules);

/// A group of fields with one submit action. Create one with [form].
class FormGroup {
  /// A form over [fields] that calls [submit] once they are all valid.
  /// Usually made with `form`.
  FormGroup(this.fields, {required Future<void> Function() submit}) : _submit = submit;

  /// The fields this form checks and resets.
  final List<Field<Object?>> fields;
  final Future<void> Function() _submit;

  final Cell<bool> _submitting = Cell<bool>(false);
  final Cell<Object?> _submitError = Cell<Object?>(null);

  /// Whether every field is acceptable.
  bool get isValid => fields.every((Field<Object?> f) => f.isValid);

  /// Whether any field differs from its initial value.
  bool get isDirty => fields.any((Field<Object?> f) => f.isDirty);

  /// Whether a submit is running.
  bool get isSubmitting => _submitting();

  /// What the last submit threw, or null. Cleared when a new submit starts.
  Object? get submitError => _submitError();

  /// The callback for a submit button: null while a submit is running, so
  /// the button disables itself and a double tap cannot submit twice.
  ///
  /// ```dart
  /// Button('Save', onTap: newTodo.action)
  /// ```
  void Function()? get action => _submitting() ? null : submit;

  /// Shows every field's error, and if all are fine runs the submit
  /// function. Returns whether it ran and finished without throwing.
  Future<bool> submit() async {
    if (_submitting.peek()) {
      return false;
    }
    batch(() {
      for (final Field<Object?> f in fields) {
        f.touch();
      }
      _submitError.set(null);
    });
    if (!untracked(() => isValid)) {
      return false;
    }
    _submitting.set(true);
    try {
      await _submit();
      return true;
    } catch (error) {
      _submitError.set(error);
      return false;
    } finally {
      _submitting.set(false);
    }
  }

  /// Puts every field back to its initial value and clears errors.
  void reset() {
    batch(() {
      for (final Field<Object?> f in fields) {
        f.reset();
      }
      _submitError.set(null);
    });
  }
}

/// Groups fields under one submit action.
///
/// ```dart
/// final title = field('', [required()]);
/// final newTodo = form([title], submit: () async {
///   await api.create(title());
/// });
/// ```
///
/// [submit] runs only when every field is valid.
FormGroup form(List<Field<Object?>> fields, {required Future<void> Function() submit}) =>
    FormGroup(fields, submit: submit);
