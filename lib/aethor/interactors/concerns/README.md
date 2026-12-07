# Interactor concerns

Mixins several interactors share: the Compose artifact gate and its messages, Compose exec, the
discovery gate, ensuring the engine, the spinner heartbeat, staged stack start, stopping the stack of a
former workspace name before a start, and the CA warning.

- **Goes here:** behaviour two or more interactors include.
- **Not here:** a step that runs on its own (`../steps/`).
