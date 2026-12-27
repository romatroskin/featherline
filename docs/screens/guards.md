# Guards

A guard is a condition a screen needs, and what to show while it does
not hold. The usual one is "signed in".

```dart
final signedIn = guard(() => session.isOpen, orElse: signInScreen);

final inbox = screen('/inbox', inboxView, requires: signedIn);
final profile = screen('/profile', profileView, requires: signedIn);
```

A guarded screen shows `orElse` in its own place until the condition
holds, then shows itself.

## There is no redirect

The condition reads state, so the screen follows it:

* **Signing in reveals the screen that was asked for.** A link to
  `/inbox` opened while signed out shows the sign-in screen at that
  address; once the token is set, the inbox is there. Nothing has to
  remember where the user was going.
* **Signing out hides every guarded screen at once**, wherever the user
  is, because the condition stopped holding.
* **Links and notifications behave the same.** They open the screen;
  the guard decides what is seen.

The sign-in screen does not navigate after signing in. It sets the
token and is replaced.

## Other conditions

A guard is any condition over state:

```dart
final onboarded = guard(() => profile.data?.name != null, orElse: welcome);
final canPay = guard(() => plan() == Plan.pro, orElse: upgrade);
```

## In examples

An example of a guarded screen puts someone in place first, or the
check would only ever draw the sign-in screen:

```dart
example('loaded', [token.withValue('sample-token'), todos.withData(sampleTodos)])
```

Apps usually keep that in one helper, `signedInOnSamples()`, shared by
every example. See [The signed-in user](../state/the-signed-in-user.md).
