// The Flutter side of `portable.dart`: Featherline as it is.
import 'package:flutter/widgets.dart' show Widget;

export 'package:featherline/featherline.dart'
    show
        Button,
        ButtonKind,
        Column,
        Gap,
        Markdown,
        Page,
        Screen0,
        Screen1,
        Text,
        TextKind,
        Tile,
        screen,
        screenOf;

/// What a screen builds. In an app, a widget.
typedef View = Widget;
