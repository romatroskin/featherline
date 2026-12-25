import 'package:featherline/featherline.dart';

import 'github/client.dart' as api;
import 'github/sample_server.dart';
import 'session/session.dart';

/// Puts the stand-in server in place of the network while an example is
/// shown. Every screen then loads the same sample data the real way,
/// through its own resources, including those a screen makes for itself.
final Override sampleNetwork = _SwapTransport().override;

class _SwapTransport {
  Future<api.Reply> Function(api.Request)? _saved;

  Override get override => Override(
    apply: () {
      _saved = api.transport;
      api.transport = sampleServer;
    },
    restore: () => api.transport = _saved ?? api.overHttp,
  );
}

/// A signed-in user on the stand-in server.
List<Override> signedInOnSamples([List<Override> more = const <Override>[]]) => <Override>[
  sampleNetwork,
  token.withValue(sampleToken),
  ...more,
];
