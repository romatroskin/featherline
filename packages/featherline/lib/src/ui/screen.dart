import 'dart:async';
import 'dart:convert';
import 'dart:ui' show DisplayFeature;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../core/reactive.dart';
import '../core/resource.dart';
import '../core/notification.dart';
import '../core/outbox.dart';
import '../core/permission.dart';
import '../core/quill.dart';
import '../core/route_pattern.dart';
import '../core/storage.dart';
import '../composed/button.dart' as fc;
import 'components.dart' as fc;
import 'device_permissions.dart';
import 'device_store.dart';
// Imported so the inspector's functions are in every app that runs.
// ignore: unused_import
import 'panes.dart';
import 'quill.dart';
import 'quill_panel.dart';
import 'strings.dart';
import 'style.dart';
import 'tokens.dart';
import 'watch.dart';

final GlobalKey<NavigatorState> _appNavigator = GlobalKey<NavigatorState>(debugLabel: 'featherline');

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

/// Taps the control labelled [target].
final class TapStep extends Step {
  /// A tap on the control labelled [target].
  const TapStep(this.target);

  /// The label of the control to tap.
  final String target;

  @override
  String get description => 'tap "$target"';
}

/// Types [text] into the field labelled [field].
final class EnterStep extends Step {
  /// Typing [text] into the field labelled [field].
  const EnterStep(this.field, this.text);

  /// The label of the field to type into.
  final String field;

  /// What to type.
  final String text;

  @override
  String get description => 'enter "$text" into "$field"';
}

/// Expects [text] to be on screen.
final class SeeStep extends Step {
  /// An expectation that [text] is on screen.
  const SeeStep(this.text);

  /// The text that must be there.
  final String text;

  @override
  String get description => 'see "$text"';
}

/// Expects [text] not to be on screen.
final class GoneStep extends Step {
  /// An expectation that [text] is not on screen.
  const GoneStep(this.text);

  /// The text that must be gone.
  final String text;

  @override
  String get description => 'gone "$text"';
}

/// A named state of a screen: which values to show in place of the real
/// ones, and optionally a walk-through of [steps]. The check tool renders
/// every example of every screen.
class Example {
  /// An example named [name]. Usually made with `example`.
  const Example(this.name, {this.overrides = const <Override>[], this.arg, this.steps = const <Step>[]});

  /// What this state of the screen is called, such as `loaded` or `empty`.
  final String name;

  /// The values put in place while the example is shown.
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
  /// A guard that shows [orElse] while [allows] is false. Usually made with
  /// `guard`.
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

/// A place in the app: a path, the function that builds it, and its
/// examples. Made with `screen`, `screenOf` or `tabs`.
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

  /// The path as written, such as `/todos/:id`.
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

  /// The tabs this screen shows, when it was made with [tabs].
  _TabSet? _tabSet;

  /// The tabbed screen this screen is a tab of, and its place there.
  Screen0? _tabHost;
  int _tabAt = 0;

  @override
  bool get bodyIsNamed => _tabSet != null || _isNamed(_build);

  /// The screen that shows one item of this screen's list. On a wide screen
  /// it appears beside the list instead of on top of it.
  final Screen1<Object?>? detail;

  Widget _view() {
    final _TabSet? tabSet = _tabSet;
    if (tabSet != null) {
      return Watch(() => _guarded(() => _TabsView(tabSet)));
    }
    final Widget own = Watch(() => _guarded(_build));
    final Screen1<Object?>? detail = this.detail;
    return detail == null ? own : _Split(list: own, detail: detail);
  }

  /// Opens this screen. A screen that is a tab is switched to instead of
  /// being put on top, and whatever was open above the tabs is closed.
  /// When its tabs are not open, they are opened on this tab.
  Future<void> open() {
    final Screen0? host = _tabHost;
    if (host != null) {
      final _TabSet tabSet = host._tabSet!;
      tabSet.index.set(_tabAt);
      if (tabSet.showing == 0) {
        // The tabs are not on screen: open them, on this tab. Without a
        // running app there is nowhere to open them, and the tab chosen
        // is what they will start on.
        return _navigator == null ? Future<void>.value() : _push(host._view(), host.path);
      }
      // Close what is above the tabs, and nothing below them: tabs are
      // not always the app's first screen.
      final Route<Object?>? under = tabSet.route;
      if (under != null) {
        _navigator?.popUntil((Route<Object?> route) => route == under || route.isFirst);
      }
      return Future<void>.value();
    }
    return _push(_view(), path);
  }

