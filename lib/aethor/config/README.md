# Config

Per-user preferences and the facades over the host adapters the user chooses: the install state
(`install_state.rb`), the workstation document of the pack (`pack_sources.rb`), and
`PackageManager`, `RuntimeManager` and `Vcs`, which find the chosen adapter and delegate to it.

- **Goes here:** reading what the user configured and picking the adapter it names.
- **Not here:** the adapters (`adapters/host/`) or the pack documents (`pipeline/pack/`).
