* `Badge` (a label, a count or a dot, alone or pinned to a corner),
  `Avatar` (a round picture, or initials when there is none) and `Callout`
  (a message set apart, with an optional action and close button), with
  `Tone` for what they are about.
  These are new public names. An app with its own `Avatar`, `Badge`,
  `Callout` or `Tone` in a file that is imported beside Featherline will
  be told the name is defined twice: use the built-in one, rename yours,
  or hide Featherline's with `import 'package:featherline/featherline.dart'
  hide Avatar;`.
