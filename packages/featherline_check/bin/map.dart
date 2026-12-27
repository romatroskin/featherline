// Prints a map of a Featherline app: screens, state by lifetime, server
// calls. Run from the app's folder:
//
//     dart run featherline_check:map
//
// An optional argument names another folder. It changes nothing.
import 'dart:io';

import 'package:featherline_check/map.dart';

void main(List<String> arguments) {
  final String folder = arguments.isEmpty ? '.' : arguments.first;
  if (!Directory('$folder/lib').existsSync()) {
    stderr.writeln('No lib folder in $folder. Run this from an app\'s folder.');
    exitCode = 2;
    return;
  }
  final AppMap map = mapApp(folder);
  stdout
    ..write(describeMap(map))
    ..writeln(mapReport(map));
}
