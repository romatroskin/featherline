part of 'twins.dart';

// Choosing and tables, each as the browser's own element: a `<select>`, a
// radio group, a range, a date, a time, a `<table>`. Like `Accordion`,
// these are written for the page and not built from primitives: the
// browser's element is what a reader, a keyboard and a screen reader
// already know.

String _disabled(bool enabled) => enabled ? '' : ' disabled';

/// One of a list, in a menu that drops down, as Featherline's `Select`: the
/// browser's own `<select>`. [search] has nothing to do here: a browser's
/// select already finds an option as its name is typed.
class Select<T> extends View {
  const Select(
    this.value, {
    required this.label,
    required this.options,
    this.hint,
    this.enabled = true,
    this.search,
    this.style,
  });

  final core.Cell<T> value;
  final String label;
  final Map<T, String> options;
  final String? hint;
  final bool enabled;
  final bool? search;
  final Style? style;

  @override
  void _write(_Page page) {
    final List<T> keys = options.keys.toList();
    final T now = value();
    final int number = page.sets.length;
    page.sets.add((String text) {
      final int? at = int.tryParse(text);
      if (at != null && at >= 0 && at < keys.length) {
        value.set(keys[at]);
      }
    });
    final core.Cell<T> cell = value;
    final String? error = cell is core.Field<T> ? cell.error : null;
    page.out.write(
      '<label class="fl-field"><span class="fl-label">${_e(label)}</span>'
      // In a wrapper that draws the mark at its end: a browser's own sits
      // against the edge, and cannot be moved.
      '<span class="fl-select"><select data-set="$number"${page.look(style).isEmpty ? '' : ' class="${page.look(style).trim()}"'}'
      '${error == null ? '' : ' aria-invalid="true"'}${_disabled(enabled)}>',
    );
    if (!keys.contains(now)) {
      // Nothing chosen yet: the hint stands where the choice will.
      page.out.write('<option value="" selected disabled hidden>${_e(hint ?? '')}</option>');
    }
    for (int i = 0; i < keys.length; i++) {
      page.out.write('<option value="$i"${keys[i] == now ? ' selected' : ''}>${_e(options[keys[i]]!)}</option>');
    }
    page.out.write('</select></span>');
    if (error != null) {
      page.out.write('<span class="fl-error">${_e(error)}</span>');
    }
    page.out.write('</label>');
  }
}

/// One of a few, all in sight, as Featherline's `Choose`: radio buttons in
/// a group with a name.
class Choose<T> extends View {
  const Choose(this.value, {required this.label, required this.options, this.enabled = true});

  final core.Cell<T> value;
  final String label;
  final Map<T, String> options;
  final bool enabled;

  @override
  void _write(_Page page) {
    final List<T> keys = options.keys.toList();
    final T now = value();
    final int number = page.sets.length;
    page.sets.add((String text) {
      final int? at = int.tryParse(text);
      if (at != null && at >= 0 && at < keys.length) {
        value.set(keys[at]);
      }
    });
    page.out.write('<fieldset class="fl-choose"${_disabled(enabled)}><legend class="fl-label">${_e(label)}</legend>');
    for (int i = 0; i < keys.length; i++) {
      page.out.write(
        '<label class="fl-choice"><input type="radio" class="fl-radio" name="fl-choose-$number" value="$i" '
        'data-set="$number"${keys[i] == now ? ' checked' : ''}><span>${_e(options[keys[i]]!)}</span></label>',
      );
    }
    page.out.write('</fieldset>');
  }
}

/// One of a few, side by side as one control, as Featherline's `Segments`.
class Segments<T> extends View {
  const Segments(this.value, {required this.label, required this.options, this.enabled = true, this.style});

  final core.Cell<T> value;
  final String label;
  final Map<T, String> options;
  final bool enabled;
  final Style? style;

  @override
  void _write(_Page page) {
    final T now = value();
    page.out.write('<div class="fl-segments${page.look(style)}" role="radiogroup" aria-label="${_a(label)}">');
    for (final MapEntry<T, String> option in options.entries) {
      final bool chosen = option.key == now;
      final String press = enabled ? page.tap(() => value.set(option.key), role: false) : 'aria-disabled="true"';
      page.out.write(
        '<a class="fl-press fl-segment" role="radio" aria-checked="$chosen" $press>${_e(option.value)}</a>',
      );
    }
    page.out.write('</div>');
  }
}

