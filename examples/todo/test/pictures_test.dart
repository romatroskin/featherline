// Saves a picture of every example of every screen into build/pictures,
// in light and in dark.
import 'package:featherline/featherline.dart';
import 'package:featherline_check/pictures.dart';
import 'package:todo_example/main.dart';

void main() => pictureScreens(allScreens, dark: Tokens.dark);
