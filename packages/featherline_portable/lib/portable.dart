/// Featherline's components, in the form the program is built for.
///
/// In a Flutter app these are Featherline's own widgets. In a plain Dart
/// program, which has no `dart:ui`, they are their HTML twins: the same
/// names, taking the same arguments, that write a page out as text. A
/// screen that imports only this library is therefore written once.
library;

export 'src/on_html.dart' if (dart.library.ui) 'src/on_flutter.dart';
