/// Files by their path, where there is no file system: the web.
library;

Never _none() => throw UnsupportedError(
  'There are no files by path here (the web). Send bytes with Upload(bytes, filename: ...), '
  'and read a download as an answer with get.',
);

/// Not available without a file system.
Stream<List<int>> openFile(String path, [int start = 0, int? end]) => _none();

/// Not available without a file system.
Future<int> fileLength(String path) => _none();

/// Not available without a file system.
FileTarget startFile(String path, {bool after = false}) => _none();

/// Not available without a file system.
({int bytes, String version})? partOf(String path) => _none();

/// Not available without a file system.
void dropPart(String path) => _none();

/// A file being written. Not available without a file system.
abstract class FileTarget {
  /// Writes [chunk] after what was written before.
  Future<void> add(List<int> chunk);

  /// Finishes the file and gives it its name.
  Future<void> commit();

  /// Gives up: what was written is removed.
  Future<void> abort();

  /// Notes what the server calls this version of the file.
  void versionIs(String? version);

  /// Whether a later try could go on from what is written.
  bool get canGoOn;

  /// Stops for now: what was written stays.
  Future<void> keep();
}
