import 'package:flutter/widgets.dart' hide Column, Icon, Image, Page, Row, Text;
import 'package:flutter/widgets.dart' as fl;

import '../core/form.dart';
import '../core/format.dart';
import '../core/reactive.dart';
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

  final String label;

  /// Shown in the field while no date is chosen.
  final String? hint;

  /// The earliest and latest day that can be chosen.
  final DateTime? first;
  final DateTime? last;

  /// Whether the calendar offers to clear the date. The state must then be
  /// able to hold null.
  final bool clearable;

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
  });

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
                          chosen: sameDay(day, widget.chosen),
                          today: sameDay(day, today),
                          onTap: _allowed(day) ? () => close(_Picked<DateTime?>(day)) : null,
                        ),
                ),
            ],
          ),
        if (widget.clearable && widget.chosen != null)
          Padding(
            padding: EdgeInsets.only(top: tokens.size(.sm)),
            child: Button(strings.clear, kind: .secondary, onTap: () => close(const _Picked<DateTime?>(null))),
          ),
      ],
    );
  }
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

  final String label;

  /// Shown in the field while no time is chosen.
  final String? hint;

  /// How many minutes apart the minutes offered are.
  final int step;

  /// Whether the choice offers to clear the time. The state must then be
  /// able to hold null.
  final bool clearable;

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

    Widget grid(List<Widget> cells) => fl.Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (int i = 0; i < cells.length; i += 6)
          fl.Row(
            children: <Widget>[
              for (int j = i; j < i + 6; j++) Expanded(child: j < cells.length ? cells[j] : const SizedBox.shrink()),
            ],
          ),
      ],
    );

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
        Text(strings.hour, kind: .caption),
        grid(<Widget>[
          if (twelve)
            for (final int hour in <int>[12, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11])
              _Choice(
                text: '$hour',
                label: '$hour ${halves[afternoon ? 1 : 0]}',
                chosen: hourFromTwelve(hour, afternoon: afternoon) == _hour,
                onTap: () => setState(() => _hour = hourFromTwelve(hour, afternoon: afternoon)),
              )
          else
            for (int hour = 0; hour < 24; hour++)
              _Choice(
                text: hour.toString().padLeft(2, '0'),
                label: '${strings.hour} $hour',
                chosen: hour == _hour,
                onTap: () => setState(() => _hour = hour),
              ),
        ]),
        if (twelve)
          Padding(
            padding: EdgeInsets.only(top: tokens.size(.sm)),
            child: fl.Row(
              children: <Widget>[
                for (int half = 0; half < 2; half++)
                  Expanded(
                    child: _Choice(
                      text: halves[half],
                      label: halves[half],
                      chosen: afternoon == (half == 1),
                      onTap: () => setState(() => _hour = (_hour % 12) + half * 12),
                    ),
                  ),
              ],
            ),
          ),
        SizedBox(height: tokens.size(.sm)),
        Text(strings.minute, kind: .caption),
        grid(<Widget>[
          for (int minute = 0; minute < 60; minute += widget.step)
            _Choice(
              text: minute.toString().padLeft(2, '0'),
              label: '${strings.minute} $minute',
              chosen: minute == _minute,
              onTap: () => setState(() => _minute = minute),
            ),
        ]),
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

/// One hour, minute or half of the day to pick.
class _Choice extends StatelessWidget {
  const _Choice({required this.text, required this.label, required this.chosen, required this.onTap});

  final String text;
  final String label;
  final bool chosen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Tokens tokens = TokenTheme.of(context);
    return Pressable(
      label: label,
      selected: chosen,
      onTap: onTap,
      builder: (BuildContext context, Press press) => SizedBox(
        height: 48,
        child: Center(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: chosen ? tokens.primary : null,
              borderRadius: BorderRadius.circular(20),
              border: press.focused ? Border.all(color: tokens.primary, width: 2) : null,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
              child: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: fl.Text(
                    text,
                    maxLines: 1,
                    textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3),
                    style: tokens
                        .textStyle(.body)
                        .copyWith(color: chosen ? tokens.onPrimary : null, fontWeight: chosen ? FontWeight.w700 : null),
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

class _DayButton extends StatelessWidget {
  const _DayButton({required this.day, required this.chosen, required this.today, required this.onTap});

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
              color: chosen ? tokens.primary : null,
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