String _plain(double number) => number == number.roundToDouble() ? number.round().toString() : number.toString();

/// A number chosen along a track, as Featherline's `Slider`: the browser's
/// own range. Its value is shown beside its name, as a part of the range in
/// a hundred unless [format] says otherwise.
class Slider extends View {
  const Slider(
    this.value, {
    required this.label,
    this.min = 0,
    this.max = 1,
    this.step,
    this.format,
    this.enabled = true,
  });

  final core.Cell<double> value;
  final String label;
  final double min;
  final double max;
  final double? step;
  final String Function(double value)? format;
  final bool enabled;

  @override
  void _write(_Page page) {
    final double now = value().clamp(min, max).toDouble();
    final int number = page.sets.length;
    page.sets.add((String text) {
      final double? typed = double.tryParse(text);
      if (typed != null) {
        value.set(typed.clamp(min, max).toDouble());
      }
    });
    final String shown = format?.call(now) ?? '${((now - min) / (max - min) * 100).round()}%';
    page.out.write(
      '<label class="fl-field fl-slider"><span class="fl-label fl-slider-top"><span>${_e(label)}</span>'
      '<output>${_e(shown)}</output></span>'
      '<input type="range" min="${_plain(min)}" max="${_plain(max)}" step="${step == null ? 'any' : _plain(step!)}" '
      'value="${_plain(now)}" aria-valuetext="${_a(shown)}" data-set="$number"${_disabled(enabled)}></label>',
    );
  }
}

String _two(int number) => number.toString().padLeft(2, '0');
String _day(DateTime date) => '${date.year.toString().padLeft(4, '0')}-${_two(date.month)}-${_two(date.day)}';

void _writePicker(
  _Page page, {
  required String type,
  required String label,
  required String value,
  required void Function(String text) set,
  String more = '',
  String? hint,
  bool enabled = true,
  Style? style,
}) {
  final int number = page.sets.length;
  page.sets.add(set);
  page.out.write(
    '<label class="fl-field"><span class="fl-label">${_e(label)}</span>'
    '<input type="$type" value="${_a(value)}"$more${hint == null ? '' : ' title="${_a(hint)}"'} data-set="$number"'
    '${page.look(style).isEmpty ? '' : ' class="${page.look(style).trim()}"'}${_disabled(enabled)}></label>',
  );
}

/// A day, as Featherline's `DateInput`: the browser's own date field, with
/// its calendar. Emptied, it is no day where [clearable], and otherwise
/// stays as it was.
class DateInput extends View {
  const DateInput(
    this.value, {
    required this.label,
    this.hint,
    this.first,
    this.last,
    this.clearable = false,
    this.enabled = true,
    this.style,
  });

  final core.Cell<DateTime?> value;
  final String label;
  final String? hint;
  final DateTime? first;
  final DateTime? last;
  final bool clearable;
  final bool enabled;
  final Style? style;

  @override
  void _write(_Page page) {
    final DateTime? now = value();
    _writePicker(
      page,
      type: 'date',
      label: label,
      value: now == null ? '' : _day(now),
      more:
          '${first == null ? '' : ' min="${_day(first!)}"'}${last == null ? '' : ' max="${_day(last!)}"'}'
          '${clearable ? '' : ' required'}',
      hint: hint,
      enabled: enabled,
      style: style,
      set: (String text) {
        final DateTime? day = DateTime.tryParse(text);
        if (day != null) {
          value.set(DateTime(day.year, day.month, day.day));
        } else if (text.isEmpty && clearable) {
          value.set(null);
        }
      },
    );
  }
}

/// A time of day, as Featherline's `TimeInput`: the browser's own time
/// field, in steps of [step] minutes.
class TimeInput extends View {
  const TimeInput(
    this.value, {
    required this.label,
    this.hint,
    this.step = 5,
    this.clearable = false,
    this.enabled = true,
    this.style,
  });

  final core.Cell<core.Time?> value;
  final String label;
  final String? hint;
  final int step;
  final bool clearable;
  final bool enabled;
  final Style? style;

