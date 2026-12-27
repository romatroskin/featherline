/// Reads an existing Flutter app and says what moving it to Featherline
/// would involve: which packages have a counterpart, how much state,
/// networking and routing there is, and which widgets have no Featherline
/// component yet.
///
/// From the app's folder:
///
/// ```sh
/// dart run featherline_check:survey
/// ```
///
/// It reads and counts; it changes nothing. The counts come from the text of
/// the code, so they are a guide to the size of the work, not a proof.
library;

import 'dart:convert';
import 'dart:io';

/// What a package the app depends on becomes.
enum Fate {
  /// Featherline does this itself: the package goes.
  replaced,

  /// Featherline already uses this package underneath: it goes from the
  /// app's own list.
  included,

  /// Nothing in Featherline does this: the package stays, or the feature
  /// waits.
  none,
}

const Map<String, (Fate, String)> _packages = <String, (Fate, String)>{
  'flutter_riverpod': (Fate.replaced, 'state, computed, resource, paged, scope, keep'),
  'riverpod': (Fate.replaced, 'state, computed, resource, paged, scope, keep'),
  'hooks_riverpod': (Fate.replaced, 'state, computed, resource, paged, scope, keep'),
  'riverpod_annotation': (Fate.replaced, 'no code generation is needed'),
  'riverpod_generator': (Fate.replaced, 'no code generation is needed'),
  'provider': (Fate.replaced, 'state, computed, Watch'),
  'flutter_bloc': (Fate.replaced, 'state and plain functions; resource and paged for loading'),
  'bloc': (Fate.replaced, 'state and plain functions; resource and paged for loading'),
  'get': (Fate.replaced, 'state, screen, confirm, sheet'),
  'mobx': (Fate.replaced, 'state, computed, effect'),
  'flutter_mobx': (Fate.replaced, 'Watch'),
  'flutter_hooks': (Fate.replaced, 'keep'),
  'material_ui': (Fate.replaced, 'the components: Page, Button, Input, Tile and the rest'),
  'cupertino_ui': (Fate.replaced, 'the components: Page, Button, Input, Tile and the rest'),
  'dio': (Fate.replaced, 'api, with headers: and onUnauthorized:'),
  'http': (Fate.included, 'api'),
  'retrofit': (Fate.replaced, 'api and shape'),
  'chopper': (Fate.replaced, 'api and shape'),
  'go_router': (Fate.replaced, 'screen, screenOf, tabs, requires:'),
  'auto_route': (Fate.replaced, 'screen, screenOf, tabs, requires:'),
  'freezed': (Fate.replaced, 'shape; the classes themselves can stay'),
  'freezed_annotation': (Fate.replaced, 'shape; the classes themselves can stay'),
  'json_serializable': (Fate.replaced, 'shape'),
  'json_annotation': (Fate.replaced, 'shape'),
  'build_runner': (Fate.replaced, 'no code generation is needed'),
  'shared_preferences': (Fate.included, 'stored, and cache: on a resource or list'),
  'hive': (Fate.replaced, 'stored, and cache: on a resource or list'),
  'hive_flutter': (Fate.replaced, 'stored, and cache: on a resource or list'),
  'flutter_secure_storage': (Fate.included, 'secret'),
  'permission_handler': (Fate.included, 'permission'),
  'flutter_local_notifications': (Fate.replaced, 'notify, in featherline_notifications'),
  'intl': (Fate.included, 'formatDate, formatNumber, formatMoney, byLanguage'),
  'flutter_localizations': (Fate.replaced, 'byLanguage and the built-in texts'),
  'easy_localization': (Fate.replaced, 'byLanguage'),
  'connectivity_plus': (Fate.replaced, 'Offline errors, cache: and queued'),
  'pull_to_refresh': (Fate.replaced, 'a list refreshes when pulled'),
  'infinite_scroll_pagination': (Fate.replaced, 'paged'),
  'flutter_markdown': (Fate.replaced, 'Markdown'),
  'equatable': (Fate.replaced, 'not needed by Featherline; keep it if your own code compares values'),
  'drift': (Fate.none, 'a database of your own stays; Featherline has no database'),
  'sqflite': (Fate.none, 'a database of your own stays; Featherline has no database'),
  'isar': (Fate.none, 'a database of your own stays; Featherline has no database'),
  'firebase_messaging': (Fate.none, 'push notifications are not in Featherline yet'),
  'cached_network_image': (Fate.none, 'Image shows pictures from the web but keeps no cache on disk'),
  'flutter_svg': (Fate.none, 'stays: Featherline draws no SVG'),
  'url_launcher': (Fate.none, 'stays: opening a link is the app\'s own'),
  'image_picker': (Fate.none, 'stays'),
  'camera': (Fate.none, 'stays'),
  'geolocator': (Fate.none, 'stays; permission(.location) asks for it'),
  'webview_flutter': (Fate.none, 'stays'),
  'google_fonts': (Fate.none, 'stays; set the family in Tokens'),
};

