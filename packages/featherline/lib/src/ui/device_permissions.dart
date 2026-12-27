import 'package:permission_handler/permission_handler.dart' as system;

import '../core/permission.dart';

/// Asks the device's own permission system. The app root installs one by
/// itself.
class DevicePermissions implements PermissionGate {
  /// Permissions as the device reports and grants them.
  const DevicePermissions();

  static system.Permission _of(PermissionKind kind) => switch (kind) {
    PermissionKind.camera => system.Permission.camera,
    PermissionKind.microphone => system.Permission.microphone,
    PermissionKind.photos => system.Permission.photos,
    PermissionKind.location => system.Permission.locationWhenInUse,
    PermissionKind.notifications => system.Permission.notification,
    PermissionKind.contacts => system.Permission.contacts,
    PermissionKind.calendar => system.Permission.calendarFullAccess,
    PermissionKind.bluetooth => system.Permission.bluetooth,
  };

  static Access _access(system.PermissionStatus status) => switch (status) {
    system.PermissionStatus.granted => Access.granted,
    system.PermissionStatus.limited || system.PermissionStatus.provisional => Access.limited,
    system.PermissionStatus.denied => Access.denied,
    system.PermissionStatus.permanentlyDenied || system.PermissionStatus.restricted => Access.blocked,
  };

  @override
  Future<Access> check(PermissionKind kind) async {
    try {
      return _access(await _of(kind).status);
    } catch (_) {
      // The platform has no such permission; the feature cannot be used.
      return Access.blocked;
    }
  }

  @override
  Future<Access> request(PermissionKind kind) async {
    try {
      return _access(await _of(kind).request());
    } catch (_) {
      return Access.blocked;
    }
  }

  @override
  Future<void> openSettings() async {
    await system.openAppSettings();
  }
}
