# Accessibility

What Featherline does by itself, what the check enforces, and what has
not been verified yet.

## Built into the components

* **Labels.** Every control is announced with its label. `Image`,
  `Check`, `Switch` and every input require one; an `Icon` that carries
  meaning takes `label:`.
* **Touch targets.** Buttons, tiles and every other control are at least
  48 by 48 to the touch, whatever they look like.
* **Keyboards.** Controls take focus in order and show a focus ring in
  the primary colour. Return activates a button; `Input(onSubmit:)`
  sends a form.
* **Text size.** Text follows the size the user chose on the device.
* **Reduced motion.** When the device asks for less motion, transitions
  are switched off.
* **Light and dark.** `App` follows the device and switches themes.
* **States are said, not only shown.** A chosen tab, a selected tile, a
  ticked check and a disabled button are reported as such.
* **Refreshing without pulling.** A list that refreshes on a pull also
  offers Refresh as an action to screen readers, and answers F5 and Ctrl
  or Cmd with R.
* **Dialogs and sheets** are announced by their title and closed by the
  system's back gesture or by tapping outside.

## Enforced by the check

Run on every example of every screen, at two sizes and in two themes:

| Problem | Meaning |
|---|---|
| `label` | a control has nothing for a screen reader to say |
| `tap-target` | a control is smaller than 48 by 48 |
| `contrast` | text or a control is too faint against what is behind it |
| `tokens` | the theme itself fails: text, muted text, the primary colour or the danger colour does not reach the WCAG AA ratio on its background |
| `overflow` | content does not fit, also with long text and on a small phone |

A screen that passes can be read and operated. That is not the same as
being pleasant to use with a screen reader, which no tool can judge.

## Not verified, and known gaps

* **Screen readers on a device.** The app has not yet been gone through
  with VoiceOver or TalkBack on a real phone. Labels and states are
  tested through Flutter's semantics, not by ear.
* **Right-to-left languages** are not tested.
* **Markdown** text cannot be selected or copied.

Until the first item is done, treat the list above as what the code
intends, not as a claim that it has been heard to work.
