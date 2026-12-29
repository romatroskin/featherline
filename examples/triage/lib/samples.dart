import 'package:featherline/featherline.dart';

import 'github/client.dart';
import 'github/sample_server.dart';
import 'session/session.dart';

/// A signed-in user, with the stand-in server answering in place of GitHub.
/// Every screen then loads the same sample data the real way, through its
/// own resources, including those a screen makes for itself.
List<Override> signedInOnSamples([List<Override> more = const <Override>[]]) =>
    <Override>[
      github.answeredBy(sample.answer),
      token.withValue(sampleToken),
      ...more,
    ];
