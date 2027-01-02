/// Featherline: a small, declarative layer on top of Flutter's widgets.
///
/// Import this one library in app code. To reach raw Flutter widgets, add
/// `import 'package:flutter/widgets.dart' as fl;`.
library;

export 'package:flutter/widgets.dart'
    show
        Axis,
        BoxFit,
        BuildContext,
        Canvas,
        Color,
        CrossAxisAlignment,
        Expanded,
        FontWeight,
        IconData,
        Offset,
        Paint,
        Path,
        RRect,
        Radius,
        Rect,
        Size,
        SizedBox,
        Spacer,
        TextAlign,
        ValueChanged,
        VoidCallback,
        Widget,
        runApp;

export 'core.dart';
export 'src/composed/all.dart';
export 'src/ui/anchored.dart';
export 'src/ui/apart.dart';
export 'src/ui/components.dart';
export 'src/ui/data_table.dart';
export 'src/ui/draw.dart';
export 'src/ui/device_permissions.dart';
export 'src/ui/device_store.dart';
export 'src/ui/labels.dart';
export 'src/ui/layers.dart';
export 'src/ui/meaning.dart';
export 'src/ui/markdown.dart';
export 'src/ui/marks.dart';
export 'src/ui/motion.dart';
export 'src/ui/pager.dart';
export 'src/ui/panes.dart';
export 'src/ui/poses.dart';
export 'src/ui/pickers.dart';
export 'src/ui/pull.dart';
export 'src/ui/range.dart';
export 'src/ui/segments.dart';
// The inspector's functions are reached by the tool, not by apps.
export 'src/ui/screen.dart' hide quillBack, quillGo, quillOpenPanel, quillTheme, quillWhere;
export 'src/ui/strings.dart';
export 'src/ui/style.dart';
export 'src/ui/tokens.dart';
export 'src/ui/watch.dart' hide quillKept;
