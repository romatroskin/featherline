// Runs or compiles a Dart program with `package:featherline` meaning the
// HTML twins:
//
//   dart run featherline_html:site <program.dart> [its arguments]
//   dart run featherline_html:site --js <program.dart> <out.js>
//   dart run featherline_html:site --wasm <program.dart> <out.wasm>
//
// After the two file names, `-Dname=value` is passed on to the compiler.
//
// It writes a second package map beside the project's own, in which the
// name `featherline` leads to a small folder made here: its
// `featherline.dart` is the twins and Featherline's real core, which has
// no Flutter in it. Then it runs the program, or compiles it for the
// browser, with that map. The project's own files and its own package map
// are untouched, so the editor and the app go on seeing Featherline itself.
import 'dart:convert';
import 'dart:io';

Future<void> main(List<String> arguments) async {
  final List<String> rest = arguments.toList();
  // The project's package map: here, or in a folder above (a workspace).
  // `--map <file>` names one, for where the usual place is not used.
  File? given;
  if (rest.length >= 2 && rest.first == '--map') {
    given = File(rest[1]);
    rest.removeRange(0, 2);
  }
  if (rest.isEmpty) {
    stderr.writeln('dart run featherline_html:site <program.dart> [its arguments]');
    exitCode = 64;
    return;
  }
  for (Directory at = Directory.current; given == null; at = at.parent) {
    final File here = File('${at.path}/.dart_tool/package_config.json');
    if (here.existsSync()) {
      given = here;
    } else if (at.parent.path == at.path) {
      stderr.writeln('No .dart_tool/package_config.json here or above. Run `flutter pub get` first.');
      exitCode = 66;
      return;
    }
  }
  final File map = given;

  final Map<String, Object?> config = jsonDecode(map.readAsStringSync()) as Map<String, Object?>;
  final List<Map<String, Object?>> packages = (config['packages']! as List<Object?>).cast<Map<String, Object?>>();
  Uri rootOf(Map<String, Object?> package) {
    final Uri root = map.absolute.uri.resolve('${package['rootUri']}');
    return root.path.endsWith('/') ? root : root.replace(path: '${root.path}/');
  }

  final Map<String, Object?> featherline = packages.firstWhere(
    (Map<String, Object?> one) => one['name'] == 'featherline',
    orElse: () => throw StateError('The project does not depend on featherline.'),
  );
  final Directory made = Directory('${Directory.current.path}/.dart_tool/featherline_html')
    ..createSync(recursive: true);
  Directory('${made.path}/lib').createSync();
  final Uri core = rootOf(featherline).resolve('lib/core.dart');
  // Featherline's own library gives its components and its core together.
  File('${made.path}/lib/core.dart').writeAsStringSync("export '$core';\n");
  File(
    '${made.path}/lib/featherline.dart',
  ).writeAsStringSync("export 'package:featherline_html/twins.dart';\nexport 'core.dart';\nexport 'composed.dart';\n");
  // The components made only of primitives: the app's own source for them,
  // which here means the HTML primitives, since `featherline` is this facade.
  final Uri composed = rootOf(featherline).resolve('lib/src/composed/all.dart');
  File('${made.path}/lib/composed.dart').writeAsStringSync("export '$composed';\n");

  final List<Map<String, Object?>> swapped = <Map<String, Object?>>[
    for (final Map<String, Object?> package in packages)
      if (package['name'] == 'featherline')
        <String, Object?>{...package, 'rootUri': '${made.absolute.uri}/', 'packageUri': 'lib/'}
      else
        // Roots are written relative to the map's own place; this map is elsewhere.
        <String, Object?>{...package, 'rootUri': '${rootOf(package)}'},
  ];
  final File swappedMap = File('${made.path}/package_config.json')
    ..writeAsStringSync(jsonEncode(<String, Object?>{...config, 'packages': swapped}));

  final List<String> command = switch (rest.first) {
    // What follows the two file names is passed on: `-Dname=value`, for
    // what the app reads with `String.fromEnvironment`, and `-O4` (or any
    // `-O`) in place of the `-O2` it is compiled at otherwise.
    '--js' => <String>[
      'compile',
      'js',
      rest.skip(3).firstWhere((String a) => a.startsWith('-O'), orElse: () => '-O2'),
      '--packages=${swappedMap.path}',
      ...rest.skip(3).where((String a) => !a.startsWith('-O')),
      '-o',
      rest[2],
      rest[1],
    ],
    '--wasm' => <String>['compile', 'wasm', '--packages=${swappedMap.path}', ...rest.skip(3), '-o', rest[2], rest[1]],
    _ => <String>['--packages=${swappedMap.path}', ...rest],
  };
  final Process run = await Process.start(Platform.resolvedExecutable, command, mode: ProcessStartMode.inheritStdio);
  exitCode = await run.exitCode;
}
