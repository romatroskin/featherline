import 'package:featherline/featherline.dart';

import '../texts.dart';
import 'session.dart';

/// Lets a screen in only while someone is signed in.
final Guard signedIn = guard(() => session.isOpen, orElse: signInScreen);

final Screen0 signInScreen = screen(
  '/sign-in',
  signInView,
  examples: [
    example('empty'),
    example('nothing pasted').then([.tap('Sign in'), .see('Paste your token')]),
  ],
);

Widget signInView() => Page(title: texts().signInTitle, [
  Text(texts().signInHelp),
  Input(
    tokenField,
    label: texts().tokenLabel,
    hint: texts().tokenHint,
    kind: .password,
    onSubmit: signInForm.action,
  ),
  if (signInProblem() case final String problem)
    Text(problem, color: tokens.danger),
  Button(texts().signIn, onTap: signInForm.action),
]);
