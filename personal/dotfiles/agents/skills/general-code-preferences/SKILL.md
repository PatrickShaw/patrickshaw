---
name: general-code-preferences
description: Patrick's language-agnostic code design preferences - polymorphism over lookup tables, composition, static member access instead of string lookups, and DRY dimensional maths. Load before writing, reviewing, refactoring, or advising on code in any language.
---

# General code preferences

These apply on top of the "All languages" rules in `AGENTS.md`. Language
specific skills (`typescript-preferences`, `python-preferences`) layer on top.

## No "gods"

Don't write code that encourages a god object, god table or god module - one
place that everything of a kind has to be registered in. A dictionary mapping
every bolt size to its mass is one: the bolt you care about ends up tied to
every other bolt you don't.

Prefer polymorphism. Declare a shared interface (e.g. a `Profile` config) and
give each variant its own self-contained declaration (`X2020`, `X3030`,
`X8020`), coupled to the others only through that interface. Each variant
carries its own data (its T-nut, its tap size, its mass) rather than being a
key into somebody else's table.

## Composition over inheritance

Pass behaviour and configuration in as parameters rather than subclassing for
each variant. E.g. `Extrusion(profile=X3030, length=...)` instead of
`class X3030(Extrusion)`.

## Use the language's structured data types

Dataclasses, records, structs, `type`s - whatever the language has. Plain
dictionaries and tuples of loosely related values make it hard to see what's
there.

## Annotate types

Type everything that the language lets you type.

## Avoid strings for statically named lookups

If the name of the thing you're looking up is known when you write the code,
don't look it up by string. Expose it as a normal language-level member (a
field, property or method) and pass the object itself around.

- Strings defeat type checking, autocomplete, rename refactors and dead code
  elimination, and they're slower.
- If a key genuinely has to be a string, make it an enum (or a union of string
  literals) rather than plain `str`.
- String lookups are infectious: once a low-level API uses them, every
  abstraction built on top tends to copy the pattern. Nip it at the lowest
  level possible.
- When a library forces string lookups on you (e.g. build123d joint labels),
  wrap it so your own code stays static - keep the object you created as a
  member and pass that, rather than leaning into the string API. Only accept
  the strings when working around them would be substantially more complex.

## D.R.Y. dimensional maths

### Declare an operation once, apply it to every dimension

If the same arithmetic happens on x and y (and z), write it once and map it
across the dimensions, e.g. `vec2extended.collect((i) => ...)` in TypeScript
(see `reanchorResizedBasisPosition` in
`~/atlassian/canvas/packages/sizing/src/sizing.ts`). This applies even to
"harmless" repeats like computing an offset on both axes.

### Never split dimensional data across separate members

Don't take `width`, `length` and `height` as separate parameters or fields.
Keep them together as one `size` (any iterable - a tuple, list or a `Vector`
class that knows how to iterate). Separate members discourage the "operate
once, apply to every dimension" style above.

### Helpers operate on the fewest dimensions they need

If an operation is inherently 1D, write the helper for a single number and let
the dimension-mapping helper lift it, e.g. `distance(a, b)` on floats, then
`vec2extended.collect((i) => distance(start[i], end[i]))`.

Don't worry about SIMD/GPU or instruction-cache effects at the call site. If
parallelism matters, build the abstraction so developers still write it this
way, and have it work out the batched instructions once behind the scenes.