  @override
  void _write(_Page page) {
    final core.Time? now = value();
    _writePicker(
      page,
      type: 'time',
      label: label,
      value: now == null ? '' : '${_two(now.hour)}:${_two(now.minute)}',
      more: ' step="${step * 60}"${clearable ? '' : ' required'}',
      hint: hint,
      enabled: enabled,
      style: style,
      set: (String text) {
        final core.Time? time = core.Time.tryParse(text);
        if (time != null) {
          value.set(time);
        } else if (text.isEmpty && clearable) {
          value.set(null);
        }
      },
    );
  }
}

/// A day and a time, as Featherline's `DateTimeInput`: the browser's own
/// field for both.
class DateTimeInput extends View {
  const DateTimeInput(
    this.value, {
    required this.label,
    this.hint,
    this.first,
    this.last,
    this.step = 5,
    this.clearable = false,
    this.enabled = true,
    this.style,
  });

  final core.Cell<DateTime?> value;
  final String label;
  final String? hint;
  final DateTime? first;
  final DateTime? last;
  final int step;
  final bool clearable;
  final bool enabled;
  final Style? style;

  static String _moment(DateTime at) => '${_day(at)}T${_two(at.hour)}:${_two(at.minute)}';

  @override
  void _write(_Page page) {
    final DateTime? now = value();
    _writePicker(
      page,
      type: 'datetime-local',
      label: label,
      value: now == null ? '' : _moment(now),
      more:
          ' step="${step * 60}"${first == null ? '' : ' min="${_moment(first!)}"'}'
          '${last == null ? '' : ' max="${_moment(last!)}"'}${clearable ? '' : ' required'}',
      hint: hint,
      enabled: enabled,
      style: style,
      set: (String text) {
        final DateTime? moment = DateTime.tryParse(text);
        if (moment != null) {
          value.set(moment);
        } else if (text.isEmpty && clearable) {
          value.set(null);
        }
      },
    );
  }
}

/// One column of a [DataTable], as in Featherline.
class DataColumn<T> {
  const DataColumn(this.label, this.cell, {this.end = false, this.sortBy});

  final String label;
  final View Function(T item) cell;

  /// Whether what is in it sits where a line ends, as numbers do.
  final bool end;

  /// What to put the rows in order by, when its heading is pressed.
  final Comparable<Object?> Function(T item)? sortBy;
}

/// Rows and columns, as Featherline's `DataTable`: the browser's own
/// `<table>`, which a screen reader reads by row and column. A heading
/// whose column can be put in order is pressed to do so, and again for the
/// other way round; that needs a live page. With [onTap], a row is a link.
class DataTable<T> extends View {
  const DataTable(this.items, {required this.label, required this.columns, this.onTap, this.empty});

  final List<T> items;
  final String label;
  final List<DataColumn<T>> columns;
  final void Function(T item)? onTap;
  final String? empty;

  @override
  void _write(_Page page) {
    // Which column the rows are in order by, and whether backwards: kept
    // with the page, as a component keeps its state.
    final core.Cell<(int, bool)?> order = keep('table:$label', () => core.state<(int, bool)?>(null));
    final (int, bool)? by = order();
    final List<T> rows = <T>[...items];
    if (by != null && by.$1 < columns.length && columns[by.$1].sortBy != null) {
      final Comparable<Object?> Function(T item) key = columns[by.$1].sortBy!;
      rows.sort((T a, T b) => by.$2 ? key(b).compareTo(key(a)) : key(a).compareTo(key(b)));
    }
    page.out.write('<div class="fl-table-wrap"><table class="fl-table" aria-label="${_a(label)}"><thead><tr>');
    for (int i = 0; i < columns.length; i++) {
      final DataColumn<T> column = columns[i];
      final bool mine = by != null && by.$1 == i;
      final String sorted = mine ? ' aria-sort="${by.$2 ? 'descending' : 'ascending'}"' : '';
      page.out.write('<th scope="col"${column.end ? ' class="fl-end"' : ''}$sorted>');
      if (column.sortBy == null) {
        page.out.write(_e(column.label));
      } else {
        final String press = page.tap(() => order.set((i, mine && !by.$2)), role: false);
        page.out.write(
          '<a class="fl-press fl-sort" role="button" $press>${_e(column.label)}'
          '<span aria-hidden="true">${mine ? (by.$2 ? ' \u2193' : ' \u2191') : ''}</span></a>',
        );
      }
      page.out.write('</th>');
    }
    page.out.write('</tr></thead><tbody>');
    if (rows.isEmpty && empty != null) {
      page.out.write('<tr><td class="fl-table-empty" colspan="${columns.length}">${_e(empty!)}</td></tr>');
    }
    for (final T item in rows) {
      page.out.write('<tr${onTap == null ? '' : ' class="fl-row-tap"'}>');
      for (int i = 0; i < columns.length; i++) {
        page.out.write('<td${columns[i].end ? ' class="fl-end"' : ''}>');
        if (i == 0 && onTap != null) {
          // The first cell holds the link, and the link covers the row.
          page.out.write('<a class="fl-row-link" ${page.tap(() => onTap!(item), role: false)}>');
          columns[i].cell(item)._write(page);
          page.out.write('</a>');
        } else {
          columns[i].cell(item)._write(page);
        }
        page.out.write('</td>');
      }
      page.out.write('</tr>');
    }
    page.out.write('</tbody></table></div>');
  }
}

