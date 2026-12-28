/// The shapes an app has made, kept in debug builds so that Quill, the
/// inspector, can write out a value of the app's own type as its fields
/// instead of as "Instance of 'Repo'". Not part of the public API.
library;

/// Answered by a writer that does not know the value's type.
const Object quillNoShape = _NoShape();

class _NoShape {
  const _NoShape();
}

/// One writer per shape: gives the value as JSON, or [quillNoShape] when
/// the value is not of the shape's type.
final List<Object? Function(Object? value)> quillShapeWriters = <Object? Function(Object? value)>[];