  /// A callback that opens this screen: `onTap: settings.go()`.
  VoidCallback go() => open;

  @override
  List<Example> get effectiveExamples => examples.isEmpty ? const <Example>[Example('default')] : examples;

  @override
  Widget? _resolve(String location) => pattern.match(location) == null ? null : _view();

  /// Switches to the tab whose path is [location], if this is a tabbed
  /// screen with such a tab, and says whether it did.
  bool _selectTabFor(String location) {
    final _TabSet? tabSet = _tabSet;
    if (tabSet == null) {
      return false;
    }
    for (var i = 0; i < tabSet.items.length; i++) {
      if (tabSet.items[i].screen.pattern.match(location) != null) {
        tabSet.index.set(i);
        return true;
      }
    }
    return false;
  }

  @override
  Widget preview(Example example) => _view();
}

/// One tab of a tabbed screen. Create one with [tab].
class TabItem {
  /// A tab showing [screen] under [label]. Usually made with `tab`.
  const TabItem(this.screen, {required this.label, this.icon});

  /// What the tab shows.
  final Screen0 screen;

  /// The tab's name. A function, so it follows the language.
  final String Function() label;

  /// An optional icon above the name, from any icon package.
  final IconData? icon;
}

/// Declares one tab: `tab(inbox, label: () => texts().inbox)`.
TabItem tab(Screen0 screen, {required String Function() label, IconData? icon}) =>
    TabItem(screen, label: label, icon: icon);

class _TabSet {
  _TabSet(this.items);

  final List<TabItem> items;
  final Cell<int> index = Cell<int>(0);

  /// How many times the tabs are on screen now: 0 or 1 in an app.
  int showing = 0;

  /// The route the tabs are shown in, when they are in one.
  Route<Object?>? route;
}

Widget _noBody() => const SizedBox.shrink();

/// A screen made of tabs: a bar along the bottom on a phone, a rail down the
/// side on a wide screen.
///
/// ```dart
/// final home = tabs('/', [
///   tab(inbox, label: () => texts().inbox),
///   tab(search, label: () => texts().search),
///   tab(settings, label: () => texts().settings),
/// ]);
///
/// runApp(App(home: home, screens: [inbox, search, settings, ...]));
/// ```
///
/// Each tab is an ordinary screen. A tab keeps its place, scroll position
/// and state while another is showing, and is built the first time it is
/// visited. `settings.go()` from anywhere switches to that tab, and a link
/// to a tab's path opens the app on it. A screen opened from inside a tab
/// covers the tabs, as on iOS and Android.
///
/// With [requires], the whole tabbed screen, bar included, is replaced by
/// the guard's fallback while the condition does not hold: the usual way to
/// put an app behind a sign-in.
Screen0 tabs(String path, List<TabItem> items, {List<Example> examples = const <Example>[], Guard? requires}) {
  assert(items.length >= 2, 'A tabbed screen needs at least two tabs.');
  final Screen0 host = Screen0._(path, _noBody, examples, requires, null);
  host._tabSet = _TabSet(List<TabItem>.unmodifiable(items));
  for (var i = 0; i < items.length; i++) {
    items[i].screen
      .._tabHost = host
      .._tabAt = i;
  }
  return host;
}

class _TabsView extends StatefulWidget {
  const _TabsView(this.tabSet);

  final _TabSet tabSet;

  @override
  State<_TabsView> createState() => _TabsViewState();
}

class _TabsViewState extends State<_TabsView> {
  /// Tabs that have been shown. The others are not built yet.
  final Set<int> _visited = <int>{};

  @override
  void initState() {
    super.initState();
    widget.tabSet.showing += 1;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    widget.tabSet.route = ModalRoute.of(context);
  }

  @override
  void dispose() {
    widget.tabSet
      ..showing -= 1
      ..route = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final _TabSet tabSet = widget.tabSet;
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool wide = TokenTheme.of(context).sizeClass(constraints.maxWidth) != SizeClass.compact;
        return Watch(() {
          final int current = tabSet.index().clamp(0, tabSet.items.length - 1);
          _visited.add(current);
          final Widget body = IndexedStack(
            index: current,
            children: <Widget>[
              for (var i = 0; i < tabSet.items.length; i++)
                _visited.contains(i) ? tabSet.items[i].screen._view() : const SizedBox.shrink(),
            ],
          );
          final Widget bar = _TabBar(tabSet: tabSet, current: current, vertical: wide);
          if (wide) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                bar,
                Expanded(
                  child: MediaQuery.removePadding(context: context, removeLeft: true, child: body),
                ),
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              // The bar takes the bottom safe area, so the tab must not.
              Expanded(
                child: MediaQuery.removePadding(context: context, removeBottom: true, child: body),
              ),
              bar,
            ],
          );
        });
      },
    );
  }
}

