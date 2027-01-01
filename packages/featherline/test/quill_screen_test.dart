import 'dart:convert';

import 'package:featherline/featherline.dart';
import 'package:featherline/src/core/quill.dart' show quillLoadedAt;
import 'package:featherline/src/ui/quill.dart';
import 'package:featherline/src/ui/screen.dart' show quillBack, quillGo, quillWhere;
import 'package:featherline/src/ui/watch.dart' show quillKept;
import 'package:flutter/foundation.dart' show TargetPlatform, debugDefaultTargetPlatformOverride;
import 'package:flutter_test/flutter_test.dart';

final count = state(0);
final name = state('');
final loud = state(false);
final bags = state(2);

final Screen0 home = screen('/', homeView);
final Screen0 other = screen('/other', otherView);

/// Run once by the home screen while it is being built: a command from
/// Quill arrives wherever the app happens to be, and that is one place.
void Function()? whileBuilding;

Widget homeView() {
  final void Function()? now = whileBuilding;
  whileBuilding = null;
  now?.call();
  return _homeView();
}

Widget _homeView() => Page(title: 'Counter', [
  Text('Count: ${count()}'),
  Button('Add one', onTap: () => count.update((int n) => n + 1)),
  const Button('Locked', onTap: null),
  Input(name, label: 'Name'),
  Check(loud(), label: 'Loud', onChanged: loud.set),
  Tile('Other screen', onTap: other.go()),
  Stepper(bags, label: 'Bags', min: 1, max: 3),
]);

final Screen0 hands = screen('/hands', handsView);

Widget handsView() => Page(title: 'Hands', [
  Swipe(
    end: [SwipeAction('Archive', onTap: () => count.set(99))],
    child: const Tile('Order 7'),
  ),
  Tooltip('Held it', child: Button('Hold me', onTap: () => count.set(-1))),
]);

Widget otherView() {
  final Cell<String> draft = keep('draft', () => state('unsent'));
  return Page(title: 'Other', [Text('Draft: ${draft()}')]);
}