/// A widget from Material or Cupertino, and the Featherline component that
/// takes its place. A null component means there is none yet.
const Map<String, String?> _widgets = <String, String?>{
  'Scaffold': 'Page',
  'AppBar': 'Page(title:, actions:)',
  'SliverAppBar': 'Scroll with a header',
  'MaterialApp': 'App',
  'CupertinoApp': 'App',
  'ListView': 'ListOf, or a Page that scrolls',
  'ListTile': 'Tile',
  'GridView': 'Grid',
  'CustomScrollView': 'Scroll',
  'PageView': 'Pager',
  'RefreshIndicator': 'onRefresh on a list or Scroll',
  'TextField': 'Input',
  'TextFormField': 'Input with a field',
  'Form': 'form',
  'ElevatedButton': 'Button',
  'FilledButton': 'Button',
  'OutlinedButton': 'Button(kind: .secondary)',
  'TextButton': 'Button(kind: .secondary)',
  'IconButton': 'Pressable with an Icon',
  'FloatingActionButton': 'Button',
  'Checkbox': 'Check',
  'CheckboxListTile': 'Check',
  'Switch': 'Switch',
  'SwitchListTile': 'Switch',
  'Radio': 'Choose',
  'RadioListTile': 'Choose',
  'SegmentedButton': 'Choose, or Pressable with selected:',
  'DropdownButton': 'Select',
  'DropdownButtonFormField': 'Select',
  'DropdownMenu': 'Select',
  'showDatePicker': 'DateInput',
  'showTimePicker': 'TimeInput',
  'CircularProgressIndicator': 'Spinner',
  'BottomNavigationBar': 'tabs',
  'NavigationBar': 'tabs',
  'NavigationRail': 'tabs',
  'AlertDialog': 'confirm, alert',
  'showDialog': 'confirm, alert',
  'showModalBottomSheet': 'sheet',
  'BottomSheet': 'sheet',
  'Card': 'Box with a Style',
  'Divider': 'a list draws its own lines',
  'CircleAvatar': 'Image(radius:)',
  'Icon': 'Icon',
  'Chip': 'Box with a Style',
  'SnackBar': null,
  'ScaffoldMessenger': null,
  'Drawer': null,
  'TabBar': null,
  'TabBarView': null,
  'Slider': null,
  'RangeSlider': null,
  'Stepper': null,
  'DataTable': null,
  'Tooltip': null,
  'ExpansionTile': null,
  'ExpansionPanelList': null,
  'PopupMenuButton': null,
  'MenuAnchor': null,
  'LinearProgressIndicator': null,
  'Badge': null,
  'SearchAnchor': null,
  'Autocomplete': null,
  'showDateRangePicker': null,
  'ReorderableListView': null,
  'Dismissible': null,
  'Hero': null,
};

