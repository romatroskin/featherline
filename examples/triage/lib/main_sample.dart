import 'package:featherline/featherline.dart';

import 'github/client.dart';
import 'github/sample_server.dart';
import 'main.dart';
import 'profile/settings.dart';
import 'theme.dart';

/// Triage on its sample data: `flutter run -t lib/main_sample.dart`.
///
/// The stand-in server answers in place of GitHub and nothing is kept on
/// the device, so it needs no account and no network, and it leaves a real
/// sign-in on the device alone. Sign in with the token `sample-token`.
void main() {
  github.use(sample.answer);
  effect(applyLanguage);
  runApp(
    App(
      title: 'Triage',
      home: home,
      screens: allScreens.skip(1).toList(),
      light: lightTheme,
      dark: darkTheme,
      store: MemoryStore(),
      secrets: MemoryStore(),
    ),
  );
}
