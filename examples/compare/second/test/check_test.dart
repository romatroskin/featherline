import 'package:compare_second/github/models.dart';
import 'package:compare_second/github/stand_in.dart';
import 'package:compare_second/main.dart';
import 'package:compare_second/texts.dart';
import 'package:featherline_check/featherline_check.dart';

void main() => checkScreens(allScreens, locales: appLocales, shapes: [repoShape.sample(sampleRepos.first)]);
