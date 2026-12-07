# Command loader

Finds command files under `cli/commands/` and the directories extensions add, and mounts them on Thor:
discovery, the root and namespace mount points, public verb names versus Thor names, and the
description of each command.

- **Goes here:** how a file on disk becomes a verb.
- **Not here:** the commands themselves (`../commands/`).
