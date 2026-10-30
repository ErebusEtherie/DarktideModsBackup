Each exported block and group has a **Version**: a whole number, starting at 1. Every copy on a user's canvas remembers the version it was added at.

You don't need to raise it yourself. Exporting an entry you saved since its last export ships it one Version past what your mod has. Exporting an entry that is already in sync leaves its Version alone. Raising it by hand still works: the export goes one past whichever number is higher.

## What users see

Each mod's banner in the Block Library has a **Keep Updated** box, on by default. While it is on, copies on the user's canvas update to your new Version the next time the game starts. When it is off, the Block Library offers **Update on Canvas** and the user chooses.

An update replaces the block's content and keeps the user's placement:

| Replaced                | Kept             |
| ----------------------- | ---------------- |
| nodes, fields, bindings | canvas position  |
| the block's label       | block zoom       |
|                         | Z order          |
|                         | group membership |
|                         | the eye          |
|                         | Max Update Rate  |

A duplicate of your block is the user's own and is never offered an update.

## Groups

A group has one Version for all of its blocks. Updating a copy makes it match what you ship now:

- blocks you still ship are replaced in place;
- blocks you added appear next to the others;
- blocks you removed go to the user's trash.

Relabelling a block between versions is safe: the update still finds the same block.
