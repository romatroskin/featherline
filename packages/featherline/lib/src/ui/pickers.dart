import 'package:flutter/widgets.dart' hide Column, Icon, Image, Page, Row, Text;
import 'package:flutter/widgets.dart' as fl;

import '../core/form.dart';
import '../core/format.dart';
import '../core/reactive.dart';
import '../composed/button.dart';
import '../composed/tile.dart';
import 'components.dart';
import 'marks.dart';
import 'screen.dart';
import 'strings.dart';
import 'style.dart';
import 'tokens.dart';
import 'watch.dart';

/// One choice out of many, shown as a field that opens the list of options.
/// Bound to a piece of state, like [Input]. For a few options that should
/// all stay visible, use [Choose].
///
/// ```dart
/// final country = state('mx');
///
/// Select(country, label: 'Country', options: {'mx': 'Mexico', 'us': 'United States'})
/// ```
class Select<T> extends StatelessWidget {
  /// A field that opens a list of [options] and holds the one chosen.
  const Select(
    this.value, {
    super.key,
    required this.label,
    required this.options,
    this.hint,
    this.enabled = true,
    this.search,
    this.style,
  });

  /// Whether the list has a field to narrow it by typing. By default it
  /// does when there are more than eight options.
  final bool? search;

  /// Changes this field's look, on top of `Tokens.styles.input`.
  final Style? style;

  /// The state holding the chosen option.
  final Cell<T> value;

  /// Shown above the field and at the top of the list.
  final String label;

  /// Every option with the text to show for it, in order.
  final Map<T, String> options;

  /// Shown in the field while the state holds none of the options.
  final String? hint;

  /// Whether the field can be opened.
  final bool enabled;

  Future<void> _open() async {
    final _Picked<T>? picked = await sheet<_Picked<T>>(_list);
    if (picked != null) {
      value.set(picked.value);
    }
  }

  Widget _list() {
    final T chosen = value();
    final bool searching = search ?? options.length > 8;
    final FeatherlineStrings strings = FeatherlineStrings.of(buildContext);
    // What is typed lasts as long as the list is open.
    final Cell<String> typed = keep('typed', () => state(''));
    final String wanted = typed().trim().toLowerCase();
    final List<MapEntry<T, String>> shown = <MapEntry<T, String>>[
      for (final MapEntry<T, String> option in options.entries)
        if (wanted.isEmpty || option.value.toLowerCase().contains(wanted)) option,
    ];
    return Column([
      Text(label, kind: .heading),
      if (searching) Input(typed, label: strings.search),
      if (shown.isEmpty)
        Text(strings.nothingHere, color: tokens.muted)
      else
        fl.Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            for (final MapEntry<T, String> option in shown)
              Tile(
                option.value,
                selected: option.key == chosen,
                trailing: option.key == chosen ? const Mark(MarkKind.tick) : null,
                onTap: () => close(_Picked<T>(option.key)),
              ),
          ],
        ),
    ]);
  }

  @override
  Widget build(BuildContext context) => Watch(() {
    final Cell<T> cell = value;
    return _PickerField(
      label: label,
      text: options[cell()],
      hint: hint,
      error: cell is Field<T> ? cell.error : null,
      onTap: enabled ? _open : null,
      style: style,
    );
  });
}

/// Wraps what was picked, so that picking null can be told from closing
/// the list without picking.
class _Picked<T> {
  const _Picked(this.value);
  final T value;
}

/// A date, shown as a field that opens a calendar. Bound to a piece of
/// state that holds the date, or null while none is chosen.
///
/// ```dart
/// final due = state<DateTime?>(null);
///
/// DateInput(due, label: 'Due', hint: 'No date', first: DateTime.now())
/// ```
///
/// The calendar follows the language in effect: the names, and the day the
/// week starts on.
class DateInput extends StatelessWidget {
  /// A field that opens a calendar and holds the day chosen.
  const DateInput(
    this.value, {
    super.key,
    required this.label,
    this.hint,
    this.first,
    this.last,
    this.clearable = false,
    this.enabled = true,
    this.style,
  });

