# Badges, avatars and callouts

Three small components for marking, naming and telling.

## Badge

A small label that marks something: a status, a count, or just a dot.

```dart
Badge('New')
Badge('Overdue', tone: .danger)
Badge.count(unread, label: '$unread unread')
Badge.dot(tone: .danger, label: 'Offline')
```

Give `child:` to pin the badge to the corner of something:

```dart
Badge.count(unread, label: '$unread unread', child: Icon(Icons.inbox, label: 'Inbox'))
```

A count of zero shows nothing and one over 99 shows `99+`, so the badge
can be given the number as it is. Screen readers hear `label:`, or the
badge's own words when there is none; a number alone says little, so give
a count a label.

## Avatar

A person, as a round picture or, without one, their initials.

```dart
Avatar('Ada Lovelace')                                  // AL
Avatar('Ada Lovelace', image: user.photo, size: 56)
```

The initials show while the picture loads and when it cannot be loaded,
so there is never an empty circle. Screen readers hear the name.

## Callout

A message set apart on the screen, which stays until it is dealt with.

```dart
Callout('Orders placed today are roasted on Monday.')

Callout('The card was declined.',
    title: 'Payment failed',
    tone: .danger,
    action: 'Try another card',
    onAction: changeCard)

Callout('Your trial ends on Friday.', onDismiss: () => seen.set(true))
```

Which to use: a callout for something the user should know or fix while
they are on the screen; [`toast`](../screens/dialogs-and-sheets.md) for
something that happened and needs no answer; `confirm` for a question. A
callout that reports a problem is announced by screen readers when it
appears.

## Tone

`tone:` says what a badge or a callout is about, and that decides its
colours:

| Tone | For |
|---|---|
| `.neutral` | nothing in particular: the quiet colours of the surface |
| `.primary` | worth noticing |
| `.success` | went well or is in order: paid, saved, online |
| `.warning` | needs care but is not wrong yet: due soon, a trial about to end |
| `.danger` | wrong, or will be lost |

Each uses a pair of theme colours that the check tool holds to a readable
contrast. A theme need not name `success` and `warning`: left out, they
are a green and an amber that read on its page, light or dark. A callout
with `.danger` or `.warning` is announced by screen readers when it
appears.

Colour is never the only sign: a badge has its words and a callout its
text, so say "Paid" or "Due soon", not only green or amber.
