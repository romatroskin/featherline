// The app as the measurements run it: the real app with the device's own
// storage, and a stand-in for GitHub with three hundred repositories, so
// nothing depends on a network.
import 'package:compare_classic/api.dart';
import 'package:compare_classic/main.dart';
import 'package:compare_classic/repos.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../test/fake_github.dart';

/// Ten pages of repositories instead of two.
void moreRepos() {
  for (int i = sampleRepos.length + 1; i <= 300; i++) {
    sampleRepos.add(repoJson(i, 'ana', 'project-$i', 'Project number $i.', i));
  }
}

/// The stand-in the app is answered by.
final FakeGitHub github = FakeGitHub();

/// The app, answered by the stand-in.
Future<Widget> benchApp() async {
  moreRepos();
  final SharedPreferences preferences = await SharedPreferences.getInstance();
  return ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(preferences),
      httpClientAdapterProvider.overrideWithValue(github),
    ],
    child: const RepositoriesApp(),
  );
}
