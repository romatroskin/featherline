import 'package:flutter/widgets.dart';

import '../core/reactive.dart';
import '../core/resource.dart';
import '../core/notification.dart';
import '../core/outbox.dart';
import '../core/permission.dart';
import '../core/route_pattern.dart';
import '../core/storage.dart';
import 'device_permissions.dart';
import 'device_store.dart';
import 'strings.dart';
import 'tokens.dart';
import 'watch.dart';

final GlobalKey<NavigatorState> _appNavigator = GlobalKey<NavigatorState>(
  debugLabel: 'featherline',
);

/// The navigator of the [Preview] on screen, when there is one. It takes
/// over from the app's own navigator, so navigation started inside a preview
/// stays inside it.
GlobalKey<NavigatorState>? _previewNavigator;

NavigatorState? get _navigator => (_previewNavigator ?? _appNavigator).currentState;

/// The list-and-detail layout on screen, when it is wide enough to show the
/// detail beside the list.
_SplitState? _activeSplit;

/// One action or expectation in an example's walk-through. The check tool
/// performs the steps in order and re-checks the screen after each one.
///
/// ```dart
/// example('save empty').then([
///   .tap('Save'),
///   .see('Give the todo a title'),
///   .enter('Title', 'Water the plants'),
///   .gone('Give the todo a title'),
/// ])
/// ```
sealed class Step {
  const Step();

  /// Taps the button, tile or other control showing [target] as its text,
  /// or the checkbox labelled [target].
  const factory Step.tap(String target) = TapStep;

  /// Types [text] into the input labelled [field], replacing what is there.
  const factory Step.enter(String field, String text) = EnterStep;

  /// Expects [text] to be on screen.
  const factory Step.see(String text) = SeeStep;

  /// Expects [text] not to be on screen.
  const factory Step.gone(String text) = GoneStep;

  /// The step in words, for reports.
  String get description;
}

final class TapStep extends Step {
  const TapStep(this.target);

  final String target;

  @override
  String get description => 'tap "$target"';
}

final class EnterStep extends Step {
  const EnterStep(this.field, this.text);

  final String field;
  final String text;

  @override
  String get description => 'enter "$text" into "$field"';
}

final class SeeStep extends Step {
  const SeeStep(this.text);

  final String text;

  @override
  String get description => 'see "$text"';
}

final class GoneStep extends Step {
  const GoneStep(this.text);

  final String text;

  @override
  String get description => 'gone "$text"';
}

/// A named state of a screen: which values to show in place of the real
/// ones, and optionally a walk-through of [steps]. The check tool renders
/// every example of every screen.
class Example {
  const Example(
    this.name, {
    this.overrides = const <Override>[],
    this.arg,
    this.steps = const <Step>[],
  });

  final String name;
  final List<Override> overrides;

  /// The argument to open the screen with, for screens that take one.
  final Object? arg;

  /// What to do and expect after the screen first shows.
  final List<Step> steps;

  /// This example followed by a walk-through. The check tool performs each
  /// step and re-checks the screen after it.
  Example then(List<Step> steps) => Example(name, overrides: overrides, arg: arg, steps: steps);
}

/// Declares an example state for a screen.
///
/// ```dart
/// example('empty', [todos.withData([])])
/// example('loading', [todos.pending()])
/// ```
Example example(String name, [List<Override> overrides = const <Override>[], Object? arg]) =>
    Example(name, overrides: overrides, arg: arg);

/// A condition a screen needs, and the screen to show while it is not met.
/// Create one with [guard].
class Guard {
  Guard(this.allows, this.orElse)
    : assert(orElse.requires == null, 'The screen a guard falls back to cannot be guarded itself.');

  /// Whether the guarded screen may show. Reads state like any other
  /// reactive code, so the answer updates when that state changes.
  final bool Function() allows;

  /// What to show in place of the guarded screen while [allows] is false.
  final Screen0 orElse;
}

/// Declares a condition for screens, typically "signed in".
///
/// ```dart
/// final user = state<User?>(null);
/// final signedIn = guard(() => user() != null, orElse: signIn);
/// final account = screen('/account', () => ..., requires: signedIn);
/// ```
///
/// A guarded screen shows [orElse] in its place until the condition holds,
/// then shows itself. Nothing needs to redirect back: signing in reveals the
/// screen the user asked for, and signing out hides every guarded screen at
/// once. Links to a guarded screen behave the same way.
Guard guard(bool Function() allows, {required Screen0 orElse}) => Guard(allows, orElse);

