# Guards

```dart
final user = state<User?>(null);
final signedIn = guard(() => user() != null, orElse: signIn);

final account = screen('/account', accountView, requires: signedIn);
```

A guarded screen shows `orElse` in its place until the condition holds, then
shows itself. There is no redirect to manage: signing in reveals the screen
the user asked for, signing out hides every guarded screen at once, and
links to a guarded screen behave the same way.
