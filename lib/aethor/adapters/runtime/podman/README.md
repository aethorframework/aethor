# Podman helpers

Code that only the Podman runtime adapter (`../podman.rb`) uses: its engine and podman-compose probes, and `tools.yml`, the host tools it needs (read by
`Host::AdapterTools`).

- **Goes here:** Podman CLI calls and Podman-only behaviour.
- **Not here:** what every runtime does (`pipeline/runtime/adapter.rb`).
