/// Files by their path, where there is a file system.
library;

import 'dart:io';

/// The contents of the file at [path], read as they are asked for.
Stream<List<int>> openFile(String path) => File(path).openRead();

/// How many bytes the file at [path] holds.
Future<int> fileLength(String path) => File(path).length();

/// Starts writing the file at [path].
FileTarget startFile(String path) => FileTarget._(path);

/// A file being written. The bytes go to a neighbour named `<path>.part`,
/// which takes the file's place only when [commit] is called, so a
/// download that stops halfway never leaves half a file under the real
/// name.
class FileTarget {
  FileTarget._(this.path) : _part = File('$path.part') {
    _part.parent.createSync(recursive: true);
    _sink = _part.openWrite();
  }

  /// Where the finished file goes.
  final String path;
  final File _part;
  late final IOSink _sink;

  /// Writes [chunk] after what was written before.
  Future<void> add(List<int> chunk) async {
    _sink.add(chunk);
    // Wait for the disk, so a fast network does not fill the memory.
    await _sink.flush();
  }

  /// Finishes the file and gives it its name.
  Future<void> commit() async {
    await _sink.close();
    await _part.rename(path);
  }

  /// Gives up: what was written is removed.
  Future<void> abort() async {
    try {
      await _sink.close();
    } on Object {
      // Already closed or broken; removing it is what matters.
    }
    if (_part.existsSync()) {
      await _part.delete();
    }
  }
}