/// One tab of a tabbed screen, as in Featherline.
class TabItem {
  const TabItem(this.screen, {required this.label, this.icon});

  final Screen0 screen;
  final String Function() label;
  final IconData? icon;
}

/// Declares one tab, as in Featherline: `tab(inbox, label: () => 'Inbox')`.
TabItem tab(Screen0 screen, {required String Function() label, IconData? icon}) =>
    TabItem(screen, label: label, icon: icon);

/// A screen made of tabs, as Featherline's `tabs`. On the web each tab is
/// a page of its own, at its own address, and every one of them carries
/// the same row of links to the others: along the foot of a narrow window,
/// along the top of a wide one. The page at [path] is the first tab.
Screen0 tabs(String path, List<TabItem> items, {List<Example> examples = const <Example>[], Guard? requires}) {
  assert(items.length >= 2, 'A tabbed screen needs at least two tabs.');
  final List<TabItem> all = List<TabItem>.unmodifiable(items);
  for (final TabItem item in all) {
    item.screen._tabs = all;
  }
  return Screen0._(path, items.first.screen._build, requires).._tabs = all;
}

/// Writes the row of links from one tab to the others, with the one this
/// page is marked.
///
/// With no [here], the page is not one of the tabs: the row is then only
/// the site's header in a wide window, and none of its links is marked.
void _writeTabs(_Page page, List<TabItem> items, Screen0? here) {
  final int at = items.indexWhere((TabItem item) => identical(item.screen, here));
  final String? name = siteName;
  // A page headed by the site's own name does not say it twice in a wide
  // window, where the name is already at the top.
  final String named = name != null && page.title == name ? ' fl-named' : '';
  page.out.write(
    '<nav class="${here == null ? 'fl-tabs-wide' : 'fl-tabs'}$named" aria-label="${_a(_pageWords.tabs)}">',
  );
  if (name != null) {
    // The site's name, which leads home. Shown in a wide window only.
    page.out.write('<a class="fl-brand" ${page.tap(items.first.screen.go(), role: false)}>${_e(name)}</a>');
  }
  for (int i = 0; i < items.length; i++) {
    final TabItem item = items[i];
    // The page that is the tabs themselves shows the first.
    final bool current = here != null && (at < 0 ? i == 0 : i == at);
    page.out.write(
      '<a class="fl-tab" ${page.tap(item.screen.go(), role: false)}${current ? ' aria-current="page"' : ''}>',
    );
    if (item.icon != null) {
      Icon(item.icon!)._write(page);
    }
    page.out.write('<span>${_e(item.label())}</span></a>');
  }
  page.out.write('</nav>');
}

/// A panel from the side of the page, as Featherline's `drawer`: what
/// `sheet` is, at the side. Its answer is what [close] is given.
Future<T?> drawer<T>(View Function() content) => _open<T>(content, 'fl-sheet fl-drawer');

/// A list of items, as Featherline's `ListOf`: each of [items] through
/// [item], under headings where [section] names them, with [header] above
/// and [footer] below. A page shows the whole of a list and scrolls as a
/// page does, so [onRefresh], [onEndReached] and [reveal] have nothing to
/// do here.
class ListOf<T> extends View implements Fills {
  const ListOf(
    this.items,
    this.item, {
    this.empty,
    this.onRefresh,
    this.onEndReached,
    this.header,
    this.footer,
    this.reveal,
    this.section,
    this.sectionHeader,
    this.onMove,
  });

