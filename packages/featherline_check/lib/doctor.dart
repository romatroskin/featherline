/// Reads an app's Android and iOS files and says what the app needs that
/// they do not declare yet, before a long build fails over it or a
/// permission is refused without a word.
///
/// From the app's folder:
///
/// ```sh
/// dart run featherline_check:doctor
/// ```
///
/// It prints each problem with the file and the exact lines to add, and one
/// line starting with `FEATHERLINE_DOCTOR` holding the same as JSON. It
/// changes nothing.
library;

import 'dart:convert';
import 'dart:io';

/// One thing an app needs that a platform file does not declare.
class PlatformProblem {
  /// A problem of [kind] in [file] of [platform], with what is wrong and the [fix].
  const PlatformProblem(this.kind, this.platform, this.file, this.message, this.fix);

  /// A short name: `compile-sdk`, `internet`, `permission`, `usage-text`,
  /// `permission-switch`, `notifications`.
  final String kind;

  /// `android` or `ios`.
  final String platform;

  /// The file to change, from the app's folder.
  final String file;

  /// What is wrong, in a sentence.
  final String message;

  /// The lines to add or change.
  final String fix;

  /// This problem as JSON, as it appears in the report line.
  Map<String, Object?> toJson() => <String, Object?>{
    'kind': kind,
    'platform': platform,
    'file': file,
    'message': message,
    'fix': fix,
  };

  @override
  String toString() => '[$platform] $file\n  $message\n  ${fix.replaceAll('\n', '\n  ')}';
}

/// What one kind of permission needs on each platform.
class _Needs {
  const _Needs(this.android, this.plistKeys, this.podSwitch);

  /// Any one of these in the Android manifest is enough.
  final List<String> android;

  /// Any one of these in Info.plist is enough. Empty when iOS wants none.
  final List<String> plistKeys;

  /// The line that turns the permission on in the Podfile.
  final String podSwitch;
}

const Map<String, _Needs> _permissions = <String, _Needs>{
  'camera': _Needs(<String>['CAMERA'], <String>['NSCameraUsageDescription'], 'PERMISSION_CAMERA=1'),
  'microphone': _Needs(<String>['RECORD_AUDIO'], <String>['NSMicrophoneUsageDescription'], 'PERMISSION_MICROPHONE=1'),
  'photos': _Needs(
    <String>['READ_MEDIA_IMAGES', 'READ_EXTERNAL_STORAGE'],
    <String>['NSPhotoLibraryUsageDescription'],
    'PERMISSION_PHOTOS=1',
  ),
  'location': _Needs(
    <String>['ACCESS_FINE_LOCATION', 'ACCESS_COARSE_LOCATION'],
    <String>['NSLocationWhenInUseUsageDescription'],
    'PERMISSION_LOCATION=1',
  ),
  'notifications': _Needs(<String>['POST_NOTIFICATIONS'], <String>[], 'PERMISSION_NOTIFICATIONS=1'),
  'contacts': _Needs(<String>['READ_CONTACTS'], <String>['NSContactsUsageDescription'], 'PERMISSION_CONTACTS=1'),
  'calendar': _Needs(
    <String>['READ_CALENDAR'],
    <String>['NSCalendarsFullAccessUsageDescription'],
    'PERMISSION_EVENTS_FULL_ACCESS=1',
  ),
  'bluetooth': _Needs(
    <String>['BLUETOOTH_CONNECT', 'BLUETOOTH_SCAN'],
    <String>['NSBluetoothAlwaysUsageDescription'],
    'PERMISSION_BLUETOOTH=1',
  ),
};

/// The Android version the permissions plugin must be compiled against.
const int _compileSdk = 37;

final RegExp _permissionUse = RegExp(r'\bpermission\(\s*(?:PermissionKind)?\.(\w+)');
final RegExp _networkUse = RegExp(r"\bapi\(\s*['\x22]https?:|package:http/|package:dio/");
final RegExp _compileSdkLine = RegExp(r'compileSdk(?:Version)?\s*=?\s*([^\s/]+)');

String? _read(String path) {
  final File file = File(path);
  return file.existsSync() ? file.readAsStringSync() : null;
}

