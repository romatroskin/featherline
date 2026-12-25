/// Featherline: a small, declarative layer on top of Flutter's widgets.
///
/// Import this one library in app code. To reach raw Flutter widgets, add
/// `import 'package:flutter/widgets.dart' as fl;`.
library;

export 'package:flutter/widgets.dart'
    show
        BoxFit,
        BuildContext,
        Color,
        CrossAxisAlignment,
        Expanded,
        IconData,
        SizedBox,
        Spacer,
        State,
        StatefulWidget,
        StatelessWidget,
        ValueChanged,
        VoidCallback,
        Widget,
        runApp;

export 'core.dart';
export 'src/ui/components.dart';
export 'src/ui/device_permissions.dart';
export 'src/ui/device_store.dart';
export 'src/ui/screen.dart';
export 'src/ui/strings.dart';
export 'src/ui/tokens.dart';
export 'src/ui/watch.dart';