  /// Changes this field's look, on top of `Tokens.styles.input`.
  final Style? style;

  /// The state holding the chosen date.
  final Cell<DateTime?> value;

  /// Shown above the field, and what a screen reader says.
  final String label;

  /// Shown in the field while no date is chosen.
  final String? hint;

  /// The earliest and latest day that can be chosen.
  final DateTime? first;

  /// The latest day that can be chosen.
  final DateTime? last;

  /// Whether the calendar offers to clear the date. The state must then be
  /// able to hold null.
  final bool clearable;

  /// Whether the field can be opened.
  final bool enabled;

  Future<void> _open() async {
    final _Picked<DateTime?>? picked = await sheet<_Picked<DateTime?>>(
      () => _Calendar(label: label, chosen: value.peek(), first: first, last: last, clearable: clearable),
    );
    if (picked != null) {
      value.set(picked.value);
    }
  }

  @override
  Widget build(BuildContext context) => Watch(() {
    final Cell<DateTime?> cell = value;
    final DateTime? date = cell();
    return _PickerField(
      label: label,
      text: date == null ? null : formatDate(date),
      hint: hint,
      error: cell is Field<DateTime?> ? cell.error : null,
      onTap: enabled ? _open : null,
      style: style,
    );
  });
}

class _Calendar extends StatefulWidget {
  const _Calendar({
    required this.label,
    required this.chosen,
    required this.first,
    required this.last,
    required this.clearable,
    this.range = false,
    this.chosenEnd,
  });

  /// Whether two days are picked, the ends of a range, instead of one.
  final bool range;

  /// The last day of the range chosen so far, when [range].
  final DateTime? chosenEnd;

  final String label;
  final DateTime? chosen;
  final DateTime? first;
  final DateTime? last;
  final bool clearable;

  @override
  State<_Calendar> createState() => _CalendarState();
}

class _CalendarState extends State<_Calendar> {
  late DateTime _month = _startMonth();
  late DateTime? _start = widget.chosen;
  late DateTime? _end = widget.range ? widget.chosenEnd : null;

  /// One day closes a calendar for a single date. For a range, the first
  /// tap starts it and the second ends it, in whichever order they come.
  void _pick(DateTime day) {
    if (!widget.range) {
      close(_Picked<DateTime?>(day));
      return;
    }
    final DateTime? start = _start;
    if (start == null || _end != null) {
      setState(() {
        _start = day;
        _end = null;
      });
      return;
    }
    close(_Picked<DateRange?>(DateRange(start, day)));
  }

  bool _isEnd(DateTime day) => widget.range ? sameDay(day, _start) || sameDay(day, _end) : sameDay(day, widget.chosen);

  bool _isBetween(DateTime day) {
    final DateTime? start = _start;
    final DateTime? end = _end;
    return widget.range && start != null && end != null && day.isAfter(start) && day.isBefore(end);
  }

  DateTime _startMonth() {
    DateTime show = widget.chosen ?? DateTime.now();
    if (widget.first != null && show.isBefore(widget.first!)) {
      show = widget.first!;
    }
    if (widget.last != null && show.isAfter(widget.last!)) {
      show = widget.last!;
    }
    return DateTime(show.year, show.month);
  }

  static DateTime _day(DateTime moment) => DateTime(moment.year, moment.month, moment.day);

  bool _allowed(DateTime day) =>
      (widget.first == null || !day.isBefore(_day(widget.first!))) &&
      (widget.last == null || !day.isAfter(_day(widget.last!)));

  bool _monthAllowed(DateTime month) {
    final DateTime lastDay = DateTime(month.year, month.month + 1, 0);
    return (widget.first == null || !lastDay.isBefore(_day(widget.first!))) &&
        (widget.last == null || !month.isAfter(_day(widget.last!)));
  }

  void _move(int months) => setState(() => _month = DateTime(_month.year, _month.month + months));

