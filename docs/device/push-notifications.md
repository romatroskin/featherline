# Push notifications

A push is a message your server sends to the device. It arrives whether
or not the app is open. Featherline gives the app one small way to work
with pushes and leaves the delivery to a *carrier*: Firebase, OneSignal,
Apple's own service, or one you write. The app's code is the same
whichever is behind it.

```dart
// main.dart
Future<void> main() async {
  await usePush(FirebaseCarrier());   // from featherline_push_firebase
  runApp(App(home: home));
}
```

```dart
// When the user turns reminders on:
final bool on = await push.enable();
```

`push.enable()` asks the user to allow notifications, if they have not
been asked, registers the device with the service, and answers whether
pushes can now arrive. Ask at a moment the user understands why, not when
the app starts.

## The device's address

The service gives each device an address, a token, and your server sends
pushes to it. It is state, and it can change, so send it from an effect:

```dart
final _saveDevice = session.queued<String>('saveDevice', api.saveDevice);

final sendToken = effect(() {
  final String? token = push.token();
  if (token != null && session.isOpen) _saveDevice(token);
});
```

Queued, the token reaches your server even if the device is offline at
that moment. When the user signs out, `push.disable()` stops pushes to
the device; tell your server to forget the token too.

## What a push opens

A push that carries `open` in its data opens that screen when the user
taps it, also when the tap starts the app, exactly as `notify(open:)`
does:

```json
{"title": "Roast ready", "body": "Kestrel, batch 12", "data": {"open": "/roasts/12"}}
```

The path goes through the app's screens and guards like any link, so a
push for a signed-out user leads to the sign-in screen first.

## A push while the app is open

The system does not always show a push that arrives while the app is in
front. `push.last` holds it, so the app decides:

```dart
final showArrived = effect(() {
  final PushMessage? message = push.last();
  if (message != null) toast(message.title ?? message.body ?? '');
});
```

`message.data` has everything the server sent along.

## A push while the app is closed

With Firebase, a push can do work before anyone taps it: save what it
brought, or fetch what is new.

```dart
@pragma('vm:entry-point')
Future<void> whenClosed(PushMessage push) async {
  unread.update((int n) => n + 1);
}

await usePush(FirebaseCarrier(whenClosed: whenClosed));
```

The system starts the function on its own, without `main` and without a
screen: it is a function at the top of a file, and saved state and secrets
are open in it. What a server has to send, and what iOS allows, is in
[the Firebase package's README](https://pub.dev/packages/featherline_push_firebase).
The Apple and OneSignal carriers do not have this yet.

## Topics

Services that deliver by topic take `push.follow('roasts')` and
`push.unfollow('roasts')`. A device follows a topic after it is enabled.

## In examples and tests

Until `usePush` is called, and always in examples, the check and Plume,
pushes run on a stand-in that reaches no service. A test plays the server
and the user:

```dart
final service = MemoryPush();
await usePush(service);
await usePermissions(MemoryPermissions(answers: {PermissionKind.notifications: Access.granted}));

expect(await push.enable(), true);
expect(push.token(), 'sample-device-token');

service.deliver(const PushMessage(title: 'Roast ready'));          // arrives while open
service.tap(PushMessage.fromData({'open': '/roasts/12'}));         // the user taps one
```

## Carriers

| Package | Delivers through | Platforms |
|---|---|---|
| [`featherline_push_firebase`](https://pub.dev/packages/featherline_push_firebase) | Firebase Cloud Messaging | Android (seen working); iOS and macOS (tests only so far) |
| [`featherline_push_onesignal`](https://github.com/romatroskin/featherline/tree/main/packages/featherline_push_onesignal), not on pub.dev yet | OneSignal | iOS, Android |
| [`featherline_push_apple`](https://pub.dev/packages/featherline_push_apple) | Apple's push service, with no other service in the app | iOS |

Each package's page has the setup its service needs: the project to
create, the capability to turn on in Xcode, the key to upload.

On Android, pushes to ordinary phones travel through Google's Firebase
Cloud Messaging whichever of these you choose; OneSignal uses it
underneath.

For another service, implement `PushCarrier`: five methods that start
listening, register the device, unregister it, and follow and unfollow a
topic. Report the token, arriving pushes and taps to the `PushEvents` it
is started with, and `PushMessage.fromData` reads `open` out of a push's
data for you.

A push your app schedules for itself, with no server, is a
[notification](notifications.md).
