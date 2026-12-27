// Says what moving an existing Flutter app to Featherline would involve.
// Run from the app's folder:
//
//     dart run featherline_check:survey
//
// An optional argument names another folder. It changes nothing.
import 'dart:io';

import 'package:featherline_check/survey.dart';

void main(List<String> arguments) {
  final String folder = arguments.isEmpty ? '.' : arguments.first;
  if (!File('$folder/pubspec.yaml').existsSync()) {
    stderr.writeln('No pubspec.yaml in $folder. Run this from an app\'s folder.');
    exitCode = 2;
    return;
  }
  final Survey survey = surveyApp(folder);
  stdout
    ..write(describeSurvey(survey))
    ..writeln(surveyReport(survey));
}