  @override
  Widget build(BuildContext context) {
    final Tokens tokens = TokenTheme.of(context);
    final FeatherlineStrings strings = FeatherlineStrings.of(context);
    final DateTime today = _day(DateTime.now());
    final DateTime before = DateTime(_month.year, _month.month - 1);
    final DateTime after = DateTime(_month.year, _month.month + 1);
    return fl.Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(widget.label, kind: .caption),
        fl.Row(
          children: <Widget>[
            _MonthButton(strings.previousMonth, MarkKind.back, _monthAllowed(before) ? () => _move(-1) : null),
            Expanded(
              child: Semantics(
                header: true,
                liveRegion: true,
                child: fl.Text(formatMonth(_month), textAlign: TextAlign.center, style: tokens.textStyle(.heading)),
              ),
            ),
            _MonthButton(strings.nextMonth, MarkKind.forward, _monthAllowed(after) ? () => _move(1) : null),
          ],
        ),
        ExcludeSemantics(
          child: fl.Row(
            children: <Widget>[
              for (final String name in weekdayInitials())
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: tokens.size(.sm)),
                    child: fl.Text(name, textAlign: TextAlign.center, style: tokens.textStyle(.caption)),
                  ),
                ),
            ],
          ),
        ),
        for (final List<DateTime?> week in calendarWeeks(_month))
          fl.Row(
            children: <Widget>[
              for (final DateTime? day in week)
                Expanded(
                  child: day == null
                      ? const SizedBox(height: 48)
                      : _DayButton(
                          day: day,
                          chosen: _isEnd(day),
                          between: _isBetween(day),
                          today: sameDay(day, today),
                          onTap: _allowed(day) ? () => _pick(day) : null,
                        ),
                ),
            ],
          ),
        if (widget.clearable && widget.chosen != null)
          Padding(
            padding: EdgeInsets.only(top: tokens.size(.sm)),
            child: Button(
              strings.clear,
              kind: .secondary,
              onTap: () =>
                  widget.range ? close(const _Picked<DateRange?>(null)) : close(const _Picked<DateTime?>(null)),
            ),
          ),
      ],
    );
  }
}

/// A range of days, shown as a field that opens a calendar where the first
/// tap starts the range and the second ends it. Bound to a piece of state
/// that holds a [DateRange], or null while none is chosen.
///
/// ```dart
/// final stay = state<DateRange?>(null);
///
/// DateRangeInput(stay, label: 'Stay', hint: 'Check-in to check-out')
/// ```
///
/// The two taps can come in either order, and the same day twice gives a
/// range of one day.
class DateRangeInput extends StatelessWidget {
  /// A field that opens a calendar and holds the range chosen.
  const DateRangeInput(
    this.value, {
    super.key,
    required this.label,
    this.hint,
    this.first,
    this.last,
    this.clearable = false,
    this.enabled = true,
    this.style,
  });

  /// The state holding the chosen range.
  final Cell<DateRange?> value;

  /// Shown above the field, and what a screen reader says.
  final String label;

  /// Shown in the field while no range is chosen.
  final String? hint;

  /// The earliest day that can be chosen.
  final DateTime? first;

  /// The latest day that can be chosen.
  final DateTime? last;

  /// Whether the calendar offers to clear the range.
  final bool clearable;

  /// Whether the field can be opened.
  final bool enabled;

  /// Changes to the look of this field only.
  final Style? style;

  Future<void> _open() async {
    final DateRange? now = value.peek();
    final _Picked<DateRange?>? picked = await sheet<_Picked<DateRange?>>(
      () => _Calendar(
        label: label,
        chosen: now?.start,
        chosenEnd: now?.end,
        range: true,
        first: first,
        last: last,
        clearable: clearable,
      ),
    );
    if (picked != null) {
      value.set(picked.value);
    }
  }

