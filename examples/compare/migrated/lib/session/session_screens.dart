import 'package:featherline/featherline.dart';

import '../github/client.dart';
import '../github/sample_server.dart';
import '../texts.dart';
import 'session.dart';

/// Lets a screen in only while someone is signed in. The sign-in screen
/// shows in its place, and the screen asked for shows after signing in.
final Guard signedIn = guard(() => session.isOpen, orElse: signInScreen);

final Screen0 signInScreen = screen(
  '/sign-in',
  signInView,
  examples: [
    example('empty'),
    example('nothing pasted').then([
      .tap('Sign in'),
      .see('Paste your token'),
    ]),
    example('token refused', [github.answeredBy(answer)]).then([
      .enter('Token', 'wrong'),
      .tap('Sign in'),
      .see('The token was not accepted'),
    ]),
  ],
);

Widget signInView() => Page(title: texts().signInTitle, [
  Input(tokenField, label: texts().token, kind: .password),
  if (signInProblem() case final String problem) Text(problem, color: tokens.danger),
  Button(texts().signIn, onTap: signInForm.action),
]);
