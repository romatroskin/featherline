/// Files by their path, where there is a file system.
library;

import 'dart:io';

/// The contents of the file at [path], read as they are asked for: all of
/// them, or the bytes from [start] up to [end].
Stream<List<int>> openFile(String path, [int start = 0, int? end]) => File(path).openRead(start, end);

/// How many bytes the file at [path] holds.
Future<int> fileLength(String path) => File(path).length();

/// Starts writing the file at [path]: from its beginning, or with [after],
/// on from the part that is already there.
FileTarget startFile(String path, {bool after = false}) => FileTarget._(path, after);

/// The part of a download to [path] that an earlier try left to go on
/// from: how many bytes it holds, and what the server called that version
/// of the file. Null when there is nothing to go on from.
({int bytes, String version})? partOf(String path) {
  final File part = File('$path.part'), note = File('$path.part.of');
  if (!part.existsSync() || !note.existsSync()) {
    return null;
  }
  final int bytes = part.lengthSync();
  final String version = note.readAsStringSync().trim();
  return bytes > 0 && version.isNotEmpty ? (bytes: bytes, version: version) : null;
}

/// Removes what an earlier try at [path] left, if anything.
void dropPart(String path) {
  for (final File left in <File>[File('$path.part'), File('$path.part.of')]) {
    if (left.existsSync()) {
      left.deleteSync();
    }
  }
}

/// A file being written. The bytes go to a neighbour named `<path>.part`,
/// which takes the file's place only when [commit] is called, so a
/// download that stops halfway never leaves half a file under the real
/// name.
class FileTarget {
  FileTarget._(this.path, bool after) : _part = File('$path.part'), _note = File('$path.part.of') {
    _part.parent.createSync(recursive: true);
    _sink = _part.openWrite(mode: after ? FileMode.append : FileMode.write);
  }

  /// Where the finished file goes.
  final String path;
  final File _part;
  final File _note;
  late final IOSink _sink;

  /// Notes what the server calls this version of the file, so a later try
  /// can ask for the rest of the same one. With null, nothing is noted and
  /// a later try starts over.
  void versionIs(String? version) {
    if (version == null || version.isEmpty) {
      if (_note.existsSync()) {
        _note.deleteSync();
      }
    } else {
      _note.writeAsStringSync(version);
    }
  }

  /// Whether a later try could go on from what is written.
  bool get canGoOn => _note.existsSync();

  /// Stops for now: what was written stays, for a later try to go on from.
  Future<void> keep() async {
    try {
      await _sink.close();
    } on Object {
      // Already closed or broken; what reached the disk is what is kept.
    }
  }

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
    if (_note.existsSync()) {
      await _note.delete();
    }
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
    if (_note.existsSync()) {
      await _note.delete();
    }
  }
}
