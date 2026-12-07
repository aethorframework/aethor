# Docker helpers

Code that only the Docker runtime adapter (`../docker.rb`) uses: its engine and Compose plugin probes,
starting the engine, purging a stack, pruning build history, listing the Compose projects a Compose file
started (`ComposeProjects`, from the labels of its containers) and removing per-user directories, and
`host.yml`, the host tools it needs (read by `Host::AdapterTools`).

- **Goes here:** Docker CLI calls and Docker-only behaviour.
- **Not here:** what every runtime does (`pipeline/runtime/adapter.rb`).
