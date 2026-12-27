import 'package:featherline/featherline.dart';

import '../samples.dart';
import '../texts.dart';
import 'session.dart';

final signInScreen = screen('/sign-in', signInView, examples: [
  example('empty', signedOutOnSamples()),
  example('nothing pasted', signedOutOnSamples()).then([
    .tap('Sign in'),
    .see('Paste your token'),
  ]),
  example('token not accepted', signedOutOnSamples()).then([
    .enter('Token', 'wrong'),
    .tap('Sign in'),
    .see('The token was not accepted'),
  ]),
]);

final signedIn = guard(() => session.isOpen, orElse: signInScreen);

Widget signInView() {
  final problem = signInProblem();
  return Page(title: texts().signInToGitHub, [
    Input(tokenField, label: texts().token, kind: .password),
    if (problem != null) Text(problem, color: tokens.danger),
    Button(texts().signIn, onTap: signInForm.action),
  ]);
}
