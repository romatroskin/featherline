* `resources((key) => ...)` and `session.resources(...)`: one resource per
  key, made on demand and shared, keeping the 20 most recently used (or
  `keep:`) and dropping the rest, also from the device.