/// A destination in the app. Create one with [screen] or [screenOf].
/// Whether [function] is a named function or method, as opposed to one
/// written inline. Only the debug and test runtimes can tell; elsewhere the
/// answer is true.
bool _isNamed(Function function) {
  final description = '$function';
  return !description.startsWith('Closure') || description.contains('from Function');
}

sealed class Screen {
  Screen._(String path, this.examples, this.requires) : pattern = RoutePattern(path);

  /// The condition this screen needs, if any.
  final Guard? requires;

  Widget _guarded(Widget Function() build) {
    final Guard? guard = requires;
    return guard == null || guard.allows() ? build() : guard.orElse._view();
  }

  /// The path of this screen. It is also its deep link.
  final RoutePattern pattern;

  /// The states this screen should be checked in.
  final List<Example> examples;

  String get path => pattern.pattern;

  /// The examples to check. A screen without arguments that declares none
  /// is still checked once as it is.
  List<Example> get effectiveExamples;

  /// Whether the screen's body is a named function, which hot reload can
  /// update. A body written inline in the `screen(...)` call is created once
  /// and keeps running its old code until the app restarts.
  bool get bodyIsNamed;

  /// Builds the screen for [location] when the location fits its path.
  Widget? _resolve(String location);

  /// Builds the screen as [example] describes it. The caller applies and
  /// restores the example's overrides.
  Widget preview(Example example);
}

/// A screen that takes no argument.
final class Screen0 extends Screen {
  Screen0._(super.path, this._build, super.examples, super.requires, this.detail) : super._() {
    assert(pattern.parameters.isEmpty, 'Use screenOf for a path with a parameter: $path');
  }

  final Widget Function() _build;

  @override
  bool get bodyIsNamed => _isNamed(_build);

  /// The screen that shows one item of this screen's list. On a wide screen
  /// it appears beside the list instead of on top of it.
  final Screen1<Object?>? detail;

  Widget _view() {
    final Widget own = Watch(() => _guarded(_build));
    final Screen1<Object?>? detail = this.detail;
    return detail == null ? own : _Split(list: own, detail: detail);
  }

  /// Opens this screen.
  Future<void> open() => _push(_view(), path);

  /// A callback that opens this screen: `onTap: settings.go()`.
  VoidCallback go() => open;

  @override
  List<Example> get effectiveExamples =>
      examples.isEmpty ? const <Example>[Example('default')] : examples;

  @override
  Widget? _resolve(String location) => pattern.match(location) == null ? null : _view();

  @override
  Widget preview(Example example) => _view();
}

/// A screen that takes one argument, carried in its path.
final class Screen1<A> extends Screen {
  Screen1._(super.path, this._build, super.examples, super.requires, this._parse, this._format)
    : super._() {
    assert(
      pattern.parameters.length == 1,
      'screenOf needs exactly one parameter in its path, like "/todos/:id": $path',
    );
  }

  final Widget Function(A arg) _build;

  @override
  bool get bodyIsNamed => _isNamed(_build);
  final A Function(String text)? _parse;
  final String Function(A arg)? _format;

  Widget _view(A arg) => Watch(() => _guarded(() => _build(arg)));

  // The argument shown beside a list on a wide screen, wrapped so that "none"
  // and "an argument that is null" stay distinct.
  final Cell<List<A>> _beside = Cell<List<A>>(const <Never>[]);

  /// The argument this screen is showing beside its list on a wide screen,
  /// or null when it is not shown there. Reads reactively, so a list can
  /// highlight the item: `Tile(..., selected: todoDetail.shown() == todo.id)`.
  A? shown() {
    final List<A> current = _beside();
    return current.isEmpty ? null : current.first;
  }

  void _showBeside(Object? arg) => _beside.set(<A>[arg as A]);

  bool _hideBeside() {
    if (_beside.peek().isEmpty) {
      return false;
    }
    _beside.set(const <Never>[]);
    return true;
  }

  Widget? _besideView() {
    final List<A> current = _beside();
    return current.isEmpty
        ? null
        : KeyedSubtree(key: ValueKey<A>(current.first), child: _view(current.first));
  }

  String _location(A arg) =>
      pattern.fill(<String, String>{pattern.parameters.single: _format?.call(arg) ?? '$arg'});

  /// Opens this screen with [arg]: beside its list when that list is on
  /// screen and wide enough, otherwise on top.
  Future<void> open(A arg) {
    final _SplitState? split = _activeSplit;
    if (split != null && split.mounted && identical(split.widget.detail, this)) {
      _showBeside(arg);
      return Future<void>.value();
    }
    return _push(_view(arg), _location(arg));
  }

