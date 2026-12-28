import 'package:featherline/featherline.dart';
import 'package:flutter_test/flutter_test.dart';

final server = api('https://example.test');
final answers = stub({
  'GET /roasts': (call) => const Reply(200, <Object?>['Kestrel']),
});

final volume = stored('volume', 7);
final session = secret('token');
final roasts = resource<Object?>(() => server.get<Object?>('/roasts'));

final Screen0 home = screen('/', homeView);
final Screen0 other = screen('/other', otherView);
final Screen1<int> detail = screenOf<int>(
  '/roasts/:id',
  detailView,
  fromPath: (Map<String, String> path) => int.parse(path['id']!),
  toPath: (int id) => {'id': '$id'},
);

Widget homeView() {
  final Cell<String> draft = keep('draft', () => state('unsent'));
  final Cell<String> passwordDraft = keep('passwordDraft', () => state('hunter2'));
  return Page(title: 'Roastery', [
    Text('Draft: ${draft()} ${passwordDraft().length} ${volume()}'),
    roasts.view((Object? data) => Text('Loaded $data')),
    Button('Open Quill', onTap: openQuill),
  ]);
}

Widget otherView() => const Page(title: 'Other', [Text('Nothing here')]);

Widget detailView(int id) => Page(title: 'Roast $id', const []);

void main() {
  Future<void> open(WidgetTester tester) async {
    server.use(answers.answer);
    await tester.pumpWidget(App(home: home, screens: [other, detail], store: MemoryStore(), secrets: MemoryStore()));
    await tester.pump(const Duration(milliseconds: 400));
    session.set('ghp_do_not_show_me');
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> settle(WidgetTester tester) => tester.pump(const Duration(milliseconds: 600));

  testWidgets('opens over the app and lists the calls it made', (WidgetTester tester) async {
    await open(tester);
    await tester.tap(find.text('Open Quill'));
    await settle(tester);
    expect(tester.takeException(), isNull);
    expect(find.text('Quill'), findsOneWidget);
    expect(find.text('GET /roasts'), findsOneWidget);
    expect(find.text('200'), findsOneWidget);
    expect(find.textContaining('example.test'), findsOneWidget);
  });

  testWidgets('a call made while it is open appears, and the list can be forgotten', (WidgetTester tester) async {
    await open(tester);
    openQuill();
    await settle(tester);
    roasts.reload();
    await settle(tester);
    expect(find.text('GET /roasts'), findsNWidgets(2));
    await tester.tap(find.text('Forget these'));
    await settle(tester);
    expect(find.text('GET /roasts'), findsNothing);
    expect(find.text('No calls to a server yet.'), findsOneWidget);
  });

  testWidgets('State shows what screens keep and what is saved, without secrets', (WidgetTester tester) async {
    await open(tester);
    openQuill();
    await settle(tester);
    await tester.tap(find.text('State'));
    await settle(tester);
    expect(find.text('draft'), findsOneWidget);
    // What the panel keeps for itself is not the app's.
    expect(find.text('showing'), findsNothing);
    expect(find.textContaining('"unsent"'), findsOneWidget);
    expect(find.text('volume'), findsOneWidget);
    expect(find.textContaining('stored · 7'), findsOneWidget);
    // A secret says only that it is there; a private-looking name hides its text.
    expect(find.text('secret, set'), findsOneWidget);
    expect(find.textContaining('ghp_do_not_show_me'), findsNothing);
    expect(find.textContaining('hunter2'), findsNothing);
    expect(find.textContaining('(hidden)'), findsOneWidget);
  });

  testWidgets('Screens lists the app\'s screens and opens one without an argument', (WidgetTester tester) async {
    await open(tester);
    openQuill();
    await settle(tester);
    await tester.tap(find.text('Screens'));
    await settle(tester);
    expect(find.text('Opened over /'), findsOneWidget);
    expect(find.text('/roasts/:id'), findsOneWidget);
    await tester.tap(find.text('/other'));
    // The panel leaves while the screen arrives: let both finish.
    await settle(tester);
    await settle(tester);
    expect(find.text('Nothing here'), findsOneWidget);
    expect(find.text('Quill'), findsNothing);
  });

  testWidgets('two fingers held open it; one finger, or two that move, do not', (WidgetTester tester) async {
    await open(tester);
    final TestGesture one = await tester.startGesture(const Offset(100, 300));
    await tester.pump(const Duration(milliseconds: 900));
    expect(find.text('Quill'), findsNothing);
    await one.up();

    final TestGesture first = await tester.startGesture(const Offset(100, 300));
    final TestGesture second = await tester.startGesture(const Offset(250, 300));
    await tester.pump(const Duration(milliseconds: 200));
    await second.moveBy(const Offset(0, 80));
    await tester.pump(const Duration(milliseconds: 900));
    expect(find.text('Quill'), findsNothing);
    await first.up();
    await second.up();

    final TestGesture left = await tester.startGesture(const Offset(100, 400));
    final TestGesture right = await tester.startGesture(const Offset(250, 400));
    await tester.pump(const Duration(milliseconds: 800));
    await left.up();
    await right.up();
    await settle(tester);
    expect(find.text('Quill'), findsOneWidget);
  });

  testWidgets('asked for twice, it opens once, and closing it lets it open again', (WidgetTester tester) async {
    await open(tester);
    openQuill();
    openQuill();
    await settle(tester);
    expect(find.text('Quill'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await settle(tester);
    expect(find.text('Quill'), findsNothing);
    openQuill();
    await settle(tester);
    expect(find.text('Quill'), findsOneWidget);
  });
}