/// Looks at the app in [folder] and returns what its platform files lack.
/// A platform whose folder does not exist is skipped.
List<PlatformProblem> findPlatformProblems(String folder) {
  final List<PlatformProblem> found = <PlatformProblem>[];
  final String root = folder.endsWith('/') ? folder : '$folder/';
  final String pubspec = _read('${root}pubspec.yaml') ?? '';

  // What the app's own code uses.
  final Set<String> kinds = <String>{};
  bool network = false;
  final Directory lib = Directory('${root}lib');
  if (lib.existsSync()) {
    for (final FileSystemEntity entity in lib.listSync(recursive: true)) {
      if (entity is File && entity.path.endsWith('.dart')) {
        final String code = entity.readAsStringSync();
        kinds.addAll(_permissionUse.allMatches(code).map((RegExpMatch m) => m[1]!).where(_permissions.containsKey));
        network = network || _networkUse.hasMatch(code);
      }
    }
  }
  final bool notifications = RegExp(r'^\s+featherline_notifications:', multiLine: true).hasMatch(pubspec);
  final List<String> used = kinds.toList()..sort();

  // --- Android --------------------------------------------------------
  final String? gradlePath = <String>[
    'android/app/build.gradle.kts',
    'android/app/build.gradle',
  ].where((String p) => File('$root$p').existsSync()).firstOrNull;
  const String manifestPath = 'android/app/src/main/AndroidManifest.xml';
  final String? manifest = _read('$root$manifestPath');
  if (gradlePath != null) {
    final String gradle = _read('$root$gradlePath')!;
    final String? value = _compileSdkLine.firstMatch(gradle)?[1];
    final int? number = value == null ? null : int.tryParse(value);
    if (number == null || number < _compileSdk) {
      found.add(
        PlatformProblem(
          'compile-sdk',
          'android',
          gradlePath,
          number == null
              ? 'The app compiles against Flutter\'s default Android version, which can be lower than the '
                    '$_compileSdk the permissions plugin needs. The build then fails after several minutes.'
              : 'The app compiles against Android $number, but the permissions plugin needs $_compileSdk.',
          'android {\n    compileSdk = $_compileSdk\n}',
        ),
      );
    }
    if (notifications) {
      if (!gradle.contains('isCoreLibraryDesugaringEnabled = true') &&
          !gradle.contains('coreLibraryDesugaringEnabled true')) {
        found.add(
          PlatformProblem(
            'notifications',
            'android',
            gradlePath,
            'Scheduled notifications need newer Java library support turned on, or the build fails.',
            'android {\n    compileOptions {\n        isCoreLibraryDesugaringEnabled = true\n    }\n}\n'
                'dependencies {\n    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")\n}',
          ),
        );
      }
    }
  }
  if (manifest != null) {
    bool declares(String name) => manifest.contains('android.permission.$name"');
    String line(String name) => '<uses-permission android:name="android.permission.$name"/>';
    if (network && !declares('INTERNET')) {
      found.add(
        PlatformProblem(
          'internet',
          'android',
          manifestPath,
          'The app talks to a server, but only debug builds may use the network: a release build would not reach it.',
          line('INTERNET'),
        ),
      );
    }
    for (final String kind in used) {
      final _Needs needs = _permissions[kind]!;
      if (!needs.android.any(declares)) {
        found.add(
          PlatformProblem(
            'permission',
            'android',
            manifestPath,
            'The app asks for $kind, which Android refuses without a word unless the manifest declares it.',
            line(needs.android.first),
          ),
        );
      }
    }
    if (notifications) {
      if (!declares('RECEIVE_BOOT_COMPLETED') || !manifest.contains('ScheduledNotificationReceiver')) {
        found.add(
          PlatformProblem(
            'notifications',
            'android',
            manifestPath,
            'Scheduled notifications need their receivers declared, or they never appear.',
            '${line('RECEIVE_BOOT_COMPLETED')}\n'
                '<!-- inside <application>: -->\n'
                '<receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver"/>\n'
                '<receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">\n'
                '    <intent-filter>\n'
                '        <action android:name="android.intent.action.BOOT_COMPLETED"/>\n'
                '    </intent-filter>\n'
                '</receiver>',
          ),
        );
      }
    }
  }

  // --- iOS ------------------------------------------------------------
  const String plistPath = 'ios/Runner/Info.plist';
  const String podfilePath = 'ios/Podfile';
  const String delegatePath = 'ios/Runner/AppDelegate.swift';
  final String? plist = _read('$root$plistPath');
  final String? podfile = _read('$root$podfilePath');
  final String? delegate = _read('$root$delegatePath');
  for (final String kind in used) {
    final _Needs needs = _permissions[kind]!;
    if (plist != null &&
        needs.plistKeys.isNotEmpty &&
        !needs.plistKeys.any((String key) => plist.contains('<key>$key</key>'))) {
      found.add(
        PlatformProblem(
          'usage-text',
          'ios',
          plistPath,
          'The app asks for $kind, and iOS closes an app that asks without saying why.',
          '<key>${needs.plistKeys.first}</key>\n<string>Say here, for the user, why the app needs it.</string>'
              '${podfile == null ? '\n<!-- With Swift packages the permission is switched on by this key. Clear Xcode\'s '
                        'DerivedData once after adding it, or the build keeps the old answer. -->' : ''}',
        ),
      );
    }
    if (podfile != null && !podfile.contains(needs.podSwitch)) {
      found.add(
        PlatformProblem(
          'permission-switch',
          'ios',
          podfilePath,
          'The app asks for $kind, which iOS reports as blocked until the permissions plugin is told to include '
              'it. This is needed only while the app uses CocoaPods: with Swift packages, the reason text in '
              'Info.plist switches it on.',
          "# inside post_install, for each target's build configurations:\n"
              "config.build_settings['GCC_PREPROCESSOR_DEFINITIONS'] ||= ['\$(inherited)']\n"
              "config.build_settings['GCC_PREPROCESSOR_DEFINITIONS'] << '${needs.podSwitch}'",
        ),
      );
    }
  }
  if (notifications && delegate != null && !delegate.contains('UNUserNotificationCenter.current().delegate')) {
    found.add(
      const PlatformProblem(
        'notifications',
        'ios',
        delegatePath,
        'Without this line a notification does not show while the app is in front.',
        '// in application(_:didFinishLaunchingWithOptions:), before the return:\n'
            'UNUserNotificationCenter.current().delegate = self as? UNUserNotificationCenterDelegate',
      ),
    );
  }
  return found;
}

/// The one-line report, like the check tool's.
String doctorReport(List<PlatformProblem> problems) =>
    'FEATHERLINE_DOCTOR ${jsonEncode(<String, Object?>{
      'ok': problems.isEmpty,
      'problems': <Object?>[for (final PlatformProblem p in problems) p.toJson()],
    })}';
