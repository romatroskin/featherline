/// Where a link in an issue or a comment leads. Logic only.
library;

import 'github/models.dart';

final RegExp _issueLink = RegExp(
  r'^https?://(?:www\.)?github\.com/([^/\s]+)/([^/\s]+)/(?:issues|pull)/(\d+)(?:[/?#].*)?$',
);

/// The issue or pull request a link points at, or null when it leads
/// somewhere this app does not show.
IssueRef? issueInLink(String link) {
  final RegExpMatch? match = _issueLink.firstMatch(link.trim());
  return match == null
      ? null
      : IssueRef(RepoRef(match[1]!, match[2]!), int.parse(match[3]!));
}
