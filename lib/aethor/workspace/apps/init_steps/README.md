# Init steps

One step per file for initializing an application: runtime, Bundler, hooks, containers, app boot, or a
shell command from the init manifest. `init_step.rb` is the base.

- **Goes here:** a new init step, listed in `../registry.rb`.
- **Not here:** tool commands (`adapters/host/`).
