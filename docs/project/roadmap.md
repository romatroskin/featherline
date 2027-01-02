# The way to 1.0

1.0 is a promise that the API stops breaking. So the way there is mostly
proving what is built, not adding to it. No dates: the later steps wait on
people outside the project using it.

## 0.6.x: close the known gaps

Additive work, released as patch versions as it is done. What is left is
the list in [Known gaps](known-gaps.md): a push that does work while the
app is closed for every carrier, a fold anywhere but in `Panes`, a list
with no height that builds only the rows in sight, an upload that goes on
from where it stopped, and on the web motion that follows the scroll in
every browser and more languages.

## 0.7: the one planned breaking release

* First, what is written and tested but not yet seen on the device that
  matters, in one pass: a real iPhone and a real Android phone, Safari and
  Firefox, an iPad and an Android tablet. The list is at the end of
  [Known gaps](known-gaps.md).
* Then the changes that break: `Animated(curve:)` gives way to `ease:`, a
  page with a list scrolls as one by default, and `featherline_html` stops
  calling itself a preview.
* Whether `featherline_background` keeps the plugin under it or has its
  own code on iOS, where a missing line of setup now ends the app.

## 0.8 and 0.9: proof from outside

* One real app built end to end by an agent and put in the stores. It is
  what the project says it is for, and it has not been done.
* People outside the project using it, and what they run into mended.
* The built-in words read by people who speak French, German, Portuguese
  and Italian.
* VoiceOver and TalkBack, on devices.
* Performance on an older Android phone.

## 1.0: the API stays

* Some months of real use with no change that breaks.
* Every public name documented.
* A written rule for what stable means: what can change in a patch
  release, in a minor one, and what waits for 2.0.

## What could change this

Everything so far was checked by its two authors, on simulators. An API
that reads well to them can read wrong to the first ten people who did
not write it. If that happens, 0.8 and 0.9 are where it is mended, and
they take as long as that takes.
