import 'package:featherline/featherline.dart';
import 'package:featherline_push_firebase/featherline_push_firebase.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/widgets.dart' show WidgetsFlutterBinding;

// A roastery's phone app with one job: tell the roaster a batch is ready.
//
// The Firebase project's settings come from the platform files that
// `flutterfire configure` writes, so no project is named in this file.

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  started.set(await usePush(FirebaseCarrier()));
  runApp(App(title: 'Push', home: home, screens: [roast]));
}

final Screen0 home = screen('/', homeView);
final Screen0 roast = screen('/roast', roastView);

/// Whether Firebase started. False means the project's files are missing.
final Cell<bool> started = state(false);

/// What the last try to turn pushes on answered.
final Cell<String> answer = state('Not asked yet');

Future<void> turnOn() async {
  final bool on = await push.enable();
  answer.set(on ? 'On' : 'Firebase gave this device no token');
  // Printed so it can be copied from the terminal into the Firebase console.
  debugPrint('PUSH TOKEN: ${push.token()}');
}

Widget homeView() => Page(title: 'Push', [
  Watch(() {
    final PushMessage? last = push.last();
    return Column([
      Tile('Firebase', subtitle: started() ? 'Started' : 'Not started: run flutterfire configure'),
      Tile('Pushes', subtitle: answer()),
      Tile('Device token', subtitle: push.token() ?? 'None yet'),
      Tile('Last push', subtitle: last == null ? 'None yet' : '${last.title ?? last.body ?? last.data}'),
    ]);
  }),
  Button('Turn pushes on', onTap: turnOn),
]);

Widget roastView() =>
    const Page(title: 'Roast ready', [Text('Kestrel, batch 12'), Text('A tap on the push opened this screen.')]);