void main() {
  Future<void> open(WidgetTester tester) async {
    count.set(0);
    name.set('');
    loud.set(false);
    bags.set(2);
    await tester.pumpWidget(App(home: home, screens: [other]));
    await tester.pump(const Duration(milliseconds: 400));
    quillLook();
    await tester.pump(const Duration(milliseconds: 100));
  }

  Map<String, Object?> entry(String label) => quillSeen().firstWhere(
    (Map<String, Object?> e) => e['label'] == label,
    orElse: () => fail('No $label on screen'),
  );

  testWidgets('see lists what is on screen with roles and states', (WidgetTester tester) async {
    await open(tester);
    expect(entry('Counter')['role'], 'heading');
    expect(entry('Count: 0')['role'], 'text');
    expect(entry('Add one'), containsPair('role', 'button'));
    expect(entry('Add one'), containsPair('tap', true));
    expect(entry('Locked'), containsPair('disabled', true));
    expect(entry('Name')['role'], 'field');
    expect(entry('Loud'), containsPair('checked', false));
    // It is JSON an agent can read.
    expect(jsonDecode(quillSee()), isA<List<Object?>>());
    // Flutter wants the description of the screen given up before a test ends.
    quillRest();
  });

  testWidgets('raise and lower step a value whose own buttons have no name', (WidgetTester tester) async {
    await open(tester);
    expect(entry('Bags'), containsPair('value', '2'));
    expect(entry('Bags'), containsPair('raise', true));
    expect(entry('Bags'), containsPair('lower', true));
    expect(jsonDecode(quillRaise('Bags')), containsPair('ok', true));
    await tester.pump(const Duration(milliseconds: 100));
    expect(bags(), 3);
    // At its end it cannot go further, and says so.
    expect(entry('Bags').containsKey('raise'), false);
    expect(jsonDecode(quillRaise('Bags')), containsPair('ok', false));
    quillLower('Bags');
    await tester.pump(const Duration(milliseconds: 100));
    quillLower('Bags');
    await tester.pump(const Duration(milliseconds: 100));
    expect(bags(), 1);
    quillRest();
  });

  group('a finger', () {
    Future<void> openHands(WidgetTester tester) async {
      count.set(0);
      await tester.pumpWidget(App(home: hands));
      await tester.pump(const Duration(milliseconds: 400));
      quillLook();
      await tester.pump(const Duration(milliseconds: 100));
    }

    Future<void> let(WidgetTester tester, int milliseconds) async {
      for (int passed = 0; passed < milliseconds; passed += 20) {
        await tester.pump(const Duration(milliseconds: 20));
      }
    }

    testWidgets('swipe moves a finger across a thing by its name', (WidgetTester tester) async {
      await openHands(tester);
      final answer = jsonDecode(quillSwipe('Order 7', 'left'))! as Map<String, Object?>;
      expect(answer, containsPair('ok', true));
      expect(answer['takes'], isA<int>());
      await let(tester, 800);
      // The row is open: what was behind it can be pressed.
      await tester.tap(find.text('Archive'));
      await let(tester, 400);
      expect(count(), 99);
      quillRest();
    });

    testWidgets('hold is a long press, not a tap', (WidgetTester tester) async {
      await openHands(tester);
      expect(jsonDecode(quillHold('Hold me')), containsPair('ok', true));
      await let(tester, 1000);
      expect(find.text('Held it'), findsOneWidget);
      expect(count(), 0, reason: 'holding is not tapping');
      // The hint goes by itself.
      await let(tester, 2200);
      expect(find.text('Held it'), findsNothing);
      quillRest();
    });

    testWidgets('a drag can leave its finger down, for what is carried to be looked at', (WidgetTester tester) async {
      final things = state(const <String>['Alpha', 'Beta', 'Gamma']);
      final List<(int, int)> moves = <(int, int)>[];
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 700);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        App(
          home: screen(
            '/',
            () => Page(title: 'Order', [
              ListOf(
                things(),
                (String one) => Tile(one),
                onMove: (int from, int to) {
                  moves.add((from, to));
                  final List<String> all = [...things()];
                  all.insert(to, all.removeAt(from));
                  things.set(all);
                },
              ),
            ]),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      quillLook();
      await tester.pump(const Duration(milliseconds: 100));
      final double row = tester.getTopLeft(find.text('Beta')).dy - tester.getTopLeft(find.text('Alpha')).dy;
      // No finger yet.
      expect(jsonDecode(quillLetGo()), containsPair('ok', false));
      expect(jsonDecode(quillDrag('Alpha', 0, row * 1.2, true, true)), containsPair('ok', true));
      await let(tester, 2000);
      // Carried, not dropped: nothing has been told of a move.
      expect(moves, isEmpty);
      expect(tester.takeException(), isNull);
      expect(jsonDecode(quillLetGo()), containsPair('ok', true));
      await let(tester, 1200);
      expect(moves, <(int, int)>[(0, 1)]);
      expect(things(), <String>['Beta', 'Alpha', 'Gamma']);
      // Lifted once.
      expect(jsonDecode(quillLetGo()), containsPair('ok', false));
      quillRest();
    });

    testWidgets('says so when there is nothing by that name, or no such way', (WidgetTester tester) async {
      await openHands(tester);
      expect(jsonDecode(quillHold('No such thing')), containsPair('ok', false));
      expect(jsonDecode(quillSwipe('Order 7', 'sideways')), containsPair('ok', false));
      expect(jsonDecode(quillDrag('No such thing', 0, 40)), containsPair('ok', false));
      quillRest();
    });
  });

  testWidgets('tap presses a control by its name, whole or in part', (WidgetTester tester) async {
    await open(tester);
    expect(jsonDecode(quillTap('Add one')), containsPair('ok', true));
    await tester.pump(const Duration(milliseconds: 100));
    expect(count.peek(), 1);
    expect(jsonDecode(quillTap('Add')), containsPair('ok', true));
    await tester.pump(const Duration(milliseconds: 100));
    expect(count.peek(), 2);
    expect(entry('Count: 2')['role'], 'text');

    quillTap('Loud');
    await tester.pump(const Duration(milliseconds: 100));
    expect(loud.peek(), true);
    // Flutter wants the description of the screen given up before a test ends.
    quillRest();
  });

  testWidgets('a name that is not on screen is a problem, not an error', (WidgetTester tester) async {
    await open(tester);
    final answer = jsonDecode(quillTap('Delete everything'))! as Map<String, Object?>;
    expect(answer['ok'], false);
    expect(answer['problem'], contains('Delete everything'));
    // A disabled button cannot be pressed either.
    expect(jsonDecode(quillTap('Locked')), containsPair('ok', false));
    // Flutter wants the description of the screen given up before a test ends.
    quillRest();
  });

  testWidgets('enter types into a field', (WidgetTester tester) async {
    await open(tester);
    // The field has no keyboard yet: the first ask gives it one.
    expect(jsonDecode(quillEnter('Name', 'Kestrel')), containsPair('again', true));
    await tester.pump(const Duration(milliseconds: 100));
    expect(jsonDecode(quillEnter('Name', 'Kestrel')), containsPair('ok', true));
    await tester.pump(const Duration(milliseconds: 100));
    expect(name.peek(), 'Kestrel');
    // Flutter wants the description of the screen given up before a test ends.
    quillRest();
  });

  testWidgets('where, go and back follow the screens', (WidgetTester tester) async {
    await open(tester);
    expect(jsonDecode(quillWhere()), {'path': '/', 'canGoBack': false});
    quillGo('/other');
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Draft: unsent'), findsOneWidget);
    expect(jsonDecode(quillWhere()), {'path': '/other', 'canGoBack': true});
    // The screen underneath is no longer listed.
    expect(quillSeen().any((Map<String, Object?> e) => e['label'] == 'Add one'), false);
    quillBack();
    await tester.pump(const Duration(milliseconds: 600));
    expect(jsonDecode(quillWhere()), {'path': '/', 'canGoBack': false});
    // Flutter wants the description of the screen given up before a test ends.
    quillRest();
  });

  testWidgets('go and back asked for while a frame is being built wait for it to end', (WidgetTester tester) async {
    await open(tester);
    late String answer;
    whileBuilding = () => answer = quillGo('/other');
    count.set(5);
    await tester.pump();
    // Nothing was refused, and the answer names where the app will be.
    expect(tester.takeException(), isNull);
    expect(jsonDecode(answer), {'path': '/other', 'canGoBack': true});
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Draft: unsent'), findsOneWidget);
    expect(jsonDecode(quillWhere()), {'path': '/other', 'canGoBack': true});
    // And back still goes back.
    quillBack();
    await tester.pump(const Duration(milliseconds: 600));
    expect(jsonDecode(quillWhere()), {'path': '/', 'canGoBack': false});
    quillRest();
  });

  testWidgets('what an open screen keeps is listed with its name and the screen\'s path', (WidgetTester tester) async {
    await open(tester);
    expect(quillKept(), isEmpty);
    quillGo('/other');
    await tester.pump(const Duration(milliseconds: 600));
    final List<Object?> kept = quillKept();
    expect(kept.length, 3);
    expect(kept[0], 'draft');
    expect(kept[1], '/other');
    expect((kept[2]! as Cell<String>).peek(), 'unsent');
    // Closing the screen lets it go.
    quillBack();
    await tester.pump(const Duration(milliseconds: 600));
    expect(quillKept(), isEmpty);
    // Flutter wants the description of the screen given up before a test ends.
    quillRest();
  });

  testWidgets('the app says when it last loaded its code, and a hot reload moves that on', (WidgetTester tester) async {
    await open(tester);
    final DateTime started = DateTime.parse(jsonDecode(quillLoadedAt())! as String);
    expect(DateTime.now().toUtc().difference(started).inSeconds, lessThan(60));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    // What a hot reload does to the widgets, without waiting for a frame as
    // the binding's own reassemble does, which a test never gets.
    tester.binding.buildOwner!.reassemble(tester.binding.rootElement!);
    await tester.pump();
    final DateTime reloaded = DateTime.parse(jsonDecode(quillLoadedAt())! as String);
    expect(reloaded.isAfter(started), true);
    // Flutter wants the description of the screen given up before a test ends.
    quillRest();
  });

  testWidgets('the app draws its own screen into a PNG', (WidgetTester tester) async {
    await open(tester);
    Map<String, Object?> result = <String, Object?>{};
    await tester.runAsync(() async {
      expect(jsonDecode(quillPictureStart()), true);
      for (var tries = 0; tries < 50 && result['png'] == null && result['problem'] == null; tries++) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
        result = jsonDecode(quillPictureResult())! as Map<String, Object?>;
      }
    });
    expect(result['problem'], isNull);
    final List<int> bytes = base64Decode(result['png']! as String);
    // Every PNG starts with these eight bytes.
    expect(bytes.take(8), [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);
    expect(bytes.length, greaterThan(1000));
    // Flutter wants the description of the screen given up before a test ends.
    quillRest();
  });

  testWidgets('scroll moves the page the way the user wants to look', (WidgetTester tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 600);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      App(
        home: screen('/', () => Page(title: 'Long', [for (int i = 1; i <= 40; i++) Tile('Row $i', onTap: () {})])),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    quillLook();
    await tester.pump(const Duration(milliseconds: 100));
    bool shows(String label) => quillSeen().any((Map<String, Object?> e) => e['label'] == label);
    expect(shows('Row 1'), isTrue);
    expect(shows('Row 40'), isFalse);

    // Down until the end: the last row comes, the first goes.
    for (int i = 0; i < 20 && !shows('Row 40'); i++) {
      expect(jsonDecode(quillScroll('down')), containsPair('ok', true));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
    }
    expect(shows('Row 40'), isTrue);
    expect(shows('Row 1'), isFalse);

    // And back.
    for (int i = 0; i < 20 && !shows('Row 1'); i++) {
      quillScroll('up');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
    }
    expect(shows('Row 1'), isTrue);

    // A way nothing scrolls, and a word that is no direction, are problems.
    expect(jsonDecode(quillScroll('left')), containsPair('ok', false));
    expect(jsonDecode(quillScroll('sideways')), containsPair('ok', false));
    quillRest();
  });

  testWidgets('a command that arrives while a frame is painted waits for the frame to end', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 600);
    addTearDown(tester.view.reset);
    final List<String> answers = <String>[];
    final taps = state(0);
    // An app that is animating is in a frame when a command comes: here
    // the commands are given from inside a paint.
    final arrive = state(false);
    await tester.pumpWidget(
      App(
        home: screen('/', () {
          // Read here, so that the screen is built, and the drawing painted, again.
          final bool now = arrive();
          return Page(title: 'Long', [
            Draw(width: 10, height: 10, label: null, (Canvas canvas, Size size, Paints paints) {
              if (now && answers.isEmpty) {
                answers.add(quillScroll('down'));
                answers.add(quillTap('Press me'));
              }
            }),
            Button('Press me', onTap: () => taps.update((int n) => n + 1)),
            for (int i = 1; i <= 40; i++) Tile('Row $i', onTap: () {}),
          ]);
        }),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    quillLook();
    await tester.pump(const Duration(milliseconds: 100));
    bool shows(String label) => quillSeen().any((Map<String, Object?> e) => e['label'] == label);
    expect(shows('Row 1'), isTrue);
    arrive.set(true);
    await tester.pump();
    arrive.set(false);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    // Nothing was thrown, both were answered, and both were done after the frame.
    expect(tester.takeException(), isNull);
    expect(answers, hasLength(2), reason: 'the drawing was painted with the commands in it');
    expect(
      <Object?>[for (final String a in answers) (jsonDecode(a) as Map<String, Object?>)['ok']],
      <Object?>[true, true],
    );
    expect(taps.peek(), greaterThanOrEqualTo(1));
    expect(shows('Row 1'), isFalse);
    quillRest();
  });

  testWidgets('scroll moves a page on a desktop, where a screen reader is offered no scrolling', (
    WidgetTester tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(900, 600);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      App(
        home: screen('/', () => Page(title: 'Long', [for (int i = 1; i <= 40; i++) Tile('Row $i', onTap: () {})])),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    quillLook();
    await tester.pump(const Duration(milliseconds: 100));
    bool shows(String label) => quillSeen().any((Map<String, Object?> e) => e['label'] == label);
    expect(shows('Row 1'), isTrue);
    for (int i = 0; i < 20 && !shows('Row 40'); i++) {
      expect(jsonDecode(quillScroll('down')), containsPair('ok', true));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
    }
    expect(shows('Row 40'), isTrue);
    expect(shows('Row 1'), isFalse);
    // At the end there is nothing further down.
    expect(jsonDecode(quillScroll('down')), containsPair('end', true));
    for (int i = 0; i < 20 && !shows('Row 1'); i++) {
      quillScroll('up');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
    }
    expect(shows('Row 1'), isTrue);
    quillRest();
    debugDefaultTargetPlatformOverride = null;
  });
}