/// What the app's own code does that Featherline has a name for.
const Map<String, (String pattern, String becomes)> _code = <String, (String, String)>{
  'providers of a value or of state': (
    r'\b(?:State|StateNotifier|Notifier|ChangeNotifier)?Provider(?:\.autoDispose)?(?:\.family)?\s*[<(]',
    'state, computed',
  ),
  'providers that load something': (
    r'\b(?:Future|Stream|AsyncNotifier)Provider(?:\.autoDispose)?(?:\.family)?\s*[<(]',
    'resource, paged',
  ),
  'providers per argument (family)': (
    r'Provider(?:\.autoDispose)?\.family\b|\.family\s*[<(]',
    'keep inside the screen that takes the argument',
  ),
  'notifier classes': (
    r'class\s+\w+\s+extends\s+(?:AutoDispose)?(?:Family)?(?:Async)?(?:State)?Notifier\b',
    'state and plain functions; resource or paged',
  ),
  'blocs and cubits': (r'class\s+\w+\s+extends\s+(?:Bloc|Cubit)\b', 'state and plain functions; resource or paged'),
  'widgets that read providers': (
    r'extends\s+(?:Hook)?Consumer(?:Stateful)?Widget\b|\bConsumer\s*\(',
    'a screen body or a Component; reading state subscribes by itself',
  ),
  'widgets with state of their own': (r'extends\s+State(?:ful)?Widget\b', 'a Component with keep'),
  'setState calls': (r'\bsetState\s*\(', 'state.set'),
  'controllers to dispose': (
    r'\b(?:TextEditing|Scroll|Animation|Tab|Page)Controller\s*\(',
    'none to write: Input, lists and Pager own theirs',
  ),
  'server calls': (
    r'\.(?:get|post|put|patch|delete|getUri|postUri|putUri|patchUri|deleteUri)\s*(?:<[^()]*>)?\(',
    'api.get, api.post, api.page, with a shape',
  ),
  'interceptors': (
    r'\bInterceptors?Wrapper\s*\(|extends\s+Interceptor\b|\.interceptors\.add',
    'headers: and onUnauthorized: on api',
  ),
  'routes': (r'\b(?:GoRoute|ShellRoute|StatefulShellRoute|AutoRoute)\s*\(', 'screen, screenOf, tabs'),
  'route redirects': (r'\bredirect\s*:', 'requires: with a guard'),
  'JSON written by hand or generated': (r'\bfromJson\b', 'shape'),
  'generated files': (r"part\s+'[^']+\.(?:g|freezed)\.dart'", 'gone: no code is generated'),
};

/// What [surveyApp] found.
class Survey {
  /// A survey made of what was found.
  const Survey(this.packages, this.code, this.widgets, this.files, this.lines);

  /// Each known package the app depends on: its fate and what replaces it.
  final Map<String, (Fate, String)> packages;

  /// How often each kind of code appears, with what it becomes.
  final Map<String, (int, String)> code;

  /// How often each Material or Cupertino widget appears, with the
  /// Featherline component that takes its place (null when there is none).
  final Map<String, (int, String?)> widgets;

  /// The Dart files read, and their lines of code.
  final int files;

  /// How many lines the app's code has.
  final int lines;

  /// The widgets used that have no Featherline component yet.
  Map<String, int> get missing => <String, int>{
    for (final MapEntry<String, (int, String?)> entry in widgets.entries)
      if (entry.value.$2 == null) entry.key: entry.value.$1,
  };

  /// The survey as JSON, as it appears in the report line.
  Map<String, Object?> toJson() => <String, Object?>{
    'files': files,
    'lines': lines,
    'packages': <String, Object?>{
      for (final MapEntry<String, (Fate, String)> p in packages.entries)
        p.key: <String, Object?>{'fate': p.value.$1.name, 'becomes': p.value.$2},
    },
    'code': <String, Object?>{
      for (final MapEntry<String, (int, String)> c in code.entries)
        c.key: <String, Object?>{'count': c.value.$1, 'becomes': c.value.$2},
    },
    'widgets': <String, Object?>{
      for (final MapEntry<String, (int, String?)> w in widgets.entries)
        w.key: <String, Object?>{'count': w.value.$1, 'becomes': w.value.$2},
    },
    'missing': missing,
  };
}

final RegExp _lineComment = RegExp(r'^\s*//.*$', multiLine: true);
final RegExp _dependency = RegExp(r'^  ([a-z_][a-z0-9_]*):', multiLine: true);

