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

/// A person, as a round picture or, without one, their initials.
///
/// ```dart
/// Avatar('Ada Lovelace')                              // AL
/// Avatar('Ada Lovelace', image: user.photo, size: 56)
/// ```
///
/// The initials show while the picture loads and when it cannot be loaded,
/// so there is never an empty circle. Screen readers hear [name].
class Avatar extends StatelessWidget {
  /// An avatar for the person called [name].
  const Avatar(this.name, {super.key, this.image, this.size = 40});

  /// Who it is. Read by screen readers, and the source of the initials.
  final String name;

  /// Their picture: an address starting with `http`, or the name of an
  /// asset. Initials when left out.
  final String? image;

  /// How wide and tall the circle is.
  final double size;

  /// The first letter of the first word and of the last, in capitals.
  static String initialsOf(String name) {
    final List<String> words = name.trim().split(RegExp(r'\s+')).where((String word) => word.isNotEmpty).toList();
    if (words.isEmpty) {
      return '';
    }
    String first(String word) => String.fromCharCode(word.runes.first).toUpperCase();
    return words.length == 1 ? first(words.first) : first(words.first) + first(words.last);
  }

  @override
  Widget build(BuildContext context) {
    final Tokens tokens = TokenTheme.of(context);
    final String? image = this.image;
    final Widget initials = Center(
      child: fl.Text(
        initialsOf(name),
        maxLines: 1,
        // The circle does not grow with the device's text size, so neither
        // do the letters inside it.
        textScaler: TextScaler.noScaling,
        style: tokens.textStyle(.body).copyWith(fontSize: size * 0.4, fontWeight: FontWeight.w600, height: 1),
      ),
    );

    Widget? picture;
    if (image != null) {
      // Nothing is drawn until the picture is there, so the initials show
      // through, and stay if it never comes.
      picture = image.startsWith('http')
          ? fl.Image.network(
              image,
              width: size,
              height: size,
              fit: BoxFit.cover,
              excludeFromSemantics: true,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
              loadingBuilder: (_, Widget child, ImageChunkEvent? progress) =>
                  progress == null ? child : const SizedBox.shrink(),
            )
          : fl.Image.asset(
              image,
              width: size,
              height: size,
              fit: BoxFit.cover,
              excludeFromSemantics: true,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            );
    }

    return Semantics(
      image: true,
      label: name,
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: size,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: tokens.surface,
            shape: BoxShape.circle,
            border: Border.all(color: tokens.border),
          ),
          child: ClipOval(
            child: Stack(fit: StackFit.expand, children: <Widget>[initials, ?picture]),
          ),
        ),
      ),
    );
  }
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
