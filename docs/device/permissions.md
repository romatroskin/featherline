# Permissions

```dart
final camera = permission(.camera);

switch (camera()) {
  .granted || .limited => Scanner(),
  .blocked => Button('Open settings', onTap: camera.openSettings),
  _ => Button('Allow camera', onTap: camera.request),
}
```

A permission is state with five values: `unknown` for the first moments
after start, `granted`, `limited` (part of it, such as selected photos),
`denied` (the app may ask) and `blocked` (the system will not ask again;
only the settings can change it). `request()` shows the system's question
and `openSettings()` opens the app's settings page. When the user comes
back to the app, every permission is looked up again, so a change made in
the settings shows at once.

The kinds are `camera`, `microphone`, `photos`, `location`, `notifications`,
`contacts`, `calendar` and `bluetooth`.

In tests, examples and Plume nothing reaches the system. An example shows a
state with `camera.withValue(Access.blocked)`, and a test chooses the
user's answer with `App(permissions: MemoryPermissions(answers: {...}))`.

The platforms still need their own declarations, which Featherline cannot
write for you: a usage text in `ios/Runner/Info.plist` (for the camera,
`NSCameraUsageDescription`) and a `<uses-permission>` entry in the Android
manifest. `dart run featherline_check:doctor` says which are missing and
prints the lines.

On iOS, an app built with Swift packages (Flutter's default now) needs
nothing more: the usage text switches the permission on. Clear Xcode's
DerivedData once after adding one. An app still on CocoaPods also needs
the matching `PERMISSION_CAMERA=1` line in its `Podfile`, or iOS reports
the permission as blocked. The
[permission_handler setup notes](https://pub.dev/packages/permission_handler#setup)
list every key.
