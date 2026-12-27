// A counter: state, a screen with examples, and the app.
//
// More: https://featherline.puffpuff.dev/start/
import 'package:featherline/featherline.dart';

final count = state(0);

final home = screen(
  '/',
  homeView,
  examples: [
    example('at zero', []),
    example('at twelve', [count.withValue(12)]),
  ],
);

Widget homeView() =>
    Page(title: 'Counter', [Text('${count()}', kind: .title), Button('Add one', onTap: () => count.set(count() + 1))]);

/// Every screen, for the check tool and the gallery.
final List<Screen> allScreens = [home];

void main() => runApp(App(title: 'Counter', home: home));
