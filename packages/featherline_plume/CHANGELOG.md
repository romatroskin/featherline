# Changelog

## 0.2.4

* A screen folded: the **Book** size shows a phone that opens like a
  book, held half open, with the fold drawn. `PlumeSize.tabletop` folds
  across; `PlumeSize(name, size, fold, hinge)` makes others. Needs
  `featherline` 0.6.13.

## 0.2.3

* Works with Featherline 0.6.

## 0.2.2

* `PlumeStates` shows components of your own in every state at once: at
  rest, under the pointer, held down and focused, in light and in dark,
  side by side. It takes the same map as `checkComponents`.
* Needs `featherline` 0.5.1.

## 0.2.1

* Works with `featherline` 0.5.

## 0.2.0

* Works with Featherline 0.4.

## 0.1.2

* Every public name now has a doc comment.

## 0.1.1

* The code is formatted with `dart format`, at the width set in the
  package's `analysis_options.yaml`. Nothing behaves differently.

## 0.1.0

First release.

* Browse every screen and example of an app.
* Device sizes, light and dark, text sizes, and the app's languages.
* The previewed screen is live; Reset undoes what was done to it.
