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

import 'package:flutter/gestures.dart';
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

/// Does [what] now, or once the frame being drawn is over.
///
/// A command is run by the Dart VM wherever the app happens to be, and an
/// app that is animating is nearly always in the middle of a frame: being
/// built, laid out or painted. Nothing may be changed then (Flutter says
/// so, loudly, of a scroll position), so what changes the app waits for
/// the frame to end.
void _act(VoidCallback what) => quillAct(what);

/// [_act], for Quill's commands that live beside what they change (going
/// to a screen is in `screen.dart`). Says whether [what] was done now.
bool quillAct(VoidCallback what) {
  final SchedulerBinding frames = SchedulerBinding.instance;
  if (frames.schedulerPhase == SchedulerPhase.idle) {
    what();
    frames.scheduleFrame();
    return true;
  }
  frames.addPostFrameCallback((_) {
    what();
    frames.scheduleFrame();
  });
  return false;
}

String _did(SemanticsNode? node, SemanticsAction action, String label, [Object? argument]) {
  if (node == null) {
    return jsonEncode(<String, Object?>{'ok': false, 'problem': 'Nothing on screen named "$label" can do that.'});
  }
  final String named = node.getSemanticsData().label;
  _act(() => node.owner?.performAction(node.id, action, argument));
  return jsonEncode(<String, Object?>{'ok': true, 'label': named});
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

/// Where on the screen the thing named [label] is: the middle of it, and
/// its size. The whole name is tried first, then a part of it. Anything
/// with a name will do; it need not be something a screen reader can press.
(Offset, Size)? _placeOf(String label) {
  SemanticsNode? found;
  for (final SemanticsNode node in _nodes()) {
    final String name = node.getSemanticsData().label;
    if (name.trim() == label) {
      found = node;
      break;
    }
    if (found == null && label.isNotEmpty && name.contains(label)) {
      found = node;
    }
  }
  if (found == null) {
    return null;
  }
  Rect rect = found.rect;
  for (SemanticsNode? node = found; node != null; node = node.parent) {
    final Matrix4? transform = node.transform;
    if (transform != null) {
      rect = MatrixUtils.transformRect(transform, rect);
    }
  }
  // What Flutter tells a screen reader is in the screen's own pixels.
  final double ratio = RendererBinding.instance.renderViews.first.flutterView.devicePixelRatio;
  return (rect.center / ratio, rect.size / ratio);
}

int _finger = 7000;

/// Puts a finger down at [from], holds it for [hold], moves it to [to] in
/// [steps] and lifts it: the events a real finger makes, so whatever
/// listens for a swipe, a long press or a drag hears one.
/// The finger a gesture left down, and where: what is being carried can
/// then be looked at, before [quillLetGo] lifts it.
(int, Offset, Duration)? _down;
Timer? _downTooLong;

void _lift() {
  final (int, Offset, Duration)? down = _down;
  if (down == null) {
    return;
  }
  _down = null;
  _downTooLong?.cancel();
  final GestureBinding gestures = GestureBinding.instance;
  gestures.handlePointerEvent(PointerUpEvent(pointer: down.$1, position: down.$2, timeStamp: down.$3));
  gestures.handlePointerEvent(PointerRemovedEvent(position: down.$2, timeStamp: down.$3));
  WidgetsBinding.instance.scheduleFrame();
}

/// Lifts the finger a `drag` left down.
String quillLetGo() {
  if (_down == null) {
    return jsonEncode(<String, Object?>{'ok': false, 'problem': 'No finger is down.'});
  }
  _act(_lift);
  return jsonEncode(<String, Object?>{'ok': true});
}

Future<void> _moveFinger(
  Offset from,
  Offset to, {
  Duration hold = Duration.zero,
  int steps = 8,
  bool keep = false,
}) async {
  // A finger comes down between frames, not in the middle of one.
  if (SchedulerBinding.instance.schedulerPhase != SchedulerPhase.idle) {
    await SchedulerBinding.instance.endOfFrame;
  }
  // One finger at a time: one left down is lifted first.
  _lift();
  final int pointer = ++_finger;
  final Stopwatch clock = Stopwatch()..start();
  final GestureBinding gestures = GestureBinding.instance;
  gestures.handlePointerEvent(PointerAddedEvent(position: from, timeStamp: clock.elapsed));
  gestures.handlePointerEvent(PointerDownEvent(pointer: pointer, position: from, timeStamp: clock.elapsed));
  if (hold > Duration.zero) {
    await Future<void>.delayed(hold);
  }
  Offset at = from;
  if (to != from) {
    for (int step = 1; step <= steps; step++) {
      await Future<void>.delayed(const Duration(milliseconds: 16));
      final Offset next = Offset.lerp(from, to, step / steps)!;
      gestures.handlePointerEvent(
        PointerMoveEvent(pointer: pointer, position: next, delta: next - at, timeStamp: clock.elapsed),
      );
      at = next;
    }
  }
  if (keep) {
    // Left down, for what is carried to be looked at. Not for ever: a
    // finger nobody lifts would hold the app.
    _down = (pointer, at, clock.elapsed);
    _downTooLong = Timer(const Duration(seconds: 30), _lift);
    WidgetsBinding.instance.scheduleFrame();
    return;
  }
  gestures.handlePointerEvent(PointerUpEvent(pointer: pointer, position: at, timeStamp: clock.elapsed));
  gestures.handlePointerEvent(PointerRemovedEvent(position: at, timeStamp: clock.elapsed));
  WidgetsBinding.instance.scheduleFrame();
}

String _gesture(
  String label,
  Offset Function(Offset middle, Size size) to, {
  Duration hold = Duration.zero,
  int steps = 8,
  bool keep = false,
}) {
  final (Offset, Size)? place = _placeOf(label);
  if (place == null) {
    return jsonEncode(<String, Object?>{'ok': false, 'problem': 'Nothing on screen is named "$label".'});
  }
  unawaited(_moveFinger(place.$1, to(place.$1, place.$2), hold: hold, steps: steps, keep: keep));
  // The finger is still moving when this answers: how long to wait for it.
  return jsonEncode(<String, Object?>{'ok': true, 'label': label, 'takes': hold.inMilliseconds + steps * 16 + 50});
}

/// Swipes a finger across the thing named [label], towards [direction]:
/// `left` moves the finger to the left. For a row that is swiped away, a
/// carousel, a drawer; to move a long page, [quillScroll] is surer.
String quillSwipe(String label, String direction) {
  final Offset? way = switch (direction) {
    'left' => const Offset(-1, 0),
    'right' => const Offset(1, 0),
    'up' => const Offset(0, -1),
    'down' => const Offset(0, 1),
    _ => null,
  };
  if (way == null) {
    return jsonEncode(<String, Object?>{'ok': false, 'problem': 'Swipe left, right, up or down, not "$direction".'});
  }
  return _gesture(label, (Offset middle, Size size) {
    // Most of the way across it, and far enough to count as a swipe.
    final double far = math.max(120, (way.dx != 0 ? size.width : size.height) * 0.6);
    return middle + way * far;
  });
}

/// Holds a finger on the thing named [label], as a long press does.
String quillHold(String label) =>
    _gesture(label, (Offset middle, Size size) => middle, hold: const Duration(milliseconds: 700));

/// Drags the thing named [label] by [dx] and [dy] logical pixels, slowly.
/// With [held], the finger rests on it first, as moving a row in a list
/// that reorders needs. With [kept], the finger is not lifted at the end:
/// what is carried stays carried, to be looked at, until [quillLetGo] (or
/// half a minute passes).
String quillDrag(String label, double dx, double dy, [bool held = false, bool kept = false]) => _gesture(
  label,
  (Offset middle, Size size) => middle + Offset(dx, dy),
  hold: held ? const Duration(milliseconds: 700) : Duration.zero,
  steps: 24,
  keep: kept,
);

/// The largest thing in sight that can still scroll towards [direction],
/// found among what is built and not among what a screen reader is told.
/// One that is covered or off stage (another tab, a screen underneath) is
/// not in sight: a touch at its middle would not reach it.
ScrollableState? _scrolls(String direction) {
  final Axis axis = direction == 'down' || direction == 'up' ? Axis.vertical : Axis.horizontal;
  final bool onward = direction == 'down' || direction == 'right';
  ScrollableState? best;
  double most = 0;
  void visit(Element element) {
    if (element is StatefulElement && element.state is ScrollableState) {
      final ScrollableState one = element.state as ScrollableState;
      final RenderObject? drawn = element.renderObject;
      if (one.position.hasContentDimensions &&
          one.position.axis == axis &&
          (onward ? one.position.extentAfter : one.position.extentBefore) > 0.5 &&
          drawn is RenderBox &&
          drawn.hasSize &&
          drawn.attached) {
        final double area = drawn.size.width * drawn.size.height;
        if (area > most) {
          final HitTestResult reached = HitTestResult();
          final int view = View.of(element).viewId;
          WidgetsBinding.instance.hitTestInView(reached, drawn.localToGlobal(drawn.size.center(Offset.zero)), view);
          if (reached.path.any((HitTestEntry<HitTestTarget> entry) => entry.target == drawn)) {
            most = area;
            best = one;
          }
        }
      }
    }
    element.visitChildren(visit);
  }

  WidgetsBinding.instance.rootElement?.visitChildren(visit);
  return best;
}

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
    // On a desktop a page is scrolled with a wheel, and says nothing to a
    // screen reader about scrolling: what scrolls is found and moved itself.
    final ScrollableState? wheeled = _scrolls(direction);
    if (wheeled == null) {
      return jsonEncode(<String, Object?>{
        'ok': false,
        'end': true,
        'problem': 'Nothing on screen scrolls $direction.',
      });
    }
    final ScrollPosition at = wheeled.position;
    final double by = at.viewportDimension * 0.8 * (direction == 'down' || direction == 'right' ? 1 : -1);
    _act(
      () => at.moveTo(
        (at.pixels + by).clamp(at.minScrollExtent, at.maxScrollExtent),
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      ),
    );
    return jsonEncode(<String, Object?>{'ok': true});
  }
  final SemanticsNode moved = largest;
  _act(() => moved.owner?.performAction(moved.id, action));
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
      _act(() => node.owner?.performAction(node.id, wake));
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
