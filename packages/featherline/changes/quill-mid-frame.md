* **Fixed: Quill on a screen that is animating.** A command could arrive
  while a frame was being painted, which an app showing a spinner or a
  moving picture nearly always is in; `scroll` then failed with Flutter's
  "a scrollable's position should not change during the build, layout, and
  paint phases", and a tap or a drag could be lost. What changes the app
  now waits for the frame to end.
