// Start-up is measured on this: `flutter run --profile --trace-startup
// -t integration_test/bench_main.dart`.
import 'package:material_ui/material_ui.dart';

import 'bench_app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(await benchApp());
}
