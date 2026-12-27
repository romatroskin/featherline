// Pure Dart: no Flutter is needed to run these.
import 'dart:convert';
import 'dart:io';

import 'package:featherline_check/doctor.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory app;

  void write(String path, String text) {
    final File file = File('${app.path}/$path');
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(text);
  }

  const String gradle = '''
android {
    namespace = "dev.example.app"
    compileSdk = flutter.compileSdkVersion
    defaultConfig { minSdk = flutter.minSdkVersion }
}
''';
  const String manifest = '''
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <application android:label="app"></application>
</manifest>
''';
  const String plist = '<plist><dict><key>CFBundleName</key><string>app</string></dict></plist>';
  const String podfile = "post_install do |installer|\nend\n";
  const String delegate = 'class AppDelegate: FlutterAppDelegate { }';

  /// An app as "flutter create" leaves it, with [code] as its main file.
  void create(String code, {String dependencies = '  featherline: ^0.3.0\n'}) {
    write('pubspec.yaml', 'name: app\ndependencies:\n$dependencies');
    write('lib/main.dart', code);
    write('android/app/build.gradle.kts', gradle);
    write('android/app/src/main/AndroidManifest.xml', manifest);
    write('ios/Runner/Info.plist', plist);
    write('ios/Podfile', podfile);
    write('ios/Runner/AppDelegate.swift', delegate);
  }

  List<String> kinds() => findPlatformProblems(app.path).map((PlatformProblem p) => '${p.platform}:${p.kind}').toList();

  setUp(() => app = Directory.systemTemp.createTempSync('doctor'));
  tearDown(() => app.deleteSync(recursive: true));

  test('a fresh app that only shows text still needs the Android version raised', () {
    create("void main() {}");
    expect(kinds(), ['android:compile-sdk']);
  });

  test('raising it clears that, whether written as a number or the old way', () {
    create("void main() {}");
    write('android/app/build.gradle.kts', gradle.replaceFirst('flutter.compileSdkVersion', '37'));
    expect(kinds(), isEmpty);
    write('android/app/build.gradle', 'android {\n    compileSdkVersion 38\n}\n');
    File('${app.path}/android/app/build.gradle.kts').deleteSync();
    expect(kinds(), isEmpty);
  });

  test('a number that is too low is named', () {
    create("void main() {}");
    write('android/app/build.gradle.kts', gradle.replaceFirst('flutter.compileSdkVersion', '36'));
    final PlatformProblem problem = findPlatformProblems(app.path).single;
    expect(problem.message, contains('Android 36'));
    expect(problem.fix, contains('compileSdk = 37'));
  });

  test('an app that talks to a server needs the internet permission in the main manifest', () {
    create("final server = api('https://api.example.com');");
    expect(kinds(), contains('android:internet'));
    write(
      'android/app/src/main/AndroidManifest.xml',
      manifest.replaceFirst(
        '<application',
        '<uses-permission android:name="android.permission.INTERNET"/>\n    <application',
      ),
    );
    expect(kinds(), isNot(contains('android:internet')));
  });

  test('each permission the code asks for needs its line on both platforms', () {
    create("final camera = permission(.camera);\nfinal where = permission(PermissionKind.location);");
    final List<PlatformProblem> problems = findPlatformProblems(app.path);
    String fixOf(String platform, String kind, String about) => problems
        .firstWhere((PlatformProblem p) => p.platform == platform && p.kind == kind && p.message.contains(about))
        .fix;
    expect(fixOf('android', 'permission', 'camera'), contains('android.permission.CAMERA'));
    expect(fixOf('android', 'permission', 'location'), contains('ACCESS_FINE_LOCATION'));
    expect(fixOf('ios', 'usage-text', 'camera'), contains('NSCameraUsageDescription'));
    expect(fixOf('ios', 'usage-text', 'location'), contains('NSLocationWhenInUseUsageDescription'));
    expect(fixOf('ios', 'permission-switch', 'camera'), contains('PERMISSION_CAMERA=1'));
    expect(fixOf('ios', 'permission-switch', 'location'), contains('PERMISSION_LOCATION=1'));
  });

  test('declaring them clears them, and either location permission will do', () {
    create("final camera = permission(.camera);\nfinal where = permission(.location);");
    write(
      'android/app/src/main/AndroidManifest.xml',
      manifest.replaceFirst(
        '<application',
        '<uses-permission android:name="android.permission.CAMERA"/>\n'
            '<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>\n<application',
      ),
    );
    write(
      'ios/Runner/Info.plist',
      '<plist><dict><key>NSCameraUsageDescription</key><string>x</string>'
          '<key>NSLocationWhenInUseUsageDescription</key><string>y</string></dict></plist>',
    );
    write('ios/Podfile', "'PERMISSION_CAMERA=1',\n'PERMISSION_LOCATION=1',\n");
    expect(kinds(), ['android:compile-sdk']);
  });

  test('notifications need no reason text on iOS, only their switch and Android line', () {
    create("final alerts = permission(.notifications);");
    expect(kinds(), ['android:compile-sdk', 'android:permission', 'ios:permission-switch']);
  });

  test('the notifications package needs its build setting, receivers and delegate line', () {
    create("void main() {}", dependencies: '  featherline: ^0.3.0\n  featherline_notifications: ^0.1.0\n');
    expect(kinds().where((String k) => k.endsWith(':notifications')).toList(), [
      'android:notifications',
      'android:notifications',
      'ios:notifications',
    ]);
  });

  test('an app on Swift packages has no Podfile and needs no switch, only the reason text', () {
    create("final camera = permission(.camera);");
    File('${app.path}/ios/Podfile').deleteSync();
    final List<PlatformProblem> ios = findPlatformProblems(app.path)
        .where((PlatformProblem p) => p.platform == 'ios')
        .toList();
    expect(ios.map((PlatformProblem p) => p.kind), ['usage-text']);
    expect(ios.single.fix, contains('DerivedData'));
    write('ios/Runner/Info.plist', '<plist><dict><key>NSCameraUsageDescription</key><string>x</string></dict></plist>');
    expect(kinds().where((String k) => k.startsWith('ios:')), isEmpty);
  });

  test('a platform without its folder is skipped', () {
    write('pubspec.yaml', 'name: app\ndependencies:\n  featherline: ^0.3.0\n');
    write('lib/main.dart', "final camera = permission(.camera);\nfinal server = api('https://x.dev');");
    expect(kinds(), isEmpty);
  });

  test('code in folders under lib is read too, and a word that only looks like a permission is not', () {
    create("void main() {}");
    write('lib/profile/photo.dart', "final photos = permission(.photos);\nfinal other = permission(.nothing);");
    final List<String> found = kinds();
    expect(found.where((String k) => k == 'android:permission').length, 1);
    expect(found.where((String k) => k == 'ios:usage-text').length, 1);
  });

  test('the report is one line of JSON', () {
    create("final camera = permission(.camera);");
    final String report = doctorReport(findPlatformProblems(app.path));
    expect(report, startsWith('FEATHERLINE_DOCTOR {'));
    expect(report.contains('\n'), false);
    final Map<String, Object?> json =
        jsonDecode(report.substring('FEATHERLINE_DOCTOR '.length)) as Map<String, Object?>;
    expect(json['ok'], false);
    expect((json['problems']! as List<Object?>).length, 4);
    expect(doctorReport(const []), 'FEATHERLINE_DOCTOR {"ok":true,"problems":[]}');
  });
}
