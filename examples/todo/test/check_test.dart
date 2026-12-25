import 'package:featherline_check/featherline_check.dart';
import 'package:todo_example/main.dart';

/// Every example runs in each language, so a translation that no longer
/// fits its button or line is caught here.
void main() => checkScreens(
  allScreens,
  locales: appLocales,
  // Shapes are matched to their constructors when the app runs, so each is
  // tried on a real value here.
  shapes: [for (final Todo todo in sampleTodos) todoShape.sample(todo)],
);
