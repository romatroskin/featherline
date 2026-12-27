/// Permissions as state. Pure Dart: no Flutter imports.
library;

import 'reactive.dart';

/// Something the app must ask the user before using.
enum PermissionKind {
  /// Taking pictures and video.
  camera,

  /// Recording sound.
  microphone,

  /// Reading the photo library.
  photos,

  /// Location while the app is in use.
  location,

  /// Showing notifications.
  notifications,

  /// Reading the address book.
  contacts,

  /// Reading the calendar.
  calendar,

  /// Finding and talking to Bluetooth devices.
  bluetooth,
}

/// Where the app stands with one permission.
enum Access {
  /// Not looked up yet. Lasts a few milliseconds after the app starts.
  unknown,

  /// The user said yes.
  granted,

  /// The user said yes to part of it, such as selected photos only.
  limited,

  /// Not allowed, and the app may ask.
  denied,

  /// Not allowed, and the system will not show the question again. Only the
  /// user can change it, in the system settings.
  blocked;

  /// Whether the app may use the feature.
  bool get allowed => this == granted || this == limited;
}

/// Asks the system about permissions. The app root installs the device's
/// own; tests, examples and previews use a [MemoryPermissions].
abstract interface class PermissionGate {
  /// Where the app stands, without asking the user anything.
  Future<Access> check(PermissionKind kind);

  /// Shows the system's question if it may be shown, and gives the result.
  Future<Access> request(PermissionKind kind);

  /// Opens this app's page in the system settings.
  Future<void> openSettings();
}

/// A stand-in for the system: every permission starts at [initial] or
/// [Access.denied], and asking gives [answers] or [Access.granted].
class MemoryPermissions implements PermissionGate {
  /// A stand-in where each permission starts at [initial] and asking gives
  /// [answers].
  MemoryPermissions({this.initial = const <PermissionKind, Access>{}, this.answers = const <PermissionKind, Access>{}});

  /// What [check] reports for each permission.
  final Map<PermissionKind, Access> initial;

  /// What the user "answers" when asked.
  final Map<PermissionKind, Access> answers;

  /// How many times the settings were opened.
  int settingsOpened = 0;

  /// Every permission that was asked for, in order.
  final List<PermissionKind> asked = <PermissionKind>[];

  @override
  Future<Access> check(PermissionKind kind) async => initial[kind] ?? Access.denied;

  @override
  Future<Access> request(PermissionKind kind) async {
    asked.add(kind);
    final Access now = initial[kind] ?? Access.denied;
    // The system does not ask again about something blocked or allowed.
    return now == Access.denied ? answers[kind] ?? Access.granted : now;
  }

  @override
  Future<void> openSettings() async => settingsOpened++;
}

PermissionGate _gate = MemoryPermissions();
final Map<PermissionKind, Permission> _all = <PermissionKind, Permission>{};

/// The gate permissions are asked through.
PermissionGate get activePermissions => _gate;

/// Starts asking the system through [gate] and looks every permission up
/// again. The app root calls this; call it yourself only in tests.
Future<void> usePermissions(PermissionGate gate) {
  _gate = gate;
  return refreshPermissions();
}

/// Looks every permission up again. The app root does this whenever the app
/// comes back to the front, since the user may have changed one in the
/// system settings meanwhile.
Future<void> refreshPermissions() =>
    Future.wait(<Future<void>>[for (final Permission permission in _all.values) permission.refresh()]);

/// One permission as state. Create one with [permission].
class Permission extends Cell<Access> {
  Permission._(this.kind) : super(Access.unknown) {
    refresh();
  }

  /// What the permission is for.
  final PermissionKind kind;

  /// Whether the app may use the feature.
  bool get allowed => this().allowed;

  /// Looks the permission up again without asking the user.
  Future<void> refresh() async {
    // An example or a check has put a value here on purpose; the system's
    // answer must not replace it.
    if (isJournaling) {
      return;
    }
    final PermissionGate gate = _gate;
    final Access now = await gate.check(kind);
    if (identical(gate, _gate) && !isJournaling) {
      set(now);
    }
  }

  /// Asks the user, if the system still allows asking, and gives the
  /// result. When the permission is [Access.blocked] nothing is shown; send
  /// the user to the settings with [openSettings] instead.
  Future<Access> request() async {
    final Access answer = await _gate.request(kind);
    set(answer);
    return answer;
  }

  /// Opens this app's page in the system settings.
  Future<void> openSettings() => _gate.openSettings();
}

/// A permission as state the UI reacts to.
///
/// ```dart
/// final camera = permission(.camera);
///
/// switch (camera()) {
///   .granted || .limited => Scanner(),
///   .blocked => Button('Open settings', onTap: camera.openSettings),
///   _ => Button('Allow camera', onTap: camera.request),
/// }
/// ```
///
/// Asking twice for the same kind gives the same piece of state.
Permission permission(PermissionKind kind) => _all.putIfAbsent(kind, () => Permission._(kind));