  @override
  Widget build(BuildContext context) => Watch(() {
    final Cell<DateRange?> cell = value;
    final DateRange? range = cell();
    return _PickerField(
      label: label,
      text: range == null ? null : formatDateRange(range),
      hint: hint,
      error: cell is Field<DateRange?> ? cell.error : null,
      onTap: enabled ? _open : null,
      style: style,
    );
  });
}

/// A date and a time together, shown as one field that opens a calendar
/// and then the time wheels. Bound to a piece of state that holds the
/// moment, or null while none is chosen.
///
/// ```dart
/// final starts = state<DateTime?>(null);
///
/// DateTimeInput(starts, label: 'Starts', step: 15)
/// ```
///
/// Closing the calendar without a day, or the wheels without OK, leaves
/// the value as it was.
class DateTimeInput extends StatelessWidget {
  /// A field that opens a calendar, then time wheels, and holds the moment
  /// chosen.
  const DateTimeInput(
    this.value, {
    super.key,
    required this.label,
    this.hint,
    this.first,
    this.last,
    this.step = 5,
    this.clearable = false,
    this.enabled = true,
    this.style,
  }) : assert(step > 0 && step <= 30 && 60 % step == 0, 'step must divide an hour evenly: 1, 5, 10, 15, 20 or 30');

  /// The state holding the chosen moment.
  final Cell<DateTime?> value;

  /// Shown above the field, and what a screen reader says.
  final String label;

  /// Shown in the field while nothing is chosen.
  final String? hint;

  /// The earliest day that can be chosen.
  final DateTime? first;

  /// The latest day that can be chosen.
  final DateTime? last;

  /// The minutes between the times on offer.
  final int step;

  /// Whether the calendar offers to clear the value.
  final bool clearable;

  /// Whether the field can be opened.
  final bool enabled;

  /// Changes to the look of this field only.
  final Style? style;

  Future<void> _open() async {
    final DateTime? now = value.peek();
    final _Picked<DateTime?>? day = await sheet<_Picked<DateTime?>>(
      () => _Calendar(label: label, chosen: now, first: first, last: last, clearable: clearable),
    );
    if (day == null) {
      return;
    }
    final DateTime? date = day.value;
    if (date == null) {
      value.set(null);
      return;
    }
    final _Picked<Time?>? time = await sheet<_Picked<Time?>>(
      () => _Clock(label: label, chosen: now == null ? null : Time.of(now), step: step, clearable: false),
    );
    final Time? picked = time?.value;
    if (picked != null) {
      value.set(picked.on(date));
    }
  }

  @override
  Widget build(BuildContext context) => Watch(() {
    final Cell<DateTime?> cell = value;
    final DateTime? moment = cell();
    return _PickerField(
      label: label,
      text: moment == null ? null : formatDateTime(moment),
      hint: hint,
      error: cell is Field<DateTime?> ? cell.error : null,
      onTap: enabled ? _open : null,
      style: style,
    );
  });
}

/// A time of day, shown as a field that opens a choice of hour and minute.
/// Bound to a piece of state that holds a [Time], or null while none is
/// chosen.
///
/// ```dart
/// final opens = state<Time?>(const Time(9, 0));
///
/// TimeInput(opens, label: 'Opens at', step: 15)
/// ```
///
/// Hours are counted to 12 with AM and PM, or to 24, as the language in
/// effect does. [step] is how many minutes apart the minutes offered are.
class TimeInput extends StatelessWidget {
  /// A field that opens wheels for the hour and minute and holds the time
  /// chosen.
  const TimeInput(
    this.value, {
    super.key,
    required this.label,
    this.hint,
    this.step = 5,
    this.clearable = false,
    this.enabled = true,
    this.style,
  }) : assert(step > 0 && step <= 30 && 60 % step == 0, 'step must divide an hour evenly: 1, 5, 10, 15, 20 or 30');

  /// The state holding the chosen time.
  final Cell<Time?> value;

  /// Shown above the field, and what a screen reader says.
  final String label;

  /// Shown in the field while no time is chosen.
  final String? hint;