  final List<T> items;
  final View Function(T item) item;
  final String? empty;
  final Future<void> Function()? onRefresh;
  final void Function()? onEndReached;
  final View? header;
  final View? footer;
  final core.Reveal<T>? reveal;
  final String Function(T item)? section;
  final View Function(String name)? sectionHeader;

  /// When set, the rows can be put in another order, as in Featherline.
  /// On a page each row has a grip at its end: dragged with the pointer,
  /// or moved with the arrow keys while it has the keyboard.
  final void Function(int from, int to)? onMove;

  @override
  void _write(_Page page) {
    final void Function(int from, int to)? onMove = this.onMove;
    int? moves;
    if (onMove != null) {
      moves = page.sets.length;
      page.sets.add((String text) {
        final List<String> parts = text.split(':');
        final int? from = parts.length == 2 ? int.tryParse(parts[0]) : null;
        final int? to = parts.length == 2 ? int.tryParse(parts[1]) : null;
        if (from != null &&
            to != null &&
            from != to &&
            from >= 0 &&
            to >= 0 &&
            from < items.length &&
            to < items.length) {
          onMove(from, to);
        }
      });
    }
    page.out.write('<div class="fl-column fl-list" style="--gap:0">');
    header?._write(page);
    if (items.isEmpty) {
      page.out.write('<p class="fl-text fl-caption fl-list-empty">${_e(empty ?? _pageWords.empty)}</p>');
    }
    String? under;
    for (final T one in items) {
      final String? name = section?.call(one);
      if (name != null && name != under) {
        under = name;
        if (sectionHeader != null) {
          sectionHeader!(name)._write(page);
        } else {
          page.out.write('<h3 class="fl-text fl-caption fl-section">${_e(name)}</h3>');
        }
      }
      if (moves == null) {
        item(one)._write(page);
      } else {
        // Known by its item, so that a row that moves is the same row.
        page.out.write('<div class="fl-move-row" data-key="m${one.hashCode}"><div class="fl-move-what">');
        item(one)._write(page);
        page.out.write(
          '</div><button type="button" class="fl-grip" data-move="$moves" aria-label="${_a(_pageWords.move)}" '
          'title="${_a(_pageWords.move)}"><svg viewBox="0 0 16 16" width="16" height="16" aria-hidden="true">'
          '<path fill="currentColor" d="M5 3h2v2H5zM9 3h2v2H9zM5 7h2v2H5zM9 7h2v2H9zM5 11h2v2H5zM9 11h2v2H9z"/></svg></button></div>',
        );
      }
    }
    footer?._write(page);
    page.out.write('</div>');
  }
}

/// What [builder] makes, as Featherline's `Watch`. A page is written whole
/// whenever a state it read changes, so there is nothing smaller to follow.
class Watch extends View {
  const Watch(this.builder);

  final View Function() builder;

  @override
  void _write(_Page page) => builder()._write(page);
}

/// Children that are there while [open], as Featherline's `Unfold`. On a
/// page they come and go at once.
class Unfold extends View {
  const Unfold(this.children, {required this.open, this.gap = Gap.md});

  final List<View> children;
  final bool open;
  final Gap gap;

  @override
  void _write(_Page page) {
    if (!open) {
      return;
    }
    page.out.write('<div class="fl-column" style="--gap:${gap.units}">');
    for (final View child in children) {
      child._write(page);
    }
    page.out.write('</div>');
  }
}

/// Things to go through one at a time by swiping, as Featherline's `Pager`:
/// a strip that scrolls sideways and stops at each, with nothing but the
/// stylesheet. [page] and [dots] have nothing to do here: the strip does
/// not say which one is in sight.
class Pager<T> extends View {
  const Pager(
    this.items,
    this.item, {
    required this.label,
    required this.height,
    this.page,
    this.peek = 0,
    this.width,
    this.gap = Gap.sm,
    this.dots = true,
  }) : assert(peek >= 0 && peek <= 0.4, 'peek is the part of the next item that shows, from 0 to 0.4');

  final List<T> items;
  final View Function(T item) item;
  final String label;
  final double height;
  final core.Cell<int>? page;
  final double peek;
  final double? width;
  final Gap gap;
  final bool dots;

