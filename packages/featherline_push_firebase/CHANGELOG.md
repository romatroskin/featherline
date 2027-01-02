# Changelog

## 0.1.3

* `FirebaseCarrier(whenClosed:)`: a function of the app that runs for a
  push that arrives while the app is behind or closed, before anyone taps
  it. Saved state and secrets are open in it. Needs `featherline` 0.6.11.

## 0.1.2

* Works with Featherline 0.6.

## 0.1.1

* Works with `featherline` 0.5.

## 0.1.0

* The first version: `FirebaseCarrier`, which delivers Featherline's `push`
  through Firebase Cloud Messaging on iOS, Android and macOS.
