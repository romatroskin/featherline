import 'package:flutter/widgets.dart' hide Column, Icon, Image, Page, Row, Text;
import 'package:flutter/widgets.dart' as fl;

import 'components.dart';
import 'strings.dart';
import 'style.dart';
import 'tokens.dart';

/// What a [Badge] or a [Callout] is about, which decides its colours.
enum Tone {
  /// Nothing in particular: the quiet colours of the surface.
  neutral,

  /// Worth noticing: the theme's primary colour.
  primary,

  /// Something is wrong or will be lost: the theme's danger colour.
  danger,

  /// Something went well or is in order: the theme's success colour.
  success,

  /// Something needs care but is not wrong yet: the theme's warning colour.
  warning,
}

/// A message set apart on the screen: something to know, or something
/// wrong, that stays until it is dealt with.
///
/// ```dart
/// Callout('Orders placed today are roasted on Monday.')
/// Callout('The card was declined.', title: 'Payment failed', tone: .danger,
///     action: 'Try another card', onAction: changeCard)
/// Callout('Your trial ends on Friday.', tone: .warning, onDismiss: () => seen.set(true))
/// Callout('Saved on this device and on the server.', tone: .success)
/// ```
///
/// For something that happened and needs no answer, use `toast`; for a
/// question, `confirm`. A callout that reports a problem or a warning is
/// announced by screen readers when it appears.
class Callout extends StatelessWidget {
  /// A callout saying [text].
  const Callout(
    this.text, {
    super.key,
    this.title,
    this.tone = Tone.primary,
    this.action,
    this.onAction,
    this.onDismiss,
  });

  /// What it says.
  final String text;

  /// A heading over [text].
  final String? title;

  /// What it is about.
  final Tone tone;

  /// The words on a button under the message. Shown when [onAction] is
  /// given too.
  final String? action;

  /// Called when the action button is pressed.
  final VoidCallback? onAction;

  /// Called when the user closes the callout. Leave out for one that
  /// cannot be closed.
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    final Tokens tokens = TokenTheme.of(context);
    final Color accent = switch (tone) {
      Tone.neutral => tokens.border,
      Tone.primary => tokens.primary,
      Tone.danger => tokens.danger,
      Tone.success => tokens.success,
      Tone.warning => tokens.warning,
    };
    final String? title = this.title;
    final String? action = this.action;
    final VoidCallback? onAction = this.onAction;
    final VoidCallback? onDismiss = this.onDismiss;
    final double pad = tokens.size(.md);

    return Semantics(
      container: true,
      // The message, the action and the close button are each their own
      // thing to a screen reader, not one run of words.
      explicitChildNodes: true,
      liveRegion: tone == Tone.danger || tone == Tone.warning,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: tokens.surface,
          borderRadius: BorderRadius.circular(tokens.radius),
          border: Border.all(color: accent),
        ),
        child: Padding(
          padding: EdgeInsetsDirectional.only(start: pad, top: pad, bottom: pad, end: onDismiss == null ? pad : 0),
          child: fl.Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: fl.Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    if (title != null) ...<Widget>[
                      fl.Text(
                        title,
                        style: tokens
                            .textStyle(.body)
                            .copyWith(
                              fontWeight: FontWeight.w600,
                              // A title in the tone's colour, where the tone has one of its own.
                              color: switch (tone) {
                                Tone.danger || Tone.success || Tone.warning => accent,
                                Tone.neutral || Tone.primary => null,
                              },
                            ),
                      ),
                      SizedBox(height: tokens.size(.xs)),
                    ],
                    Text(text),
                    if (action != null && onAction != null) ...<Widget>[
                      SizedBox(height: tokens.size(.sm)),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        // On the background colour, so it shows as a button
                        // against the callout's surface.
                        child: Button(
                          action,
                          kind: .secondary,
                          style: const Style(fill: Tint.background, border: Tint.border),
                          onTap: onAction,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (onDismiss != null)
                // Drawn up into the padding, so the cross sits in the corner
                // and is still a full touch target.
                Transform.translate(
                  offset: Offset(0, -pad + 4),
                  child: Pressable(
                    label: FeatherlineStrings.of(context).close,
                    onTap: onDismiss,
                    builder: (_, _) => SizedBox.square(
                      dimension: 48,
                      child: Center(
                        child: CustomPaint(size: const Size.square(12), painter: _CrossPainter(tokens.muted)),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CrossPainter extends CustomPainter {
  const _CrossPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint line = Paint()
      ..color = color
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawLine(Offset.zero, Offset(size.width, size.height), line)
      ..drawLine(Offset(size.width, 0), Offset(0, size.height), line);
  }

  @override
  bool shouldRepaint(_CrossPainter old) => color != old.color;
}
