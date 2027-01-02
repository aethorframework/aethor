# Interactor concerns

Mixins several interactors share: the Compose artifact gate and its messages, Compose exec, the
discovery gate, ensuring the engine, the spinner heartbeat, staged stack start, stopping the stack of a
former workspace name before a start, the CA warning, and holding the locks of a workspace while a step writes it
(`holds_workspace_lock.rb`).

- **Goes here:** behaviour two or more interactors include.
- **Not here:** a step that runs on its own (`../steps/`).
