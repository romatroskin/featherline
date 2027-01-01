# Languages

```dart
class Texts(final String title, final String Function(int n) left);

Texts texts() => byLanguage({
  'en': Texts('Todos', (n) => n == 1 ? '1 left' : '$n left'),
  'es': Texts('Tareas', (n) => n == 1 ? 'Queda 1' : 'Quedan $n'),
});

Page(title: texts().title, [Text(texts().left(3))]);
```

The texts are an ordinary class, so a language that misses one does not
compile, every use is checked, and plurals are plain functions. The app
follows the device's language; `setLocale('es')` overrides it and
`setLocale(null)` follows the device again. A language tag is matched
exactly first (`es-MX`), then by language (`es`), then the fallback.

Featherline's own texts (Back, Try again, the default rule messages) come
in English, Spanish, French, German, Portuguese and Italian. For others
pass `App(strings: {'nl': ...})` and add to `ruleTexts`. Right-to-left languages mirror the layout.

For a translated validation message, write the rule as a function:
`(v) => v.trim().isEmpty ? texts().nameIt : null`.
