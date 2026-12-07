# Discovery adapters

One adapter per tool that serves the `discovery` capability; `consul.rb` is the default. It names the
address apps use inside the stack and the one the host reads, and lists the registered instances.

- **Goes here:** the adapter and, in a directory named after it, the helpers only it needs
  (`consul/consul_catalog.rb`).
- **Not here:** the `aethor status -v` table (`interactors/steps/stack/discover.rb`).