class _TabBar extends StatelessWidget {
  const _TabBar({required this.tabSet, required this.current, required this.vertical});

  final _TabSet tabSet;
  final int current;
  final bool vertical;

  @override
  Widget build(BuildContext context) {
    final Tokens tokens = TokenTheme.of(context);
    final EdgeInsets safe = MediaQuery.paddingOf(context);
    final items = <Widget>[
      // Each tab follows what its label reads, such as the language or an
      // unread count.
      for (var i = 0; i < tabSet.items.length; i++) Watch(() => _item(context, tokens, i)),
    ];
    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.background,
        border: vertical
            ? BorderDirectional(end: BorderSide(color: tokens.border))
            : Border(top: BorderSide(color: tokens.border)),
      ),
      child: Padding(
        padding: vertical
            ? EdgeInsets.only(top: safe.top + tokens.size(.sm), left: safe.left, bottom: safe.bottom)
            : EdgeInsets.only(bottom: safe.bottom, left: safe.left, right: safe.right),
        child: vertical
            ? SizedBox(width: 96, child: Column(children: items))
            : Row(children: <Widget>[for (final Widget item in items) Expanded(child: item)]),
      ),
    );
  }

  Widget _item(BuildContext context, Tokens tokens, int i) {
    final TabItem item = tabSet.items[i];
    final bool selected = i == current;
    final String label = item.label();
    final Color ink = selected ? tokens.primary : tokens.muted;
    final IconData? icon = item.icon;
    return fc.Pressable(
      label: label,
      selected: selected,
      onTap: () => tabSet.index.set(i),
      builder: (BuildContext context, Press press) => DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(tokens.radius),
          border: tokens.focusRing(press.focused),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: tokens.size(.xs), vertical: tokens.size(.xs)),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (icon != null) Icon(icon, size: 24, color: ink),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: tokens
                      .textStyle(.caption)
                      .copyWith(color: ink, fontWeight: selected ? FontWeight.w700 : FontWeight.w500),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// --- Dialogs and sheets ---------------------------------------------------

Future<T?> _overlay<T>({
  required bool bottom,
  required Widget Function(BuildContext context) builder,
  bool side = false,
}) {
  final NavigatorState? navigator = _navigator;
  if (navigator == null) {
    return Future<T?>.value();
  }
  final BuildContext host = navigator.context;
  final bool still = MediaQuery.maybeDisableAnimationsOf(host) ?? false;
  // A drawer comes in from the edge where reading starts.
  final double fromSide = Directionality.of(host) == TextDirection.rtl ? 0.2 : -0.2;
  return navigator.push<T>(
    RawDialogRoute<T>(
      barrierDismissible: true,
      barrierLabel: FeatherlineStrings.of(host).close,
      barrierColor: const Color(0x73000000),
      transitionDuration: still ? Duration.zero : const Duration(milliseconds: 200),
      // On a screen parted by a fold or a hinge, a dialog is on one side of
      // it. What comes up from the foot or in from the side spans it.
      pageBuilder: (BuildContext context, _, _) =>
          bottom || side ? builder(context) : DisplayFeatureSubScreen(child: builder(context)),
      transitionBuilder: (BuildContext context, Animation<double> animation, _, Widget child) {
        final Animation<double> curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: side ? Offset(fromSide, 0) : (bottom ? const Offset(0, 0.15) : const Offset(0, 0.03)),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
    ),
  );
}

Widget _panel(BuildContext context, {required bool bottom, required String? label, required Widget child}) {
  final Tokens tokens = TokenTheme.of(context);
  final EdgeInsets insets = MediaQuery.viewInsetsOf(context);
  // On a phone a sheet sits at the bottom edge; on a wide screen it would be
  // a stripe across the window, so it is centred like a dialog instead.
  final bool atBottom =
      bottom && TokenTheme.of(context).sizeClass(MediaQuery.sizeOf(context).width) == SizeClass.compact;
  return SafeArea(
    bottom: !atBottom,
    child: Padding(
      padding: EdgeInsets.only(bottom: insets.bottom),
      child: Align(
        alignment: atBottom ? Alignment.bottomCenter : Alignment.center,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: atBottom ? double.infinity : 440),
          child: Padding(
            padding: atBottom ? EdgeInsets.zero : EdgeInsets.all(tokens.size(.lg)),
            child: Semantics(
              scopesRoute: true,
              namesRoute: label != null,
              label: label,
              explicitChildNodes: true,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: tokens.background,
                  borderRadius: atBottom
                      ? BorderRadius.vertical(top: Radius.circular(tokens.radius * 1.5))
                      : BorderRadius.circular(tokens.radius * 1.5),
                  boxShadow: const <BoxShadow>[
                    BoxShadow(color: Color(0x33000000), blurRadius: 32, offset: Offset(0, 8)),
                  ],
                ),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    tokens.size(.lg),
                    tokens.size(.lg),
                    tokens.size(.lg),
                    tokens.size(.lg) + (atBottom ? MediaQuery.paddingOf(context).bottom : 0),
                  ),
                  child: SingleChildScrollView(child: child),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// The buttons of a dialog, at its trailing edge. They go onto a second line
/// when they do not fit side by side, as with long words or large text.
Widget _dialogActions(BuildContext context, List<Widget> buttons) {
  final double gap = TokenTheme.of(context).size(.sm);
  return Wrap(alignment: WrapAlignment.end, spacing: gap, runSpacing: gap, children: buttons);
}

/// Asks the user a yes-or-no question and gives the answer. Tapping outside
/// or going back answers no.
///
/// ```dart
/// Button('Delete', kind: .danger, onTap: () async {
///   if (await confirm('Delete this expense?', action: 'Delete', danger: true)) {
///     remove(expense);
///   }
/// })
/// ```
///
/// [action] names the button that says yes; it defaults to OK. With
/// [danger] that button is drawn as destructive.
Future<bool> confirm(String title, {String? detail, String? action, bool danger = false}) async {
  final bool? answer = await _overlay<bool>(
    bottom: false,
    builder: (BuildContext context) {
      final FeatherlineStrings strings = FeatherlineStrings.of(context);
      return _panel(
        context,
        bottom: false,
        label: title,
        child: fc.Column(<Widget>[
          fc.Text(title, kind: .heading),
          if (detail != null) fc.Text(detail),
          _dialogActions(context, <Widget>[
            fc.Button(strings.cancel, kind: .secondary, onTap: () => close(false)),
            fc.Button(action ?? strings.ok, kind: danger ? .danger : .primary, onTap: () => close(true)),
          ]),
        ]),
      );
    },
  );
  return answer ?? false;
}

/// Tells the user something and waits until they dismiss it.
Future<void> alert(String title, {String? detail}) => _overlay<void>(
  bottom: false,
  builder: (BuildContext context) => _panel(
    context,
    bottom: false,
    label: title,
    child: fc.Column(<Widget>[
      fc.Text(title, kind: .heading),
      if (detail != null) fc.Text(detail),
      _dialogActions(context, <Widget>[fc.Button(FeatherlineStrings.of(context).ok, onTap: close)]),
    ]),
  ),
);

/// Shows [content] in a panel that slides up from the bottom on a phone and
/// sits in the middle on a wide screen, and gives what it was closed with.
///
/// ```dart
/// final Sort? picked = await sheet<Sort>(sortOptions);
///
/// Widget sortOptions() => Column([
///   Text(texts().sortBy, kind: .heading),
///   for (final sort in Sort.values)
///     Tile(sort.label, onTap: () => close(sort)),
/// ]);
/// ```
///
/// [content] is tracked like a screen body, and `keep` inside it lasts
/// until the sheet closes. Tapping outside or going back closes it with
/// null.
Future<T?> sheet<T>(Widget Function() content) => _overlay<T>(
  bottom: true,
  builder: (BuildContext context) => _panel(context, bottom: true, label: null, child: Watch(content)),
);

/// Closes the dialog, sheet or screen on top, handing [result] to whoever
/// opened it.
void close<T extends Object?>([T? result]) => _navigator?.maybePop<T>(result);

/// A screen that is opened with one value of type [A]. Made with
/// `screenOf`.
final class Screen1<A> extends Screen {
  Screen1._(
    super.path,
    this._build,
    super.examples,
    super.requires,
    this._parse,
    this._format,
    this._fromPath,
    this._toPath,
  ) : super._() {
    assert((_fromPath == null) == (_toPath == null), 'Give both fromPath and toPath, or neither: $path');
    assert(
      pattern.parameters.length == 1 || _fromPath != null,
      'A path with several parameters, like "$path", needs fromPath and toPath to turn them '
      'into the screen\'s argument and back.',
    );
  }

  final A Function(Map<String, String> parameters)? _fromPath;
  final Map<String, String> Function(A arg)? _toPath;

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
    return current.isEmpty ? null : KeyedSubtree(key: ValueKey<A>(current.first), child: _view(current.first));
  }

  String _location(A arg) {
    final Map<String, String> Function(A arg)? toPath = _toPath;
    return pattern.fill(
      toPath != null ? toPath(arg) : <String, String>{pattern.parameters.single: _format?.call(arg) ?? '$arg'},
    );
  }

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
    final A Function(Map<String, String> parameters)? fromPath = _fromPath;
    if (fromPath != null) {
      try {
        return _view(fromPath(values));
      } catch (_) {
        // The link does not describe something this screen can show.
        return null;
      }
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
  A Function(Map<String, String> parameters)? fromPath,
  Map<String, String> Function(A arg)? toPath,
}) => Screen1<A>._(path, build, examples, requires, parse, format, fromPath, toPath);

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
                        child: Text(FeatherlineStrings.of(context).nothingSelected, style: tokens.textStyle(.caption)),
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
  /// The app: its [home] screen, its other [screens], and its themes.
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
  void reassemble() {
    super.reassemble();
    // A hot reload went through: the running code is the code on disk.
    assert(() {
      quillCodeLoaded();
      return true;
    }());
  }

  @override
  void initState() {
    super.initState();
    assert(() {
      quillCodeLoaded();
      return true;
    }());
    _runningApp = this;
    _triedTheme.set(null);
    // A panel left open by an app that is gone is not open over this one.
    _quillOpen = false;
    final bool onDevice = WidgetsBinding.instance is WidgetsFlutterBinding;
    final PermissionGate? permissions = widget.permissions ?? (onDevice ? const DevicePermissions() : null);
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
        debugPrint('Featherline: could not open storage; saved state stays in memory. ${storeError.peek()}');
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
      if (!mounted) {
        return;
      }
      // A path that belongs to a tab switches to it; anything else opens
      // on top.
      if (home._selectTabFor(path)) {
        _appNavigator.currentState?.popUntil((Route<Object?> route) => route.isFirst);
      } else {
        _appNavigator.currentState?.pushNamed(path);
      }
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  @override
  void dispose() {
    if (identical(_runningApp, this)) {
      _runningApp = null;
    }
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
        // A link to a tab opens the app on that tab, with nothing on top.
        if (home._selectTabFor(location)) {
          return <Route<void>>[_route(home._view(), home.path)];
        }
        final Widget? view = _resolve(location);
        return <Route<void>>[
          _route(home._view(), home.path),
          if (view != null && home.pattern.match(location) == null) _route(view, location),
        ];
      },
      builder: (BuildContext context, Widget? child) => SystemLocaleSync(
        child: LanguageScope(
          strings: strings,
          // Watched, so a theme tried from Preen shows at once.
          child: Watch(() {
            final bool isDark = MediaQuery.platformBrightnessOf(context) == Brightness.dark;
            final (Tokens, Tokens)? tried = _triedTheme();
            return TokenSurface(
              systemBars: true,
              tokens: tried == null ? (isDark ? dark : light) : (isDark ? tried.$2 : tried.$1),
              child: _QuillOpener(child: child!),
            );
          }),
        ),
      ),
    );
  }
}

/// The app on screen, for Quill's panel to ask about its screens.
_AppState? _runningApp;
bool _quillOpen = false;

/// Opens Quill's panel over the app: the calls it made to servers, the
/// state its open screens keep, what it saved on the device, and its
/// screens. For a debug build on a phone, where no computer is at hand.
///
/// In a debug build two fingers held on the screen open it too. Call this
/// to open it some other way, such as from a button of your own. In a
/// release build it does nothing.
void openQuill() {
  assert(() {
    final NavigatorState? navigator = _appNavigator.currentState;
    final _AppState? app = _runningApp;
    if (navigator == null || app == null || _quillOpen) {
      return true;
    }
    _quillOpen = true;
    String? top;
    navigator.popUntil((Route<Object?> route) {
      top = route.settings.name;
      return true;
    });
    navigator
        .push(
          _route(
            QuillPanel(
              where: top,
              paths: <String>[app.widget.home.path, for (final Screen screen in app.widget.screens) screen.path],
              go: (String path) {
                navigator.pop();
                navigator.pushNamed(path);
              },
            ),
            '/quill',
          ),
        )
        .whenComplete(() => _quillOpen = false);
    return true;
  }());
}

/// A theme being tried from Preen, light and dark, in place of the app's
/// own until the app starts again. Debug builds only.
final Cell<(Tokens, Tokens)?> _triedTheme = Cell<(Tokens, Tokens)?>(null);

/// For Preen, the theme designer: shows the running app in the theme
/// described by [json], or in its own again when [json] is `null`.
///
/// The JSON holds `light` and `dark`, each with any of the colour names of
/// [Tokens] as 0xAARRGGBB numbers, and `radius` and `unit`. What it leaves
/// out stays as the app has it.
String quillTheme(String json) {
  final _AppState? app = _runningApp;
  final Object? asked = jsonDecode(json);
  if (app == null) {
    return jsonEncode(false);
  }
  if (asked is! Map<String, Object?>) {
    _triedTheme.set(null);
    return jsonEncode(true);
  }
  Tokens with_(Tokens base, Object? changes) {
    if (changes is! Map<String, Object?>) {
      return base;
    }
    Color? colour(String name) => switch (changes[name]) {
      final int value => Color(value),
      _ => null,
    };
    return base.copyWith(
      background: colour('background'),
      surface: colour('surface'),
      text: colour('text'),
      muted: colour('muted'),
      primary: colour('primary'),
      onPrimary: colour('onPrimary'),
      danger: colour('danger'),
      border: colour('border'),
      success: colour('success'),
      warning: colour('warning'),
      radius: (changes['radius'] as num?)?.toDouble(),
      unit: (changes['unit'] as num?)?.toDouble(),
    );
  }

  _triedTheme.set((with_(app.widget.light, asked['light']), with_(app.widget.dark, asked['dark'])));
  WidgetsBinding.instance.scheduleFrame();
  return jsonEncode(true);
}

/// For Quill, the command: opens the panel.
String quillOpenPanel() {
  openQuill();
  return jsonEncode(_quillOpen);
}

/// Opens Quill's panel when two fingers are held on the screen. Listens
/// without taking the fingers away from what is under them. In a release
/// build it is not there at all.
class _QuillOpener extends StatefulWidget {
  const _QuillOpener({required this.child});

  final Widget child;

  @override
  State<_QuillOpener> createState() => _QuillOpenerState();
}

class _QuillOpenerState extends State<_QuillOpener> {
  final Map<int, Offset> _down = <int, Offset>{};
  Timer? _held;

  void _stop() {
    _held?.cancel();
    _held = null;
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    var debug = false;
    assert(() {
      debug = true;
      return true;
    }());
    if (!debug) {
      return widget.child;
    }
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (PointerDownEvent event) {
        _down[event.pointer] = event.position;
        _stop();
        if (_down.length == 2) {
          _held = Timer(const Duration(milliseconds: 700), openQuill);
        }
      },
      onPointerMove: (PointerMoveEvent event) {
        final Offset? start = _down[event.pointer];
        if (start != null && (event.position - start).distance > 24) {
          _stop();
        }
      },
      onPointerUp: (PointerUpEvent event) {
        _down.remove(event.pointer);
        _stop();
      },
      onPointerCancel: (PointerCancelEvent event) {
        _down.remove(event.pointer);
        _stop();
      },
      child: widget.child,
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
  /// Shows [child], a screen, under [tokens] in the space it is given.
  const Preview({
    super.key,
    required this.tokens,
    required this.child,
    this.textScale,
    this.framed = false,
    this.strings = const <String, FeatherlineStrings>{},
    this.fold,
  });

  /// The fold the screen is shown as having, for a preview in a frame: a
  /// framed preview has none of the real screen's.
  final Fold? fold;

  /// The theme the screen is drawn in.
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
              displayFeatures: <DisplayFeature>[?widget.fold?.feature],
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
  /// Applies [tokens] to [child].
  const TokenSurface({super.key, required this.tokens, required this.child, this.systemBars = false});

  /// The theme to apply.
  final Tokens tokens;

  /// What the theme applies to.
  final Widget child;

  /// Whether the device's own bars follow these tokens: the clock and
  /// battery at the top, and the navigation bar at the bottom on Android.
  /// The app root turns this on; a preview of one screen leaves it off.
  final bool systemBars;

  @override
  Widget build(BuildContext context) {
    final Widget surface = TokenTheme(
      tokens: tokens,
      child: DefaultTextStyle(
        style: tokens.textStyle(.body),
        child: ColoredBox(color: tokens.background, child: child),
      ),
    );
    if (!systemBars) {
      return surface;
    }
    // Dark marks on a light background and light marks on a dark one, or
    // the clock and battery cannot be seen.
    final bool light = tokens.background.computeLuminance() > 0.5;
    final Brightness marks = light ? Brightness.dark : Brightness.light;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: const Color(0x00000000),
        statusBarIconBrightness: marks,
        // iOS names the bar's own brightness, not that of its marks.
        statusBarBrightness: light ? Brightness.light : Brightness.dark,
        systemNavigationBarColor: tokens.background,
        systemNavigationBarIconBrightness: marks,
      ),
      child: surface,
    );
  }
}

/// Shows [content] in a panel that slides in from the side where reading
/// starts and fills the height of the screen: a menu of places to go, a set
/// of filters. Gives what it was closed with.
///
/// ```dart
/// Button(texts().menu, onTap: () => drawer(menu))
///
/// Widget menu() => Column([
///   Text(texts().appName, kind: .heading),
///   Tile(texts().inbox, onTap: () { close(); inbox.go()(); }),
///   Tile(texts().settings, onTap: () { close(); settings.go()(); }),
/// ]);
/// ```
///
/// [content] is tracked like a screen body, and `keep` inside it lasts
/// until the drawer closes. Tapping outside or going back closes it with
/// null. An app with a few top-level places is better served by `tabs`,
/// which keeps them in sight.
Future<T?> drawer<T>(Widget Function() content) => _overlay<T>(
  bottom: false,
  side: true,
  builder: (BuildContext context) {
    final Tokens tokens = TokenTheme.of(context);
    final double width = MediaQuery.sizeOf(context).width;
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: SizedBox(
        width: width * 0.85 < 320 ? width * 0.85 : 320,
        height: double.infinity,
        child: Semantics(
          scopesRoute: true,
          explicitChildNodes: true,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: tokens.background,
              boxShadow: const <BoxShadow>[BoxShadow(color: Color(0x33000000), blurRadius: 32)],
            ),
            child: SafeArea(
              child: SingleChildScrollView(padding: EdgeInsets.all(tokens.size(.lg)), child: Watch(content)),
            ),
          ),
        ),
      ),
    );
  },
);

