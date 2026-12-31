import '../composed/message.dart';

import 'package:flutter/widgets.dart' hide Column, Icon, Image, Page, Row, Text;
import 'package:flutter/widgets.dart' as fl;

import 'components.dart';
import 'marks.dart';
import 'strings.dart';
import 'style.dart';
import 'tokens.dart';

/// One column of a [DataTable]: its heading and what it shows for an item.
class DataColumn<T> {
  /// A column headed [label] that shows [cell] for each item.
  const DataColumn(this.label, this.cell, {this.end = false, this.sortBy});

  /// The heading.
  final String label;

  /// Builds what the column shows for one item.
  final Widget Function(T item) cell;

  /// Whether the column is aligned to the end of its cells, as numbers
  /// and amounts are.
  final bool end;

  /// What the column sorts by. With it, a tap on the heading sorts the
  /// table by this column, and a second tap reverses the order.
  final Comparable<Object?> Function(T item)? sortBy;
}

/// Values in rows and columns, with a heading for each column: orders,
/// members, results.
///
/// ```dart
/// DataTable(
///   orders,
///   label: 'Orders',
///   columns: [
///     DataColumn('Customer', (o) => Text(o.customer), sortBy: (o) => o.customer),
///     DataColumn('Placed', (o) => Text(formatDate(o.placed)), sortBy: (o) => o.placed),
///     DataColumn('Total', (o) => Text(formatMoney(o.total, 'USD')), end: true, sortBy: (o) => o.total),
///   ],
///   onTap: (o) => orderScreen.go(o.id)(),
/// )
/// ```
///
/// Columns are as wide as their content needs and share what room is left.
/// When they need more than there is, as on a phone, the table scrolls
/// sideways rather than squeezing. On a phone a list of [Tile]s usually
/// reads better; a table earns its place when columns are compared.
class DataTable<T> extends StatefulWidget {
  /// A table of [items] with the given [columns].
  const DataTable(this.items, {super.key, required this.label, required this.columns, this.onTap, this.empty})
    : assert(columns.length > 0, 'A table has at least one column.');

  /// The values, one per row.
  final List<T> items;

  /// What a screen reader says the table is; it is not shown.
  final String label;

  /// The columns, from the start of a row to its end.
  final List<DataColumn<T>> columns;

  /// What a tap on a row does. Without it rows are plain content.
  final void Function(T item)? onTap;

  /// Shown under the headings when there are no items.
  final String? empty;

  @override
  State<DataTable<T>> createState() => _DataTableState<T>();
}

class _DataTableState<T> extends State<DataTable<T>> {
  int? _sorted;
  bool _ascending = true;
  int? _pressed;

  void _sortBy(int column) => setState(() {
    if (_sorted == column) {
      _ascending = !_ascending;
    } else {
      _sorted = column;
      _ascending = true;
    }
  });

  List<T> _ordered() {
    final int? by = _sorted;
    final Comparable<Object?> Function(T item)? key = by == null || by >= widget.columns.length
        ? null
        : widget.columns[by].sortBy;
    if (key == null) {
      return widget.items;
    }
    final List<T> sorted = List<T>.of(widget.items)..sort((T a, T b) => Comparable.compare(key(a), key(b)));
    return _ascending ? sorted : sorted.reversed.toList();
  }

  @override
  Widget build(BuildContext context) {
    final Tokens tokens = TokenTheme.of(context);
    final FeatherlineStrings strings = FeatherlineStrings.of(context);
    final List<T> items = _ordered();
    final void Function(T item)? onTap = widget.onTap;
    final EdgeInsets padding = EdgeInsets.symmetric(horizontal: tokens.size(.sm), vertical: tokens.size(.sm));
    final BorderSide line = BorderSide(color: tokens.border);

    Widget cellOf(DataColumn<T> column, Widget child, {double minHeight = 0}) => ConstrainedBox(
      constraints: BoxConstraints(minHeight: minHeight),
      child: Padding(
        padding: padding,
        child: Align(
          alignment: column.end ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
          widthFactor: 1,
          heightFactor: 1,
          child: child,
        ),
      ),
    );

    Widget heading(int index, DataColumn<T> column) {
      final bool sorted = _sorted == index;
      final Widget text = DefaultTextStyle.merge(
        style: const TextStyle(fontWeight: FontWeight.w600),
        child: Text(column.label, kind: .caption, maxLines: 1),
      );
      if (column.sortBy == null) {
        return Semantics(header: true, child: cellOf(column, text));
      }
      return Semantics(
        header: true,
        child: Pressable(
          label: sorted ? '${column.label}, ${_ascending ? strings.ascending : strings.descending}' : column.label,
          onTap: () => _sortBy(index),
          builder: (BuildContext context, Press press) => DecoratedBox(
            decoration: BoxDecoration(border: tokens.focusRing(press.focused)),
            child: cellOf(
              column,
              minHeight: 48,
              fl.Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  text,
                  SizedBox(width: tokens.size(.xs)),
                  // Room is kept for the arrow, so sorting does not move the columns.
                  Opacity(
                    opacity: sorted ? 1 : 0,
                    child: Transform.flip(
                      flipY: _ascending,
                      child: Mark(MarkKind.down, size: 10, color: tokens.text),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    Widget cell(int row, int index, T item, DataColumn<T> column) {
      final Widget content = cellOf(column, column.cell(item), minHeight: onTap == null ? 0 : 48);
      if (onTap == null) {
        return content;
      }
      // The whole row answers a tap. Its first cell is the button a screen
      // reader and a keyboard find; the others pass the tap along silently.
      final Widget touch = GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTapDown: (_) => setState(() => _pressed = row),
        onTapCancel: () => setState(() => _pressed = null),
        onTapUp: (_) => setState(() => _pressed = null),
        onTap: () => onTap(item),
        child: content,
      );
      if (index > 0) {
        return touch;
      }
      return FocusableActionDetector(
        actions: <Type, Action<Intent>>{ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => onTap(item))},
        child: Builder(
          builder: (BuildContext context) => Semantics(
            button: true,
            onTap: () => onTap(item),
            child: DecoratedBox(
              decoration: BoxDecoration(border: tokens.focusRing(Focus.of(context).hasPrimaryFocus)),
              child: touch,
            ),
          ),
        ),
      );
    }

    return Semantics(
      container: true,
      label: widget.label,
      explicitChildNodes: true,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) => fl.Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                constraints: BoxConstraints(minWidth: constraints.maxWidth.isFinite ? constraints.maxWidth : 0),
                child: fl.Table(
                  defaultColumnWidth: const IntrinsicColumnWidth(flex: 1),
                  defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                  children: <TableRow>[
                    TableRow(
                      decoration: BoxDecoration(border: Border(bottom: line.copyWith(width: 2))),
                      children: <Widget>[
                        for (final (int index, DataColumn<T> column) in widget.columns.indexed) heading(index, column),
                      ],
                    ),
                    for (final (int row, T item) in items.indexed)
                      TableRow(
                        decoration: BoxDecoration(
                          color: _pressed == row ? tokens.surface : null,
                          border: Border(bottom: line),
                        ),
                        children: <Widget>[
                          for (final (int index, DataColumn<T> column) in widget.columns.indexed)
                            cell(row, index, item, column),
                        ],
                      ),
                  ],
                ),
              ),
            ),
            if (items.isEmpty && widget.empty != null)
              Padding(
                padding: EdgeInsets.symmetric(vertical: tokens.size(.lg)),
                child: Message(widget.empty!),
              ),
          ],
        ),
      ),
    );
  }
}
