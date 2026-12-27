# Secrets

```dart
final token = secret('token');

token.set(response.token);   // saved in the keychain
token();                     // null until something is saved
token.clear();               // sign out

final signedIn = guard(() => token() != null, orElse: signIn);
```

A secret is text kept in the device's protected storage: the keychain on iOS
and macOS, encrypted storage on Android. It is state, so a guard that reads
it lets the user in the moment they sign in and shows the sign-in screen the
moment the secret is cleared. Like saved state, it needs no setup and stays
in memory in tests, examples and Plume.

Two things the platforms do that are worth knowing: on iOS the keychain
outlives the app, so a secret can still be there after the app is deleted
and installed again; and a macOS app needs the Keychain Sharing capability
turned on in Xcode.
