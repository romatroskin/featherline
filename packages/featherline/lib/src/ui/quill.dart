/// What Quill, the inspector, asks of the screen of a running app: what a
/// user could see and press there, and to press it.
///
/// Like `core/quill.dart`, this is called through the Dart VM's service in
/// debug builds and is not part of the public API.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data' show ByteData;
import 'dart:ui' as ui show Image, ImageByteFormat;
import 'dart:ui' show CheckedState, SemanticsFlags, Tristate;

import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

SemanticsHandle? _watching;

/// Asks Flutter to describe the screen, which it does not do until someone
/// wants it, and draws a frame so the description exists. Quill calls this
/// once before [quillSee].
String quillLook() {
  _watching ??= SemanticsBinding.instance.ensureSemantics();
  WidgetsBinding.instance.scheduleFrame();
  return jsonEncode(true);
}

/// Stops asking Flutter to describe the screen. Tests call this; a running
/// app keeps describing once Quill has looked.
void quillRest() {
  _watching?.dispose();
  _watching = null;
}

/// Everything on screen that has a name, in reading order, as JSON: what a
/// screen reader would find. Each entry has a `role`, a `label`, and where
/// they apply a `value`, a state and whether it can be pressed.
String quillSee() => jsonEncode(quillSeen());

/// What [quillSee] writes, before it is written.
List<Map<String, Object?>> quillSeen() {
  final found = <Map<String, Object?>>[];
  for (final SemanticsNode node in _nodes()) {
    final SemanticsData data = node.getSemanticsData();
    final SemanticsFlags flags = data.flagsCollection;
    final String label = data.label.trim();
    final String value = data.value.trim();
    if (label.isEmpty && value.isEmpty) {
      continue;
    }
    found.add(<String, Object?>{
      'role': _role(data),
      if (label.isNotEmpty) 'label': label,
      if (value.isNotEmpty) 'value': value,
      if (data.hint.trim().isNotEmpty) 'hint': data.hint.trim(),
      if (flags.isChecked != CheckedState.none) 'checked': flags.isChecked == CheckedState.isTrue,
      if (flags.isToggled != Tristate.none) 'on': flags.isToggled == Tristate.isTrue,
      if (flags.isSelected == Tristate.isTrue) 'selected': true,
      if (flags.isEnabled == Tristate.isFalse) 'disabled': true,
      if (data.hasAction(SemanticsAction.tap)) 'tap': true,
      // A number to step, or a slider: what a screen reader's swipe up and
      // down does.
      if (data.hasAction(SemanticsAction.increase)) 'raise': true,
      if (data.hasAction(SemanticsAction.decrease)) 'lower': true,
    });
  }
  return found;
}

String _role(SemanticsData data) {
  final SemanticsFlags flags = data.flagsCollection;
  return switch (flags) {
    _ when flags.isTextField => 'field',
    _ when flags.isSlider => 'slider',
    _ when flags.isLink => 'link',
    _ when flags.isHeader => 'heading',
    _ when flags.isImage => 'image',
    _ when flags.isToggled != Tristate.none => 'switch',
    _ when flags.isChecked != CheckedState.none => 'check',
    _ when flags.isButton || data.hasAction(SemanticsAction.tap) => 'button',
    _ when data.hasAction(SemanticsAction.increase) || data.hasAction(SemanticsAction.decrease) => 'slider',
    _ => 'text',
  };
}

/// Every node a user could reach, in reading order: hidden ones and what
/// lies under a dialog's barrier are left out.
List<SemanticsNode> _nodes() {
  final found = <SemanticsNode>[];
  void walk(SemanticsNode node) {
    if (node.isInvisible || node.getSemanticsData().flagsCollection.isHidden) {
      return;
    }
    found.add(node);
    node.debugListChildrenInOrder(DebugSemanticsDumpOrder.traversalOrder).forEach(walk);
  }

  for (final RenderView view in RendererBinding.instance.renderViews) {
    final SemanticsNode? root = view.owner?.semanticsOwner?.rootSemanticsNode;
    if (root != null) {
      walk(root);
    }
  }
  return found;
}

SemanticsNode? _named(String label, SemanticsAction action) {
  SemanticsNode? partly;
  for (final SemanticsNode node in _nodes()) {
    final SemanticsData data = node.getSemanticsData();
    if (!data.hasAction(action)) {
      continue;
    }
    if (data.label.trim() == label) {
      return node;
    }
    if (partly == null && data.label.contains(label)) {
      partly = node;
    }
  }
  return partly;
}

String _did(SemanticsNode? node, SemanticsAction action, String label, [Object? argument]) {
  if (node == null) {
    return jsonEncode(<String, Object?>{'ok': false, 'problem': 'Nothing on screen named "$label" can do that.'});
  }
  node.owner!.performAction(node.id, action, argument);
  WidgetsBinding.instance.scheduleFrame();
  return jsonEncode(<String, Object?>{'ok': true, 'label': node.getSemanticsData().label});
}

/// Presses the control named [label], as a screen reader would. The whole
/// name is tried first, then a part of it.
String quillTap(String label) => _did(_named(label, SemanticsAction.tap), SemanticsAction.tap, label);

