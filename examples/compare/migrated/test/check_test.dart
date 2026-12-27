import 'package:compare_migrated/github/models.dart';
import 'package:compare_migrated/github/sample_server.dart';
import 'package:compare_migrated/main.dart';
import 'package:compare_migrated/texts.dart';
import 'package:featherline_check/featherline_check.dart';

/// Every example of every screen, in both themes and two sizes, and the
/// shape tried on each sample in GitHub's own format.
void main() => checkScreens(
  allScreens,
  locales: appLocales,
  shapes: [for (final json in sampleReposJson) repoShape.sample(repoShape.fromJson(json))],
);
