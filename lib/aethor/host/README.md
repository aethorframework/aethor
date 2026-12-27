# Host

The machine: the tool catalog of the pack and its installer (`tool_catalog.rb`, `tool_installer/`), and
the silent checks behind the host changes `aethor init` asks about (start the engine, trust the runtime
manager configs, trust the local CA), and the removal of aethor's per-user directories for `aethor implode`
(`artifact_remover.rb`).

- **Goes here:** predicates and actions on the host that are not one tool's knowledge.
- **Not here:** one tool's commands (`adapters/host/`) or the wording of a prompt (`presenters/guidance/`).