  @override
  void _write(_Page page) {
    // [peek] is the part of the next one that shows, from 0 to 0.4: each is
    // that much narrower than the strip.
    final String each = width != null ? '${_plain(width!)}px' : (peek > 0 ? '${_plain((1 - peek) * 100)}%' : '100%');
    // Which is in sight: the app's own cell, or one kept here for the dots.
    final core.Cell<int> shown = this.page ?? keep('pager:$label', () => core.Cell<int>(0));
    final int at = items.isEmpty ? 0 : shown().clamp(0, items.length - 1);
    final int number = page.sets.length;
    page.sets.add((String text) {
      final int? to = int.tryParse(text);
      if (to != null && to >= 0 && to < items.length && shown.peek() != to) {
        shown.set(to);
      }
    });
    page.out.write(
      '<div class="fl-pager-box"><div class="fl-pager" role="group" aria-roledescription="carousel" '
      'aria-label="${_a(label)}" tabindex="0" data-page="$number" data-at="$at" '
      'style="height:${_plain(height)}px;--gap:${gap.units};--each:$each">',
    );
    for (int i = 0; i < items.length; i++) {
      page.out.write('<div class="fl-slide" role="group" aria-label="${i + 1} ${_a(_pageWords.of)} ${items.length}">');
      item(items[i])._write(page);
      page.out.write('</div>');
    }
    page.out.write('</div>');
    if (dots && items.length > 1) {
      page.out.write('<div class="fl-dots" aria-hidden="true">');
      for (int i = 0; i < items.length; i++) {
        page.out.write('<span class="fl-dot${i == at ? ' fl-on' : ''}"></span>');
      }
      page.out.write('</div>');
    }
    page.out.write('</div>');
  }
}

/// One thing a [Swipe] offers, as in Featherline.
class SwipeAction {
  const SwipeAction(this.label, {required this.onTap, this.tone = Tone.primary});

  final String label;
  final void Function() onTap;
  final Tone tone;
}

/// A row with things to do behind it, as Featherline's `Swipe`. A page is
/// not swiped: what was behind the row is under a mark at its end, which
/// opens with no script. [actionWidth] has nothing to do here.
class Swipe extends View {
  const Swipe({
    required this.child,
    this.start = const <SwipeAction>[],
    this.end = const <SwipeAction>[],
    this.actionWidth = 88,
  });

  final View child;
  final List<SwipeAction> start;
  final List<SwipeAction> end;
  final double actionWidth;

  @override
  void _write(_Page page) {
    final List<SwipeAction> all = <SwipeAction>[...start, ...end];
    if (all.isEmpty) {
      child._write(page);
      return;
    }
    page.out.write('<div class="fl-swipe"><div class="fl-swipe-row">');
    child._write(page);
    page.out.write(
      '</div><details class="fl-swipe-more"><summary aria-label="Actions">\u22ef</summary><div class="fl-swipe-actions">',
    );
    for (final SwipeAction action in all) {
      page.out.write(
        '<a class="fl-press fl-swipe-action${action.tone == Tone.danger ? ' fl-danger' : ''}" ${page.tap(action.onTap)}>'
        '${_e(action.label)}</a>',
      );
    }
    page.out.write('</div></details></div>');
  }
}

/// A first day and a last, as Featherline's `DateRangeInput`: two of the
/// browser's date fields under one name.
class DateRangeInput extends View {
  const DateRangeInput(
    this.value, {
    required this.label,
    this.hint,
    this.first,
    this.last,
    this.clearable = false,
    this.enabled = true,
    this.style,
  });

  final core.Cell<core.DateRange?> value;
  final String label;
  final String? hint;
  final DateTime? first;
  final DateTime? last;
  final bool clearable;
  final bool enabled;
  final Style? style;