/// Raises the value named [label] a step, as a screen reader's swipe up
/// does: a stepper, a slider. Its buttons are not in what a screen reader
/// is told, so they cannot be pressed by name.
String quillRaise(String label) => _did(_named(label, SemanticsAction.increase), SemanticsAction.increase, label);

/// Lowers the value named [label] a step.
String quillLower(String label) => _did(_named(label, SemanticsAction.decrease), SemanticsAction.decrease, label);

/// Scrolls the screen as a screen reader's swipe would: [direction] is
/// where the user wants to look, so `down` shows what is further down.
/// The largest thing that can scroll that way is the one scrolled, which
/// is the page and not a strip inside it.
String quillScroll(String direction) {
  final SemanticsAction? action = switch (direction) {
    'down' => SemanticsAction.scrollUp,
    'up' => SemanticsAction.scrollDown,
    'right' => SemanticsAction.scrollLeft,
    'left' => SemanticsAction.scrollRight,
    _ => null,
  };
  if (action == null) {
    return jsonEncode(<String, Object?>{'ok': false, 'problem': 'Scroll down, up, left or right, not "$direction".'});
  }
  SemanticsNode? largest;
  for (final SemanticsNode node in _nodes()) {
    if (!node.getSemanticsData().hasAction(action)) {
      continue;
    }
    if (largest == null || node.rect.width * node.rect.height > largest.rect.width * largest.rect.height) {
      largest = node;
    }
  }
  if (largest == null) {
    return jsonEncode(<String, Object?>{'ok': false, 'end': true, 'problem': 'Nothing on screen scrolls $direction.'});
  }
  largest.owner!.performAction(largest.id, action);
  WidgetsBinding.instance.scheduleFrame();
  return jsonEncode(<String, Object?>{'ok': true});
}

/// Types [text] into the field named [label], in place of what it held.
///
/// A field takes text only while it has the keyboard. One that does not is
/// given the keyboard here, and the answer says `again`: the caller lets a
/// frame pass and asks once more.
String quillEnter(String label, String text) {
  final SemanticsNode? ready = _named(label, SemanticsAction.setText);
  if (ready != null) {
    return _did(ready, SemanticsAction.setText, label, text);
  }
  for (final SemanticsNode node in _nodes()) {
    final SemanticsData data = node.getSemanticsData();
    final SemanticsAction? wake = data.hasAction(SemanticsAction.focus)
        ? SemanticsAction.focus
        : (data.hasAction(SemanticsAction.tap) ? SemanticsAction.tap : null);
    if (data.flagsCollection.isTextField && data.label.contains(label) && wake != null) {
      node.owner!.performAction(node.id, wake);
      WidgetsBinding.instance.scheduleFrame();
      return jsonEncode(<String, Object?>{'ok': false, 'again': true});
    }
  }
  return _did(null, SemanticsAction.setText, label);
}

String? _picture;
String? _pictureProblem;

/// Starts drawing the app's screen into a PNG. The drawing takes a moment,
/// so Quill asks for it here and collects it with [quillPictureResult].
///
/// The picture is of what Flutter drew: the app's own screen, without the
/// status bar or anything else the system draws over it. It is at most
/// about 900 pixels wide, enough to read and small enough to send.
String quillPictureStart() {
  _picture = null;
  _pictureProblem = null;
  try {
    final RenderView view = RendererBinding.instance.renderViews.first;
    // ignore: invalid_use_of_protected_member
    if (view.debugLayer is! OffsetLayer) {
      _pictureProblem = 'The app has not drawn a frame yet.';
      return jsonEncode(false);
    }
    // The root layer already scales the app up to the device's pixels, so
    // the area to draw is given in those pixels, and the ratio only makes
    // the picture smaller when the screen is wider than the picture may be.
    final Size pixels = view.flutterView.physicalSize;
    final double ratio = math.min(1, 900 / pixels.width);
    Future<void> take(int triesLeft) async {
      // After a frame is whole. Between two frames of something that never
      // stops moving, a layer can be without its drawing.
      final SchedulerBinding frames = SchedulerBinding.instance;
      if (frames.hasScheduledFrame || frames.schedulerPhase != SchedulerPhase.idle) {
        // Not for ever: an app in the background draws no frame.
        await frames.endOfFrame.timeout(const Duration(milliseconds: 500), onTimeout: () {});
      }
      try {
        // ignore: invalid_use_of_protected_member
        final ui.Image image = await (view.debugLayer! as OffsetLayer).toImage(Offset.zero & pixels, pixelRatio: ratio);
        final ByteData? data = await image.toByteData(format: ui.ImageByteFormat.png);
        image.dispose();
        if (data == null) {
          _pictureProblem = 'The picture could not be written as a PNG.';
        } else {
          _picture = base64Encode(data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes));
        }
      } on Object catch (error) {
        if (triesLeft > 0) {
          return take(triesLeft - 1);
        }
        _pictureProblem = '$error';
      }
    }

    unawaited(take(3));
    // The app may be idle: give it an event, so the work above runs.
    Timer.run(() {});
    return jsonEncode(true);
  } on Object catch (error) {
    _pictureProblem = '$error';
    return jsonEncode(false);
  }
}

/// What [quillPictureStart] made, as JSON: `png` holds the picture in
/// base64 once it is ready, `problem` says why there will be none.
String quillPictureResult() => jsonEncode(<String, Object?>{'png': _picture, 'problem': _pictureProblem});
