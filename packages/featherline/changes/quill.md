* A debug build now answers Quill, the inspector in `featherline_check`:
  it describes its state, notes its last 50 server calls and reports what
  is on screen. A release build is not affected.
* `Input` offers screen readers a tap action, which gives the field the
  keyboard. Before, it could be focused by touch only.
