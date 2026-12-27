import 'package:featherline/core.dart';

import 'github/client.dart';
import 'github/stand_in.dart';
import 'session/session.dart';

/// What examples of a signed-in screen share.
List<Override> signedInOnSamples([List<Override> more = const []]) => [
  server.answeredBy(sampleAnswer),
  token.withValue(sampleToken),
  ...more,
];

/// What examples of a signed-out screen share.
List<Override> signedOutOnSamples([List<Override> more = const []]) => [server.answeredBy(sampleAnswer), ...more];
