import 'package:featherline_check/featherline_check.dart';
import 'package:triage_example/github/models.dart';
import 'package:triage_example/github/sample_server.dart';
import 'package:triage_example/main.dart';
import 'package:triage_example/texts.dart';
import 'package:triage_example/theme.dart';

/// Every example of every screen, in both themes, both languages and two
/// sizes, plus each shape tried on sample data in GitHub's own format.
void main() => checkScreens(
  allScreens,
  light: lightTheme,
  dark: darkTheme,
  locales: appLocales,
  shapes: [
    accountShape.sample(accountShape.fromJson(sampleAccountJson)),
    for (final json in sampleReposJson)
      repoShape.sample(repoShape.fromJson(json)),
    for (final json in sampleIssuesJson)
      issueShape.sample(issueShape.fromJson(json)),
    for (final json in sampleCommentsJson)
      commentShape.sample(commentShape.fromJson(json)),
    for (final json in sampleThreadsJson)
      threadShape.sample(threadShape.fromJson(json)),
    starChangeShape.sample(const StarChange('puffpuff', 'featherline', true)),
    starChangeShape.sample(const StarChange('puffpuff', 'plume', false)),
  ],
);
