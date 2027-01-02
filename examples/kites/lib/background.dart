// The app's work when it is not in front. Only the app has this: a page in
// a browser stops when it is left.
import 'package:featherline_background/featherline_background.dart';

import 'store.dart';

/// The one task the shop has. On iOS the name is also listed in
/// `Info.plist`: see the README.
const String tidy = 'dev.puffpuff.kites.tidy';

/// What the system starts when a task is due. It is started on its own,
/// without `main`, so it names the tasks itself.
@pragma('vm:entry-point')
void inBackground() => runBackground({
  // A real shop would send what is waiting and fetch what is new. This one
  // notes that it ran, which the More tab shows.
  tidy: () async {
    final DateTime now = DateTime.now();
    lastTidied.set('${now.hour}:${now.minute.toString().padLeft(2, '0')}');
  },
});

/// Makes the work ready: a call under way gets time to finish when the app
/// is left, and the shop tidies itself every few hours.
Future<void> startBackground() async {
  await useBackground(tasks: inBackground);
  try {
    await background.every(tidy, const Duration(hours: 6), online: false);
  } on Object {
    // iOS refuses a name that is not in Info.plist: the rest still holds.
  }
}
