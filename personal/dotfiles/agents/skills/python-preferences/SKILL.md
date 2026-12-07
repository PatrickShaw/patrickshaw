---
name: python-preferences
description: Patrick's personal Python coding preferences. Load before writing, reviewing, refactoring, or advising on Python code. Also load general-code-preferences.
---

# Python preferences

Apply these when working in Python, on top of `general-code-preferences`. Don't
assume conventions that a repo doesn't state.

- **Frozen dataclasses for configs and specs**: `@dataclass(frozen=True)` for
  anything that describes a thing (an extrusion profile, a bearing, a layout).
  Immutable by default, with a readable repr for free.
- **Make variants instances instead of dictionary keys**: e.g. `X2020 = Profile(...)`,
  `X3030 = Profile(...)` as module-level constants that each carry their own
  data. No `{"2020": ..., "3030": ...}` lookup tables.
- **Type hints everywhere**: parameters, return types and dataclass fields.
  Use `X | None` rather than `Optional[X]`.
- **Enums (`StrEnum`/`Enum`) or `Literal[...]` over bare `str`** for anything
  with a fixed set of values.
- **Members over string keys**: expose things you'll reach for by name as
  attributes or properties, e.g. `bearing.bolt_joint` rather than
  `bearing.joints["bolt 0"]`. When a library like build123d only offers
  string labels, keep a reference to the object you created on your own class
  and pass that around.
- **Composition**: classes accept their configuration (`Extrusion(profile=...)`)
  rather than a subclass per variant.
- **Dimensions as one value**: `size: Vector` or a tuple, never
  `width, length, height` parameters. Map per-axis maths with a single
  comprehension or helper, e.g. `tuple(f(a, b) for a, b in zip(size, offset))`,
  and keep the helper itself 1D.
