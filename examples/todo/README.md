# Todo example

A todo app built with [Featherline](../../packages/featherline): a list with
search, a detail screen, and a form to add a todo. `lib/main.dart` is the
whole app.

```sh
flutter run
flutter test        # the check tool and the interaction tests
```

## The Device screen

The Device button on the list opens one of each thing that lives on the
phone, to try by hand:

| Section | What to do | What should happen |
|---|---|---|
| Saved state | Count up, quit the app, start it again | The count is still there |
| Secret | Save a secret, restart | Still saved; Forget it removes it |
| Camera permission | Allow camera | The system asks; the screen follows the answer, also after a change in Settings |
| Notifications | Notify in 5 seconds, then leave the app | A notification appears; tapping it opens "Buy milk" |
| Offline writes | Untick Server reachable, Send a change, tick it again | The change waits, then goes |

The platform files this needs are in the repository: the camera text in
`ios/Runner/Info.plist`, the notification delegate in
`ios/Runner/AppDelegate.swift`, and desugaring and the receivers in the
Android build and manifest. The iOS project uses Swift packages, where the
camera text is also what switches the camera permission on, so there is no
`Podfile`.
