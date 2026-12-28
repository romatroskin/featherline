/// What Quill, the inspector, asks of the screen of a running app: what a
/// user could see and press there, and to press it.
///
/// Like `core/quill.dart`, this is called through the Dart VM's service in
/// debug builds and is not part of the public API.
library;

import 'dart:convert';
import 'dart:ui' show CheckedState, SemanticsFlags, Tristate;

import 'package:flutter/rendering.dart';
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
