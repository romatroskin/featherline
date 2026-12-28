import 'package:featherline/featherline.dart';
import 'package:featherline_push_apple/featherline_push_apple.dart';
import 'package:flutter/widgets.dart' show WidgetsFlutterBinding;

// A roastery's phone app with one job: tell the roaster a batch is ready.

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await usePush(AppleCarrier());
  runApp(App(title: 'Push', home: home, screens: [roast]));
}

final Screen0 home = screen('/', homeView);
final Screen0 roast = screen('/roast', roastView);

/// What the last try to turn pushes on answered.
final Cell<String> answer = state('Not asked yet');

Future<void> turnOn() async => answer.set(await push.enable() ? 'On' : 'Apple gave this device no token');

Widget homeView() => Page(title: 'Push', [
  Watch(() {
    final PushMessage? last = push.last();
    return Column([
      Tile('Pushes', subtitle: answer()),
      Tile('Device token', subtitle: push.token() ?? 'None yet'),
      Tile('Last push', subtitle: last == null ? 'None yet' : '${last.title ?? last.body ?? last.data}'),
    ]);
  }),
  Button('Turn pushes on', onTap: turnOn),
]);

Widget roastView() =>
    const Page(title: 'Roast ready', [Text('Kestrel, batch 12'), Text('A tap on the push opened this screen.')]);