  /// A callback that opens this screen: `onTap: todoDetail.go(todo.id)`.
  VoidCallback go(A arg) =>
      () => open(arg);

  @override
  List<Example> get effectiveExamples => examples;

  @override
  Widget? _resolve(String location) {
    final Map<String, String>? values = pattern.match(location);
    if (values == null) {
      return null;
    }
    final String text = values[pattern.parameters.single]!;
    try {
      return _view(_parse?.call(text) ?? parseArgument<A>(text));
    } on FormatException {
      return null;
    }
  }

  @override
  Widget preview(Example example) {
    final Object? arg = example.arg;
    if (arg is! A) {
      throw ArgumentError(
        'Example "${example.name}" of $path needs an argument of type $A, '
        'for instance example("${example.name}", [], someValue).',
      );
    }
    return _view(arg);
  }
}

/// Declares a screen without arguments.
///
/// ```dart
/// final settings = screen('/settings', () => Page(title: 'Settings', [...]));
/// ```
///
/// [build] may read any state or resource; the screen updates when they
/// change. Pass [requires] to show the screen only while a [guard] allows.
///
/// For a list whose items open another screen, pass that screen as [detail]:
///
/// ```dart
/// final todoList = screen('/', () => ..., detail: todoDetail);
/// ```
///
/// On a phone `todoDetail.go(id)` opens the detail on top, as always. On a
/// wide screen the same call shows it beside the list, and
/// `todoDetail.shown()` says which item that is, to highlight it.
Screen0 screen(
  String path,
  Widget Function() build, {
  List<Example> examples = const <Example>[],
  Guard? requires,
  Screen1<Object?>? detail,
}) => Screen0._(path, build, examples, requires, detail);

/// Declares a screen that takes one argument from its path.
///
/// ```dart
/// final todoDetail = screenOf<int>('/todos/:id', (id) => ...);
/// todoDetail.go(7); // opens /todos/7
/// ```
///
/// [String], [int], [double] and [bool] arguments work as they are. For
/// other types pass [parse] and [format] so links can be read and written.
Screen1<A> screenOf<A>(
  String path,
  Widget Function(A arg) build, {
  List<Example> examples = const <Example>[],
  Guard? requires,
  A Function(String text)? parse,
  String Function(A arg)? format,
}) => Screen1<A>._(path, build, examples, requires, parse, format);

Route<void> _route(Widget child, String? name) {
  return PageRouteBuilder<void>(
    settings: RouteSettings(name: name),
    transitionDuration: const Duration(milliseconds: 220),
    reverseTransitionDuration: const Duration(milliseconds: 180),
    pageBuilder: (_, _, _) => child,
    transitionsBuilder: (BuildContext context, Animation<double> animation, _, Widget child) {
      if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
        return child;
      }
      final Animation<double> curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(begin: const Offset(0.06, 0), end: Offset.zero).animate(curved),
          child: child,
        ),
      );
    },
  );
}

Future<void> _push(Widget child, String name) {
  final NavigatorState? navigator = _navigator;
  if (navigator == null) {
    throw StateError('Navigation needs a running App. Start one with runApp(App(...)).');
  }
  return navigator.push<void>(_route(child, name));
}

/// Goes back to the previous screen, if there is one. When a detail is
/// showing beside its list, closes that instead. Usable directly as a
/// callback: `onTap: back`.
void back() {
  final _SplitState? split = _activeSplit;
  if (split != null && split.mounted && split.widget.detail._hideBeside()) {
    return;
  }
  _navigator?.maybePop();
}

/// A list with its detail: side by side when there is room, the list alone
/// when there is not.
class _Split extends StatefulWidget {
  const _Split({required this.list, required this.detail});

  final Widget list;
  final Screen1<Object?> detail;

  @override
  State<_Split> createState() => _SplitState();
}

class _SplitState extends State<_Split> {
  /// The narrowest space that shows the two side by side.
  static const double _minWidth = 720;

