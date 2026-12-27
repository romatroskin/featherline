// Pure Dart: no Flutter is needed to run these.
import 'dart:convert';
import 'dart:io';

import 'package:featherline_check/survey.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory app;

  void write(String path, String text) {
    final File file = File('${app.path}/$path');
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(text);
  }

  setUp(() => app = Directory.systemTemp.createTempSync('survey'));
  tearDown(() => app.deleteSync(recursive: true));

  test('packages are sorted into those that go and those that stay', () {
    write('pubspec.yaml', '''
name: shop
dependencies:
  flutter:
    sdk: flutter
  flutter_riverpod: ^3.0.0
  dio: ^5.0.0
  go_router: ^18.0.0
  shared_preferences: ^2.0.0
  drift: ^2.0.0
  some_package_nobody_knows: ^1.0.0
dev_dependencies:
  build_runner: ^2.0.0
''');
    final Survey survey = surveyApp(app.path);
    expect(survey.packages['dio']!.$1, Fate.replaced);
    expect(survey.packages['shared_preferences']!.$1, Fate.included);
    expect(survey.packages['drift']!.$1, Fate.none);
    expect(survey.packages['build_runner']!.$1, Fate.replaced);
    // A package it knows nothing about is not guessed at, and neither is the SDK.
    expect(survey.packages.containsKey('some_package_nobody_knows'), false);
    expect(survey.packages.containsKey('flutter'), false);
  });

  test('state, loading, server calls and routes are counted', () {
    write('pubspec.yaml', 'name: shop\n');
    write('lib/cart.dart', '''
final countProvider = StateProvider<int>((ref) => 0);
final cartProvider = AsyncNotifierProvider<CartNotifier, Cart>(CartNotifier.new);
final orderProvider = FutureProvider.autoDispose.family<Order, int>((ref, id) => fetch(id));
class CartNotifier extends AsyncNotifier<Cart> {
  Future<Cart> build() async {
    final response = await dio.get<Map<String, dynamic>>('/cart');
    await dio.post('/cart/seen');
    return Cart.fromJson(response.data!);
  }
}
final router = GoRouter(redirect: (context, state) => null, routes: [
  GoRoute(path: '/'), GoRoute(path: '/cart'),
]);
''');
    final Survey survey = surveyApp(app.path);
    expect(survey.code['providers of a value or of state']!.$1, 1);
    expect(survey.code['providers that load something']!.$1, 2);
    expect(survey.code['providers per argument (family)']!.$1, 1);
    expect(survey.code['notifier classes']!.$1, 1);
    expect(survey.code['server calls']!.$1, 2);
    expect(survey.code['routes']!.$1, 2);
    expect(survey.code['route redirects']!.$1, 1);
    expect(survey.files, 1);
  });

  test('widgets are counted, and those with no component yet are named', () {
    write('pubspec.yaml', 'name: shop\n');
    write('lib/screens/home.dart', '''
class Home extends ConsumerStatefulWidget {}
Widget build() => Scaffold(
  appBar: AppBar(title: Text('Home')),
  drawer: Drawer(child: ListView.builder(itemBuilder: row)),
  body: Column(children: [
    Slider(value: 1, onChanged: (_) {}),
    TextField(), TextField(),
    MyTextField(),          // a widget of the app's own is not counted
    widget.Slider(),        // nor is a member called the same
  ]),
);
void later() => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Saved')));
''');
    final Survey survey = surveyApp(app.path);
    expect(survey.widgets['Scaffold'], (1, 'Page'));
    expect(survey.widgets['TextField']!.$1, 2);
    expect(survey.widgets['ListView']!.$1, 1);
    expect(survey.missing, <String, int>{'SnackBar': 1, 'ScaffoldMessenger': 1, 'Drawer': 1, 'Slider': 1});
  });

  test('comments and generated files are not read as code', () {
    write('pubspec.yaml', 'name: shop\n');
    write('lib/a.dart', "// final x = StateProvider<int>((ref) => 0);\n// Slider()\nfinal y = 1;\n");
    write('lib/a.g.dart', 'final g = StateProvider<int>((ref) => 0);\n');
    write('lib/a.freezed.dart', 'Slider();\n');
    final Survey survey = surveyApp(app.path);
    expect(survey.code, isEmpty);
    expect(survey.widgets, isEmpty);
    expect(survey.files, 1);
    expect(survey.lines, 1);
  });

  test('the report is one line of JSON, and the text names what to keep', () {
    write('pubspec.yaml', 'name: shop\ndependencies:\n  dio: ^5.0.0\n  drift: ^2.0.0\n');
    write('lib/a.dart', 'Widget a() => Stepper(steps: const []);\n');
    final Survey survey = surveyApp(app.path);
    final String report = surveyReport(survey);
    expect(report, startsWith('FEATHERLINE_SURVEY {'));
    expect(report.contains('\n'), false);
    final Map<String, Object?> json =
        jsonDecode(report.substring('FEATHERLINE_SURVEY '.length)) as Map<String, Object?>;
    expect(json['missing'], <String, Object?>{'Stepper': 1});
    final String text = describeSurvey(survey);
    expect(text, contains('Packages that go'));
    expect(text, contains('drift'));
    expect(text, contains('no Featherline component yet'));
  });

  test('a folder without code says so', () {
    write('pubspec.yaml', 'name: empty\n');
    expect(describeSurvey(surveyApp(app.path)), contains('No Dart files under lib/'));
  });
}