OverlayEntry? _toastEntry;

/// Takes the toast on screen away.
VoidCallback? _dismissToast;

/// Shows [text] for a few seconds at the bottom of the screen, over whatever
/// is there, without stopping the user: "Saved", "Copied", "Moved to the
/// archive".
///
/// ```dart
/// toast(texts().archived, action: texts().undo, onAction: () => restore(todo));
/// ```
///
/// With [action], a button beside the text calls [onAction] and closes the
/// toast. A new toast takes the place of the one on screen. It is announced
/// to screen readers when it appears.
///
/// Use it for something that already happened and needs no answer. A
/// question is [confirm]; something that went wrong and stays wrong belongs
/// on the screen itself.
void toast(String text, {String? action, VoidCallback? onAction, Duration duration = const Duration(seconds: 4)}) {
  assert((action == null) == (onAction == null), 'Give action and onAction together.');
  final OverlayState? overlay = _navigator?.overlay;
  if (overlay == null) {
    return;
  }
  // Through the same door the toast itself leaves by, so it is taken away
  // once: a toast shown from the button of another used to be removed twice.
  _dismissToast?.call();
  late final OverlayEntry entry;
  var removed = false;
  void gone() {
    if (removed) {
      return;
    }
    removed = true;
    if (identical(_toastEntry, entry)) {
      _toastEntry = null;
      _dismissToast = null;
    }
    entry.remove();
  }

  entry = OverlayEntry(
    builder: (BuildContext context) =>
        _Toast(text: text, action: action, onAction: onAction, hold: duration, onGone: gone),
  );
  _toastEntry = entry;
  _dismissToast = gone;
  overlay.insert(entry);
}

