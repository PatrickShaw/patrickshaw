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

## Make failure states visible in the types

Fail fast, and let the type checker do the failing. When something can't be
computed, say so in the return type so every caller is forced to deal with it.

- Never encode "couldn't work it out" as a sentinel value of the success type:
  `NaN`, `-1`, `0`, `Infinity`, `""`, an empty list or a made-up default.
  Sentinels type-check as real answers and leak silently - `NaN < min` and
  `NaN > max` are both false, so a range check on `NaN` just passes.
- Use a discriminated union (`{ kind: 'solved', ... } | { kind: 'unreachable',
  ... }`), `undefined`/`None` or a result type instead, and handle it at the
  scope that knows what the failure means.
- Validate at the boundary (user input, parsed files, maths that can go out of
  domain like `acos` or `sqrt` of a negative) and hand inward a type that can
  only hold valid values, rather than re-checking everywhere or not at all.
- Fail fast is an engineering rule. It doesn't mean the UX has to fail loudly. A result with a bad date
  should still be shown; the code that parses the date should still say it
  failed. By default "box" the outcome into a success/error type and let the
  consumer decide - handling it N times is cheap for an agent.
- Pragmatic exception: a private helper with a single caller that would only
  ever map the failure to `None` can just return `None`. Readability wins there.

## Working in someone else's codebase

Upstream repos and anything Patrick doesn't maintain.

- When unsure, consistency with the existing code beats these preferences.
  Before deciding how to handle errors, logging, dates, tests or config, find
  how comparable code in the repo already does it and follow that.
- Reuse helpers and dependencies the codebase already has (e.g. an existing
  markdown-to-text util) before writing your own or adding a library.
- Don't add a new dependency to fix a judgement call (e.g. freezing time in
  tests). If there's no precedent, leave a short comment about the pitfall.
- Facts taken from external docs are fine to rely on. Link the closest heading
  anchor (`.../page#heading`) in the code so reviewers can check them.
- Check behaviour empirically with a few inputs, including deliberately
  contrasting ones (e.g. Australia vs Japan for a region setting), before
  concluding a feature works or has no effect.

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
