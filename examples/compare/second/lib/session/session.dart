import 'package:featherline/core.dart';

import '../github/client.dart';
import '../texts.dart';

/// The token of the signed-in user, kept in the keychain.
final token = secret('token');

/// Open while somebody is signed in. What is made through it is forgotten
/// on sign-out.
final session = scope('session', token.call);

void signOut() => token.clear();

final tokenField = field<String>('', [(v) => v.trim().isEmpty ? texts().pasteYourToken : null]);

/// Checks the token with the server, and keeps it if it is accepted.
final signInForm = form([tokenField], submit: () async {
  await server.get<Object?>('/user', headers: {'Authorization': 'Bearer ${tokenField().trim()}'});
  token.set(tokenField().trim());
  tokenField.reset();
});

/// Why signing in failed, in words for the user.
String? signInProblem() => switch (signInForm.submitError) {
  null => null,
  Unauthorized() => texts().tokenNotAccepted,
  Offline() => texts().noConnection,
  final Object other => '$other',
};