  /// How many minutes apart the minutes offered are.
  final int step;

  /// Whether the choice offers to clear the time. The state must then be
  /// able to hold null.
  final bool clearable;

  /// Whether the field can be opened.
  final bool enabled;

  /// Changes this field's look, on top of `Tokens.styles.input`.
  final Style? style;

  Future<void> _open() async {
    final _Picked<Time?>? picked = await sheet<_Picked<Time?>>(
      () => _Clock(label: label, chosen: value.peek(), step: step, clearable: clearable),
    );
    if (picked != null) {
      value.set(picked.value);
    }
  }

  @override
  Widget build(BuildContext context) => Watch(() {
    final Cell<Time?> cell = value;
    final Time? time = cell();
    return _PickerField(
      label: label,
      text: time == null ? null : formatTimeOfDay(time),
      hint: hint,
      error: cell is Field<Time?> ? cell.error : null,
      onTap: enabled ? _open : null,
      style: style,
    );
  });
}

class _Clock extends StatefulWidget {
  const _Clock({required this.label, required this.chosen, required this.step, required this.clearable});

  final String label;
  final Time? chosen;
  final int step;
  final bool clearable;

  @override
  State<_Clock> createState() => _ClockState();
}

class _ClockState extends State<_Clock> {
  late int _hour = widget.chosen?.hour ?? 9;
  // The nearest minute on offer, at or before the one chosen.
  late int _minute = ((widget.chosen?.minute ?? 0) ~/ widget.step) * widget.step;

  @override
  Widget build(BuildContext context) {
    final Tokens tokens = TokenTheme.of(context);
    final FeatherlineStrings strings = FeatherlineStrings.of(context);
    final bool twelve = usesTwelveHours();
    final bool afternoon = _hour >= 12;
    final List<String> halves = dayHalves();
    final Time now = Time(_hour, _minute);
    final List<int> hours = twelve
        ? const <int>[12, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11]
        : <int>[for (int hour = 0; hour < 24; hour++) hour];
    final List<int> minutes = <int>[for (int minute = 0; minute < 60; minute += widget.step) minute];
    // A row of the wheels grows with the text, up to a point.
    final double row = 44 * MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.3);

    return fl.Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(widget.label, kind: .caption),
        Semantics(
          liveRegion: true,
          child: fl.Text(formatTimeOfDay(now), textAlign: TextAlign.center, style: tokens.textStyle(.title)),
        ),
        SizedBox(height: tokens.size(.sm)),
        // Three wheels side by side, as on a phone's own clock: turn each
        // to the value wanted. The band across the middle marks what is
        // chosen.
        SizedBox(
          height: row * 4,
          child: Stack(
            alignment: Alignment.center,
            children: <Widget>[
              DecoratedBox(
                decoration: BoxDecoration(
                  color: tokens.muted.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(tokens.radius),
                ),
                child: SizedBox(height: row, width: double.infinity),
              ),
              fl.Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  _Wheel(
                    key: const ValueKey<String>('hour'),
                    label: strings.hour,
                    values: <String>[for (final int hour in hours) twelve ? '$hour' : hour.toString().padLeft(2, '0')],
                    chosen: hours.indexOf(twelve ? (_hour % 12 == 0 ? 12 : _hour % 12) : _hour),
                    row: row,
                    endless: true,
                    onChanged: (int index) => setState(
                      () => _hour = twelve ? hourFromTwelve(hours[index], afternoon: afternoon) : hours[index],
                    ),
                  ),
                  ExcludeSemantics(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: tokens.size(.xs)),
                      child: fl.Text(':', style: tokens.textStyle(.heading)),
                    ),
                  ),
                  _Wheel(
                    key: const ValueKey<String>('minute'),
                    label: strings.minute,
                    values: <String>[for (final int minute in minutes) minute.toString().padLeft(2, '0')],
                    chosen: minutes.indexOf(_minute),
                    row: row,
                    endless: minutes.length > 3,
                    onChanged: (int index) => setState(() => _minute = minutes[index]),
                  ),
                  if (twelve) ...<Widget>[
                    SizedBox(width: tokens.size(.sm)),
                    _Wheel(
                      key: const ValueKey<String>('half'),
                      label: '${halves[0]} / ${halves[1]}',
                      values: halves,
                      chosen: afternoon ? 1 : 0,
                      row: row,
                      endless: false,
                      onChanged: (int index) => setState(() => _hour = (_hour % 12) + index * 12),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
        SizedBox(height: tokens.size(.md)),
        Button(strings.ok, onTap: () => close(_Picked<Time?>(now))),
        if (widget.clearable && widget.chosen != null)
          Padding(
            padding: EdgeInsets.only(top: tokens.size(.sm)),
            child: Button(strings.clear, kind: .secondary, onTap: () => close(const _Picked<Time?>(null))),
          ),
      ],
    );
  }
}

