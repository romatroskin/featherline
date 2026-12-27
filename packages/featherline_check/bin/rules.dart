// Reports where a Featherline app's code breaks the rules of the agent
// guide. Run from the app's folder:
//
//     dart run featherline_check:rules
//
// An optional argument names another folder. It changes nothing, and ends
// with exit code 1 when a rule is broken.
import 'dart:io';

import 'package:featherline_check/rules.dart';

void main(List<String> arguments) {
  final String folder = arguments.isEmpty ? '.' : arguments.first;
  if (!Directory('$folder/lib').existsSync()) {
    stderr.writeln('No lib folder in $folder. Run this from an app\'s folder.');
    exitCode = 2;
    return;
  }
  final List<Finding> findings = checkRules(folder);
  stdout
    ..write(describeFindings(findings))
    ..writeln(rulesReport(findings));
  if (findings.isNotEmpty) {
    exitCode = 1;
  }
}
