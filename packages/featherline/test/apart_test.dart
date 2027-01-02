import 'package:featherline/featherline.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:shared_preferences_platform_interface/types.dart';

final Stored<int> seen = stored('apart.seen', 0);

@pragma('vm:entry-point')
Future<void> whenClosed(String word) async {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() {
    useStore(MemoryStore());
    useSecretStore(MemoryStore());
  });

  test('code started on its own reads what was saved, and what it saves is on the disk when it is done', () async {
    final device = InMemorySharedPreferencesAsync.withData(<String, Object>{'featherline.apart.seen': '4'});
    SharedPreferencesAsyncPlatform.instance = device;
    FlutterSecureStorage.setMockInitialValues(<String, String>{});

    late int found;
    await apart(() {
      found = seen();
      seen.set(found + 1);
    });

    expect(found, 4);
    expect(await device.getString('featherline.apart.seen', const SharedPreferencesOptions()), '5');
  });

  test('a function is found again by the name it was kept under', () async {
    SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.empty();

    expect(await keptEntry('push'), isNull);
    await keepEntry('push', whenClosed);
    expect(await keptEntry('push'), same(whenClosed));
  });

  test('a function that cannot be found again is refused, with the reason', () async {
    SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.empty();

    expect(
      () => keepEntry('push', (String word) async {}),
      throwsA(isA<ArgumentError>().having((ArgumentError e) => '${e.message}', 'message', contains('top of a file'))),
    );
  });
}
