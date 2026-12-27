# Forms

A field is state with rules. A form is a set of fields and what to do
when they are all valid.

```dart
final title = field('', [required(), maxLength(80)]);
final email = field('', [required(), validEmail()]);

final signUp = form([title, email], submit: () async {
  await server.post('/people', body: {'name': title(), 'email': email()});
});
```

```dart
Input(title, label: texts().name)
Input(email, label: texts().email, kind: .email, onSubmit: signUp.action)
Button(texts().save, onTap: signUp.action)
```

An `Input` given a field shows the field's error under itself. There is
no form widget and no key: the fields are the form.

## When an error shows

Not while the user is still typing the first time. A field's error shows
once the user has changed the field and left it, or has tried to send
the form. From then on it follows every keystroke, so it goes away the
moment the value is right.

## Sending

`signUp.action` is what a button or the keyboard's Done key calls. It

* marks every field as touched, so every error shows;
* runs `submit` only if every field is valid;
* is null while a submit is running, which disables the button and
  makes a second tap do nothing;
* keeps what `submit` throws in `signUp.submitError`, for the screen to
  show.

```dart
if (signUp.submitError case final Object error) Text('$error', color: tokens.danger)
```

`await signUp.submit()` does the same from code and answers whether it
went through.

## Rules

| Rule | Passes when |
|---|---|
| `required()` | the text is not empty or only spaces |
| `minLength(8)`, `maxLength(80)` | the text has that many characters |
| `validEmail()` | the text looks like an email address |
| `pattern(RegExp(r'^\d{5}$'), texts().fiveDigits)` | the text matches |
| `rule<T>((value) => ..., message)` | your test passes; works for any type |

The built-in rules have messages in the language in effect; each takes
its own message as an argument. A rule is a function from the value to
a message or null, so one can be written in place:

```dart
final age = field<int?>(null, [(value) => value == null || value < 18 ? texts().adultsOnly : null]);
```

## Fields that are not text

A field holds any type and binds to the control for it:

```dart
final due = field<DateTime?>(null);
final priority = field('normal');

DateInput(due, label: texts().due)
Select(priority, label: texts().priority, options: {'low': texts().low, 'normal': texts().normal})
```

## What a field and a form know

| | |
|---|---|
| `title()` | the value |
| `title.error` | the message to show now, or null |
| `title.isValid`, `title.isDirty`, `title.isTouched` | |
| `title.reset()` | back to its first value, untouched |
| `signUp.isValid`, `signUp.isDirty`, `signUp.isSubmitting` | |
| `signUp.reset()` | every field back, and the error forgotten |

`isDirty` is what a "Discard changes?" question asks before going back.

## In examples

```dart
example('invalid', [email.touchedWith('not an address')]),
example('save empty', []).then([.tap('Save'), .see('Required')]),
```

`touchedWith` puts a value in a field as if the user had typed it and
left, so the error is on screen.
