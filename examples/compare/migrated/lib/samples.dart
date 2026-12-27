import 'package:featherline/featherline.dart';

import 'github/client.dart';
import 'github/models.dart';
import 'github/sample_server.dart';
import 'session/session.dart';

/// A signed-in user, with the stand-in answering in place of GitHub, so an
/// example loads sample data the way the app loads real data.
List<Override> signedInOnSamples([List<Override> more = const []]) => [
  github.answeredBy(answer),
  token.withValue(sampleToken),
  ...more,
];

/// The first page of the samples, for examples that show a state of the
/// list without loading it.
List<Repo> get sampleFirstPage => repoShape.list.fromJson(sampleReposJson.take(30).toList());
