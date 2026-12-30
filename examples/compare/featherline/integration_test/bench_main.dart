// Start-up is measured on this: `flutter run --profile --trace-startup
// -t integration_test/bench_main.dart`.
import 'package:featherline/featherline.dart';

import 'bench_app.dart';

void main() => runApp(benchApp());