class _Toast extends StatefulWidget {
  const _Toast({
    required this.text,
    required this.action,
    required this.onAction,
    required this.hold,
    required this.onGone,
  });

  final String text;
  final String? action;
  final VoidCallback? onAction;
  final Duration hold;
  final VoidCallback onGone;

  @override
  State<_Toast> createState() => _ToastState();
}

class _ToastState extends State<_Toast> with SingleTickerProviderStateMixin {
  static const Duration _move = Duration(milliseconds: 200);

  // One controller for the whole life of the toast, so that nothing outlives
  // it: coming in, staying, and going out are parts of one run.
  late final AnimationController _life = AnimationController(vsync: this, duration: widget.hold + _move * 2);

  @override
  void initState() {
    super.initState();
    _life
      ..addStatusListener((AnimationStatus status) {
        if (status == AnimationStatus.completed) {
          widget.onGone();
        }
      })
      ..forward();
  }

  @override
  void dispose() {
    _life.dispose();
    super.dispose();
  }

  double get _shown {
    final double total = _life.duration!.inMicroseconds.toDouble();
    final double edge = _move.inMicroseconds / total;
    final double at = _life.value;
    if (at < edge) {
      return at / edge;
    }
    if (at > 1 - edge) {
      return (1 - at) / edge;
    }
    return 1;
  }

