# Config

Per-user preferences and the facades over the host adapters the user chooses: the host's file
(`host_file.rb`, `$XDG_CONFIG_HOME/aethor/host.yml`, the choices made once for the machine), the package manager
the host chose (`install_state.rb`, which still reads the state file of earlier releases), the workstation
document of the pack (`pack_sources.rb`), and `PackageManager`, `RuntimeManager`, `Vcs` and `HookManager`, which
find the chosen adapter and delegate to it.

- **Goes here:** reading what the user configured and picking the adapter it names.
- **Not here:** the adapters (`adapters/host/`) or the pack documents (`pipeline/pack/`).
