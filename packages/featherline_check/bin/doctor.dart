// Says what an app's Android and iOS files lack. Run from the app's folder:
//
//     dart run featherline_check:doctor
//
// An optional argument names another folder.
import 'dart:io';

import 'package:featherline_check/doctor.dart';

void main(List<String> arguments) {
  final String folder = arguments.isEmpty ? '.' : arguments.first;
  if (!File('$folder/pubspec.yaml').existsSync()) {
    stderr.writeln('No pubspec.yaml in $folder. Run this from an app\'s folder.');
    exitCode = 2;
    return;
  }
  final List<PlatformProblem> problems = findPlatformProblems(folder);
  final bool android = Directory('$folder/android').existsSync();
  final bool ios = Directory('$folder/ios').existsSync();
  if (!android && !ios) {
    stdout.writeln('No android or ios folder here yet. Run "flutter create ." to add them, then run this again.');
  }
  for (final PlatformProblem problem in problems) {
    stdout.writeln('$problem\n');
  }
  if (problems.isNotEmpty) {
    stdout.writeln('${problems.length} to fix. Nothing was changed.');
  } else if (android || ios) {
    stdout.writeln('Nothing missing in ${<String>[if (android) 'android', if (ios) 'ios'].join(' and ')}.');
  }
  stdout.writeln(doctorReport(problems));
  exitCode = problems.isEmpty ? 0 : 1;
}
