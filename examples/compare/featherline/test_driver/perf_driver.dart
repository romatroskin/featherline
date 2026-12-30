// Writes what the device measured to build/measure/perf.json.
import 'package:integration_test/integration_test_driver.dart';

Future<void> main() => integrationDriver(
  responseDataCallback: (Map<String, dynamic>? data) async {
    if (data != null) {
      await writeResponseData(data, testOutputFilename: 'perf', destinationDirectory: 'build/measure');
    }
  },
);