/// One wheel of values to turn: the value in the middle is the chosen one.
/// A tap on another value turns the wheel to it.
class _Wheel extends StatefulWidget {
  const _Wheel({
    super.key,
    required this.label,
    required this.values,
    required this.chosen,
    required this.row,
    required this.endless,
    required this.onChanged,
  });

  /// What the wheel sets, for a screen reader.
  final String label;
  final List<String> values;

  /// The place of the chosen value in [values].
  final int chosen;

  /// The height of one value.
  final double row;

  /// Whether the values come round again after the last.
  final bool endless;
  final ValueChanged<int> onChanged;

  @override
  State<_Wheel> createState() => _WheelState();
}

class _WheelState extends State<_Wheel> {
  late final FixedExtentScrollController _controller = FixedExtentScrollController(initialItem: widget.chosen);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  int get _count => widget.values.length;

  void _turnBy(int steps) {
    final bool still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final int target = _controller.selectedItem + steps;
    if (!widget.endless && (target < 0 || target >= _count)) {
      return;
    }
    if (still) {
      _controller.jumpToItem(target);
    } else {
      _controller.animateToItem(target, duration: TokenTheme.of(context).motion, curve: Curves.easeOut);
    }
  }

  @override
  Widget build(BuildContext context) {
    final Tokens tokens = TokenTheme.of(context);
    final TextStyle style = tokens.textStyle(.heading);
    final List<Widget> rows = <Widget>[
      for (int i = 0; i < _count; i++)
        Center(
          child: fl.Text(
            widget.values[i],
            maxLines: 1,
            textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3),
            style: style.copyWith(fontWeight: i == widget.chosen ? FontWeight.w700 : FontWeight.w400),
          ),
        ),
    ];
    final bool canGoOn = widget.endless || widget.chosen < _count - 1;
    final bool canGoBack = widget.endless || widget.chosen > 0;
    return Semantics(
      container: true,
      label: widget.label,
      value: widget.values[widget.chosen],
      // A wheel that does not come round has nothing past its ends: there
      // it offers no further turn, and names no further value.
      increasedValue: canGoOn ? widget.values[(widget.chosen + 1) % _count] : null,
      decreasedValue: canGoBack ? widget.values[(widget.chosen - 1 + _count) % _count] : null,
      onIncrease: canGoOn ? () => _turnBy(1) : null,
      onDecrease: canGoBack ? () => _turnBy(-1) : null,
      child: ExcludeSemantics(
        child: SizedBox(
          width: 72,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            // A tap above the middle turns the wheel back by as many rows as
            // the tap is away, one below turns it on.
            onTapUp: (TapUpDetails details) {
              final double fromMiddle = details.localPosition.dy - widget.row * 2;
              final int steps = (fromMiddle / widget.row).round();
              if (steps != 0) {
                _turnBy(steps);
              }
            },
            // The rows at the top and bottom edges fade out, so a number is
            // never cut in half where the wheel ends.
            child: ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: (Rect bounds) => const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[Color(0x00000000), Color(0xFF000000), Color(0xFF000000), Color(0x00000000)],
                stops: <double>[0, 0.25, 0.75, 1],
              ).createShader(bounds),
              child: ListWheelScrollView.useDelegate(
                controller: _controller,
                itemExtent: widget.row,
                physics: const FixedExtentScrollPhysics(),
                diameterRatio: 2.4,
                overAndUnderCenterOpacity: 0.4,
                onSelectedItemChanged: (int index) => widget.onChanged(index % _count),
                childDelegate: widget.endless
                    ? ListWheelChildLoopingListDelegate(children: rows)
                    : ListWheelChildListDelegate(children: rows),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DayButton extends StatelessWidget {
  const _DayButton({
    required this.day,
    required this.chosen,
    required this.today,
    required this.onTap,
    this.between = false,
  });

  /// Whether the day lies inside the chosen range, between its two ends.
  final bool between;

  final DateTime day;
  final bool chosen;
  final bool today;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final Tokens tokens = TokenTheme.of(context);
    return Pressable(
      label: formatDate(day, style: .full),
      selected: chosen,
      onTap: onTap,
      builder: (BuildContext context, Press press) => SizedBox(
        height: 48,
        child: Center(
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: chosen ? tokens.primary : (between ? tokens.primary.withValues(alpha: 0.16) : null),
              border: press.focused
                  ? Border.all(color: tokens.primary, width: 2)
                  : (today && !chosen ? Border.all(color: tokens.muted) : null),
            ),
            child: SizedBox.square(
              dimension: 40,
              child: Center(
                child: fl.Text(
                  '${day.day}',
                  maxLines: 1,
                  textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3),
                  style: tokens
                      .textStyle(.body)
                      .copyWith(
                        color: chosen ? tokens.onPrimary : null,
                        fontWeight: chosen || today ? FontWeight.w700 : null,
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

class _MonthButton extends StatelessWidget {
  const _MonthButton(this.label, this.kind, this.onTap);

  final String label;
  final MarkKind kind;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    label: label,
    onTap: onTap,
    builder: (BuildContext context, Press press) => DecoratedBox(
      decoration: BoxDecoration(shape: BoxShape.circle, border: TokenTheme.of(context).focusRing(press.focused)),
      child: SizedBox.square(dimension: 48, child: Center(child: Mark(kind))),
    ),
  );
}

/// The field a picker shows: its label, what is chosen, and where to tap.
class _PickerField extends StatelessWidget {
  const _PickerField({
    required this.label,
    required this.text,
    required this.hint,
    required this.error,
    required this.onTap,
    this.style,
  });

  final Style? style;

  final String label;
  final String? text;
  final String? hint;
  final String? error;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final Tokens tokens = TokenTheme.of(context);
    final String? shown = text ?? hint;
    return fl.Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        ExcludeSemantics(child: Text(label, kind: .caption)),
        SizedBox(height: tokens.size(.xs)),
        Pressable(
          label: text == null ? label : '$label: $text',
          onTap: onTap,
          builder: (BuildContext context, Press press) => styled(
            context: context,
            press: Press(focused: press.focused, invalid: error != null),
            style: const Style(
              fill: Tint.surface,
              border: Tint.border,
              focused: Style(border: Tint.primary, borderWidth: 2),
              invalid: Style(border: Tint.danger, borderWidth: 2),
            ).merge(tokens.styles.input).merge(style),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: tokens.size(.md)),
                child: fl.Row(
                  children: <Widget>[
                    Expanded(
                      child: shown == null
                          ? const SizedBox.shrink()
                          : Text(shown, color: text == null ? tokens.muted : null, maxLines: 1),
                    ),
                    SizedBox(width: tokens.size(.sm)),
                    const Mark(MarkKind.down),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (error != null)
          Padding(
            padding: EdgeInsets.only(top: tokens.size(.xs)),
            child: Semantics(
              liveRegion: true,
              child: Text(error!, kind: .caption, color: tokens.danger),
            ),
          ),
      ],
    );
  }
}
