/// Files by their path, where there is no file system: the web.
library;

Never _none() => throw UnsupportedError(
  'There are no files by path here (the web). Send bytes with Upload(bytes, filename: ...), '
  'and read a download as an answer with get.',
);

/// Not available without a file system.
Stream<List<int>> openFile(String path) => _none();

/// Not available without a file system.
Future<int> fileLength(String path) => _none();

/// Not available without a file system.
FileTarget startFile(String path) => _none();

/// A file being written. Not available without a file system.
abstract class FileTarget {
  /// Writes [chunk] after what was written before.
  Future<void> add(List<int> chunk);

  /// Finishes the file and gives it its name.
  Future<void> commit();

  /// Gives up: what was written is removed.
  Future<void> abort();
}