  @override
  void dispose() {
    if (identical(_activeSplit, this)) {
      _activeSplit = null;
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool wide = constraints.maxWidth >= _minWidth;
        // Navigation asks this to know where a detail should go.
        if (wide) {
          _activeSplit = this;
        } else if (identical(_activeSplit, this)) {
          _activeSplit = null;
        }
        if (!wide) {
          return widget.list;
        }
        final Tokens tokens = TokenTheme.of(context);
        final double listWidth = (constraints.maxWidth * 0.38).clamp(300, 400);
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SizedBox(width: listWidth, child: widget.list),
            SizedBox(width: 1, child: ColoredBox(color: tokens.border)),
            Expanded(
              child: Watch(
                () =>
                    widget.detail._besideView() ??
                    ColoredBox(
                      color: tokens.background,
                      child: Center(
                        child: Text(
                          FeatherlineStrings.of(context).nothingSelected,
                          style: tokens.textStyle(.caption),
                        ),
                      ),
                    ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// The root of a Featherline app.
///
/// ```dart
/// void main() => runApp(App(home: todoList, screens: [todoDetail]));
/// ```
class App extends StatefulWidget {
  const App({
    super.key,
    required this.home,
    this.screens = const <Screen>[],
    this.title = '',
    this.light = Tokens.light,
    this.dark = Tokens.dark,
    this.strings = const <String, FeatherlineStrings>{},
    this.store,
    this.secrets,
    this.permissions,
  });

  /// How permissions are asked for. Left out, the app asks the device;
  /// under `flutter test` a [MemoryPermissions] answers instead.
  final PermissionGate? permissions;

  /// Where secrets are kept. Left out, the app keeps them in the device's
  /// protected storage with a [SecretStore]; under `flutter test` they stay
  /// in memory.
  final Store? secrets;

  /// Where saved state is kept. Left out, the app keeps it on the device
  /// with a [DeviceStore]; under `flutter test` it stays in memory instead,
  /// so tests never touch real storage.
  final Store? store;

  /// The first screen.
  final Screen0 home;

  /// Every other screen that a link may open.
  final List<Screen> screens;

  /// The app's name as the system shows it.
  final String title;

  /// Design tokens for light mode.
  final Tokens light;

  /// Design tokens for dark mode.
  final Tokens dark;

  /// Texts of Featherline's own components (Back, Try again and so on) for
  /// languages beyond the built-in English and Spanish, by language tag.
  final Map<String, FeatherlineStrings> strings;

  Widget? _resolve(String? location) {
    if (location == null) {
      return null;
    }
    for (final Screen candidate in <Screen>[home, ...screens]) {
      final Widget? view = candidate._resolve(location);
      if (view != null) {
        return view;
      }
    }
    return null;
  }

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  /// Whether saved state has been read, so screens can be built.
  bool _ready = false;

  Screen0 get home => widget.home;
  String get title => widget.title;
  Tokens get light => widget.light;
  Tokens get dark => widget.dark;
  Map<String, FeatherlineStrings> get strings => widget.strings;
  Widget? _resolve(String? location) => widget._resolve(location);

  @override
  void initState() {
    super.initState();
    final bool onDevice = WidgetsBinding.instance is WidgetsFlutterBinding;
    final PermissionGate? permissions =
        widget.permissions ?? (onDevice ? const DevicePermissions() : null);
    if (permissions != null) {
      usePermissions(permissions);
    }
    // The user may change a permission in the system settings and come back.
    // Coming back to the front is also a good moment to send writes that
    // were waiting for a connection.
    _lifecycle = AppLifecycleListener(
      onResume: () {
        refreshPermissions();
        outbox.flush();
      },
    );
    final Store? store = widget.store ?? (onDevice ? DeviceStore() : null);
    final Store? secrets = widget.secrets ?? (onDevice ? SecretStore() : null);
    // A store in memory needs no loading, so the first screen shows at once.
    final List<Future<bool>> opening = <Future<bool>>[
      if (store is MemoryStore) _use(() => useStore(store)) else if (store != null) openStore(store),
      if (secrets is MemoryStore)
        _use(() => useSecretStore(secrets))
      else if (secrets != null)
        openSecretStore(secrets),
    ];
    if (store is MemoryStore? && secrets is MemoryStore?) {
      _ready = true;
      outbox.flush();
      onNoticeTapped(_open);
      return;
    }
    Future.wait(opening).then((List<bool> opened) {
      if (opened.contains(false)) {
        debugPrint(
          'Featherline: could not open storage; saved state stays in memory. ${storeError.peek()}',
        );
      }
      // Writes left waiting by the last run can go out now.
      outbox.flush();
      if (mounted) {
        setState(() => _ready = true);
        onNoticeTapped(_open);
      }
    });
  }

  late final AppLifecycleListener _lifecycle;

  /// Opens the screen a tapped notification points at.
  void _open(String path) {
    // The navigator exists only after the first frame with screens in it.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _appNavigator.currentState?.pushNamed(path);
      }
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  @override
  void dispose() {
    onNoticeTapped(null);
    _lifecycle.dispose();
    super.dispose();
  }

  static Future<bool> _use(void Function() use) {
    use();
    return Future<bool>.value(true);
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      // Reading saved state takes a few milliseconds. Until then show the
      // page background, so a screen never appears with the wrong values.
      final Brightness brightness = WidgetsBinding.instance.platformDispatcher.platformBrightness;
      return ColoredBox(color: (brightness == Brightness.dark ? dark : light).background);
    }
    return WidgetsApp(
      navigatorKey: _appNavigator,
      title: title,
      color: light.primary,
      debugShowCheckedModeBanner: false,
      onGenerateRoute: (RouteSettings settings) {
        final Widget? view = _resolve(settings.name);
        return view == null ? null : _route(view, settings.name);
      },
      // An unknown link opens the home screen instead of failing.
      onUnknownRoute: (RouteSettings settings) => _route(home._view(), home.path),
      onGenerateInitialRoutes: (String location) {
        final Widget? view = _resolve(location);
        return <Route<void>>[
          _route(home._view(), home.path),
          if (view != null && home.pattern.match(location) == null) _route(view, location),
        ];
      },
      builder: (BuildContext context, Widget? child) => SystemLocaleSync(
        child: LanguageScope(
          strings: strings,
          child: TokenSurface(
            tokens: MediaQuery.platformBrightnessOf(context) == Brightness.dark ? dark : light,
            child: child!,
          ),
        ),
      ),
    );
  }
}

/// Shows one widget as if it were a screen of a running app, without the
/// app's own screens. Navigation started from inside it works. Used by the
/// check tool and by galleries.
///
/// The screen sees the space it is given as its screen size, so placing a
/// [Preview] in a phone-sized box shows the phone layout. While a preview is
/// on screen, navigation goes to it; with several, to the newest.
class Preview extends StatefulWidget {
  const Preview({
    super.key,
    required this.tokens,
    required this.child,
    this.textScale,
    this.framed = false,
    this.strings = const <String, FeatherlineStrings>{},
  });

  final Tokens tokens;

  /// Component texts for languages beyond the built-in ones, as on [App].
  final Map<String, FeatherlineStrings> strings;

  /// The screen to show. It is read once, when the preview first appears;
  /// to show a different screen, give the new [Preview] a different key.
  final Widget child;

  /// Multiplies text size, as the system's text size setting would. Null
  /// keeps the surrounding setting.
  final double? textScale;

  /// Whether the preview is drawn inside a frame, away from the real screen
  /// edges. When true the screen sees no notches, system bars or keyboard.
  final bool framed;

  @override
  State<Preview> createState() => _PreviewState();
}

class _PreviewState extends State<Preview> {
  // Each preview owns its navigator. A shared one would be carried over from
  // one preview to the next, along with the screen it was showing.
  final GlobalKey<NavigatorState> _key = GlobalKey<NavigatorState>(debugLabel: 'preview');

  @override
  void initState() {
    super.initState();
    _previewNavigator = _key;
  }

  @override
  void dispose() {
    if (identical(_previewNavigator, _key)) {
      _previewNavigator = null;
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Tokens tokens = widget.tokens;
    final Widget child = widget.child;
    return WidgetsApp(
      navigatorKey: _key,
      color: tokens.primary,
      debugShowCheckedModeBanner: false,
      onGenerateRoute: (RouteSettings settings) => _route(child, settings.name),
      onGenerateInitialRoutes: (String location) => <Route<void>>[_route(child, location)],
      builder: (BuildContext context, Widget? navigator) => LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final double? textScale = widget.textScale;
          MediaQueryData media = MediaQuery.of(context).copyWith(size: constraints.biggest);
          if (textScale != null) {
            media = media.copyWith(textScaler: TextScaler.linear(textScale));
          }
          if (widget.framed) {
            media = media.copyWith(
              padding: EdgeInsets.zero,
              viewPadding: EdgeInsets.zero,
              viewInsets: EdgeInsets.zero,
            );
          }
          return MediaQuery(
            data: media,
            child: LanguageScope(
              strings: widget.strings,
              child: TokenSurface(tokens: tokens, child: navigator!),
            ),
          );
        },
      ),
    );
  }
}

/// Applies [tokens] to everything below: theme, default text and background.
class TokenSurface extends StatelessWidget {
  const TokenSurface({super.key, required this.tokens, required this.child});

  final Tokens tokens;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TokenTheme(
      tokens: tokens,
      child: DefaultTextStyle(
        style: tokens.textStyle(.body),
        child: ColoredBox(color: tokens.background, child: child),
      ),
    );
  }
}
