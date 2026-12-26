/// Opening a link from an issue or a comment.
library;

import 'package:url_launcher/url_launcher.dart';

import 'github/models.dart';
import 'issues/issue_screens.dart';
import 'links.dart';

/// A link to an issue or a pull request opens here in the app; any other
/// link opens in the browser.
void openLink(String link) {
  final IssueRef? issue = issueInLink(link);
  if (issue != null) {
    issueScreen.open(issue);
    return;
  }
  final Uri? address = Uri.tryParse(link);
  if (address != null) {
    launchUrl(address, mode: LaunchMode.externalApplication).ignore();
  }
}
