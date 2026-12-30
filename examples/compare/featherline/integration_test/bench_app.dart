// The app as the measurements run it: the real app with the device's own
// storage, and a stand-in for GitHub with three hundred repositories, so
// nothing depends on a network.
import 'package:compare_featherline/logic.dart';
import 'package:compare_featherline/samples.dart';
import 'package:compare_featherline/screens.dart';
import 'package:featherline/featherline.dart';

/// Ten pages of repositories instead of two.
void moreRepos() {
  for (int i = sampleRepos.length + 1; i <= 300; i++) {
    sampleRepos.add(repoJson(i, 'ana', 'project-$i', 'Project number $i.', i));
  }
}

/// The app, answered by the stand-in. [store] and [secrets] are the
/// device's own unless a test gives its own.
Widget benchApp({Store? store, Store? secrets}) {
  moreRepos();
  github.use(sample.answer);
  return App(title: 'Repositories', home: home, screens: [signInScreen, repoScreen], store: store, secrets: secrets);
}
