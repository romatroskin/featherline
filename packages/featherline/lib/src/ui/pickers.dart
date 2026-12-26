import 'package:flutter/widgets.dart' hide Column, Icon, Image, Page, Row, Text;
import 'package:flutter/widgets.dart' as fl;

import '../core/form.dart';
import '../core/format.dart';
import '../core/reactive.dart';
import 'components.dart';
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
  const Select(this.value, {super.key, required this.label, required this.options, this.hint, this.enabled = true});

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
    return Column([
      Text(label, kind: .heading),
      fl.Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (final MapEntry<T, String> option in options.entries)
            Tile(
              option.value,
              selected: option.key == chosen,
              trailing: option.key == chosen ? const _Mark(_MarkKind.tick) : null,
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
  });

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
            _MonthButton(strings.previousMonth, _MarkKind.back, _monthAllowed(before) ? () => _move(-1) : null),
            Expanded(
              child: Semantics(
                header: true,
                liveRegion: true,
                child: fl.Text(formatMonth(_month), textAlign: TextAlign.center, style: tokens.textStyle(.heading)),
              ),
            ),
            _MonthButton(strings.nextMonth, _MarkKind.forward, _monthAllowed(after) ? () => _move(1) : null),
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
  final _MarkKind kind;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    label: label,
    onTap: onTap,
    builder: (BuildContext context, Press press) => DecoratedBox(
      decoration: BoxDecoration(shape: BoxShape.circle, border: TokenTheme.of(context).focusRing(press.focused)),
      child: SizedBox.square(dimension: 48, child: Center(child: _Mark(kind))),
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
  });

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
            ).merge(tokens.styles.input),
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
                    const _Mark(_MarkKind.down),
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

enum _MarkKind { down, back, forward, tick }

/// A small drawn mark: an arrow or a tick. Featherline ships no icon font.
class _Mark extends StatelessWidget {
  const _Mark(this.kind);

  final _MarkKind kind;

  @override
  Widget build(BuildContext context) {
    final Tokens tokens = TokenTheme.of(context);
    final bool rtl = Directionality.of(context) == TextDirection.rtl;
    return ExcludeSemantics(
      child: CustomPaint(
        size: const Size.square(14),
        painter: _MarkPainter(switch (kind) {
          _MarkKind.back => rtl ? _MarkKind.forward : _MarkKind.back,
          _MarkKind.forward => rtl ? _MarkKind.back : _MarkKind.forward,
          final _MarkKind other => other,
        }, kind == _MarkKind.tick ? tokens.primary : tokens.muted),
      ),
    );
  }
}

class _MarkPainter extends CustomPainter {
  const _MarkPainter(this.kind, this.color);

  final _MarkKind kind;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final Path path = Path();
    switch (kind) {
      case _MarkKind.down:
        path
          ..moveTo(w * 0.15, h * 0.35)
          ..lineTo(w * 0.5, h * 0.7)
          ..lineTo(w * 0.85, h * 0.35);
      case _MarkKind.back:
        path
          ..moveTo(w * 0.65, h * 0.15)
          ..lineTo(w * 0.3, h * 0.5)
          ..lineTo(w * 0.65, h * 0.85);
      case _MarkKind.forward:
        path
          ..moveTo(w * 0.35, h * 0.15)
          ..lineTo(w * 0.7, h * 0.5)
          ..lineTo(w * 0.35, h * 0.85);
      case _MarkKind.tick:
        path
          ..moveTo(w * 0.12, h * 0.55)
          ..lineTo(w * 0.4, h * 0.82)
          ..lineTo(w * 0.9, h * 0.22);
    }
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_MarkPainter old) => old.kind != kind || old.color != color;
}
