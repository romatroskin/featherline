import 'package:featherline/featherline.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:flutter_test/flutter_test.dart';
import 'package:permission_handler_platform_interface/permission_handler_platform_interface.dart'
    as system;
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

/// Stands in for the device's permission system.
class _FakeSystem extends system.PermissionHandlerPlatform with MockPlatformInterfaceMixin {
  system.PermissionStatus camera = system.PermissionStatus.denied;
  system.PermissionStatus answer = system.PermissionStatus.granted;
  int settingsOpened = 0;

  @override
  Future<system.PermissionStatus> checkPermissionStatus(system.Permission permission) async =>
      camera;

  @override
  Future<Map<system.Permission, system.PermissionStatus>> requestPermissions(
    List<system.Permission> permissions,
  ) async {
    camera = answer;
    return <system.Permission, system.PermissionStatus>{for (final p in permissions) p: camera};
  }

  @override
  Future<bool> openAppSettings() async {
    settingsOpened++;
    return true;
  }
}

void main() {
  final camera = permission(PermissionKind.camera);
  final scan = screen(
    '/',
    () => Page(title: 'Scan', [
      switch (camera()) {
        Access.granted || Access.limited => Text('Scanner ready'),
        Access.blocked => Button('Open settings', onTap: camera.openSettings),
        Access.denied || Access.unknown => Button('Allow camera', onTap: camera.request),
      },
    ]),
  );

  tearDown(() => usePermissions(MemoryPermissions()));

  testWidgets('asking the device, being refused, and coming back from settings', (
    WidgetTester tester,
  ) async {
    final device = _FakeSystem()..answer = system.PermissionStatus.permanentlyDenied;
    system.PermissionHandlerPlatform.instance = device;

    await tester.pumpWidget(App(home: scan, permissions: const DevicePermissions()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Allow camera'), findsOneWidget);

    // The user refuses for good: the screen offers the settings instead.
    await tester.tap(find.text('Allow camera'));
    await tester.pump();
    await tester.pump();
    expect(camera(), Access.blocked);
    expect(find.text('Open settings'), findsOneWidget);

    await tester.tap(find.text('Open settings'));
    await tester.pump();
    expect(device.settingsOpened, 1);

    // They allow it in the settings and return to the app.
    device.camera = system.PermissionStatus.granted;
    for (final AppLifecycleState state in <AppLifecycleState>[
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump();
    await tester.pump();
    expect(find.text('Scanner ready'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('under test a stand-in answers, and can be told what to say', (
    WidgetTester tester,
  ) async {
    final gate = MemoryPermissions(answers: {PermissionKind.camera: Access.limited});
    await tester.pumpWidget(App(home: scan, permissions: gate));
    await tester.pump();
    expect(find.text('Allow camera'), findsOneWidget);
    await tester.tap(find.text('Allow camera'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Scanner ready'), findsOneWidget);
    expect(gate.asked, [PermissionKind.camera]);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('an example can show any state of a permission', (WidgetTester tester) async {
    final Journal journal = openJournal();
    camera.set(Access.blocked);
    await tester.pumpWidget(App(home: scan));
    await tester.pump();
    expect(find.text('Open settings'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    journal.rollback();
  });
}