  @override
  Widget build(BuildContext context) {
    final Tokens tokens = TokenTheme.of(context);
    final bool still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final String? action = widget.action;
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: SafeArea(
        minimum: EdgeInsets.all(tokens.size(.md)),
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: tokens.contentWidth),
            child: AnimatedBuilder(
              animation: _life,
              builder: (BuildContext context, Widget? child) {
                final double shown = still ? 1 : Curves.easeOutCubic.transform(_shown.clamp(0, 1));
                return Opacity(
                  opacity: shown,
                  child: Transform.translate(offset: Offset(0, (1 - shown) * 12), child: child),
                );
              },
              child: Semantics(
                container: true,
                liveRegion: true,
                child: DecoratedBox(
                  // The colours of the page the other way round, so it stands
                  // out from whatever it lies over in either theme.
                  decoration: BoxDecoration(color: tokens.text, borderRadius: BorderRadius.circular(tokens.radius)),
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: tokens.size(.md), vertical: tokens.size(.xs)),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.symmetric(vertical: tokens.size(.sm)),
                            child: fc.Text(widget.text, color: tokens.background),
                          ),
                        ),
                        if (action != null)
                          fc.Pressable(
                            label: action,
                            onTap: () {
                              widget.onAction?.call();
                              widget.onGone();
                            },
                            builder: (BuildContext context, Press press) => ConstrainedBox(
                              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                              child: Center(
                                widthFactor: 1,
                                child: Padding(
                                  padding: EdgeInsets.symmetric(horizontal: tokens.size(.sm)),
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      border: Border(
                                        bottom: BorderSide(
                                          color: press.focused ? tokens.background : const Color(0x00000000),
                                          width: 2,
                                        ),
                                      ),
                                    ),
                                    child: DefaultTextStyle.merge(
                                      style: const TextStyle(fontWeight: FontWeight.w600),
                                      child: fc.Text(action, color: tokens.background),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// For Quill, the inspector: the path of the screen on top, as JSON.
String quillWhere() {
  String? top;
  _appNavigator.currentState?.popUntil((Route<Object?> route) {
    top = route.settings.name;
    return true;
  });
  return jsonEncode(<String, Object?>{'path': top, 'canGoBack': _appNavigator.currentState?.canPop() ?? false});
}

/// For Quill: opens the screen at [path], as a link to it would.
///
/// An app that is animating is nearly always in the middle of a frame,
/// and a screen opened while one is being built is refused by Flutter and
/// leaves the screens in a state no "back" gets out of. So, like Quill's
/// other commands, this waits for the frame to end; the answer then names
/// the path asked for, which is where the app will be.
String quillGo(String path) {
  if (quillAct(() => _appNavigator.currentState?.pushNamed(path))) {
    return quillWhere();
  }
  return jsonEncode(<String, Object?>{'path': path, 'canGoBack': true});
}

/// For Quill: goes back one screen, or closes what is on top. Waits for
/// the frame to end, as [quillGo] does.
String quillBack() {
  quillAct(() => _appNavigator.currentState?.maybePop());
  return jsonEncode(true);
}
