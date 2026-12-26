# Changelog

## 0.2.0

First release.

* Renders every example of every screen at phone and tablet size, in light and dark.
* Performs walk-through steps and re-checks the screen after each.
* Reports exceptions, overflow, small tap targets, missing labels and low contrast as JSON.
* Runs every case in several languages with `locales`.
* Undoes whatever a case changes before the next one.
* Waits for fades to finish before judging a screen, so a control that has
  just become enabled is not reported as faint.