  @override
  void _write(_Page page) {
    final core.DateRange? now = value();
    final String limits =
        '${first == null ? '' : ' min="${_day(first!)}"'}${last == null ? '' : ' max="${_day(last!)}"'}';
    void Function(String) setter(bool start) => (String text) {
      final DateTime? day = DateTime.tryParse(text);
      final core.DateRange? was = value.peek();
      if (day == null) {
        if (text.isEmpty && clearable) {
          value.set(null);
        }
        return;
      }
      // The other end stays where it was; with none yet, both are this day.
      value.set(
        was == null
            ? core.DateRange(day, day)
            : (start ? core.DateRange(day, was.end) : core.DateRange(was.start, day)),
      );
    };
    page.out.write(
      '<fieldset class="fl-field fl-range"${_disabled(enabled)}><legend class="fl-label">${_e(label)}</legend>'
      '<div class="fl-range-ends">',
    );
    for (final bool start in const <bool>[true, false]) {
      final int number = page.sets.length;
      page.sets.add(setter(start));
      final DateTime? day = now == null ? null : (start ? now.start : now.end);
      page.out.write(
        '<input type="date" aria-label="${start ? 'From' : 'To'}" value="${day == null ? '' : _day(day)}"$limits '
        'data-set="$number"${page.look(style).isEmpty ? '' : ' class="${page.look(style).trim()}"'}>',
      );
    }
    page.out.write('</div></fieldset>');
  }
}

/// Across or down, as Flutter's `Axis`.
enum Axis { horizontal, vertical }

/// A number that follows a drag, as Featherline's `Pull`: [builder] is
/// given the number, between the least and the most of [stops], and on
/// letting go it rests on a stop: the nearest, or the next one the way of a
/// flick. [at] is the stop it rests on; setting it sends the number there.
///
/// On a page the drag is the pointer's, mouse or finger, along [axis];
/// across it the page scrolls as ever. On letting go the number eases to
/// its stop, on a live page. A drag cannot be done from a keyboard, so
/// what is built on this gives another way to do the same thing.
class Pull extends View {
  const Pull({required this.axis, required this.stops, required this.builder, this.at, this.enabled = true});

  final Axis axis;
  final List<double> stops;
  final View Function(double pulled) builder;
  final core.Cell<double>? at;
  final bool enabled;

  double _nearest(double to) => stops.reduce((double a, double b) => (a - to).abs() <= (b - to).abs() ? a : b);

  @override
  void _write(_Page page) {
    final double least = stops.reduce(math.min), most = stops.reduce(math.max);
    final core.Cell<double>? at = this.at;
    // Where it is, where the drag began, and the stop it last rested on:
    // kept from one writing of the page to the next.
    final ({_Glide pulled, List<double> marks}) mine = keep(
      'pull:${page.pulls++}',
      () => (
        pulled: _Glide(_nearest(at?.peek() ?? 0)),
        marks: <double>[_nearest(at?.peek() ?? 0), _nearest(at?.peek() ?? 0)],
      ),
    );
    // Sent somewhere by the app since it last rested: it eases there.
    final double? wanted = at?.call();
    if (wanted != null && _nearest(wanted) != mine.marks[1]) {
      mine.marks[1] = _nearest(wanted);
      mine.pulled.go(mine.marks[1], _siteTokens.motion, tell: false);
    }
    final double now = mine.pulled.read();
    final int number = page.sets.length;
    page.sets.add((String text) {
      final int colon = text.indexOf(':');
      final double? amount = double.tryParse(text.substring(colon + 1));
      if (colon < 0 || amount == null) {
        return;
      }
      switch (text.substring(0, colon)) {
        case 'start':
          // Caught on its way to a stop, it is taken from where it is.
          mine.pulled.hold();
          mine.marks[0] = mine.pulled.at;
        case 'by':
          mine.pulled.put((mine.marks[0] + amount).clamp(least, most).toDouble());
        case 'end':
          final double value = mine.pulled.at;
          double stop = _nearest(value);
          // A flick carries on to the next stop that way.
          if (amount.abs() > 300) {
            final Iterable<double> ahead = stops.where((double s) => amount > 0 ? s > value : s < value);
            if (ahead.isNotEmpty) {
              stop = ahead.reduce((double a, double b) => (a - value).abs() <= (b - value).abs() ? a : b);
            }
          }
          mine.marks[1] = stop;
          mine.pulled.go(stop, _siteTokens.motion);
          if (at != null && at.peek() != stop) {
            at.set(stop);
          }
      }
    });
    page.out.write(
      '<div class="fl-pull fl-pull-${axis == Axis.horizontal ? 'x' : 'y'}"'
      '${enabled ? ' data-pull="$number"' : ''}>',
    );
    builder(now)._write(page);
    page.out.write('</div>');
  }
}
