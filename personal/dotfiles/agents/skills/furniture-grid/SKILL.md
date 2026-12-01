---
name: furniture-grid
description: Patrick's 600 mm dimensional system for furniture, shelving, cabinets, storage and interior design. Load before choosing or reviewing overall dimensions, repeated spacing, modular layouts or proportions in these areas. Uses doubling levels with linear interpolation, with practical exceptions for fit, comfort, materials, hardware and safety.
---

# Furniture grid

Use a 600 mm reference to keep furniture and interior dimensions related without inventing a new size for every part. This is a preferred-size system for design decisions, not a manufacturing tolerance or a rule that every measurement must follow.

Patrick adopted this system on 2026-11-16. Use it by default for new designs in this scope unless the brief says otherwise; don't reopen the 6 mm versus 60 mm decision or resize existing furniture just to make it conform.

## Calculate a size

Express dimensions in millimetres. Level zero is 600 mm; each whole level doubles or halves the size. Interpolate linearly between adjacent whole levels:

```text
reference_mm = 600
n = floor(level)
dimension_mm = reference_mm * 2^n * (1 + level - n)
```

Here `^` means mathematical exponentiation, not a programming language's XOR operator. Use floor, not truncation towards zero, for negative levels. Do not replace the formula with `600 * 2^level`: that changes fractional-level sizes.

| Level | Dimension |
| --- | --- |
| -4 | 37.5 mm |
| -3 | 75 mm |
| -2 | 150 mm |
| -1.5 | 225 mm |
| -1 | 300 mm |
| -0.75 | 375 mm |
| -0.5 | 450 mm |
| -0.25 | 525 mm |
| 0 | 600 mm |
| 0.25 | 750 mm |
| 0.5 | 900 mm |
| 0.75 | 1050 mm |
| 1 | 1200 mm |
| 1.25 | 1500 mm |
| 1.5 | 1800 mm |
| 1.75 | 2100 mm |
| 2 | 2400 mm |
| 3 | 4800 mm |

These are candidate dimensions, not prescribed seat heights, worktop heights, clearances or safe shelf spans. Negative levels have no fixed lower limit; 600 mm is an anchor, not a minimum increment. A 75 mm anchor would describe the same size family with level numbers shifted by three, but keep 600 mm as level zero for consistency.

## Choose preferred dimensions

1. Prefer whole levels when they meet the brief.
2. Use half levels when the whole-level choices are too coarse.
3. Use quarter levels for finer choices.
4. Use thirds or other dimensions when equal subdivisions, fit or function need them.

The fractional part of a level selects a position between a size and its double: 0.25 gives 1.25 times the lower size, 0.5 gives 1.5 times, and 0.75 gives 1.75 times. Adding one level doubles the dimension, including at fractional levels.

If every possible fractional level is equally preferred, the system can represent any positive dimension and stops helping you choose. Keep the preference hierarchy, but don't invent awkward level numbers to justify a dimension that has a real functional reason.

Divisibility is separate from preferred levels. A 600 mm dimension divides into 300, 200, 150, 120 and 100 mm. Three equal 200 mm bays are fine even though 200 mm isn't a whole-, half- or quarter-level size. Account for partitions and gaps before dividing usable space.

## Decide what the module measures

Label the dimensional reference before claiming that parts fit together:

- **External size:** the finished outside envelope of the object.
- **Clear internal size:** the usable opening after panels, fittings and obstructions.
- **Pitch:** distance between matching reference points on repeated modules, including any allocated gap.

Use the same reference when comparing or repeating modules. External sizes can line up neatly while their contents remain incompatible.

For an illustrative cabinet with a 600 mm external width and two exactly 18 mm side panels:

```text
clear_width = external_width - 2 * side_thickness
            = 600 - 2 * 18
            = 564 mm
```

Two 300 mm external-width boxes won't fit inside. Adding an 18 mm centre partition leaves two 273 mm clear bays, before any additional clearance allowances. Conversely, two 300 mm clear bays with those sides and partition need a 654 mm external width. Choose which requirement matters rather than rounding the derived dimensions back to the grid.

These examples assume exact thicknesses and a simple assembly. Measure real stock and account for the actual joinery, edge treatment, hardware and assembly method before making a cut list. Allow for insertion and removal, not just the final occupied volume.

## Let practical requirements set the exceptions

- Use the system for overall dimensions, repeated spacing, alignments and visual proportions. Repeated gaps can create consistency without every small detail sharing one dimensional scale.
- Keep hardware hole patterns, offsets, hinge clearances and runner allowances at the manufacturer's specified dimensions. For example, [this Hettich mounting plate](https://shop.hettich.com/au_EN/p/9071682) uses 32 mm hole spacing and a 37 mm hole-line distance; these are product-specific requirements, not values to round.
- Derive component dimensions from measured material thicknesses, joints and fit requirements. Don't force panel thickness, edge banding, fasteners or tolerances onto preferred levels.
- Comfort, accessibility, child safety, stability, structural loads and required circulation space take priority. Doubling a dimension doesn't establish that the resulting furniture is comfortable or structurally adequate.
- Respect existing rooms, appliances, storage contents and purchased components. Check actual dimensions; a nominal product size doesn't establish its usable opening or installation allowance.
- Don't round a minimum clearance down or a maximum envelope up. Select a compliant alternative or keep the off-grid dimension and explain why.

## Apply it to a design

1. Establish the object's purpose, available space, contents, users and fixed constraints. Ask only for missing information that changes the design.
2. Identify which dimensions are external sizes, clear openings or pitches, and choose consistent origins or alignment edges.
3. Offer a small set of suitable preferred sizes. Choose based on the brief, not numerical neatness alone.
4. Derive internal spaces, panels, fronts, joints and clearances from the chosen overall dimensions. Keep these dependent dimensions unsnapped.
5. Check the full assembly: fit, insertion paths, opening movement, accumulated gaps and tolerances, stability and load requirements. Grid membership is not a substitute for these checks.
6. Present dimensions in millimetres first, with levels only where useful. State the dimensional reference and the reason for any consequential off-grid choice.

For CAD work, also load `build123d` when applicable. For purchases or shared-room aesthetics, load the relevant purchase and aesthetics skills; this skill only settles the dimensional approach.
