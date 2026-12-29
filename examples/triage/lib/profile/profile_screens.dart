import 'package:featherline/featherline.dart';

import '../github/models.dart';
import '../samples.dart';
import '../session/session.dart';
import '../session/session_screens.dart';
import '../texts.dart';
import 'settings.dart';

final Screen0 profileScreen = screen(
  '/profile',
  profileView,
  requires: signedIn,
  examples: [
    example('loaded', signedInOnSamples()),
    example('sign out asks first', signedInOnSamples()).then([
      .tap('Sign out'),
      .see('Sign out?'),
    ]),
  ],
);

Widget profileView() {
  final Account? me = account.data;
  return Page(title: texts().profile, [
    if (me == null)
      const Spinner()
    else ...[
      Row([
        Avatar(me.name ?? me.login, image: me.avatarUrl, size: 56),
        Column(gap: .xs, [
          Text(me.name ?? me.login, kind: .heading),
          Text('@${me.login}', kind: .caption),
        ]),
      ]),
      Text(texts().counts(me.publicRepos, me.followers), kind: .caption),
    ],
    Choose<String?>(language, label: texts().language, options: {
      null: texts().followDevice,
      'en': 'English',
      'es': 'Español',
    }),
    // Changes made offline: a quiet line when all is sent, a callout while
    // some wait, and one for each that the server refused.
    if (outbox.waiting == 0)
      Text(texts().allSynced, kind: .caption)
    else
      Callout(texts().waitingToSync(outbox.waiting), tone: .neutral),
    for (final FailedWrite failed in outbox.failed)
      Callout(
        failed.error,
        title: texts().couldNotSend,
        tone: .danger,
        action: texts().discard,
        onAction: () => outbox.discard(failed),
      ),
    Button(texts().signOut, kind: .secondary, onTap: confirmSignOut),
  ]);
}

Future<void> confirmSignOut() async {
  final bool yes = await confirm(
    texts().signOutQuestion,
    detail: texts().signOutDetail,
    action: texts().signOut,
    danger: true,
  );
  if (yes) {
    signOut();
  }
}
