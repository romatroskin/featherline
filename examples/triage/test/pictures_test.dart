// Saves a picture of every example of every screen into build/pictures,
// in light and in dark.
import 'package:featherline_check/pictures.dart';
import 'package:triage_example/main.dart';
import 'package:triage_example/theme.dart';

void main() => pictureScreens(allScreens, light: lightTheme, dark: darkTheme);