/// Reads the app in [folder]: its `pubspec.yaml` and every Dart file under
/// `lib`.
Survey surveyApp(String folder) {
  final String root = folder.endsWith('/') ? folder : '$folder/';
  final File pubspec = File('${root}pubspec.yaml');
  final String declared = pubspec.existsSync() ? pubspec.readAsStringSync() : '';
  final Map<String, (Fate, String)> packages = <String, (Fate, String)>{
    for (final RegExpMatch match in _dependency.allMatches(declared))
      if (_packages[match[1]!] case final (Fate, String) known) match[1]!: known,
  };

  final StringBuffer all = StringBuffer();
  int files = 0;
  int lines = 0;
  final Directory lib = Directory('${root}lib');
  if (lib.existsSync()) {
    for (final FileSystemEntity entity in lib.listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) {
        continue;
      }
      // Generated files are not written by anyone and are not migrated.
      if (entity.path.endsWith('.g.dart') || entity.path.endsWith('.freezed.dart')) {
        continue;
      }
      final String code = entity.readAsStringSync().replaceAll(_lineComment, '');
      files++;
      lines += code.split('\n').where((String line) => line.trim().isNotEmpty).length;
      all.writeln(code);
    }
  }
  final String code = all.toString();

  return Survey(
    packages,
    <String, (int, String)>{
      for (final MapEntry<String, (String, String)> kind in _code.entries)
        if (RegExp(kind.value.$1).allMatches(code).length case final int count when count > 0)
          kind.key: (count, kind.value.$2),
    },
    <String, (int, String?)>{
      for (final MapEntry<String, String?> widget in _widgets.entries)
        // A name followed by "(" or "<", not part of a longer name; a named
        // constructor such as ListView.builder counts too.
        if (RegExp('(?<![A-Za-z0-9_.])${widget.key}(?:\\.[a-z]\\w*)?\\s*[(<]').allMatches(code).length
            case final int count when count > 0)
          widget.key: (count, widget.value),
    },
    files,
    lines,
  );
}

/// The survey as text for a person.
String describeSurvey(Survey survey) {
  final StringBuffer out = StringBuffer()
    ..writeln('${survey.files} Dart files, ${survey.lines} lines of code under lib/.')
    ..writeln();
  void section(String title, Iterable<String> rows) {
    final List<String> list = rows.toList();
    if (list.isEmpty) {
      return;
    }
    out.writeln(title);
    for (final String row in list) {
      out.writeln('  $row');
    }
    out.writeln();
  }

  String pad(String text, int width) => text.padRight(width);
  section('Packages that go, because Featherline does their work:', <String>[
    for (final MapEntry<String, (Fate, String)> p in survey.packages.entries)
      if (p.value.$1 != Fate.none) '${pad(p.key, 28)} -> ${p.value.$2}',
  ]);
  section('Packages that stay, or have no counterpart yet:', <String>[
    for (final MapEntry<String, (Fate, String)> p in survey.packages.entries)
      if (p.value.$1 == Fate.none) '${pad(p.key, 28)} ${p.value.$2}',
  ]);
  section('Logic to move (mostly mechanical):', <String>[
    for (final MapEntry<String, (int, String)> c in survey.code.entries)
      '${c.value.$1.toString().padLeft(4)}  ${pad(c.key, 36)} -> ${c.value.$2}',
  ]);
  section('Widgets with a Featherline component:', <String>[
    for (final MapEntry<String, (int, String?)> w in survey.widgets.entries)
      if (w.value.$2 != null) '${w.value.$1.toString().padLeft(4)}  ${pad(w.key, 28)} -> ${w.value.$2}',
  ]);
  section('Widgets with no Featherline component yet (keep as raw Flutter, or wait):', <String>[
    for (final MapEntry<String, int> w in survey.missing.entries) '${w.value.toString().padLeft(4)}  ${w.key}',
  ]);
  if (survey.files == 0) {
    out.writeln('No Dart files under lib/. Run this from an app\'s folder.');
  }
  return out.toString();
}

/// The one-line report, like the check tool's.
String surveyReport(Survey survey) => 'FEATHERLINE_SURVEY ${jsonEncode(survey.toJson())}';
