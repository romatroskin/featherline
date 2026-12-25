import 'package:featherline_check/featherline_check.dart';
import 'package:todo_example/main.dart';

/// Every example runs in each language, so a translation that no longer
/// fits its button or line is caught here.
void main() => checkScreens(allScreens, locales: appLocales);
