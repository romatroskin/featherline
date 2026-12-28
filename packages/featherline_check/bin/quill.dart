// Quill: reads and changes a Featherline app while it runs. Start the app
// with
//
//     flutter run --vmservice-out-file=.dart_tool/quill_uri
//
// and then, from the app's folder:
//
//     dart run featherline_check:quill state
//
// Run it without arguments for every command.
import 'dart:io';

import 'package:featherline_check/quill.dart';

Future<void> main(List<String> arguments) async {
  final rest = <String>[];
  String? uri;
  String? package;
  var jsonOnly = false;
  for (var i = 0; i < arguments.length; i++) {
    if (arguments[i] == '--uri' && i + 1 < arguments.length) {
      uri = arguments[++i];
    } else if (arguments[i] == '--package' && i + 1 < arguments.length) {
      package = arguments[++i];
    } else if (arguments[i] == '--json') {
      jsonOnly = true;
    } else {
      rest.add(arguments[i]);
    }
  }
  if (rest.isEmpty || rest.first == 'help' || rest.first == '--help') {
    stdout.write(quillUsage);
    return;
  }
  Quill? quill;
  try {
    final String? address = findAddress(uri);
    if (address == null) {
      throw const QuillProblem(
        'No running app to connect to. Start it with\n'
        '  flutter run --vmservice-out-file=$addressFile\n'
        'or pass --uri with the address `flutter run` printed.',
      );
    }
    if (rest.first == 'tab') {
      // The page a browser shows; it talks to the app by itself.
      final HttpServer server = await serveTab(await tabFolder(), address);
      final String page = tabAddress(server);
      stdout
        ..writeln('Quill is at $page')
        ..writeln('Open it in a browser. Press Ctrl+C here to stop serving it.')
        ..writeln(quillReport(<String, Object?>{'tab': page}));
      await ProcessSignal.sigint.watch().first;
      await server.close(force: true);
      return;
    }
    quill = await Quill.connect(address, package: package);
    // Files edited after the app last loaded its code are not in it.
    final List<String> changed = await quill.changedSinceLoaded();
    if (changed.isNotEmpty) {
      stderr.writeln('Warning: ${staleWarning(changed)}');
    }
    // Several commands in one go, each answered in turn: tap "Save" + state.
    for (final List<String> command in splitCommands(rest)) {
      final Object? answer = await runQuill(quill, command);
      if (!jsonOnly) {
        stdout.writeln(describeAnswer(answer));
      }
      stdout.writeln(quillReport(answer, changed: changed));
    }
  } on QuillProblem catch (problem) {
    stderr.writeln(problem.message);
    stdout.writeln(quillReport(<String, Object?>{'problem': problem.message}, ok: false));
    exitCode = 1;
  } finally {
    await quill?.close();
  }
}
